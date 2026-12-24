#!/usr/bin/env python3
"""Make a Markdown table from the JSON summary of gcovr:
coverage.py summary.json > coverage.md (used by the job coverage)."""
import json
import sys

with open(sys.argv[1]) as f:
    data = json.load(f)


def pct(covered, total):
    return f"{100.0 * covered / total:.1f}%" if total else "-"


rows = sorted(data["files"], key=lambda x: (-x["line_covered"], x["filename"]))
print("## Coverage of the unit tests\n")
print(f"Lines: **{pct(data['line_covered'], data['line_total'])}** "
      f"({data['line_covered']} of {data['line_total']}), "
      f"functions: {pct(data['function_covered'], data['function_total'])}, "
      f"branches: {pct(data['branch_covered'], data['branch_total'])}\n")
print("| file | lines | covered | functions |")
print("|---|---:|---:|---:|")
for r in rows:
    print(f"| `{r['filename']}` | {r['line_total']} | "
          f"{pct(r['line_covered'], r['line_total'])} | "
          f"{pct(r['function_covered'], r['function_total'])} |")
