---
name: dawn-vaultcell-test
description: Test the DAWN Vault Cell (pack-a-punch upgrade machine) in Studio fast - one attr puts you in Play at a powered, frozen, zombie-free bunker with god mode and the gun out at the machine, then one line runs any element, plus camera presets, timeline freeze, a one-line numbers report and the sound envelope check. Use for any Vault Cell VFX / sound / flow change, before the playtest-reviewer.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# Vault Cell test bench (Services/DevBench + World/VaultCellDev)

Read first: vault/lessons/vfx.md, vault/review/vfx.md. General Play rules: skill dawn-studio-test.

## 1. Into Play, ready to test (2 calls)
- Sync Studio to your branch (commit first): `git -C ../Outbreak-studio fetch -q origin && git -C ../Outbreak-studio checkout -q --detach --force origin/<branch>`.
- Edit: `workspace:SetAttribute("TestLock","A"); workspace:SetAttribute("DevBench","VaultCell")` (optional
  `DevBenchGun` = gun name, default Pistol). Then `start_stop_play true`.
- The bench does the rest by itself (~10 s): Solo LastStop match, DevGod, 1M points, bunker power + breach, round frozen
  (Freeze) + zombies cleared, the gun equipped, you standing at the machine facing it. Server: wait for
  `workspace:GetAttribute("BenchReady") == true`.
- DevBench needs TestLock (a forgotten DevBench can't hijack the user's own Play). Set it again during Play to re-bench.

## 2. Run an upgrade (1 line, Server)
- `workspace:SetAttribute("DevVaultCell","run:Ice")` (Electric / Ice / Fire / Metal): resets the machine, clears the gun's
  Cell/Element, equips, opens and picks in one go. `run:Ice:2` = the gun already Ice I, picks the tier-2 first perk.
- `"claim"` takes the gun back (only once State is Ready, ~13.8 s after the pick); `"lose"` = the 15 s ran out (State Lost,
  gun removed); `"reset"` to Idle. A `run:` re-gives the bench gun if an earlier run lost it.
- Combined: `DevBench = "VaultCell:Fire"` benches AND runs Fire.

## 3. Look at it (Client)
- Camera: `workspace:SetAttribute("DevVaultCam","front")`: front / wide (whole room + alarms) / close / side / high (floor
  ring). nil = back to the player camera. Take `screen_capture`, then set nil.
- Freeze the effect timeline: `workspace:SetAttribute("DevVaultT", t)` (s since StartAt; nil = live). Work = 11 s, door
  1.1 s: anticipation 3, build 7, klaxon from 5.6, climax 8.5 -> 12.1 (mid 10.3, late 11.4), converge 11.7,
  release 12.1. Wait ~3.5 s after a pick before a climax capture so the living layers fill in.
- The release hit frame: set 11.7, wait 0.4 s, then `task.delay(0.05, set 12.15)` and capture at once (setting 12.15
  cold lands after the short bursts).
- The server clock keeps running under DevVaultT: Ready at ~13.8 s, the gun LOST 15 s later (~28.8 s). A tier III fires
  remote VaultCell { kind = "Made" } at 12.1 s (UI/VaultBanner). Don't block a Client call waiting on StartAt: it times out.
- Studio unfocused runs graphics level 1 (particles thinned): judge density by the report numbers, not captures.

## 4. Numbers (Client, one line)
`workspace:SetAttribute("DevVaultReport", true)` then read `workspace:GetAttribute("VaultReport")`:
State/Element, lamps within 22 studs + how many off their base, ClientFX count, particles near it (sum Rate x Lifetime),
visible beams, lights on, sounds playing. Take one at Idle before, one at the climax, one after Idle again
(V4/V5/V6: lamps 0 off, same ClientFX count, sounds none).

## 5. Sounds (you can't listen)
Client, one take at a time at Volume 0.01, log `PlaybackLoudness / 0.01 / 10` every 0.1 s as a digit string
(`task.spawn` + `_G`, read it back with short calls). One steady block = loop / sustained, one spike = a clean hit,
pulses = several hits (cut with Length / StartAt). Then Config/Sounds (skill dawn-sound-pick).

## 6. Tier II perks (Services/ElementPerks + Elements, looks FX/PerkFX)
- Machine: `run:<El>:2:<PerkId>` (e.g. `run:Ice:2:Shatter`) picks that perk. Faster: Server player attrs `Cell_<gun>=2`,
  `Element_<gun>`, `Perk2_<gun>` (Gunsmith.cfg caches per perk, switch freely).
- Gameplay numbers: real shots (`DevShot`, watch Mag / Reloading or the reload eats shots), read zombie Health. Frost Nova
  = fire one shot at the sky then `DevReload` (any reload, 5 s cooldown). Overcharge: read `Charge_<gun>`. Shatter: give the target ~4 shots of
  health so the 5th kills it FROZEN (a kill on the freezing shot doesn't shatter).
- Looks: Server `Remotes.get("ZombieFX"):FireAllClients({kind=..., ...})` (payloads in PerkFX's header), `task.wait(d)`,
  `workspace:SetAttribute("DevFxPause", true)` holds timelines + particles; nil after.
- Camera from execute_luau: player attr `CamOverride = true` first (else the game camera wins), then a RenderStep bind.
- Never `require` a server Service from execute_luau: its copy runs its own Heartbeat (Static zapped twice as often).

## 6b. Tier III perks (Services/ElementPerks3, looks FX/PerkFX3)
- Server attrs `Cell_<gun>=3`, `Element_<gun>`, `Perk3_<gun>`. Tier III one-shots walkers: set MaxHealth/Health first.
- Helper that works: destroy Zombies, `DevSpawn="Walker"` x n (0.15 s apart), PivotTo a row 11-14 studs ahead, long
  `StunnedUntil`; client `_G.fxLog` = ZombieFX kinds (OnClientEvent) to see which perk fired.
- Absolute Zero: target needs ~5 shots of health (kill it FROZEN). Cryo Lance: line them up, 5th shot. Permafrost: stand
  them within 4.5 studs of the hit, read `Chill` after ~1.5 s. Storm: 35 % per kill, kill a batch of 4. Dynamo: one tank +
  three 20-hp neighbours, full mag, shots 1 s+ apart: Mag stays put per arc kill. Cinder: compare 2.5 s burn after a head
  vs body shot. Titan: `DevSpawn="Boss"`, Health 1e6, damage with vs without the perk (x1.6). Phoenix: Server
  `p:SetAttribute("Downed", true)` then nil (once per Round; a 2nd down does nothing).
- Pushes (Juggernaut / Static / Phoenix): workspace `Frozen=false` first (the bench anchors zombies), measure distance; set
  Frozen back after (spawns resume while off).

## 7. After
Server `DevVaultCell="reset"`, client `DevVaultCam` + `DevVaultT` nil, stop Play, Edit: `DevBench` nil AND `TestLock`
nil. Then the playtest-reviewer (give it this skill's name: it uses the same bench).

## 8. Element rounds (tier I effects on zombies)
- Skip the machine: Server `p:SetAttribute("Cell_Pistol",1); p:SetAttribute("Element_Pistol","Ice")` + `Combat.fill` (real
  path: Gunsmith.cfg + Services/Elements read these attrs). The bunker room is too tight: move the player to the open lot
  (176, 3.6, 92.3) facing (-0.866, 0, -0.5); spawn Walkers (`DevSpawn`), MaxHealth 5000, PivotTo a row ~11 studs ahead.
- Shoot with client `DevShot = CFrame.lookAt(camPos, zombie.UpperTorso.Position)`; a background loop every 0.25 s keeps
  burns / chill alive for captures. Workspace `DevFxSlow = k` stretches tracer + trail lives k x (Studio only).
- Status looks without shooting: Server set zombie `FrozenUntil` / `ChillUntil` + `Chill` / `BurnUntil` = now + 20.
- Numbers: read zombie Humanoid.Health before/after one shot (hooking Damage.apply from execute_luau hooks a copy).
- Impact captures: camera 6 studs from the torso (BindToRenderStep "DevLook" 2001), PreloadAsync the sheet ids, fire one
  warm-up shot, then shoot + `task.wait(d)` + set every workspace ParticleEmitter `TimeScale = 0` (freeze frame), capture,
  restore 1. d = 0.09 / 0.25. Live-tweaking emitters doesn't stick: Fx.burst pools 16 fresh clones of the template, so
  change the code + restart Play. Burn: one shot logs 60 then 6 ticks.
  Unfocused Studio (~3-7 fps) drops single-particle bursts: repeat each shot 2-3 times. Never set UserGameSettings
  SavedQualityLevel from a script (it sticks; the user must reset Graphics to Automatic).

