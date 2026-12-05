#!/usr/bin/env python3
"""Run registered Twin verifications on a development LunCoSim binary.

This is the quick development loop. Release evidence comes from
qualification.py, which pins a clean engine revision. Select cases by scene
stem or verification name. A seed only drives frame-time jitter, so --seeds
needs --jitter above 0; without it every seed is the same simulation.

    tools/run_verification.py --engine ~/luncosim --binary ~/luncosim/target/release/luncosim \\
        griffin_pilot_attitude griffin_tether_descent --jitter 0.3 --seeds 1 2 3
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import time
import tomllib

from qualification import report_passes
from validate_repository import ROOT

REPORT = "LUNCO_SCENE_TEST_REPORT "


def select(cases: list[dict], wanted: list[str]) -> list[dict]:
    chosen = []
    for name in wanted:
        found = [case for case in cases
                 if name in (case["name"], case["name"].split("::")[-1], Path(case["scene"]).stem)]
        if len(found) != 1:
            raise RuntimeError(f"{name}: matches {len(found)} registered verification cases")
        chosen.append(found[0])
    return chosen


def run(args: argparse.Namespace, twin: Path, case: dict, seed: int | None) -> bool:
    label = Path(case["scene"]).stem + ("" if args.threads == 1 else f"-threads{args.threads}") \
        + ("" if seed is None else f"-jitter{args.jitter}-seed{seed}")
    log_path = args.output / f"{label}.log"
    argv = [str(args.binary), "test", "--scene", str(twin / case["scene"]),
            "--verification", case["name"], "--verdict-channel", case["verdict_channel"],
            "--max-ticks", str(args.max_ticks), "--threads", str(args.threads),
            "--jitter", str(args.jitter)]
    if seed is not None:
        argv += ["--seed", str(seed)]
    env = dict(os.environ, LUNCO_ASSET_ROOT=str(args.engine / "assets"),
               LUNCOSIM_EPHEMERAL_SETTINGS="1", LUNCOSIM_ISOLATED_RUN="1")
    started = time.monotonic()
    with log_path.open("w") as log:
        try:
            code = subprocess.run(argv, cwd=args.engine, env=env, stdout=log,
                                  stderr=subprocess.STDOUT, timeout=args.timeout).returncode
        except subprocess.TimeoutExpired:
            code = None
    reports = [json.loads(line[len(REPORT):]) for line in log_path.read_text(errors="replace").splitlines()
               if line.startswith(REPORT)]
    passed = len(reports) == 1 and code is not None \
        and report_passes(reports[0], code, case["name"], case["verdict_channel"])
    status = "PASS" if passed else "TIMEOUT" if code is None else "FAIL"
    print(f"{status:7} {label}  {time.monotonic() - started:.0f}s  {log_path}", flush=True)
    if not passed:
        for report in reports:
            print(f"        verdict={report.get('verdict')} checks={report.get('non_pass_checks')}"
                  f" diagnostic={report.get('runner_diagnostic')}", flush=True)
    return passed


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("cases", nargs="+", help="scene stem or verification name")
    parser.add_argument("--engine", type=Path, required=True, help="LunCoSim checkout that owns assets/")
    parser.add_argument("--binary", type=Path, required=True)
    parser.add_argument("--twin", type=Path, default=ROOT / "twins/astrobotic-griffin-1")
    parser.add_argument("--seeds", type=int, nargs="+", default=[None])
    parser.add_argument("--jitter", type=float, default=0.0, help="fractional frame-time jitter")
    parser.add_argument("--threads", type=int, default=1, help="compute threads; 0 is the GUI default")
    parser.add_argument("--max-ticks", type=int, default=20000)
    parser.add_argument("--timeout", type=float, default=1200, help="wall seconds per run")
    parser.add_argument("--output", type=Path, default=ROOT / "runs/verification")
    args = parser.parse_args()
    if args.seeds != [None] and args.jitter <= 0.0:
        raise RuntimeError("--seeds has no effect without --jitter above 0")
    args.engine, args.binary = args.engine.resolve(), args.binary.resolve()
    args.output, twin = args.output.resolve(), args.twin.resolve()
    if args.output.is_relative_to(twin):
        raise RuntimeError("verification output must be outside the Twin package")
    args.output.mkdir(parents=True, exist_ok=True)
    manifest = tomllib.loads((twin / "twin.toml").read_text(encoding="utf-8"))
    chosen = select(manifest["verification"]["cases"], args.cases)
    results = [run(args, twin, case, seed) for case in chosen for seed in args.seeds]
    print(f"{sum(results)}/{len(results)} passed")
    return 0 if all(results) else 1


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (KeyError, OSError, ValueError, RuntimeError) as error:
        print(f"RUN FAILED: {error}", file=sys.stderr)
        raise SystemExit(2)
