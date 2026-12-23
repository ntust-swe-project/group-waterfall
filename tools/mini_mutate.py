"""Minimal mutation testing for one GDScript file, run with gdUnit4.

PIT, mutmut and Stryker do not support GDScript, so the final project uses
this small script instead. Written by Claude Code (agent), first as a probe on
2026-12-16, extended on 2026-12-22; reviewed by 施家瑋.

Usage:
  python -I mini_mutate.py <project_dir> <res://target.gd> <res://tests_dir> <godot_console_exe>
      [--split res://tests/human,res://tests/agent] [--shard k/n] [--json out.json]
  python -I merge_mutation.py shard1.json ... out.json   (after --shard runs)

The project dir should be a throwaway copy (e.g. a git worktree): the target
file is edited in place and restored after each mutant. When several copies
run at once (--shard), give each copy its own user:// folder
(application/config/use_custom_user_dir and custom_user_dir_name in that
copy's project.godot); otherwise tests that write user:// files, such as
config_test and nfr_test, disturb each other and mutants look killed.

Scoring: (killed + timeout) / (killed + timeout + survived). A timeout is a
test run that hangs (e.g. an endless loop), so the tests did notice the
mutant. Invalid mutants (the script no longer compiles) are not counted.
Equivalent mutants are not detected; judge the survivors by hand.
"""
import json
import re
import subprocess
import sys
import time
from pathlib import Path

# (name, regex, replacement). Each match of each operator yields one mutant.
OPERATORS = [
    ("cmp <  -> <=", r"(?<![<>=!])<(?![<=])", "<="),
    ("cmp <= -> <", r"<=", "<"),
    ("cmp >  -> >=", r"(?<![<>=!-])>(?![>=])", ">="),
    ("cmp >= -> >", r">=", ">"),
    ("cmp == -> !=", r"==", "!="),
    ("cmp != -> ==", r"!=", "=="),
    ("bool and -> or", r"\band\b", "or"),
    ("bool or -> and", r"\bor\b", "and"),
    ("arith + -> -", r"(?<=\s)\+(?=\s)", "-"),
    ("arith - -> +", r"(?<=\s)-(?=\s)", "+"),
    ("arith * -> /", r"(?<=\s)\*(?=\s)", "/"),
    ("arith / -> *", r"(?<=\s)/(?=\s)", "*"),
    ("assign += -> -=", r"\+=", "-="),
    ("assign -= -> +=", r"-=", "+="),
    ("const true -> false", r"\btrue\b", "false"),
    ("const false -> true", r"\bfalse\b", "true"),
    ("call maxf -> minf", r"\bmaxf\b", "minf"),
]
NUMBER = re.compile(r"(?<![\w.])(\d+\.\d+|\d+)(?![\w.])")
ERROR_MARKERS = ("Parse Error", "SCRIPT ERROR: Parse", "Failed to load script", "Compile Error")


def code_part(line: str) -> tuple[str, str]:
    """Split a line into code and trailing comment (no string handling needed here)."""
    idx = line.find("#")
    return (line, "") if idx < 0 else (line[:idx], line[idx:])


def mutants(lines: list[str]):
    in_func = False
    for i, line in enumerate(lines):
        code, comment = code_part(line)
        stripped = code.strip()
        if line.startswith("func "):
            in_func = True
        elif line and not line[0].isspace():
            in_func = False
        # Skip declarations; top-level var initializers are inert defaults
        # (gdmutant skips them too). Constants and function bodies are mutated.
        if not stripped or stripped.startswith(("class_name", "extends", "func ", "enum")):
            continue
        if not in_func and stripped.startswith("var "):
            continue
        for name, pat, rep in OPERATORS:
            for m in re.finditer(pat, code):
                new = code[: m.start()] + rep + code[m.end():]
                yield i, name, new + comment
        for m in NUMBER.finditer(code):
            text = m.group(1)
            val = text.replace(".", "")
            if "." in text:
                value = float(text)
                # 12 significant digits: round(x, 6) turned 0.000001 * 1.1
                # back into 1e-06, a mutant identical to the original.
                new_num = str(value + 0.1) if value == 0 else f"{value * 1.1:.12g}"
                # Keep it a float literal: 22 instead of 22.0 would make
                # `basePoints / 110` an integer division.
                mantissa = new_num.split("e")[0]
                if "." not in mantissa:
                    new_num = new_num.replace(mantissa, mantissa + ".0", 1)
                if float(new_num) == value:
                    continue
            else:
                new_num = str(int(text) + 1)
            yield i, f"number {text} -> {new_num}", code[: m.start()] + new_num + code[m.end():] + comment
        # Statement deletion inside function bodies (not control-flow headers).
        # Deleting a local `var` declaration leaves later uses undeclared: Godot
        # fails to compile and gdUnit4 hangs (seen as timeouts), so skip it.
        if in_func and line[0:1].isspace() and not stripped.endswith(":") and not stripped.startswith(("return", "pass", "var ")):
            indent = line[: len(line) - len(line.lstrip())]
            yield i, "delete statement", indent + "pass"
        if in_func and stripped.startswith("return ") and "match" not in stripped:
            pass  # return values are covered by the operators above


FAILED_TEST = re.compile(r"(res://\S+\.gd) > (\w+) FAILED")


def run_tests(project: Path, godot: str, tests: str, timeout: int) -> tuple[str, float, str, set[str]]:
    """Runs one gdUnit4 pass. Returns (status, seconds, log, failing test files)."""
    # --remote-debug as in gdUnit4's runtest.cmd: without it a runtime error
    # (e.g. a property of null) stops Godot in its interactive debugger, which
    # waits forever and would be counted as a timeout.
    cmd = [godot, "--headless", "--path", str(project), "-s", "-d",
           "--remote-debug", "tcp://127.0.0.1:0",
           "res://addons/gdUnit4/bin/GdUnitCmdTool.gd", "-a", tests, "--ignoreHeadlessMode", "-c"]
    t0 = time.time()
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired:
        return "timeout", time.time() - t0, "", set()
    out = re.sub(r"\x1b\[[0-9;]*m", "", p.stdout + p.stderr)
    if any(mk in out for mk in ERROR_MARKERS):
        return "invalid", time.time() - t0, out, set()
    failed = {m.group(1) for m in FAILED_TEST.finditer(out)}
    return ("survived" if p.returncode == 0 else "killed"), time.time() - t0, out, failed


def take_option(args: list[str], name: str) -> str | None:
    if name not in args:
        return None
    k = args.index(name)
    value = args[k + 1]
    del args[k:k + 2]
    return value


def score_of(statuses: list[str]) -> tuple[dict, float]:
    count = {s: statuses.count(s) for s in ("killed", "timeout", "survived", "invalid")}
    valid = count["killed"] + count["timeout"] + count["survived"]
    score = (count["killed"] + count["timeout"]) / valid * 100 if valid else 0.0
    return count, score


def main() -> int:
    args = sys.argv[1:]
    json_out = take_option(args, "--json")
    # --split res://tests/human,res://tests/agent: still one test run per
    # mutant, but each failing test file is credited to the group whose
    # folder it is in, so every group gets its own score. A mutant that ends
    # in a timeout or in a failure no test file is named for is run again
    # with each group's folder alone.
    split = take_option(args, "--split")
    groups = split.split(",") if split else []
    # --shard k/n: only mutants k, k+n, k+2n, ... (k from 1), so n copies of
    # the project can run at once. Merge the JSON files afterwards.
    shard = take_option(args, "--shard")
    shard_k, shard_n = (int(x) for x in shard.split("/")) if shard else (1, 1)
    project, target, tests, godot = Path(args[0]), args[1], args[2], args[3]
    path = project / target.removeprefix("res://")
    original = path.read_text(encoding="utf-8")
    lines = original.split("\n")

    status, secs, _, _ = run_tests(project, godot, tests, 300)
    print(f"baseline: {status} ({secs:.1f}s)")
    if status != "survived":
        print("baseline is not green; stop")
        return 1
    timeout = max(30, int(secs * 5))

    results = []
    todo = list(mutants(lines))
    mine = [(n, m) for n, m in enumerate(todo, 1) if (n - shard_k) % shard_n == 0]
    print(f"{len(todo)} mutants, this shard runs {len(mine)}")
    try:
        for n, (i, name, new_line) in mine:
            mutated = lines.copy()
            mutated[i] = new_line
            path.write_text("\n".join(mutated), encoding="utf-8")
            status, secs, _, failed = run_tests(project, godot, tests, timeout)
            result = {"id": n, "line": i + 1, "operator": name, "original": lines[i].strip(),
                      "mutant": new_line.strip(), "status": status, "seconds": round(secs, 1)}
            if groups:
                by_group = {}
                for g in groups:
                    if status in ("survived", "invalid"):
                        by_group[g] = status
                    elif status == "killed" and failed:
                        by_group[g] = "killed" if any(f.startswith(g + "/") for f in failed) else "survived"
                    else:
                        by_group[g] = run_tests(project, godot, g, timeout)[0]
                result["groups"] = by_group
            results.append(result)
            extra = f"  {result['groups']}" if groups else ""
            print(f"[{n}/{len(todo)}] L{i + 1} {name}: {status}{extra}", flush=True)
    finally:
        path.write_text(original, encoding="utf-8")

    count, score = score_of([r["status"] for r in results])
    print(f"\nkilled {count['killed']}, timeout {count['timeout']}, survived {count['survived']}, invalid {count['invalid']}")
    print(f"Mutation score ({tests}): {score:.1f}%  ((killed+timeout)/(killed+timeout+survived))")
    group_scores = {}
    for g in groups:
        g_count, g_score = score_of([r["groups"][g] for r in results])
        group_scores[g] = {"counts": g_count, "score": round(g_score, 1)}
        print(f"Mutation score ({g}): {g_score:.1f}%  {g_count}")
    print("\nSurvivors:")
    for r in results:
        if r["status"] == "survived":
            print(f"  L{r['line']} {r['operator']}: {r['original']}  =>  {r['mutant']}")
    if json_out:
        Path(json_out).write_text(json.dumps({"target": target, "tests": tests, "shard": f"{shard_k}/{shard_n}",
                                              "counts": count, "score": round(score, 1), "groups": group_scores,
                                              "mutants": results},
                                             ensure_ascii=False, indent=2), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
