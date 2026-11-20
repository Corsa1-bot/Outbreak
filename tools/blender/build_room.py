# Fill build_room.luau with the Blender box dump; prints Luau ready for execute_luau.
import json, sys, pathlib

root = pathlib.Path(__file__).parent
boxes = json.load(open(sys.argv[1] if len(sys.argv) > 1 else root / "../../assets/design/StarterRoom/StarterRoom.json"))
num = lambda v: ",".join(f"{x:g}" for x in v)
rows = ",\n".join(f'\t{{name="{b["name"]}",mat="{b["mat"]}",min={{{num(b["min"])}}},max={{{num(b["max"])}}}}}' for b in boxes)
src = (root / "build_room.luau").read_text()
print(src.replace("local BOXES = {} --BOXES", "local BOXES = {\n" + rows + "\n}"))
