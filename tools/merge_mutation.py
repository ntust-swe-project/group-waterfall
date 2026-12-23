"""Merges the JSON files of several `mini_mutate.py --shard k/n` runs.

Usage:
  python -I merge_mutation.py <shard1.json> [<shard2.json> ...] <out.json>

Prints the score of the whole run and of every --split group, the mutants
that survived all tests, and the timeouts. Written by Claude Code (agent) for
the final project, reviewed by 施家瑋.
"""
import json
import sys
from pathlib import Path

STATUSES = ("killed", "timeout", "survived", "invalid")


def score_of(statuses: list[str]) -> dict:
    count = {s: statuses.count(s) for s in STATUSES}
    valid = count["killed"] + count["timeout"] + count["survived"]
    score = (count["killed"] + count["timeout"]) / valid * 100 if valid else 0.0
    return {"counts": count, "score": round(score, 1)}


def main() -> int:
    *inputs, output = sys.argv[1:]
    runs = [json.loads(Path(f).read_text(encoding="utf-8")) for f in inputs]
    mutants = sorted((m for run in runs for m in run["mutants"]), key=lambda m: m["id"])
    groups = list(mutants[0].get("groups", {})) if mutants else []

    report = {"target": runs[0]["target"], "tests": runs[0]["tests"], "mutants_total": len(mutants),
              "all": score_of([m["status"] for m in mutants]),
              "groups": {g: score_of([m["groups"][g] for m in mutants]) for g in groups},
              "mutants": mutants}
    Path(output).write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")

    print(f"{report['tests']}: {report['all']['score']}%  {report['all']['counts']}")
    for g, r in report["groups"].items():
        print(f"{g}: {r['score']}%  {r['counts']}")
    print("\nSurvived all tests:")
    for m in mutants:
        if m["status"] == "survived":
            print(f"  #{m['id']} L{m['line']} {m['operator']}: {m['original']}  =>  {m['mutant']}")
    print("\nTimeouts and invalid mutants:")
    for m in mutants:
        if m["status"] in ("timeout", "invalid"):
            print(f"  #{m['id']} L{m['line']} {m['operator']}: {m['status']} {m.get('groups', '')}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
