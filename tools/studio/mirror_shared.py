# Prints Luau that rebuilds ReplicatedStorage.Shared from src/shared (fallback when Rojo drops it).
import pathlib, sys

root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "src/shared")
out = ["local Shared = game.ReplicatedStorage.Shared", "Shared:ClearAllChildren()",
       "local function mod(parent, name, src) local m = Instance.new('ModuleScript'); m.Name = name; m.Source = src; m.Parent = parent; return m end"]

def emit(path, parent):
    for p in sorted(path.iterdir()):
        if p.is_dir():
            init = p / "init.luau"
            var = "n%d" % len(out)
            if init.exists():
                out.append(f"local {var} = mod({parent}, '{p.name}', [==[{init.read_text()}]==])")
            else:
                out.append(f"local {var} = Instance.new('Folder'); {var}.Name = '{p.name}'; {var}.Parent = {parent}")
            emit(p, var)
        elif p.suffix == ".luau" and p.name != "init.luau":
            out.append(f"mod({parent}, '{p.stem}', [==[{p.read_text()}]==])")

emit(root, "Shared")
out.append("return #Shared:GetDescendants()")
print("\n".join(out))
