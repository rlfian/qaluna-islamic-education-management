import json
import os
import subprocess
import sys

scratch = r"C:\Users\Robby Hertansyah\.gemini\antigravity\brain\b62dc365-9d51-4a24-b97b-2830547df142\scratch"
bridge = r"C:\Users\Robby Hertansyah\.gemini\config\plugins\ui-ux-pro-max-skill\skills\figcraft-bridge\scripts\figcraft_bridge.py"

total_layers = 0
total_text = 0
total_bound = 0
total_unbound = 0
total_high = 0
total_med = 0

for i in range(8):
    inp = os.path.join(scratch, f"inspect_page_{i}.json")
    out = os.path.join(scratch, f"audit_page_{i}.json")
    res = subprocess.run(
        [
            "python",
            bridge,
            "audit-figcraft",
            "--input",
            inp,
            "--min-touch",
            "48",
            "--min-font",
            "12",
            "--limit",
            "200",
            "--out",
            out,
        ],
        capture_output=True,
        text=True,
    )
    if res.returncode != 0:
        print(f"Page {i} ERR (rc={res.returncode}):", res.stderr)
        sys.exit(1)
    with open(out, "r", encoding="utf-8") as f:
        d = json.load(f)
    s = d["summary"]
    ic = s.get("issue_counts", {})
    total_layers += s.get("layers_inspected", 0)
    total_text += s.get("text_layers", 0)
    total_bound += s.get("bound_color_layers", 0)
    total_unbound += s.get("unbound_color_layers", 0)
    total_high += ic.get("high", 0)
    total_med += ic.get("medium", 0)
    print(
        f"Page {i}: layers={s['layers_inspected']}, text={s['text_layers']}, "
        f"token_pct={s['token_color_binding_pct']}%, bound={s['bound_color_layers']}, "
        f"unbound={s['unbound_color_layers']}, fonts={s['fonts_used']}, "
        f"non_bundled={s['non_bundled_figcraft_fonts']}, issues={ic}"
    )
    for iss in d.get("issues", []):
        print("  ISSUE:", iss)

print(
    f"TOTAL: layers={total_layers}, text={total_text}, bound={total_bound}, "
    f"unbound={total_unbound}, high={total_high}, medium={total_med}"
)
