"""Rojo-down fallback: write repo files' exact Source into Studio (Edit) via execute_luau.

Usage: python push.py <repo root> <file.luau> [more files...]
Prints one Luau snippet per file to stdout, separated by a line '-- ==== NEXT ====', each one ready
to pass verbatim to mcp__Roblox_Studio__execute_luau (datamodel Edit). Creates missing ModuleScripts
(and folders), replaces Source of existing ones. Same mapping as default.project.json:
src/shared -> ReplicatedStorage.Shared, src/server -> ServerScriptService.Server,
src/client -> StarterPlayer.StarterPlayerScripts.Client; init.luau = the folder-as-script itself.
Only repo content goes in: never hand-written code (CLAUDE.md: never write scripts in Studio).
"""
import os, sys

ROOTS = {
    "src/shared": 'game:GetService("ReplicatedStorage"):WaitForChild("Shared")',
    "src/server": 'game:GetService("ServerScriptService"):WaitForChild("Server")',
    "src/client": 'game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")',
}

def snippet(root, rel):
    rel = rel.replace("\\", "/")
    data = open(os.path.join(root, rel), "rb").read().decode("utf-8").replace("\r\n", "\n")
    top = next(k for k in ROOTS if rel.startswith(k + "/"))
    parts = rel[len(top) + 1:].split("/")
    fname = parts.pop()
    name = fname[:-5]
    cls = "ModuleScript"
    if name.endswith(".server"): name, cls = name[:-7], "Script"
    elif name.endswith(".client"): name, cls = name[:-7], "LocalScript"
    eq = "=" * 1
    while ("]" + eq + "]") in data: eq += "="
    lines = [f"local node = {ROOTS[top]}"]
    if name == "init":
        if not parts:
            return None  # root init would replace the root folder itself: not supported
        last = parts.pop()
        for p in parts:
            lines.append(f'node = node:FindFirstChild("{p}") or (function() local f = Instance.new("Folder"); f.Name = "{p}"; f.Parent = node; return f end)()')
        lines.append(f'local s = node:FindFirstChild("{last}")')
        lines.append(f'if not s then s = Instance.new("{cls}"); s.Name = "{last}"; s.Parent = node end')
    else:
        for p in parts:
            lines.append(f'node = node:FindFirstChild("{p}") or (function() local f = Instance.new("Folder"); f.Name = "{p}"; f.Parent = node; return f end)()')
        lines.append(f'local s = node:FindFirstChild("{name}")')
        lines.append(f'if not s then s = Instance.new("{cls}"); s.Name = "{name}"; s.Parent = node end')
    lines.append(f"s.Source = [{eq}[\n{data}]{eq}]")
    lines.append(f'return "{rel} -> " .. s:GetFullName() .. " (" .. #s.Source .. " chars)"')
    return "\n".join(lines)

if __name__ == "__main__":
    root = sys.argv[1]
    out = []
    for rel in sys.argv[2:]:
        s = snippet(root, rel)
        if s: out.append(s)
    print("\n-- ==== NEXT ====\n".join(out))
