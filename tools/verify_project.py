#!/usr/bin/env python3
"""Run Godot QA on an isolated copy, optionally also loading the exported game data."""
import argparse
import concurrent.futures
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="Godot 4.8 console executable")
    parser.add_argument("--pack", type=Path, help="optional embedded EXE or .pck")
    parser.add_argument("--jobs", type=int, default=2, choices=range(1, 5))
    args = parser.parse_args()
    godot = shutil.which(args.godot)
    if not godot:
        parser.error("Godot not found. Use --godot with an executable path.")
    godot = str(Path(godot).resolve())
    if args.pack and not args.pack.is_file():
        parser.error("Exported game not found.")
    with tempfile.TemporaryDirectory(prefix="littlevillage_qa_") as temp:
        work = Path(temp)
        project = work / "game"
        project.mkdir()
        shutil.copy2(ROOT / "project.godot", project)
        for folder in ["scripts", "assets", "scenes", "tests"]:
            shutil.copytree(ROOT / folder, project / folder, ignore=shutil.ignore_patterns("*.uid", "*.import"))

        def run(test):
            name, flags = test
            home = work / ("home_" + name)
            home.mkdir()
            env = dict(os.environ, XDG_DATA_HOME=str(home), APPDATA=str(home))
            cmd = [godot, "--headless"]
            if "--main-pack" not in flags:
                cmd.extend(["--path", str(project)])
            try:
                proc = subprocess.run(cmd+flags, cwd=work, env=env, timeout=150,
                                      stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                      encoding="utf-8", errors="replace")
                log = proc.stdout
                failed = proc.returncode != 0 or any(t in log for t in ("ERROR:", "WARNING:", "FAIL"))
                if "self" in name:
                    failed |= "self-test PASS" not in log
                if "dawn" in name:
                    failed |= "checks, 0 failures" not in log
                print("FAIL" if failed else "PASS", name, flush=True)
                if failed:
                    print(log[-2500:], file=sys.stderr)
                return failed
            except subprocess.TimeoutExpired:
                print("TIMEOUT", name, file=sys.stderr)
                return True

        if run(("import", ["--editor", "--import", "--quit"])):
            return 1
        tests = [("120_frames", ["--quit-after", "120"]), ("self", ["--", "--self-test"])]
        tests.extend((p.stem, ["--script", "res://tests/" + p.name])
                     for p in sorted((project / "tests").glob("*_test.gd")))
        if args.pack:
            pack = ["--main-pack", str(args.pack.resolve())]
            tests.append(("pack_self", pack + ["--", "--self-test"]))
            tests.append(("pack_dawn", pack + ["--script", str(project / "tests/dawn_integration_test.gd")]))
            tests.append(("pack_art", pack + ["--script", str(project / "tests/minhwa_art_test.gd")]))
            tests.append(("pack_housing", pack + ["--script", str(project / "tests/ranch_housing_test.gd")]))
            tests.append(("pack_housing_view", pack + ["--script", str(project / "tests/ranch_housing_view_test.gd")]))
            for feature in ("home_walk", "home_cooking", "home_tv", "home_wings", "interior", "site_editor", "site_plan", "summer_visit", "garden", "farm_camera", "country_album", "pc_options", "council", "council_view", "street_break", "board_game", "club_games", "court_games", "transport", "traffic", "transit_map", "road_sounds", "park", "culture_lobby", "leisure", "upper_rooms", "porch_visit", "npc_cue", "workplace", "neighbor_jobs", "landmarks", "village_space", "family_life", "family_yard", "heart_walks", "heart_book", "market_recipes", "jangdan", "market_day", "cafe", "water_gear", "trail_walk", "local_tackle", "voyage", "folktales", "legend_mine", "goblin_friend", "civic_service", "civic_walks", "civic_guide", "civic_view", "career", "enterprise", "diving", "wild_encounter", "deep_mine", "shop_view", "shop_economy", "large_world", "cooperative", "street_people", "dining", "estate_view", "life_world", "life_skills", "village_day", "regional_work", "resident_art", "skills_view", "neighborhood_sound", "town_atmosphere", "hillside", "shore_life", "hearth_sounds", "supper_world", "porch_meal", "stall_world", "farm_progress", "pack_view", "market_stall", "courtyard", "work_tools", "snow_play", "orchard_play", "creek_play", "outing_integration", "toolbelt_tools", "outing_sounds", "home_growth", "home_view", "quiet_journal", "home_world", "boot_trail", "ranch_visit", "fishing_rod", "homestead_year", "region_people", "seasonal_scenery", "individual_care"):
                tests.append(("pack_" + feature, pack + ["--script", str(project / ("tests/" + feature + "_test.gd"))]))
            tests.append(("pack_world_art", pack + ["--script", str(project / "tests/world_art_test.gd")]))
        with concurrent.futures.ThreadPoolExecutor(args.jobs) as pool:
            failed = sum(pool.map(run, tests))
        print(f"{len(tests)+1-failed}/{len(tests)+1} checks passed")
        return int(bool(failed))

if __name__ == "__main__":
    sys.exit(main())
