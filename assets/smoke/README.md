# Smoke baseline

Taken on main 2130c07 (#363), PC Studio viewport 1914x793. A later run whose layout shifts against these is a FAIL.

- `menu.jpg`: home (title, 6 buttons, code box, level/money panel, bundle box)
- `loadout.jpg`: CUSTOMIZE -> LOADOUT page
- `hud.jpg`: Solo LastStop, round 1, Pistol 8/80
- `kestrel-ads.jpg`: Kestrel aimed (iron sights, #363)

## Run recipe (what works)
- Menu clicks: `user_mouse_input` x/y are GuiObject AbsolutePosition coords (screenshots are +58 px lower). `instance_path` works for unique paths (`...Menu.Root.LOADOUTPage.Content.BACK`); `Menu.Root.Frame.Frame.*` is ambiguous.
- Match: `ReplicatedStorage.Remotes.Party:FireServer("Solo","LastStop")` (Remotes folder, not Shared.Remotes). Then `Remotes.Admin:FireServer("god")` at once: idle players die and swings stop sending.
- Reload: DevShot until Mag 0; auto-reload refills (Pistol 2.25 s).
- Melee: `Remotes.Admin:FireServer("give","Tsukiyo")`, DevSwing; prove it with a server hook on `Remotes.Knife.OnServerEvent` (count 1, args weapon/move).
- ADS: `give Kestrel`, player attr FireRateMult 0.0001, `user_mouse_input` right mouseButtonDown, then screen_capture; mouseButtonUp after (needs x/y again).
- Known console noise (not ours to fail on): rbxassetid://203785492 asset type x3, two bare `nil` prints, DataStore Studio access.
