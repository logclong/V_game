"""
One-time housekeeping for the V_game repo (applied 2026-12-03). Tooling only.

Shows what it would change; nothing is written unless you pass --apply.

  1. Pin assignments the System Builder shell left out:
       ARDUINO_IO[0..15]  speaker pin (requirement 11 - the shell has no free output pin)
       SW[0..9], LEDR[0..9]  optional, handy for debugging (show state on the LEDs)
     Copied from Terasic's DE10_LITE_Golden_Top.qsf, so the pin numbers are the vendor's.
     A pin assignment for a port your top doesn't have is just ignored by Quartus.
  2. A .gitignore so Quartus's db/, incremental_db/, reports and bitstreams stay out of git.

It does NOT touch TOP_LEVEL_ENTITY, your VHDL, or the file list: that's your design.

    python setup_repo.py            # dry run
    python setup_repo.py --apply    # do it
    python setup_repo.py --apply --no-debug-pins    # only ARDUINO_IO
"""
import argparse, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, ".."))
GOLDEN = os.path.normpath(os.path.join(
    HERE, "..", "..", "DE10-Lite_SystemCD", "Demonstrations", "Golden_Top", "DE10_LITE_Golden_Top.qsf"))

GITIGNORE = """# Quartus build output (added by kit/setup_repo.py)
db/
incremental_db/
output_files/
simulation/
greybox_tmp/
.qsys_edit/
*.rpt
*.summary
*.smsg
*.done
*.jdi
*.pin
*.sld
*.qws
*.qdf
*.sof
*.pof
*.cdf
*.bak
transcript
work/
"""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--no-debug-pins", action="store_true", help="skip SW/LEDR")
    a = ap.parse_args()

    qsfs = [f for f in os.listdir(REPO) if f.lower().endswith(".qsf")]
    if len(qsfs) != 1:
        sys.exit("expected one .qsf in %s, found %s" % (REPO, qsfs))
    qsf = os.path.join(REPO, qsfs[0])
    raw = open(qsf, "rb").read()
    text = raw.decode("utf-8", errors="replace")
    eol = "\r\n" if b"\r\n" in raw else "\n"

    groups = ["ARDUINO_IO"] + ([] if a.no_debug_pins else ["SW", "LEDR"])
    golden = open(GOLDEN, encoding="utf-8", errors="replace").read().splitlines() if os.path.exists(GOLDEN) else []
    add = []
    for g in groups:
        pat = re.compile(r"-to\s+%s\[\d+\]\s*$" % g)
        have = [l for l in text.splitlines() if pat.search(l)]
        if have:
            print("  %-10s already assigned (%d lines) - left alone" % (g, len(have)))
            continue
        lines = [l.strip() for l in golden if pat.search(l)]
        add += ["", "# %s - from Terasic DE10_LITE_Golden_Top.qsf (kit/setup_repo.py)" % g] + lines
        print("  %-10s +%d lines (location + 3.3-V LVTTL)" % (g, len(lines)))

    gi = os.path.join(REPO, ".gitignore")
    need_gi = not os.path.exists(gi)
    print("  .gitignore %s" % ("would be created" if need_gi else "exists - left alone"))

    if not a.apply:
        print("\ndry run - nothing written. Re-run with --apply to make these changes.")
        print("Close the project in the Quartus GUI first: it rewrites the .qsf when it closes.")
        return 0

    if add:
        # Quartus saves the .qsf with no final newline; appending blindly glues two lines together
        # (Error 125048, seen in Lab 8). Start on a fresh line.
        prefix = "" if text.endswith(("\n", "\r")) else eol
        with open(qsf, "ab") as fh:
            fh.write((prefix + eol.join(add) + eol).encode("utf-8"))
        print("wrote %s" % qsf)
    if need_gi:
        with open(gi, "w", newline="\n") as fh:
            fh.write(GITIGNORE)
        print("wrote %s" % gi)
    print("\nThe .qsf change still needs a matching port in your top entity, e.g.")
    print("    ARDUINO_IO : inout std_logic_vector(15 downto 0);   -- or: out, and only the bits you use")
    return 0


if __name__ == "__main__":
    sys.exit(main())
