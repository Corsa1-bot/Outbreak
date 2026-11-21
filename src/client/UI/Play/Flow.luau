-- PLAY flow: mode select -> (party) -> map pick -> server launches (teleport, or same server in Studio).
-- Follows the server's PartyEvent: State, Go, Teleporting, TeleportFailed, Error, Info, Invite.
local Players = game:GetService("Players")

local UI = script.Parent.Parent
local Menu = require(UI.Menu)
local Notice = require(UI.Notice)
local Net = require(UI.Parent.Net)
local Modes = require(script.Parent.Modes)
local Maps = require(script.Parent.Maps)
local PartyPage = require(script.Parent.Party)
local Invite = require(script.Parent.Invite)
local Arrival = require(script.Parent.Arrival)

local party = nil
local picking = nil -- "Solo" or "Party" while on the map page

local function home()
	Menu.show(nil)
end

local function showPlay()
	Menu.show(if party then PartyPage.page else Modes.page)
end

local function pickMap(kind)
	picking = kind
	Maps.setSubtitle(if kind == "Solo" then "SOLO" elseif #party.members == 1 then "1 PLAYER" else ("%d PLAYERS"):format(#party.members))
	Menu.show(Maps.page)
end

Modes.build(Menu.root, function(mode)
	if mode == "Solo" then
		pickMap("Solo")
	else
		Net.fire("Party", "Create", mode)
	end
end, function(code)
	Net.fire("Party", "Join", code)
end, home)

PartyPage.build(Menu.root, function()
	Net.fire("Party", "Picking", true)
	pickMap("Party")
end, home)

Maps.build(Menu.root, function(mapId)
	if picking == "Solo" then
		Net.fire("Party", "Solo", mapId)
	else
		Net.fire("Party", "Start", mapId)
	end
end, function()
	if picking == "Party" then
		Net.fire("Party", "Picking", false)
	end
	picking = nil
	showPlay()
end)

Invite.build(Menu.gui, function(code)
	Net.fire("Party", "Join", code)
end)

Menu.on("PLAY", showPlay)

local handlers = {}

function handlers.State(data)
	local had = party
	party = data.party
	PartyPage.render(party)
	if not party then
		if PartyPage.page.Visible or (Maps.page.Visible and picking == "Party") then
			picking = nil
			Menu.show(Modes.page)
		end
	elseif not had then
		Menu.show(PartyPage.page) -- created, or joined by code/invite from any page
	elseif picking == "Party" and party.hostId ~= Players.LocalPlayer.UserId then
		picking = nil -- no longer the host
		showPlay()
	end
end

function handlers.Go()
	Notice.busy(nil)
	party, picking = nil, nil
	Menu.close()
end

function handlers.Teleporting(data)
	Notice.busy(data.text or "LOADING")
end

function handlers.TeleportFailed(data)
	Notice.busy(nil)
	party, picking = nil, nil -- the server already let the party go
	PartyPage.render(nil)
	Notice.toast(data.text or "TELEPORT FAILED", true)
	showPlay()
end

function handlers.Error(data)
	Notice.busy(nil)
	Notice.toast(data.text, true)
end

function handlers.Info(data)
	Notice.toast(data.text, false)
end

function handlers.Invite(data)
	if not (party and party.code == data.code) then
		Invite.show(data)
	end
end

Net.on("PartyEvent", function(data)
	local fn = type(data) == "table" and handlers[data.kind]
	if fn then
		fn(data)
	end
end)

-- Game servers have no menu: show the squad wait screen instead (and again on game over).
local function serverMode()
	if workspace:GetAttribute("ServerMode") == "Game" then
		local wait = Arrival.build(Menu.root)
		Menu.landing = wait
		Menu.show(wait)
	end
end
if workspace:GetAttribute("ServerMode") then
	serverMode()
else
	workspace:GetAttributeChangedSignal("ServerMode"):Once(serverMode)
end

return true
