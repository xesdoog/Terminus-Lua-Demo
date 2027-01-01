local DrawPokerDbg        = require("includes.features.pkr_dbg")
local ScrFuncs            = require("includes.data.script_functions")
local Helpers             = require("includes.lib.helpers")
local Pair                = require("includes.api.classes.Pair")
local dailyChallengeGoals = require("includes.daily_challenges.challenge_goals")
local dailyChallengeStats = require("includes.daily_challenges.challenge_stats")
local icons               = require("includes.lib.icons")
local inventoryItemHash   = 0
local lootRewardData      = { buffer = "", isLootTableReward = true }
local fieldGuide          = {
	numEntries       = table.getlen(Enums.eAnimalType),
	searchBuffer     = "",
	selectedAnimal   = "None",
	unlockAll        = false,
	cancelInProgress = false,
	progress         = 0,
	baseStats        = {
		"KILLED",
		"SKINNED",
		"TRACKED",
		"SEDATED",
		"SAMPLED",
		"PHOTOGRAPHED",
	}
}


local gxtBuff = {
	_type      = 0,
	hash       = 0,
	str        = "",
	strChanged = false
}


local scrFuncBuff = {
	scriptName = "",
	pattern    = "",
	returnType = eScrValueType.Void, ---@type eScrValueType
	args       = {}, ---@type array<ScrFuncArgDescriptor>
	result     = nil, ---@type any
}

---@type array<Pair<string, eScrValueType>>
local ScrValueTypeMap = {
	Pair("void", eScrValueType.Void),
	Pair("int", eScrValueType.Int),
	Pair("float", eScrValueType.Float),
	Pair("bool", eScrValueType.Bool),
	Pair("string", eScrValueType.String),
	Pair("Vector3", eScrValueType.Vector3),
	Pair("Pointer", eScrValueType.Pointer),
}

local function TryAddItem()
	if (not ITEMDATABASE._ITEMDATABASE_IS_KEY_VALID(inventoryItemHash, 0)) then
		print("Invalid item hash!")
		return
	end

	local invID  = INVENTORY._INVENTORY_GET_INVENTORY_ID_FROM_PED(PLAYER.PLAYER_PED_ID())
	local guid1  = Memory.Allocate(8 * 5)
	local unused = Memory.Allocate(8 * 5)
	if (not INVENTORY.INVENTORY_GET_GUID_FROM_ITEMID(
			invID,
			unused:GetAddress(),
			_J("character"),
			_J("slotid_none"),
			guid1:GetAddress())) then
		log.warning("Failed to get 1st GUID from item ID!")
		return
	end

	local slotHash = INVENTORY._GET_DEFAULT_ITEM_SLOT_INFO(inventoryItemHash, _J("character"))
	if (slotHash == 0) then
		slotHash = _J("slotid_satchel")
	end
	guid1:Add(8 * 4):WriteInt(slotHash)

	local guid2 = Memory.Allocate(8 * 5)
	if (not INVENTORY.INVENTORY_GET_GUID_FROM_ITEMID(invID, guid1:GetAddress(), inventoryItemHash, guid1:Add(8 * 4):ReadInt(), guid2:GetAddress())) then
		log.warning("Failed to get 2nd GUID from item ID!")
		return
	end

	if (not INVENTORY._INVENTORY_ADD_ITEM_WITH_GUID(
			invID,
			guid2:GetAddress(),
			guid1:GetAddress(),
			inventoryItemHash,
			slotHash,
			1,
			_J("add_reason_default"))) then
		log.fwarning("Failed to add inventory item with hash '%d' and slot ID '%d'",
			inventoryItemHash,
			slotHash
		)
	end

	Memory.Free(unused)
	Memory.Free(guid1)
	Memory.Free(guid2)
end

local function DrawInventoryTest()
	inventoryItemHash = ImGui.InputInt("Item Hash", inventoryItemHash, 0, 0)
	if (inventoryItemHash != 0 && ImGui.Button("Add Item Test")) then
		Script.RunInFiber(TryAddItem)
	end

	ImGui.Spacing()
	ImGui.SeparatorText("Daily Challenges")
	if (ImGui.Button("Complete All Dailies")) then
		Script.RunInFiber(function()
			for chalName, goals in pairs(dailyChallengeGoals) do
				local chalHash = _J(chalName)
				for _, goalName in ipairs(goals) do
					local goalHash = _J(goalName)
					if (STATS.CHAL_IS_GOAL_ACTIVE(chalHash, goalHash)) then
						STATS.CHAL_SET_GOAL_PROGRESS_INT(chalHash, goalHash, 9999)
					end
				end
			end

			for _, data in ipairs(dailyChallengeStats) do
				Stats.IncrementInt(data.base, data.perm, data.val)
			end
		end)
	end
end

local function DrawLootRewards()
	lootRewardData.isLootTableReward = ImGui.Toggle("Is Loot Table Reward", lootRewardData.isLootTableReward)
	lootRewardData.buffer = ImGui.InputTextWithHint("##reward",
		"Reward Hash (str, hex, int32, uint32)",
		lootRewardData.buffer,
		256
	)

	ImGui.BeginDisabled(not string.isvalid(lootRewardData.buffer))
	if (ImGui.Button("Claim Reward")) then
		local str  = lootRewardData.buffer
		local hash = 0
		if (str:isnum() or str:ishex()) then
			hash = str:tonumber()
		else
			hash = _J(str)
		end

		if (hash == 0) then
			log.error("Invalid reward hash")
			return
		end

		Script.RunInFiber(function()
			ScrFuncs.GiveScriptReward(hash, lootRewardData.isLootTableReward)
		end)
	end
	ImGui.EndDisabled()
end

local function DrawStrings()
	gxtBuff._type = ImGui.Combo("Type##GXT", gxtBuff._type, "String\0Integer\0")

	if (gxtBuff._type == 0) then
		gxtBuff.str, gxtBuff.strChanged = ImGui.InputTextWithHint("Label##GXT", "Ex: FETCH_CAMP_RAID", gxtBuff.str, 256,
			ImGuiInputTextFlags.EnterReturnsTrue | ImGuiInputTextFlags.CharsUppercase)
		if (not gxtBuff.str:isempty()) then
			ImGui.SameLine(); ImGui.TextDisabled("(?)")
			ImGui.Tooltip("Press [ENTER] to assign the JOAAT hash of this string.")
			if (gxtBuff.strChanged) then
				gxtBuff.hash = _J(gxtBuff.str)
			end
		end
	elseif (gxtBuff._type == 1) then
		gxtBuff.hash = ImGui.InputInt("Hash##GXT", gxtBuff.hash, 0, 0)
	end

	if (not gxtBuff.str:isempty() && ImGui.Button("Print GetLabelText2()")) then
		Script.RunInFiber(function()
			print(HUD._GET_LABEL_TEXT_2(gxtBuff.str))
		end)
	end

	if (gxtBuff.hash != 0 && ImGui.Button("Print GetStringFromHashKey()")) then
		Script.RunInFiber(function()
			print(HUD.GET_STRING_FROM_HASH_KEY(gxtBuff.hash))
		end)
	end
end

---@return boolean
local function CanCallScrFunc()
	if (scrFuncBuff.scriptName:isempty() || scrFuncBuff.pattern:isempty()) then
		return false
	end

	for _, descriptor in ipairs(scrFuncBuff.args) do
		local _type = descriptor[1]
		if (not _type || _type == eScrValueType.Void) then
			return false
		end
	end

	return true
end

---@param label string
---@param currentType eScrValueType
---@param tbl table
---@param key integer|string
---@return boolean, eScrValueType
local function DrawScrFuncTypeCombo(label, currentType, tbl, key)
	if (tbl[key] == nil) then
		return false, 0
	end

	local clicked      = false
	local selectedType = 0
	local pairRef      = ScrValueTypeMap[currentType + 1]
	if (ImGui.BeginCombo(label, pairRef.first)) then
		for _, v in ipairs(ScrValueTypeMap) do
			local selected = tbl[key] == v.second
			ImGui.Selectable(v.first, selected)
			if (ImGui.IsItemClicked()) then
				tbl[key]     = v.second
				selectedType = v.second
				clicked      = true
			end

			if (selected) then
				ImGui.SetItemDefaultFocus()
			end
		end
		ImGui.EndCombo()
	end

	return clicked, selectedType
end

---@param currentArg ScrFuncArgDescriptor
local function DrawArgValueInput(currentArg)
	if (type(currentArg) != "table" || #currentArg < 2) then
		ImGui.Text("Invalid arg descriptor!")
		return
	end

	local argType   = currentArg[1]
	local valueType = type(currentArg[2])
	if (argType == eScrValueType.Int || argType == eScrValueType.Float) then
		if (valueType != "number") then
			currentArg[2] = 0
		end

		local ImGuiFunc = argType == eScrValueType.Float and ImGui.InputFloat or ImGui.InputInt
		currentArg[2]   = ImGuiFunc("Value", currentArg[2], 0, 0)
	elseif (argType == eScrValueType.Bool) then
		if (valueType != "boolean") then
			currentArg[2] = false
		end
		currentArg[2] = ImGui.Checkbox("Value", currentArg[2])
	elseif (argType == eScrValueType.String) then
		if (valueType != "string") then
			currentArg[2] = ""
		end
		currentArg[2] = ImGui.InputTextWithHint("##Value", "Value", currentArg[2], 512)
	elseif (argType == eScrValueType.Vector3) then
		local vec3 = currentArg[2] ---@cast vec3 Vector3
		if not (valueType == "userdata" && vec3.x && vec3.y && vec3.z) then
			vec3 = Vector3()
			currentArg[2] = vec3
		end
		ImGui.PushItemWidth(100)
		vec3.x = ImGui.InputFloat("X", vec3.x); ImGui.SameLine()
		vec3.y = ImGui.InputFloat("Y", vec3.y); ImGui.SameLine()
		vec3.z = ImGui.InputFloat("Z", vec3.z)
		ImGui.PopItemWidth()
	elseif (argType == eScrValueType.Pointer) then
		local ptr = currentArg[2] ---@cast ptr Pointer
		if not (valueType == "userdata" && ptr.SetAddress && ptr.GetAddress) then
			ptr = Pointer(0x0)
			currentArg[2] = ptr
		end
		local addr, changed = ImGui.InputInt("Address", ptr:GetAddress(), 0, 0)
		if (changed) then
			ptr:SetAddress(addr)
		end
	elseif (argType == eScrValueType.Void) then
		ImGui.TextColored(Vector4(0.8, 0.01, 0.01, 1.0), "void is only used in return types.")
	end
end

local scrCallBtnSz ---@type Vector2?
local dummySz = Vector2(0, 10)
local function DrawScrFuncs()
	scrFuncBuff.scriptName = ImGui.InputText("Script Name", scrFuncBuff.scriptName, 256)
	scrFuncBuff.pattern    = ImGui.InputText("Function Pattern", scrFuncBuff.pattern, 512)
	DrawScrFuncTypeCombo("Return Type", scrFuncBuff.returnType, scrFuncBuff, "returnType")

	local args     = scrFuncBuff.args
	local toRemove = 0
	ImGui.Text("- Function Arguments:")
	ImGui.Spacing()
	if (ImGui.Button("Add Argument")) then
		table.insert(args, { eScrValueType.Int, 0 })
	end

	ImGui.Indent()
	for i, v in ipairs(args) do
		ImGui.PushID(i)
		ImGui.Text("p%d", i - 1)
		ImGui.SameLine()
		if (ImGui.Button(icons.ICON_LC_CIRCLE_X)) then
			toRemove = i
		end
		ImGui.SetNextItemWidth(100)
		DrawScrFuncTypeCombo("Arg Type", v[1], v, 1)
		ImGui.SameLine()
		DrawArgValueInput(v)
		ImGui.PopID()
	end
	ImGui.Unindent()

	if (toRemove > 0) then
		table.remove(args, toRemove)
		toRemove = 0
	end

	if (not scrCallBtnSz) then
		scrCallBtnSz = Vector2(((ImGui.GetContentRegionAvail().x - ImGui.GetStyle().ItemSpacing.x) * 0.5), 40)
	end

	ImGui.Dummy(dummySz)
	ImGui.BeginDisabled(not CanCallScrFunc())
	if (ImGui.Button("Call", scrCallBtnSz)) then
		Script.RunInFiber(function()
			scrFuncBuff.result = ScriptFunction(scrFuncBuff.scriptName, scrFuncBuff.pattern)
				:Call(scrFuncBuff.returnType, scrFuncBuff.args)
		end)
	end

	ImGui.SameLine()
	if (ImGui.Button("Clear", scrCallBtnSz)) then
		scrFuncBuff.scriptName = ""
		scrFuncBuff.pattern    = ""
		scrFuncBuff.returnType = 0
		scrFuncBuff.args       = {}
		scrFuncBuff.result     = nil
	end
	ImGui.EndDisabled()

	if (scrFuncBuff.result != nil) then
		ImGui.Dummy(dummySz)
		ImGui.BulletText("Result: %s", scrFuncBuff.result)
	end
end

local function DrawHorse()
	local mount = LocalPlayer.GetMount()
	if (not mount:IsValid()) then
		ImGui.Text("Please mount your horse!")
		return
	end

	if (ImGui.Button("Max Horse Bonding")) then
		local NetStableHorseBondingXPPatHorseMin = ScriptGlobal(1901671):At(701):At(10)
		local NetStableHorseBondingXPPatHorseMax = NetStableHorseBondingXPPatHorseMin:At(1)
		if (not NetStableHorseBondingXPPatHorseMin:CanAccess(true)) then
			Gui.ShowWarning("JunkScript", "Can not access script globals at the moment. Please try again later!")
			return
		end

		Script.RunInFiber(function()
			local playerPed = PLAYER.PLAYER_PED_ID()
			if (not PED.IS_PED_ON_MOUNT(playerPed)) then
				Gui.ShowError("JunkScript", "Please mount your horse!")
				return
			end

			local mountHandle = mount:GetHandle()
			local maxRank     = ATTRIBUTE.GET_MAX_ATTRIBUTE_RANK(mountHandle, 7)
			if (ATTRIBUTE.GET_ATTRIBUTE_RANK(mountHandle, 7) == maxRank) then
				Gui.ShowMessage("JunkScript", "Your horse is already at max bonding level.")
				return
			end

			local minDefault = NetStableHorseBondingXPPatHorseMin:ReadFloat()
			local maxDefault = NetStableHorseBondingXPPatHorseMax:ReadFloat()

			NetStableHorseBondingXPPatHorseMin:WriteFloat(5000.0)
			NetStableHorseBondingXPPatHorseMax:WriteFloat(5001.0)
			ScrFuncs.TriggerHorseBonding(mountHandle)

			Script.Sleep(2500)
			if (ATTRIBUTE.GET_ATTRIBUTE_RANK(mountHandle, 7) < maxRank) then -- TODO: function call sometimes does nothing
				Gui.ShowMessage("JunkScript", "Please stay mounted and pat your horse.")

				local timer         = Timer(1e4)
				local timeoutGlobal = ScriptGlobal(1290271):At(1640):At(19)
				while (ATTRIBUTE.GET_ATTRIBUTE_RANK(mountHandle, 7) < maxRank && PED.IS_PED_ON_MOUNT(playerPed)) do
					if (timer:IsDone()) then
						break
					end

					timeoutGlobal:WriteInt(MISC.GET_GAME_TIMER() + 5e4)
					yield()
				end
			end

			if (ATTRIBUTE.GET_ATTRIBUTE_RANK(mountHandle, 7) < maxRank) then
				Gui.ShowError("JunkScript", "Max bonding failed! Please try again later.")
			end

			NetStableHorseBondingXPPatHorseMin:WriteFloat(minDefault)
			NetStableHorseBondingXPPatHorseMax:WriteFloat(maxDefault)
		end)
	end
end

local function DrawFieldGuide()
	local numEntries = fieldGuide.numEntries
	local progress   = fieldGuide.progress
	if (progress > 0) then
		if (progress >= numEntries) then
			progress, fieldGuide.progress = 0, 0
		end

		ImGui.Text("A bulk unlock is uderway, please wait or press the button below to abort.")
		ImGui.ProgressBar(progress / numEntries)

		if (ImGui.Button(icons.ICON_LC_CIRCLE_X .. " Cancel")) then
			fieldGuide.cancelInProgress = true
		end

		return
	end

	if (ImGui.BeginCombo("Animal To Complete", fieldGuide.selectedAnimal)) then
		ImGui.SetNextItemWidth(-1)
		fieldGuide.searchBuffer = ImGui.InputTextWithHint(
			"##atsearch",
			icons.ICON_LC_SEARCH,
			fieldGuide.searchBuffer,
			256,
			ImGuiInputTextFlags.CharsUppercase
		)
		ImGui.Separator()
		ImGui.Spacing()

		for animalType in pairs(Enums.eAnimalType) do
			if (not animalType:find(fieldGuide.searchBuffer)) then
				continue
			end

			local selected = (animalType == fieldGuide.selectedAnimal)
			if (ImGui.Selectable(animalType, selected)) then
				fieldGuide.selectedAnimal = animalType
			end

			if (selected) then
				ImGui.SetItemDefaultFocus()
			end
		end
		ImGui.EndCombo()
	end

	ImGui.BeginDisabled(fieldGuide.selectedAnimal == "None")
	if (ImGui.Button("Complete Selected")) then
		for _, base in ipairs(fieldGuide.baseStats) do
			Stats.IncrementInt(base, fieldGuide.selectedAnimal, 1)
			-- STATS._STAT_ADD_ANIMAL_SAMPLE_TARGET(_J(fieldGuide.selectedAnimal))
		end
	end
	ImGui.EndDisabled()

	ImGui.SameLine()
	if (ImGui.Button(icons.ICON_LC_LIST_CHECKS .. " Complete All Animals")) then
		fieldGuide.progress = 0
		Script.RunInFiber(function()
			for animalType in pairs(Enums.eAnimalType) do
				fieldGuide.progress += 1
				for _, base in ipairs(fieldGuide.baseStats) do
					if (fieldGuide.cancelInProgress) then
						break
					end

					Stats.IncrementInt(base, animalType, 1)
					sleep(10)
				end

				if (fieldGuide.cancelInProgress) then
					break
				end
				sleep(940)
			end

			fieldGuide.progress         = 0
			fieldGuide.cancelInProgress = false
		end)
	end
	ImGui.Tooltip(
		"This takes a few seconds to complete in order to (hopefully) stay under the radar.\nThere are 250 entries in the animal field guide, and there's a full second delay between each animal entry.\nIf my math is mathing, that's about 4 minutes."
	)
end

return function()
	ImGui.SeparatorText("Inventory")
	DrawInventoryTest()

	ImGui.Spacing()
	ImGui.SeparatorText("Loot Rewards")
	DrawLootRewards()

	ImGui.Spacing()
	ImGui.SeparatorText("Horse")
	DrawHorse()

	ImGui.Spacing()
	ImGui.SeparatorText("Animal Field Guide")
	DrawFieldGuide()

	ImGui.Spacing()
	ImGui.SeparatorText("Strings")
	DrawStrings()

	ImGui.Spacing()
	ImGui.SeparatorText("ScrFunc")
	DrawScrFuncs()

	-- ImGui.Spacing()
	-- ImGui.SeparatorText("Poker Dbg")
	-- DrawPokerDbg()

	-- if (ImGui.Button("sdfsfhfdgjh")) then
	-- 	Script.RunInFiber(function()
	-- 		print("item: 0x9C0C1916")
	-- 		local panParam1 = Memory.Allocate(8 * 16)
	-- 		if (not ITEMDATABASE._ITEMDATABASE_GET_AWARD_INFO(0x9C0C1916, panParam1:GetAddress())) then
	-- 			print("bollocks")
	-- 			goto exit
	-- 		end
	-- 		for i = 0, 8 do
	-- 			printf("panParam1.f_%d = %d", i, panParam1:Add(i * 8):ReadInt())
	-- 		end
	-- 		printf("panParam1.f_9 = %s", panParam1:Add(9 * 8):ReadFloat())
	-- 		::exit::
	-- 		Memory.Free(panParam1)
	-- 	end)
	-- end
end
