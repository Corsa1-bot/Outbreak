# Rebuild a pulled Claude Design gun file: our shared PAL/tools header (from coachgun-kit.js, + an optional emissive
# Glow slot) followed by the body Claude Design wrote from `const PI` on, then add it to armoury-kit.js.
# Run: python tools/design/assemble_kit.py <Key> <body.js> [glow hex, e.g. 0x3c6e8c]
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GUNS = os.path.join(HERE, "..", "..", "assets", "design", "OutbreakGuns")
key, body_path = sys.argv[1], sys.argv[2]
glow = sys.argv[3] if len(sys.argv) > 3 else None

src = open(os.path.join(GUNS, "coachgun-kit.js"), encoding="utf-8").read()
head = src[: src.index("const PI")]
head = head.replace("// Outbreak Models — Coachgun wall-buy.", f"// Outbreak Models — {key} (armoury).").replace("(coachgun-kit.js)", f"({key.lower()}-kit.js)")
if glow:
    head = head.replace("  Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],\n};",
                        f"  Brass: [0xb88e40, 0.35, 0.6], ShellRed: [0x8e2a22, 0.6, 0],\n  Glow: [{glow}, 0.4, 0],\n}};")
    head = head.replace("      if (n === 'Eye') { o.emissive = 0x8c8432; o.emissiveIntensity = 0.75; }\n",
                        "      if (n === 'Eye') { o.emissive = 0x8c8432; o.emissiveIntensity = 0.75; }\n"
                        "      if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }\n")
    assert "Glow:" in head and "n === 'Glow'" in head
body = open(body_path, encoding="utf-8").read()
body = body[body.index("const PI"):]
with open(os.path.join(GUNS, key.lower() + "-kit.js"), "w", encoding="utf-8", newline="\n") as f:
    f.write(head + body)

kit = os.path.join(GUNS, "armoury-kit.js")
a = open(kit, encoding="utf-8").read()
if f"from './{key.lower()}-kit.js'" not in a:
    imports = re.findall(r"import \{ KIT as \w+ \} from '\./[\w-]+\.js';\n", a)
    a = a.replace(imports[-1], imports[-1] + f"import {{ KIT as {key} }} from './{key.lower()}-kit.js';\n")
    a = re.sub(r"Object\.entries\(\{ (.*?) \}\)", lambda m: f"Object.entries({{ {m.group(1)}, ...{key} }})", a)
    open(kit, "w", encoding="utf-8", newline="\n").write(a)
print("wrote", key.lower() + "-kit.js")
