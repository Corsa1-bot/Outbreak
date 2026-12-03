local OSWALD = "rbxasset://fonts/families/Oswald.json"

return {
	Ink = Color3.fromRGB(11, 12, 14),
	Panel = Color3.fromRGB(22, 23, 26),
	Text = Color3.fromRGB(234, 230, 220),
	Dim = Color3.fromRGB(146, 142, 132),
	Khaki = Color3.fromRGB(196, 186, 152),
	Red = Color3.fromRGB(198, 36, 32),
	Blood = Color3.fromRGB(96, 4, 4),
	Money = Color3.fromRGB(255, 208, 56),
	Gold = Color3.fromRGB(255, 200, 60), -- "+points" fly-offs (FX/PointsPopup, user 2026-12-03 "in gold")
	Alert = Color3.fromRGB(236, 54, 46), -- red text on dark (zombie counts)
	Headshot = Color3.fromRGB(255, 52, 40), -- bright red headshot hitmarker / damage number / kill popup (user 2026-12-03 "hs colour is red"): lighter than the kill red so it reads on dark maps

	Font = Font.new(OSWALD, Enum.FontWeight.Bold),
	Body = Font.new(OSWALD, Enum.FontWeight.Regular),

	Quick = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Fade = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
}
