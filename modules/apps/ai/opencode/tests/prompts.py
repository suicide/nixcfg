"""Check build-time agent prompt composition.

Reads JSON on stdin with `routing` (agent -> block names), `blocks`
(name -> text), `agents` (agent -> composed prompt) and `agentFiles`
(role file names without extension).
"""

import json
import re
import sys

data = json.load(sys.stdin)
routing = data["routing"]
blocks = data["blocks"]
agents = data["agents"]
errors = []

for name, text in blocks.items():
    if not text.strip():
        errors.append(f"block {name} is empty")
    if not text.lstrip().startswith("# "):
        errors.append(f"block {name} does not start with a level-1 heading")
    if "\\`" in text:
        errors.append(f"block {name} contains escaped backticks")

unused = set(blocks) - {b for names in routing.values() for b in names}
if unused:
    errors.append(f"blocks routed to no agent: {sorted(unused)}")

if set(data["agentFiles"]) != set(routing):
    errors.append(
        f"agent files {sorted(data['agentFiles'])} do not match routing {sorted(routing)}"
    )

if "explore" in routing:
    errors.append("explore must keep its upstream prompt")

for agent, names in routing.items():
    prompt = agents[agent]
    if not re.match(r"^---\n(.*\n)*?---\n", prompt):
        errors.append(f"{agent}: missing frontmatter")
    if len(names) != len(set(names)):
        errors.append(f"{agent}: duplicate routing entries")
    positions = []
    for name in names:
        if name not in blocks:
            errors.append(f"{agent}: unknown block {name}")
            continue
        count = prompt.count(blocks[name])
        if count != 1:
            errors.append(f"{agent}: block {name} appears {count} times")
        positions.append(prompt.find(blocks[name]))
    if positions != sorted(positions):
        errors.append(f"{agent}: blocks are not in routing order")
    for name in set(blocks) - set(names):
        if blocks[name] in prompt:
            errors.append(f"{agent}: unrouted block {name} present")

if errors:
    print("\n".join(errors), file=sys.stderr)
    sys.exit(1)
print(f"{len(routing)} agent prompts OK")
