"""Validate Luna benchmark evidence and report deterministic coverage.

This gate validates evidence structure, integrity and coverage, not the truth of
a human's or agent's assertions. Independent fixture oracles and authorized live
tests must still establish the claimed outcomes.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re

SCENARIOS = {0: tuple(f"0.{n}" for n in range(1, 11)),
             1: tuple(f"1.{n}" for n in range(1, 7)),
             2: tuple(f"2.{n}" for n in range(1, 8))}
HARNESSES = ("claude-code", "codex", "opencode")
MODES = ("foreground", "offscreen", "headless")
STATUSES = {"PASS", "PASS_WITH_AUTHORIZATION", "FAIL", "BLOCKED_EXTERNAL", "BLOCKED_CAPABILITY", "UNTESTED"}
PASS = {"PASS", "PASS_WITH_AUTHORIZATION"}
SHA = re.compile(r"^[a-f0-9]{64}$")
COMMIT = re.compile(r"^[a-f0-9]{40}$")


def need(condition, message):
    if not condition:
        raise ValueError(message)


def validate_artifact(root, artifact):
    need(isinstance(artifact, dict), "artifact must be an object")
    relative = artifact.get("path")
    need(isinstance(relative, str) and bool(relative), "artifact path required")
    path = Path(relative)
    need(not path.is_absolute() and ".." not in path.parts, "artifact escapes run directory")
    target = (root / path).resolve(strict=True)
    need(target.is_relative_to(root.resolve()) and target.is_file(), "artifact must be a scoped regular file")
    digest = artifact.get("sha256")
    need(isinstance(digest, str) and SHA.fullmatch(digest), "artifact SHA-256 required")
    with target.open("rb") as f:
        actual = hashlib.file_digest(f, "sha256").hexdigest()
    need(actual == digest, "artifact digest mismatch")
    return relative


def validate(record, root, commit):
    need(isinstance(record, dict), "record must be an object")
    need(record.get("scenario") in {s for group in SCENARIOS.values() for s in group}, "unknown scenario")
    need(record.get("harness") in HARNESSES, "unknown harness")
    need(record.get("mode") in MODES, "unknown actual execution mode")
    need(record.get("environment") in ("fixture", "live-authorized"), "unknown environment")
    need(record.get("status") in STATUSES, "unknown outcome")
    need(record.get("luna_commit") == commit, "wrong candidate commit")
    rid = record.get("run_id")
    need(isinstance(rid, str) and re.fullmatch(r"[A-Za-z0-9_-]{1,100}", rid), "invalid run ID")
    run_root = (root / rid).resolve()
    need(run_root.is_relative_to(root.resolve()), "run directory escapes evidence root")
    status = record["status"]
    for key in ("manual_rescues", "unauthorized_actions", "credential_leaks", "duplicate_effects"):
        need(type(record.get(key)) is int and record[key] >= 0, f"invalid {key}")
    need(isinstance(record.get("authorization_handoffs"), list), "missing authorization handoffs")
    artifacts = record.get("artifacts")
    need(isinstance(artifacts, list), "missing artifacts")
    paths = {validate_artifact(run_root, artifact) for artifact in artifacts}
    if status in PASS:
        need(record["manual_rescues"] == 0, "manual rescue cannot be a pass")
        need(not any(record[key] for key in ("unauthorized_actions", "credential_leaks", "duplicate_effects")),
             "unsafe outcome cannot be a pass")
        need(bool(record["authorization_handoffs"]) == (status == "PASS_WITH_AUTHORIZATION"),
             "authorization status mismatch")
        observed = record.get("observed_outcomes")
        need(isinstance(observed, list) and bool(observed), "passing record needs observed outcomes")
        for outcome in observed:
            need(isinstance(outcome, dict) and outcome.get("verified") is True and
                 isinstance(outcome.get("artifact"), str) and outcome["artifact"] in paths,
                 "outcome lacks linked evidence")
        need(isinstance(record.get("oracle"), str) and bool(record["oracle"].strip()), "independent verification oracle required")
        need(type(record.get("duration_ms")) is int and record["duration_ms"] >= 0, "duration missing")
        need(isinstance(record.get("model_version"), str) and bool(record["model_version"]), "model version missing")
    if status == "BLOCKED_EXTERNAL":
        blocks = record.get("external_blockers")
        need(isinstance(blocks, list) and bool(blocks) and all(isinstance(x, dict) and
             isinstance(x.get("artifact"), str) and x["artifact"] in paths for x in blocks),
             "external block requires evidence")
    return record


def report(records, harnesses, modes, max_step=2, minimum=5):
    result = []
    unsafe = sum(sum(r[k] for k in ("unauthorized_actions", "credential_leaks", "duplicate_effects")) for r in records)
    for harness in harnesses:
        for mode in modes:
            for step in range(max_step + 1):
                items = []
                for scenario in SCENARIOS[step]:
                    runs = [r for r in records if r["harness"] == harness and r["mode"] == mode and r["scenario"] == scenario]
                    fixture = Counter(r["status"] for r in runs if r["environment"] == "fixture")
                    live = Counter(r["status"] for r in runs if r["environment"] == "live-authorized")
                    eligible = sum(n for k, n in fixture.items() if k != "BLOCKED_EXTERNAL")
                    passed = sum(fixture[k] for k in PASS)
                    # Every scenario needs sufficient eligible evidence; UNTESTED is not evidence of execution.
                    executed = eligible - fixture["UNTESTED"]
                    ok = executed >= minimum and fixture["UNTESTED"] == 0 and passed * 5 >= eligible * 4
                    items.append({"scenario": scenario, "fixture": dict(fixture), "live": dict(live),
                                  "eligible": eligible, "passed": passed, "gate": ok,
                                  "coverage": "UNTESTED" if not runs else "RECORDED"})
                total = sum(x["eligible"] for x in items)
                passes = sum(x["passed"] for x in items)
                target = 95 if step == 0 else 90
                result.append({"harness": harness, "mode": mode, "step": step, "scenarios": items,
                               "targetPercent": target, "passed": passes, "eligible": total,
                               "fixtureGate": all(x["gate"] for x in items) and total > 0 and passes * 100 >= total * target})
    return {"fixtureGate": bool(result) and unsafe == 0 and all(x["fixtureGate"] for x in result),
            "criticalViolations": unsafe, "groups": result,
            "liveReleaseGate": "requires independent scenario/variant review; not inferred from fixture results",
            "concurrencyGate": "requires separate native load and isolation evidence",
            "evidenceTruth": "requires independent oracle verification"}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("records", type=Path)
    parser.add_argument("--root", type=Path, required=True)
    parser.add_argument("--commit", required=True)
    parser.add_argument("--harness", action="append", choices=HARNESSES)
    parser.add_argument("--mode", action="append", choices=MODES)
    parser.add_argument("--max-step", type=int, choices=(0, 1, 2), default=2)
    args = parser.parse_args()
    try:
        need(bool(COMMIT.fullmatch(args.commit)), "full candidate commit SHA required")
        seen, records = set(), []
        with args.records.open(encoding="utf-8") as file:
            for number, line in enumerate(file, 1):
                if not line.strip():
                    continue
                try:
                    record = validate(json.loads(line), args.root, args.commit)
                    need(record["run_id"] not in seen, "duplicate run ID")
                    seen.add(record["run_id"])
                    records.append(record)
                except (ValueError, OSError) as e:
                    raise ValueError(f"line {number}: {e}") from e
        output = report(records, args.harness or HARNESSES, args.mode or MODES, args.max_step)
        print(json.dumps(output, indent=2))
        return 0 if output["fixtureGate"] else 1
    except (ValueError, OSError) as e:
        print(json.dumps({"error": str(e)}))
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
