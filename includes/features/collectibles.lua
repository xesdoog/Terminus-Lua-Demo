-- local week_day         = math.min(6, os.date("*t").wday)
local helpers              = require("includes.lib.helpers")
local icons                = require("includes.lib.icons")
local treasureMaps         = require("includes.data.treasure_maps")
local heirlooms            = require("includes.data.collectibles.heirlooms_coords")
local tarotCards           = require("includes.data.collectibles.cards_coords")
local tarotCardData        = {
	suitsOrdered = {
		"Cups",
		"Pentacles",
		"Swords",
		"Wands",
	},
	cardsOrdered = {
		"Ace",
		"Two",
		"Three",
		"Four",
		"Five",
		"Six",
		"Seven",
		"Eight",
		"Nine",
		"Ten",
		"Page",
		"Knight",
		"Queen",
		"King"
	}
}

---@type { name: string, ipls: array<integer>, coords?: Vector3 }
local selectedTreasureMap  = treasureMaps[1]
local checkAllTreasureMaps = false
local cardButtonSize       = Vector2()
local visited              = {}
local selectedSuit         = {
	name = "None",
	---@type array<Vector3>
	data = {}
}

local selectedCycle        = 1
local tpLoadGround         = false


local selectedCollectible, opened = 0, false

local function DrawHeirlooms()
	if (cardButtonSize.x == 0) then
		for _, v in ipairs(heirlooms) do
			local w = ImGui.CalcTextSize(v.name).x
			if (w > cardButtonSize.x) then
				cardButtonSize.x = w
			end
		end
		cardButtonSize.x += 35
	end

	local count = #heirlooms
	for i = 1, count do
		local data = heirlooms[i]
		local label = data.name
		if (visited[data] == true) then
			label = _F("%s %s", icons.ICON_LC_CHECK, data.name)
		end

		ImGui.PushID(i)
		if (ImGui.Button(label, cardButtonSize)) then
			Script.RunInFiber(function()
				local coords = data.coords[selectedCycle]
				if (coords && not coords:IsZero()) then
					LocalPlayer.Teleport(coords, tpLoadGround)
					visited[data] = true
				end
			end)
		end
		ImGui.PopID()

		if (i < count) then
			helpers.ImGuiSameLineIfAvail(cardButtonSize.x)
		end
	end
end

local function DrawTarotCards()
	local cardNames = tarotCardData.cardsOrdered
	if (cardButtonSize.x == 0) then
		for _, v in ipairs(cardNames) do
			local w = ImGui.CalcTextSize(v).x
			if (w > cardButtonSize.x) then
				cardButtonSize.x = w
			end
		end
		cardButtonSize.x += 35
	end

	local cardSuits = tarotCardData.suitsOrdered
	if (ImGui.BeginCombo("Suit", selectedSuit.name)) then
		for _, name in ipairs(cardSuits) do
			local data = tarotCards[name]
			if (type(data) != "table") then
				continue
			end

			local selected = selectedSuit.data == data
			if (ImGui.Selectable(name, selected)) then
				selectedSuit.name = name
				selectedSuit.data = data
			end
			if (selected) then
				ImGui.SetItemDefaultFocus()
			end
		end
		ImGui.EndCombo()
	end

	local data = selectedSuit.data
	local count = #data
	if (count == 0) then return end

	for i = 1, count do
		local vecArray = data[i]
		if (#vecArray == 0) then
			continue
		end

		local label  = cardNames[i] or "Unknown"
		local coords = vecArray[selectedCycle]
		if (visited[coords] == true) then
			label = _F("%s %s", icons.ICON_LC_CHECK, label)
		end

		ImGui.PushID(i)
		if (ImGui.Button(label, cardButtonSize)) then
			Script.RunInFiber(function()
				if (coords && not coords:IsZero()) then
					LocalPlayer.Teleport(coords, tpLoadGround)
					visited[coords] = true
				end
			end)
		end
		ImGui.PopID()

		if (i < count) then
			helpers.ImGuiSameLineIfAvail((cardButtonSize.x))
		end
	end
end

---@param mapData { name: string, ipls: array<integer>, coords?: Vector3 }
---@return boolean success
---@return string name
local function __TeleportToTreasureMap(mapData)
	for _, ipl in ipairs(mapData.ipls) do
		if (not STREAMING.IS_IPL_ACTIVE_HASH(ipl)) then
			continue
		end

		local found, coords, fParam2 = false, Vector3(), 0.0
		found, coords, fParam2 = STREAMING._GET_IPL_BOUNDING_SPHERE(ipl, coords, fParam2)
		if (found && not coords:IsZero()) then
			LocalPlayer.Teleport(coords)
			return true, mapData.name
		end

		local maybecoords = mapData.coords
		if (maybecoords && not maybecoords:IsZero()) then -- special case for 2 treasure maps
			LocalPlayer.Teleport(maybecoords)
			return true, mapData.name
		end
	end

	return false, ""
end

---@return boolean success
---@return string name
local function TreasureMapTp()
	if (checkAllTreasureMaps == false && selectedTreasureMap) then
		return __TeleportToTreasureMap(selectedTreasureMap)
	end

	for _, entry in ipairs(treasureMaps) do
		local success, name = __TeleportToTreasureMap(entry)
		if (success) then
			return true, name
		end
	end

	return false, ""
end

local function DrawTreasureMapTp()
	ImGui.PushFont(Fonts.ChildTitle)
	ImGui.TextWrapped("Open a treasure map then press the button to teleport to the chest.")
	ImGui.TextWrapped(
		"You can choose the exact map you opened or enable the 'Auto' toggle to automatically find the first treasure chest."
	)
	ImGui.PopFont()

	ImGui.Spacing()
	checkAllTreasureMaps = ImGui.Toggle("Auto##treasureMaps", checkAllTreasureMaps)
	ImGui.HelpMarker("When enabled, checks all possible treasure map locations.")

	if (not checkAllTreasureMaps) then
		if (ImGui.BeginCombo("Treasure Map", selectedTreasureMap.name)) then
			for _, entry in ipairs(treasureMaps) do
				local selected = (entry == selectedTreasureMap)
				if (ImGui.Selectable(entry.name, selected)) then
					selectedTreasureMap = entry
				end
				if (selected) then
					ImGui.SetItemDefaultFocus()
				end
			end
			ImGui.EndCombo()
		end
	end

	if (ImGui.Button("Teleport##3asba")) then
		Script.RunInFiber(function()
			local success, name = TreasureMapTp()
			if (not success) then
				Gui.ShowError("JunkScript", "Failed to fetch treasure coordinates!")
			elseif (checkAllTreasureMaps) then
				Gui.ShowSuccess("JunkScript", _F("Found '%s' treasure map and teleported the player to it.", name), 7000)
			end
		end)
	end
	ImGui.Tooltip(
		"Note: If you plan on claiming multiple treasure maps, please move far away from the treasure's location after collecting it and before opening another map. This is to give the game time to cleanup after you collect your reward so that the script does not get confused. Your collected treasure may still count as valid due to some internal game mechanics which will confuse the script and make it teleport you back to the same location you were just in.\n\nTLDR; collect the reward then teleport somewhere far away before opening another map."
	)
end

return function()
	ImGui.SeparatorText("Treasure Maps")
	DrawTreasureMapTp()

	ImGui.Spacing()
	ImGui.SeparatorText("Heirlooms & Tarot Cards")

	tpLoadGround = ImGui.Toggle("Load Ground Before TP", tpLoadGround)
	ImGui.HelpMarker(
		"Loads the highest ground before teleporting you.\nPrevents falling through the map but will also put you on top of a building if the collectible is inside one."
	)

	selectedCycle = ImGui.SliderInt("Cycle", selectedCycle, 1, 6)
	ImGui.HelpMarker(
		"Corresponds to the current multiplayer week day where the first day (1) is Thursday, and the maximum value is 6 (not 7).\n\n[Note]: This is still not thoroughly researched so if you match the current week day and still can't find collectibles, change the cycle and keep testing until you find something."
	)

	selectedCollectible, opened = ImGui.Combo("Collectible Type", selectedCollectible, "Heirlooms\0Tarot Cards\0")
	if (opened) then
		cardButtonSize.x = 0
	end

	ImGui.Spacing()
	ImGui.Separator()
	if (selectedCollectible == 0) then
		DrawHeirlooms()
	else
		DrawTarotCards()
	end
end
