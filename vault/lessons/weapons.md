# Lessons: weapon models, gunsmith, attachments, optics, damage (roster: armoury.md)

## Models
- Weapon models come from Claude Design (brief -> kit -> kit_to_parts; skill dawn-design-part), never hand-written kits.
- Trims end on their host, no coplanar same-facing faces, tips are wedges not crossing bars; Build/WeaponTidy enforces the first two. Real thin bodies get an exemption by name (CrossGuard); check small end caps after any tidy rule change.
- Guns ship on IRON SIGHTS; optics are upgrades. Kept built-in scopes: Longbow, Bulwark (a smooth circle).

## Attachments (skill dawn-attachment-check)
- Attachments mount from the source model in Grip space relative to the carrying part (slide / mag), so the viewmodel, teammates' HeldGun and bench clones share one path (AttachModels); iron names vary per gun (AttachModels.IRONS, per-gun extras like the Patriot's carry handle).
- Hiding a gun part under an attachment hides everything that rode on it (Kestrel charging handle + rail strip floated); check the side view after every hide rule.
- Scoped hides touch only the HELD gun, or the un-scope reset walks every weapon model (a stowed gun refitted while ADS kept its optic invisible).
- Anything writing LocalTransparencyModifier every frame (GloveKit block-fist pieces) overrides a one-off hide: the scoped hide reaches it too (GloveKit.hideAll), or the glove sits in a 4x lens.

## Optics
- Optics = Claude Design models of named CoD optics (outside + reticle), 3 of 5 power-locked. They sit LOW on the rear of the top rail over the receiver on a rail-clamp base (small sights = base + body, PF style), rail ahead bare; irons (rear AND front) hide with any optic. Judge side view AND first-person hip + ADS against refs/bunker-bench/scopes-2026-12-05.
- A holo is a thin roll-bar hood (~5 mm plates) round a wide window over a LOW body: thin frame in ADS, hood height kept down (v1 was a heavy frame + tall cube).
- An optic seat on a feed cover puts the optic's rear on the cover's rear end (the MG base overhung with a gap attach_scan can't see): check a side close-up.
- A SurfaceGui canvas stretches over its face: a non-square lens gets a canvas of the same shape (200 x 200*fh/fw) or UICorner circles draw as rounded squares.
- A little of the gun showing through a sight is fine (user 2026-12-06): don't hide or clip it.
- Kit rings of 6-12 flat staves read as hexagons / octagons and lenses sharing a rim plane flicker ("mesh glitches on the edges of the scope", user 2026-12-08): Shared/Modules/OpticTidy rounds every closed stave ring to 24 and pushes coplanar faces / same-radius walls 0.0025 apart at build; scan tools/review/optic_fight.luau.

## Damage + combat
- An attachment swap "changed the ammo" (Patriot 210 -> 204): replay the steps with Mag/Reserve logged on server + client before touching code; only a reload takes from the reserve, and 6 = two 3-round bursts (stray input). (2026-12-06)
- Vault stat multipliers round Mag / Pellets / Reserve to whole rounds (Reserve x1.25 showed "262.5").
- Melee (kind "knife") gets head x Zombies.MeleeHeadMult; HitConfirm carries head = the server's zone call on every hit; UI/Hitmarker paints it red (Theme.Headshot).
- Main-slot melee head hits stick-and-pull or dismember; slot-3 knives don't.
- Hitreg (user 2026-12-19, "compromises for ping"): the server rarely refused a shot; what felt bad was the hitmarker / number waiting a round trip (330-370 ms at lag 0.15). Combat/HitPredict shows marker + number + flinch the frame you fire (Kill maths lower bound); UI/Hitmarker + FX/DamageNumbers listen to HitPredict, never HitConfirm; a refusal (HitReject, or no word in 1.5 s) takes the number back. The server judges vs Zombie/Rewind history (Fire carries GetServerTimeNow; window = max(ping, 2x uplink) + 0.1, cap 0.4 s, OBB pad 3) so anchored leaps/vaults count too. Studio GetNetworkPing ignores IncomingReplicationLag: stamp the send time.
- Distant shots: FX/DistantShot crossfades from ~50 studs into a pooled low-passed + reverb copy, sound-speed delayed, to 400 studs (no licensed distant takes exist).
- Mystery box TAKE: draw NOT YOURS for non-buyers, never a client Enabled toggle.
