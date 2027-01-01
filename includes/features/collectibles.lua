-- local week_day         = math.min(6, os.date("*t").wday)
local helpers        = require("includes.lib.helpers")
local icons          = require("includes.lib.icons")
local heirlooms      = require("includes.data.collectibles.heirlooms_coords")
local tarotCards     = require("includes.data.collectibles.cards_coords")
local tarotCardData  = {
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

local cardButtonSize = Vector2()
local visited        = {}
local selectedSuit   = {
	name = "None",
	---@type array<Vector3>
	data = {}
}

local selectedCycle  = 1
local tpLoadGround   = false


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

return function()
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
