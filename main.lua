require("includes.data.enums.__init__")
require("includes.api.extensions.__init__")
require("includes.modules.SimpleSerializer")
require("includes.modules.KeyManager")

local DrawTrader       = require("includes.features.trader")
local DrawBountyHunter = require("includes.features.bounty_hunter")
local DrawCollectibles = require("includes.features.collectibles")
local DrawDebug        = require("includes.features.debug")

local Config           = require("includes.lib.global_vars").Config
local Helpers          = require("includes.lib.helpers")
local EntityGrabber    = require("includes.features.entity_grabber")
local SyncShot         = require("includes.features.syncshot")
local Pair             = require("includes.api.classes.Pair")

local shouldDrawGui    = false
local windowSizeMin    = Vector2(600, 400)
local windowSizeMax    = Vector2(600, 800)
local cildSizeMin      = Vector2()
local cildSizeMax      = Vector2(580, 680)

local function DrawEtra()
	ImGui.SeparatorText("SyncShot")
	SyncShot:Draw()

	ImGui.Spacing()
	ImGui.SeparatorText("Entity Grabber")
	EntityGrabber:Draw()
end

local Tabs = {
	Pair("Trader", DrawTrader),
	Pair("Bounty Kidnapper", DrawBountyHunter),
	Pair("Daily Collectibles", DrawCollectibles),
	Pair("Misc", DrawEtra),
	Pair("Debug", DrawDebug),
}

local function DrawGUI()
	if (not Network.IsSessionStarted()) then
		ImGui.Text("Please join a freemode session")
		return
	end

	Helpers.TextCentered("JunkScript")
	ImGui.Separator()
	ImGui.Dummy(Vector2(0, 10))

	if (ImGui.BeginTabBar("##junkScriptTabs")) then
		for i, pair in ipairs(Tabs) do
			if (ImGui.BeginTabItem(pair.first)) then
				ImGui.SetNextWindowSizeConstraints(cildSizeMin, cildSizeMax)
				ImGui.BeginChild(pair.first, Vector2(),
					ImGuiChildFlags.AlwaysAutoResize | ImGuiChildFlags.AutoResizeY,
					ImGuiWindowFlags.NoBackground
					| ImGuiWindowFlags.NoSavedSettings
				)
				pair.second()
				ImGui.EndChild()
				ImGui.EndTabItem()
			end
		end
		ImGui.EndTabBar()
	end
end

Gui.RegisterIndependentImGui(function()
	if (KeyManager:IsKeyJustPressed(Config.gui_toggle)) then
		shouldDrawGui = not shouldDrawGui
	end

	local shouldOverrideMouse = shouldDrawGui or Gui.IsOpen()
	if (Gui.IsMouseOverridden() != shouldOverrideMouse) then
		Gui.OverrideMouse(shouldOverrideMouse)
	end

	ImGui.SetNextWindowSizeConstraints(windowSizeMin, windowSizeMax)
	if (shouldDrawGui && ImGui.Begin("##JunkScript",
			ImGuiWindowFlags.NoTitleBar
			| ImGuiWindowFlags.NoResize
			| ImGuiWindowFlags.AlwaysAutoResize)) then
		DrawGUI()
		ImGui.End()
	end
end)

Gui.RegisterImGui(function()
	ImGui.Text("This script has its own GUI. Press [%s] to open/close it.", Config.gui_toggle)
end)

KeyManager:RegisterKeybind(Config.ragdoll, function()
	if (PLAYER.IS_PLAYER_CONTROL_ON(PLAYER.PLAYER_ID())) then
		PED.SET_PED_TO_RAGDOLL(PLAYER.PLAYER_PED_ID(), 3000, -1, 0, false, true, 0xD00820D7)
	end
end, true)

local msg = _F("Script loaded. Press [%s] to toggle the UI.", Config.gui_toggle)
log.info(msg)
Gui.ShowSuccess("JunkScript", msg)
