"""Generate the portable issue list from the game's practice data."""
from pathlib import Path
import json, re
root = Path(__file__).resolve().parents[1]
devices = json.loads((root/"build/four/cards.json").read_text(encoding="utf-8"))
assert len(devices) == 20 and all(len(card["cases"]) == 8 for card in devices)
console = (root/"ui/meters/console.gd").read_text(encoding="utf8")
def look_up(key):
    table=re.search(r"(?m)^const "+key+r"\s*:?=\s*", console)
    return json.JSONDecoder().raw_decode(re.sub(r",\s*}", "}",console[table.end():]))[0]
heads, guides = look_up("RESPONSE"),look_up("RESPONSE_GUIDE")
lessons = {case["key"] for d in devices for case in d["cases"]}
assert len(lessons) == 46
out = ["""# TechSim · Issues at the workbench

**20 devices · 46 lessons · 160 possible cases**

Every model has two issues of its own and six circuit faults shared across the catalog. A repeated symptom can have a different cause. The same customer can also bring in two devices. Each needs its own diagnosis, repair and sign-off.

For a surprise case, use **Play → Practice → Blind case** on the title screen. For a specific exercise, use **Play → Practice → Choose a fault**. In the campaign, lessons appear once per issue. Revisit them through **Tab → Field notes**. For a measured comparison on the bench, open **J → Measurements**.

The rest of this list contains spoilers. All readings and procedures refer to fictional game fixtures.

## Six shared faults

| Issue | How to distinguish it | Fixture materials |
| --- | --- | ---: |"""]
clues = [
    "The edge has high resistance. Film beneath the socket can escape inspection. Demand makes the voltage drop.",
    "The harness mark is short of its socket. The isolated link still conducts.",
    "The narrow link is open and the harness is seated.",
    "The feed and path can both pass. Check the card under load.",
    "A displaced plug hides the link. Measure the isolated path before committing to a single fault.",
    "The edge has high resistance and the card runs hot or draws excess power."
]
for case, clue in zip(devices[0]["cases"][1:7], clues):
    out.append(f"| {case['title']} | {clue} | ${case['cost']/100:.2f} |")
out.append("""
The material line is deducted from the return. Supplies for model-specific service come from the shop bins. A bent clip costs an additional $0.50.

## Forty model-specific issues

| Device | Instrument | Local service issue | Removable assembly |
| --- | --- | --- | --- |""")
for item in devices:
    local, seat = item["cases"][0], item["cases"][7]
    out.append(f"| **{item['model']}** · {item['device']} | {item['tester']} | {local['title']} | {seat['title']} |")
out.append("""
## What the customer notices

Compare the complaint with the evidence. The instruments in the game and the companion field manual show the readings behind each case.
""")
for item in devices:
    out.append(f"### {item['model']} · {item['device']}\n")
    k=item["kind"]
    out.append(f"**{heads[k]}** · {guides[k]}\n")
    for case in [item["cases"][0], item["cases"][7]]:
        out.append(f"**{case['title']}** · “{case['complaint']}”\n\n{case['lesson']}\n")
dest = root/"docs/Build-4-Issues.md"
dest.write_text("\n".join(out).strip()+"\n", encoding="utf-8", newline="\n")
print(dest.name, len(devices),len(lessons),sum(len(d["cases"]) for d in devices))
