"""Run the decade simulation and independent input and economy checks.
The runs include deterministic fixtures. They are not human completion rates.
"""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ["test_livelihood", "test_outdoors", "test_household", "test_pastimes", "test_routes"]


def simulate(args, home, tool):
    flags = [args.godot, "--headless", "--path", str(ROOT), "--script", f"res://tools/{tool}.gd"]
    if tool == "ten_years":
        flags.extend(["--", str(args.runs)])
    env = dict(os.environ, XDG_DATA_HOME=home, APPDATA=home)
    result = subprocess.run(flags, env=env, text=True, encoding="utf8", errors="replace",
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if args.verbose or result.returncode or "ERROR:" in result.stdout:
        print(result.stdout, flush=True)
    if result.returncode or "ERROR:" in result.stdout:
        raise SystemExit("Failed " + tool)
    lines = result.stdout.strip().splitlines()
    if not args.verbose: print(tool, *lines[-1:], sep="\n", flush=True)
    return [json.loads(line[5:]) for line in lines if line.startswith("YEAR ")]


def require(ok, label):
    if not ok:
        raise SystemExit("Balance regression " + label)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--runs", type=int, default=5, choices=range(1, 101), metavar="1..100")
    parser.add_argument("--verbose", action="store_true")
    args = parser.parse_args()
    if not shutil.which(args.godot):
        parser.error("Install Godot 4.8 or pass --godot PATH")
    with tempfile.TemporaryDirectory(prefix="littlevillage_balance_") as home:
        for name in TOOLS:
            simulate(args, home, name)
        years = simulate(args, home, "ten_years")
    profiles = set(r["style"] for r in years)
    require(len(profiles) == 8, "missing profiles")
    for style in sorted(profiles):
        group = [r for r in years if r["style"] == style]
        require(len(group) == args.runs * 10, style + " missing year")
        final = [r for r in group if r["year"] == 10]
        for r in group:
            require(r["cash"] + sum(r["expenses"].values()) == r["start_cash"] + sum(r["income"].values()), style + " cash flow")
            require(r["properties"] <= (0 if r["year"] == 1 else min(6, r["year"])), style + " pace")
            require(0 <= r["xp"] <= 3 * 112 * r["year"], style + " experience")
            require(all((votes >= 16) == won and 323 <= d <= 1120 for d, won, votes in r["elections"]), style + " ballot")
            if style in ("social", "specialist", "idle"):
                require(not r["elections"], style + " unqualified election")
        for r in final:
            if style == "balanced":
                require(r["properties"] == 6 and r["honors"] > 0, style + " missing late unlock")
            if style == "returning":
                require([win for _, win, _ in r["elections"]][:2] == [False, True], "recovery after defeat")
        print(style, "cash", [r["cash"] for r in final], "first_vote", [r["elections"][:1] for r in final],
              "honors", [r["honors"] for r in final])
    print("BALANCE OK", len(years), "annual records", len(years) * 112, "days")


if __name__ == "__main__":
    main()
