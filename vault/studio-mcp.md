# Studio MCP + computer use

- Check `get_studio_state` before editing; the user plays in Studio a lot. If it's in Play, ask before stopping.
- Never `open_application` Studio (launches a 2nd instance); never click a window X. After focus trouble re-run `list_roblox_studios` (id changes).
- Don't pass `camera_position` to screen_capture. If used, reset `CurrentCamera.CameraType` after; a timed-out capture can re-lock later. Prefer a Stage-attribute capture loop (hide GUIs, Scriptable cam, park ~5 s for emitters).
- execute_luau: separate context; `require` = fresh module copy (never require save/loader modules in Play; use a Dev bridge); `_G` isolated; ~90 s timeout, split waits; it resets the camera on return. Load edited source with `loadstring(m.Source)()`.
- Play viewport is 1x1: visual UI claims need the user's playtest or a background poll writing an attribute.
- Coordinate clicks in Play land off (scaled + Y offset) and hit the wrong card; give buttons/pages unique names and click by instance path (menu pages are `<Title>Page`, e.g. `Menu.Frame.PARTYPage.Content.START`).
- `user_mouse_input` clicks GUI by instance path; lands at Y+58 near the top. Prefer an attribute dispatcher.
- `multi_edit` only in Edit. Source ≥200k chars throws.
- With Rojo: scripts are edited as files in `src/`, never in Studio. MCP is for building map/UI instances, testing, captures.
- Traps: AnimationConstraint rigs have no Motor6D; BodyColors only at runtime; AlwaysOnTop billboards can render nothing; Debris caps 1000 → `task.delay`; workspace:Raycast ignores CanQuery; AutomaticCanvasSize ignores UIPadding bottom (add spacer); AbsolutePosition is polluted by UIScale.
- Studio may be on either monitor; save with Ctrl+S right after focusing.
- execute_luau in Client resets CurrentCamera to Fixed after it returns: the camera stops following the character and server shot validation (origin near root) rejects every shot. In Play tests spawn a loop that keeps CameraType Custom + CameraSubject = Humanoid.
- SurfaceGui behind a Glass-material part renders as hidden (Glass looks opaque at test quality); SurfaceGuis on parts under Camera do render.
- Play tests: firing `Remotes.Play` from execute_luau leaves the menu up; set LocalPlayer attr `InMenu` false + `PlayerGui.Menu.Enabled = false`. user_mouse_input by instance_path fails on paths with repeated names (Frame.Frame.Frame). execute_luau runs its own module copies: `require(Services.X)` there is NOT the live service — drive the game through attrs/remotes (e.g. `DevDrops`). An idle test player gets downed → GameOver in ~a round; reset Health each loop.
- Studio gotcha: `Level1.Structure` is a Folder (no GetBoundingBox); union the zone Models (attr Zone) instead. Plugin `require` of a server module gets a separate module copy (unstarted services); start test runs via the real remotes (`Party` "Solo").
- Pathing tests: setting door parts CanCollide=false is NOT enough (zombies still pile at the doorway); sink them like Unlocks does (move down + CanQuery off). Test with the brain's agent params (radius 1.8, no jump) and compare against the backup props to separate regressions from old issues. Keep the test player alive with MaxHealth 1e6 or the round ends between calls.
- Boss/zombie play tests: `DevRound`/`DevSpawn`/`DevGod` (Studio only). Teleporting a zombie doesn't reset its brain (window zombies walk back to their window, off floating test arenas). Film in the open forecourt (hide Debris_Forecourt + set Zone3 attr Open); interiors clip the camera. Run `BuildModels` in Edit by cloning it INTO the Build folder (a parentless clone can't find ModelKit).
