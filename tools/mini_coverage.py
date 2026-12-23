"""Minimal line coverage for GDScript, run with gdUnit4.

Godot 4 has no mature coverage tool, so the final project uses this small
script instead. Written by Claude Code (agent), first as a probe on
2026-12-16; reviewed by 施家瑋.

How it works: in a throwaway copy of the project, a probe call is inserted
before every executable line of the target scripts, the tests run once, and
the probes write down which lines ran. The target files are restored at the end.

Usage:
  python -I mini_coverage.py <project_copy> <godot_console_exe> <res://tests_dir> <res://target.gd or res://dir> [...] [--json out.json]

Counted lines: statements inside function and property-accessor bodies.
Not counted: declarations (func, class_name, extends, top-level var/const,
signal, annotations), comments, blank lines, `else`/`elif` headers, match
patterns, `get:`/`set(...)` headers and continuation lines of a multi-line
statement. `elif` conditions are therefore not measured; this is line
coverage, not branch coverage.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

PROBE_DIR = "__coverage"
NOT_COUNTED_PREFIXES = ("func ", "static func ", "class ", "class_name", "extends", "signal ",
                        "@", "enum ", "const ")


def strip_comment(line: str) -> str:
    out, quote = [], None
    for ch in line:
        if quote:
            out.append(ch)
            if ch == quote:
                quote = None
        elif ch in "\"'":
            quote = ch
            out.append(ch)
        elif ch == "#":
            break
        else:
            out.append(ch)
    return "".join(out)


def indent_of(line: str) -> int:
    return len(line) - len(line.lstrip("\t "))


def executable_lines(lines: list[str]) -> list[int]:
    """0-based indices of lines that get a probe."""
    result = []
    depth = 0             # open brackets carried over from earlier lines
    continued = False     # previous line ended with a backslash
    match_stack = []      # [match_indent, pattern_indent or None]
    for i, raw in enumerate(lines):
        code = strip_comment(raw).rstrip()
        stripped = code.strip()
        is_continuation = depth > 0 or continued
        depth += code.count("(") + code.count("[") + code.count("{")
        depth -= code.count(")") + code.count("]") + code.count("}")
        depth = max(depth, 0)
        continued = code.endswith("\\")
        if not stripped or is_continuation:
            continue
        ind = indent_of(raw)
        while match_stack and ind <= match_stack[-1][0]:
            match_stack.pop()
        if match_stack:
            top = match_stack[-1]
            if top[1] is None:
                top[1] = ind
            if ind == top[1]:
                continue  # a match pattern line
        if stripped.startswith("match ") and stripped.endswith(":"):
            match_stack.append([ind, None])
        if ind == 0:
            continue  # top-level declarations
        if stripped.startswith(NOT_COUNTED_PREFIXES):
            continue
        if stripped in ("else:", "get:") or stripped.startswith(("elif ", "set(", "set (")):
            continue
        result.append(i)
    return result


def main() -> int:
    args = sys.argv[1:]
    json_out = None
    if "--json" in args:
        k = args.index("--json")
        json_out = args[k + 1]
        del args[k:k + 2]
    project, godot, tests, targets = Path(args[0]).resolve(), args[1], args[2], args[3:]

    files = []
    for t in targets:
        p = project / t.removeprefix("res://")
        files += sorted(p.rglob("*.gd")) if p.is_dir() else [p]

    probe_dir = project / PROBE_DIR
    probe_dir.mkdir(exist_ok=True)
    hits_file = probe_dir / "hits.txt"
    hits_file.write_text("", encoding="utf-8")
    (probe_dir / "probe.gd").write_text(
        "extends RefCounted\n\n"
        "static var _seen := {}\n\n"
        "static func hit(id: int) -> void:\n"
        "\tif _seen.has(id):\n\t\treturn\n"
        "\t_seen[id] = true\n"
        f"\tvar f := FileAccess.open(\"{hits_file.as_posix()}\", FileAccess.READ_WRITE)\n"
        "\tf.seek_end()\n\tf.store_line(str(id))\n\tf.close()\n",
        encoding="utf-8")

    originals, probes = {}, {}  # probes: id -> (file, 1-based line, code)
    next_id = 0
    try:
        for f in files:
            text = f.read_text(encoding="utf-8")
            originals[f] = text
            lines = text.split("\n")
            todo = set(executable_lines(lines))
            out = []
            for i, line in enumerate(lines):
                if i in todo:
                    lead = line[: indent_of(line)]
                    out.append(f'{lead}preload("res://{PROBE_DIR}/probe.gd").hit({next_id})')
                    probes[next_id] = (f, i + 1, line.strip())
                    next_id += 1
                out.append(line)
            f.write_text("\n".join(out), encoding="utf-8")

        cmd = [godot, "--headless", "--path", str(project), "-s", "-d",
               "--remote-debug", "tcp://127.0.0.1:0",  # as in gdUnit4's runtest.cmd
               "res://addons/gdUnit4/bin/GdUnitCmdTool.gd", "-a", tests, "--ignoreHeadlessMode", "-c"]
        p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)
        log = re.sub(r"\x1b\[[0-9;]*m", "", p.stdout + p.stderr)
        summary = [l.strip() for l in log.splitlines() if "Overall Summary" in l]
        print(f"tests: {tests}  exit {p.returncode}  {summary[-1] if summary else ''}")
        if "Parse Error" in log or "Failed to load script" in log:
            print("WARNING: a script failed to load after instrumenting; results are not valid")
            print("\n".join(l for l in log.splitlines() if "Error" in l)[:2000])
    finally:
        for f, text in originals.items():
            f.write_text(text, encoding="utf-8")

    hit_ids = {int(x) for x in hits_file.read_text(encoding="utf-8").split()}
    report, total_lines, total_hit = [], 0, 0
    print(f"\n{'file':45} {'lines':>5} {'hit':>5} {'cover':>7}")
    for f in files:
        mine = [(pid, ln, code) for pid, (pf, ln, code) in probes.items() if pf == f]
        hit = [x for x in mine if x[0] in hit_ids]
        missed = [x for x in mine if x[0] not in hit_ids]
        rel = f.relative_to(project).as_posix()
        pct = len(hit) / len(mine) * 100 if mine else 100.0
        total_lines += len(mine)
        total_hit += len(hit)
        print(f"{rel:45} {len(mine):5} {len(hit):5} {pct:6.1f}%")
        for _, ln, code in missed:
            print(f"    missed L{ln}: {code}")
        report.append({"file": rel, "lines": len(mine), "hit": len(hit), "coverage": round(pct, 1),
                       "missed": [{"line": ln, "code": code} for _, ln, code in missed]})
    total_pct = total_hit / total_lines * 100 if total_lines else 100.0
    print(f"{'TOTAL':45} {total_lines:5} {total_hit:5} {total_pct:6.1f}%")
    if json_out:
        Path(json_out).write_text(json.dumps({"tests": tests, "total": {"lines": total_lines, "hit": total_hit,
                                              "coverage": round(total_pct, 1)}, "files": report},
                                             ensure_ascii=False, indent=2), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
