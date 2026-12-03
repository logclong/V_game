"""
VGA frame capture: simulate a Quartus project in Questa and save what would appear
on the monitor as PNG images (plus an animated GIF).

Tooling only (written by Claude). It reads your project, never writes to it: the
testbench, the compiled library and the frames all land in sim/out/.

    python sim.py                          # this repo, 3 frames
    python sim.py --frames 8 --drop 20     # press "drop ball" at 20 ms
    python sim.py --adc 0:4095             # sweep the pot from left to right
    python sim.py --project path\\to\\Lab7\\vga_flags.qsf --frames 1   # any other project

How it works
  * The top-level entity and its port list are read from the .qsf / VHDL source.
  * Every VHDL_FILE and every VHDL-only QIP (ALTPLL, FIFO wizards) is compiled with
    vcom -2008, retrying in passes so file order does not matter.
  * Platform Designer systems (QSYS_FILE, or a QIP holding Verilog, like Lab 8's
    `unsaved` ADC system) are replaced by a stub with the same ports. The stub answers
    every command_valid with response_valid + the value given by --adc. Your own logic
    around the ADC still runs; the real ADC core does not.
  * The testbench drives MAX10_CLK1_50 / MAX10_CLK2_50 (50 MHz), ADC_CLK_10 (10 MHz),
    KEY (active low, released = '1') and SW, then samples VGA_R/G/B at pixel centres
    using only HS/VS timing (pixel period measured from the HS period / 800).
    Standard 640x480 timing assumed: visible pixel 0 is 144 pixel times after the HS
    falling edge, visible line 0 follows the 35th HS falling edge after VS falls.
    If your picture is shifted, adjust --hstart / --vstart.
  * Pixels that are 'X' or 'U' come out magenta, so undriven colour bits stand out.
"""
import argparse, os, re, shutil, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
QUESTA = os.path.normpath(os.path.join(os.environ.get("QUARTUS_ROOTDIR", r"C:\altera_lite\25.1std\quartus"),
                                      "..", "questa_fse", "win64"))
LICENSE = os.path.expanduser(r"~\questa_lic.dat")


# ---------------------------------------------------------------- project parsing
def read(path):
    with open(path, encoding="utf-8", errors="replace") as fh:
        return fh.read()


def strip_comments(vhdl):
    return re.sub(r"--[^\n]*", "", vhdl)


def qsf_items(qsf_path):
    """Return (top, [vhdl files], [verilog files], [qip files], [qsys files]) as absolute paths."""
    base = os.path.dirname(os.path.abspath(qsf_path))
    top, vhd, ver, qip, qsys = None, [], [], [], []
    for line in read(qsf_path).splitlines():
        m = re.match(r'\s*set_global_assignment\s+-name\s+(\w+)\s+"?([^"\r\n]+?)"?\s*$', line)
        if not m:
            continue
        key, val = m.group(1), m.group(2)
        p = os.path.normpath(os.path.join(base, val))
        if key == "TOP_LEVEL_ENTITY":
            top = val
        elif key == "VHDL_FILE":
            vhd.append(p)
        elif key in ("VERILOG_FILE", "SYSTEMVERILOG_FILE"):
            ver.append(p)
        elif key == "QIP_FILE":
            qip.append(p)
        elif key == "QSYS_FILE":
            qsys.append(p)
    return top, vhd, ver, qip, qsys


def qip_files(qip_path):
    base = os.path.dirname(qip_path)
    vhd, ver = [], []
    for line in read(qip_path).splitlines():
        m = re.search(r'-name\s+(VHDL_FILE|VERILOG_FILE|SYSTEMVERILOG_FILE)\s+.*?"([^"]+)"', line)
        if m:
            p = os.path.normpath(os.path.join(base, m.group(2)))
            (vhd if m.group(1) == "VHDL_FILE" else ver).append(p)
    return vhd, ver


PORT_RE = re.compile(r"^\s*([\w\s,]+?)\s*:\s*(in|out|inout|buffer)\s+([^;]+?)\s*$", re.I | re.S)


def parse_ports(port_text):
    """'a, b : in std_logic; c : out std_logic_vector(3 downto 0)' -> [(name, dir, type)]"""
    ports = []
    for chunk in port_text.split(";"):
        chunk = chunk.strip()
        dflt = ""
        if ":=" in chunk:
            chunk, dflt = chunk.split(":=", 1)
            dflt = " := " + " ".join(dflt.split())
        m = PORT_RE.match(chunk.strip())
        if not m:
            continue
        for name in m.group(1).split(","):
            # the default value rides along in the type text; stubs keep it, the TB drops it
            ports.append((name.strip(), m.group(2).lower(), " ".join(m.group(3).split()) + dflt))
    return ports


def balanced_port_list(text, start):
    """text[start] is just past 'port' '(' ; return the inside of the parentheses."""
    depth, i = 1, start
    while depth and i < len(text):
        depth += {"(": 1, ")": -1}.get(text[i], 0)
        i += 1
    return text[start:i - 1]


def find_entity_ports(files, name):
    pat = re.compile(r"\b(entity|component)\s+" + re.escape(name) + r"\s+is\b(.*?)\bport\s*\(", re.I | re.S)
    for f in files:
        if not os.path.exists(f):
            continue
        t = strip_comments(read(f))
        m = pat.search(t)
        if m:
            return parse_ports(balanced_port_list(t, m.end())), f
    return None, None


# ---------------------------------------------------------------- generated VHDL
def default_value(typ, direction_hint=""):
    t = typ.lower()
    if "vector" in t or "unsigned" in t or "signed" in t:
        return "(others => '0')"
    if t.startswith("integer") or t.startswith("natural"):
        return "0"
    if t.startswith("boolean"):
        return "false"
    return "'0'"


def adc_stub(name, ports):
    """A stand-in for a Platform Designer ADC system with the same port list."""
    def find(suffix):
        for n, d, t in ports:
            if n.lower().endswith(suffix):
                return n
        return None

    clk = find("modular_adc_0_clock_clk") or find("clk_clk")
    cvalid, cready = find("command_valid"), find("command_ready")
    rvalid, rdata, rchan = find("response_valid"), find("response_data"), find("response_channel")
    cchan = find("command_channel")
    decl = ";\n        ".join("%s : %s %s" % (n, d, t) for n, d, t in ports)
    drive = []
    handled = {cready, rvalid, rdata, rchan}
    for n, d, t in ports:
        if d in ("out", "buffer") and n not in handled:
            val = "'1'" if n.lower().endswith("reset_n") else default_value(t)
            if n.lower().endswith("_clk") and clk:
                val = clk
            drive.append("    %s <= %s;" % (n, val))
    if not (clk and cvalid and cready and rvalid and rdata):
        body = "\n".join(drive + ["    -- (ports not recognised as a modular ADC: outputs tied off)"] +
                         ["    %s <= %s;" % (n, default_value(t)) for n, d, t in ports
                          if d in ("out", "buffer") and n in handled and n])
        proc = ""
    else:
        width = 12
        m = re.search(r"\((\d+)\s+downto\s+0\)", dict((n, t) for n, d, t in ports)[rdata])
        if m:
            width = int(m.group(1)) + 1
        body = "\n".join(drive)
        proc = f"""
    -- answer each command a few clocks later, like the real core (which takes ~1 us)
    process ({clk})
        variable wait_n : natural := 0;
    begin
        if rising_edge({clk}) then
            {cready} <= '0';
            {rvalid} <= '0';
            if {cvalid} = '1' then
                if wait_n = 24 then
                    wait_n := 0;
                    {cready} <= '1';
                    {rvalid} <= '1';
                    {rdata} <= std_logic_vector(to_unsigned(sim_adc_value mod 2**{width}, {width}));
                    {"%s <= %s;" % (rchan, cchan) if rchan and cchan else ""}
                else
                    wait_n := wait_n + 1;
                end if;
            end if;
        end if;
    end process;
"""
    return f"""-- SIMULATION STUB generated by sim.py -- stands in for Platform Designer system '{name}'.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.sim_stim.all;

entity {name} is
    port (
        {decl}
    );
end entity {name};

architecture stub of {name} is
begin
{body}
{proc}
end architecture stub;
"""


def pll_stub(vhd_path):
    """Ideal-clock stand-in for an ALTPLL wizard file (the altera_mf model is very slow).
    Frequencies come from the wizard's own generics, so the stub runs at the same rates."""
    t = strip_comments(read(vhd_path))
    m = re.search(r"\bentity\s+(\w+)\s+is\b.*?\bport\s*\(", t, re.I | re.S)
    if not m:
        return None, None
    name = m.group(1)
    ports = parse_ports(balanced_port_list(t, m.end()))
    g = {k.lower(): int(v) for k, v in re.findall(r"(\w+)\s*=>\s*(\d+)\s*,?", t)}
    inper = g.get("inclk0_input_frequency", 20000)           # ps
    lines, procs = [], []
    for n, d, typ in ports:
        if d != "out":
            continue
        c = re.fullmatch(r"c(\d)", n.lower())
        if c:
            k = c.group(1)
            mul, div = g.get("clk%s_multiply_by" % k, 1), g.get("clk%s_divide_by" % k, 1)
            half_fs = int(round(inper * 1000 * div / mul / 2))  # femtoseconds
            procs.append(f"""    process
    begin
        {n} <= '0';
        wait for 100 ns;
        loop
            {n} <= '1'; wait for {half_fs} fs;
            {n} <= '0'; wait for {half_fs} fs;
        end loop;
    end process;""")
            lines.append("-- %s: %s MHz (x%d/%d)" % (n, round(1e6 / inper * mul / div, 4), mul, div))
        elif n.lower() == "locked":
            procs.append(f"    {n} <= '0', '1' after 1 us;")
        else:
            procs.append(f"    {n} <= {default_value(typ)};")
    decl = ";\n        ".join("%s : %s %s" % (n, d, typ) for n, d, typ in ports)
    return name, f"""-- SIMULATION STUB generated by sim.py from {os.path.basename(vhd_path)} -- ideal clocks.
{chr(10).join(lines)}
library ieee;
use ieee.std_logic_1164.all;

entity {name} is
    port (
        {decl}
    );
end entity {name};

architecture stub of {name} is
begin
{chr(10).join(procs)}
end architecture stub;
"""


PKG = """-- generated by sim.py
package sim_stim is
    signal sim_adc_value : natural := 2048;
end package sim_stim;
"""


def testbench(top, ports, a):
    names = {n.upper(): (n, d, t) for n, d, t in ports}
    need = ["VGA_HS", "VGA_VS", "VGA_R", "VGA_G", "VGA_B"]
    missing = [n for n in need if n not in names]
    if missing:
        sys.exit("top entity %s has no %s port(s); the capture needs the VGA pins" % (top, ", ".join(missing)))
    decls, maps = [], []
    ports = [(n, d, t.split(" := ")[0]) for n, d, t in ports]
    for n, d, t in ports:
        init = ""
        if n.upper() == "KEY":
            init = " := (others => '1')"
        elif d in ("in", "inout"):
            init = " := " + default_value(t)
            if d == "inout":
                init = " := (others => 'Z')" if "vector" in t.lower() else " := 'Z'"
        decls.append("    signal %s : %s%s;" % (n, t, init))
        maps.append("        %s => %s" % (n, n))
    clocks = []
    for pin, half in (("MAX10_CLK1_50", "10 ns"), ("MAX10_CLK2_50", "10 ns"), ("ADC_CLK_10", "50 ns")):
        if pin in names:
            n = names[pin][0]
            clocks.append(f"    {n} <= not {n} after {half} when not done else {n};")

    key = names.get("KEY", (None,))[0]
    sw = names.get("SW", (None,))[0]
    stim = []
    if key:
        stim.append(f"        {key}({a.reset_key}) <= '0'; wait for {a.reset_ms} ms; {key}({a.reset_key}) <= '1';")
        t = a.reset_ms
        for when in a.drop:
            if when < t:
                continue
            stim.append(f"        wait for {when - t} ms; {key}({a.drop_key}) <= '0';"
                        f" wait for {a.press_ms} ms; {key}({a.drop_key}) <= '1';")
            t = when + a.press_ms
    if sw and a.sw is not None:
        stim.insert(0, f"        {sw} <= std_logic_vector(to_unsigned({a.sw}, {sw}'length));")
    adc = ""
    if a.adc:
        lo, _, hi = a.adc.partition(":")
        if hi:
            adc = f"""
    adc_sweep : process
        constant STEPS : natural := 64;
    begin
        for i in 0 to STEPS loop
            sim_adc_value <= {int(lo)} + ({int(hi)} - {int(lo)}) * i / STEPS;
            wait for {a.frames * 16.7 / 64:.3f} ms;
        end loop;
        wait;
    end process;"""
        else:
            adc = f"\n    sim_adc_value <= {int(lo)};"

    def col(sig):
        return names[sig][0]

    return f"""-- VGA capture testbench generated by sim.py (tooling, not part of the design)
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.sim_stim.all;

entity tb_capture is
end entity tb_capture;

architecture sim of tb_capture is
{chr(10).join(decls)}
    signal done : boolean := false;
    constant FRAMES : natural := {a.frames};
    constant HSTART : natural := {a.hstart};
    constant VSTART : natural := {a.vstart};

    function lvl(v : std_logic_vector) return integer is
    begin
        if is_x(v) then return -1; end if;
        return to_integer(unsigned(v));
    end function;
begin
    dut : entity work.{top}
        port map (
{("," + chr(10)).join(maps)}
        );

{chr(10).join(clocks)}

    stim : process
    begin
{chr(10).join(stim)}
        wait;
    end process;
{adc}

    capture : process
        file f      : text;
        variable l  : line;
        variable t1, tpix, t0, target : time;
        variable cnt : natural;
        variable r, g, b : integer;
    begin
        wait until falling_edge({col("VGA_HS")});
        t1 := now;
        wait until falling_edge({col("VGA_HS")});
        tpix := (now - t1) / 800;
        report "SIMPY pixel period " & time'image(tpix) & ", line period " & time'image(now - t1);
        for fr in 0 to FRAMES - 1 loop
            wait until falling_edge({col("VGA_VS")});
            report "SIMPY frame " & integer'image(fr) & " starts at " & time'image(now);
            file_open(f, "frame_" & integer'image(fr) & ".ppm", write_mode);
            write(l, string'("P3 640 482 15"));
            writeline(f, l);
            cnt := 0;
            while cnt < VSTART + 480 loop
                wait until falling_edge({col("VGA_HS")});
                cnt := cnt + 1;
                if cnt >= VSTART - 1 then
                    t0 := now;
                    for x in 0 to 639 loop
                        target := t0 + (HSTART + x) * tpix + tpix / 2;
                        if target > now then
                            wait for target - now;
                        end if;
                        r := lvl({col("VGA_R")}); g := lvl({col("VGA_G")}); b := lvl({col("VGA_B")});
                        if r < 0 or g < 0 or b < 0 then
                            r := 15; g := 0; b := 15;
                        end if;
                        write(l, r); write(l, ' '); write(l, g); write(l, ' '); write(l, b); write(l, ' ');
                    end loop;
                    writeline(f, l);
                end if;
            end loop;
            file_close(f);
            report "SIMPY frame " & integer'image(fr) & " written";
        end loop;
        done <= true;
        std.env.stop;
        wait;
    end process;
end architecture sim;
"""


# ---------------------------------------------------------------- run
def run(cmd, cwd, log):
    env = dict(os.environ)
    if os.path.exists(LICENSE) and not env.get("LM_LICENSE_FILE"):
        env["LM_LICENSE_FILE"] = LICENSE
    r = subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, text=True, errors="replace")
    with open(log, "a", encoding="utf-8") as fh:
        fh.write("$ " + " ".join(cmd) + "\n" + r.stdout + r.stderr + "\n")
    return r.returncode, r.stdout + r.stderr


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--project", default=os.path.join(HERE, "..", ".."),
                    help="project folder or .qsf (default: the repo above kit/)")
    ap.add_argument("--frames", type=int, default=3)
    ap.add_argument("--reset-key", type=int, default=0, help="KEY index used as reset (default 0)")
    ap.add_argument("--reset-ms", type=float, default=0.1, help="how long reset is held at t=0")
    ap.add_argument("--drop-key", type=int, default=1, help="KEY index used as drop ball (default 1)")
    ap.add_argument("--drop", type=float, action="append", default=[],
                    help="press drop ball at this time in ms (repeatable)")
    ap.add_argument("--press-ms", type=float, default=20.0, help="how long each press lasts")
    ap.add_argument("--adc", default="2048", help="pot reading: N, or LO:HI to sweep over the run")
    ap.add_argument("--sw", type=int, default=None, help="value on SW[9:0] if the top has SW")
    ap.add_argument("--hstart", type=int, default=144)
    ap.add_argument("--vstart", type=int, default=35)
    ap.add_argument("--out", default=os.path.join(HERE, "out"))
    ap.add_argument("--real-pll", action="store_true",
                    help="simulate the altera_mf ALTPLL model instead of ideal clocks (very slow)")
    a = ap.parse_args()
    a.drop.sort()

    proj = os.path.abspath(a.project)
    if os.path.isdir(proj):
        qsfs = [f for f in os.listdir(proj) if f.lower().endswith(".qsf")]
        if len(qsfs) != 1:
            sys.exit("found %d .qsf files in %s; pass --project path\\to\\file.qsf" % (len(qsfs), proj))
        proj = os.path.join(proj, qsfs[0])
    top, vhd, ver, qips, qsys = qsf_items(proj)
    pdir = os.path.dirname(proj)
    if not top:
        sys.exit("no TOP_LEVEL_ENTITY in " + proj)

    stubs = [os.path.splitext(os.path.basename(q))[0] for q in qsys]
    plls = []
    for q in qips:
        qv, qver = qip_files(q)
        if qver:                                   # Platform Designer system: stub it
            stubs.append(os.path.splitext(os.path.basename(q))[0])
        elif re.search(r'IP_TOOL_NAME\s+"ALTPLL"', read(q)) and not a.real_pll:
            plls += qv                             # ALTPLL: ideal clocks instead
        else:
            vhd += qv
    stubs = sorted(set(stubs))
    # a PLL .vhd listed directly as VHDL_FILE (as well as through its .qip) is stubbed too
    pll_names = {os.path.normcase(p) for p in plls}
    vhd = [v for v in vhd if os.path.normcase(v) not in pll_names]

    ports, src = find_entity_ports(vhd, top)
    if not ports:
        if any(os.path.basename(v).lower().startswith(top.lower() + ".") for v in ver) or \
           os.path.exists(os.path.join(pdir, top + ".v")):
            sys.exit("top entity '%s' is Verilog (%s.v). The project must be VHDL, and so must "
                     "its top; point TOP_LEVEL_ENTITY at your VHDL top first." % (top, top))
        sys.exit("could not find 'entity %s' in the project's VHDL_FILEs" % top)

    out = os.path.join(os.path.abspath(a.out), os.path.splitext(os.path.basename(proj))[0])
    if os.path.isdir(out):
        shutil.rmtree(out)
    os.makedirs(out)
    log = os.path.join(out, "sim.log")
    gen = []
    with open(os.path.join(out, "sim_stim.vhd"), "w") as fh:
        fh.write(PKG)
    gen.append(os.path.join(out, "sim_stim.vhd"))
    for s in stubs:
        sp, _ = find_entity_ports(
            [os.path.join(r, f) for r, _, fs in os.walk(pdir) if "db" not in r.split(os.sep)
             for f in fs if f.lower() in (s.lower() + ".cmp", s.lower() + ".vhd")], s)
        if not sp:
            print("warning: no port list found for system '%s'; it is left out" % s)
            continue
        p = os.path.join(out, "stub_%s.vhd" % s)
        with open(p, "w") as fh:
            fh.write(adc_stub(s, sp))
        gen.append(p)
        print("stubbed Platform Designer system '%s' (pot reading from --adc)" % s)
    for pv in plls:
        name, text = pll_stub(pv)
        if not name:
            print("warning: could not read the PLL in %s; compiling the real one" % pv)
            vhd.append(pv)
            continue
        p = os.path.join(out, "stub_%s.vhd" % name)
        with open(p, "w") as fh:
            fh.write(text)
        gen.append(p)
        print("PLL '%s' simulated as ideal clocks: %s" % (
            name, ", ".join(l[3:] for l in text.splitlines() if re.match(r"-- c\d:", l))))
    tb = os.path.join(out, "tb_capture.vhd")
    with open(tb, "w") as fh:
        fh.write(testbench(top, ports, a))

    vsim = lambda tool: os.path.join(QUESTA, tool + ".exe")
    run([vsim("vlib"), "work"], out, log)
    # compile in passes: whatever fails on a missing unit is retried after the rest
    pending = gen + [v for v in vhd if os.path.exists(v)]
    for p in range(6):
        failed = []
        for f in pending:
            rc, txt = run([vsim("vcom"), "-2008", "-quiet", "-work", "work", f], out, log)
            if rc:
                failed.append((f, txt))
        if not failed or len(failed) == len(pending):
            break
        pending = [f for f, _ in failed]
    else:
        failed = []
    if failed:
        print("COMPILE ERRORS (full log: %s)" % log)
        for f, txt in failed:
            errs = [l for l in txt.splitlines() if "** Error" in l][:6]
            print("  " + os.path.relpath(f, pdir) if f.startswith(pdir) else "  " + f)
            for e in errs:
                print("     " + e.strip())
        return 1
    rc, _ = run([vsim("vcom"), "-2008", "-quiet", "-work", "work", tb], out, log)
    if rc:
        print("testbench failed to compile -- see " + log)
        return 1

    sim_ms = (a.frames + 1.5) * 16.7 + (max(a.drop) if a.drop else 0)
    print("simulating %s: %d frame(s), up to %.0f ms of board time..." % (top, a.frames, sim_ms))
    t0 = time.time()
    rc, txt = run([vsim("vsim"), "-c", "-t", "ps", "-quiet", "-L", "altera_mf", "-L", "altera",
                   "-L", "lpm", "-L", "fiftyfivenm", "work.tb_capture",
                   "-do", "run %d ms; quit -f" % int(sim_ms + 5)], out, log)
    notes = [l.split("SIMPY", 1)[1].strip() for l in txt.splitlines() if "SIMPY" in l]
    for n in notes:
        print("  " + n)
    errs = [l for l in txt.splitlines() if "** Error" in l or "** Fatal" in l]
    for e in errs[:8]:
        print("  " + e.strip())
    print("  (%.0f s wall time)" % (time.time() - t0))

    ppms = sorted((f for f in os.listdir(out) if f.endswith(".ppm")),
                  key=lambda f: int(re.findall(r"\d+", f)[0]))
    if not ppms:
        print("no frames captured. Is VGA_HS/VGA_VS toggling? (reset held? PLL locked?) log: " + log)
        return 1
    try:
        from PIL import Image
    except ImportError:
        print("frames written as .ppm in " + out + " (pip install pillow for PNG/GIF)")
        return 0
    imgs = []
    row = 640 * 3
    for f in ppms:
        nums = read(os.path.join(out, f)).split()[4:]
        if len(nums) < row * 482:
            print("  %s is incomplete (sim ended mid-frame), skipped" % f)
            continue
        # 482 rows were captured: one spare above and below the expected 480. Designs differ
        # in where VS falls relative to HS, so pick the window that drops only black rows.
        first_lit = any(v != "0" for v in nums[:row])
        last_lit = any(v != "0" for v in nums[481 * row:482 * row])
        start = 0 if first_lit and not last_lit else 2 if last_lit and not first_lit else 1
        if start != 1 and f == ppms[0]:
            print("  note: visible area found %s the usual line; frames aligned to it"
                  % ("one above" if start == 0 else "one below"))
        nums = nums[start * row:(start + 480) * row]
        im = Image.frombytes("RGB", (640, 480), bytes(int(v) * 17 for v in nums))
        png = os.path.join(out, f.replace(".ppm", ".png"))
        im.save(png)
        os.remove(os.path.join(out, f))
        imgs.append(im)
        print("  " + png)
    if len(imgs) > 1:
        gif = os.path.join(out, "frames.gif")
        imgs[0].save(gif, save_all=True, append_images=imgs[1:], duration=120, loop=0)
        print("  " + gif)
    return 0


if __name__ == "__main__":
    sys.exit(main())
