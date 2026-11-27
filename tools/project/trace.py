"""Generate the full source-line register, with a stable ID and a verification task per statement."""
import hashlib
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "SONVELLA_MASTER_PROMPT.md"
SPEC_HASH = "912d8a4156960fb5ed18fd3fba7603b2bbe4ede807412bc2f159c0fe2501754a"

def escape(value):
    return value.replace("|", r"\|")

def build():
    if hashlib.sha256(SOURCE.read_bytes()).hexdigest() != SPEC_HASH:
        raise ValueError("Master specification changed. Audit line IDs and evidence against the original.")
    streams = json.loads((ROOT/"tools/project/workstreams.json").read_text(encoding="utf-8"))
    details = json.loads((ROOT/"tools/project/evidence.json").read_text(encoding="utf-8"))
    covered, rows, section, heading, context, fenced = set(), [], 0, "", "", False
    phase_override = None
    for line, raw in enumerate(SOURCE.read_text(encoding="utf-8-sig").splitlines(), 1):
        item = raw.strip()
        if item.startswith("```"):
            fenced = not fenced
            continue
        if not item or item == "---":
            continue
        if item.startswith("#"):
            m = re.match(r"^#{1,2} (\d+)\.\s",item)
            if m:
                section = int(m[1])
                phase_override = None
            p = re.match(r"^## Phase (\d+) ",item)
            if p:
                phase_override = int(p[1])
            heading = item.lstrip("# ")
            context = ""
            # Numbered quotas also occur in headings; enumerate those as records.
            if "—" not in heading or section not in (7,): continue
        stream = streams[section]
        record = f"L{line:04d}"
        covered.add(record)
        statement = re.sub(r"^(?:- |\d+\. )", "", item.lstrip("# "))
        kind = "Example structure" if fenced else ("List" if item!=statement and not item.startswith("#") else "Statement")
        locator = context if kind=="List" and context else heading
        if not fenced and item.endswith(":") and not item.startswith("- "):
            context=statement
        status, proof = details.get(record, ["Planned", ""])
        phase = stream["phase"] if phase_override is None else phase_override
        if section==40 and phase_override is not None:
            task = f"M{phase:02d}"
        else:
            task = f"T{section:02d}"
        rows.append(f"| {record} | {phase} / {task} | {escape(locator)} | {escape(statement)} | {status} | {escape(proof) if proof else 'G'+str(section).zfill(2)} |")
    unknown = set(details)-covered
    if unknown: raise ValueError(f"Unknown evidence IDs: {unknown}")
    result=["# Requirement traceability", "", f"{len(rows):,} source records from master §§0–43. Each ID identifies the original 1-based line. Each row inherits the scope of its heading and lead-in. Illustrations, candidates and future evaluations retain their optional meaning. Read the original section for surrounding qualifiers. Source hash and stable IDs are checked by the generator.", "",
    "Find a task or source line with `rg`. Each acceptance gate below applies to the exact statement in its row. An evidence note narrows the tested behavior and inherits that gate for outstanding work. Source headings carrying a content quota have their own rows.", "",
    "| Gate | Workstream | Acceptance |","|---|---|---|"]
    for stream in streams:
        result.append(f'| G{stream["section"]:02d} | {stream["name"]} | {stream["accept"]} |')
    result+=["","| Source line | Phase / task | Source context | Requirement, example or constraint | Status | Gate / evidence |","|---|---|---|---|---|---|",*rows,""]
    return "\n".join(result), len(rows)

if __name__=="__main__":
    dest=ROOT/"docs/REQUIREMENT_TRACEABILITY.md"
    data,count=build()
    if "--check" in sys.argv:
        if not dest.exists() or dest.read_text(encoding="utf-8")!=data:
            raise SystemExit("Trace output is stale")
    elif not dest.exists() or dest.read_text(encoding="utf-8")!=data:
        dest.write_text(data,encoding="utf-8")
    print(f"{count:,} mapped source records")
