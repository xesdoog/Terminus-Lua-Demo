--[[
	Wraps script function calls into clean Lua syntax
]]

local lastGlobalSaveTrigger = TimePoint() -- to avoid flooding the server with global save requests


local _TriggerHorseBonding = ScriptFunction("net_main_offline", "22 04 0B 00 00 66 00 39", "TriggerHorseBonding")
local _SetPlayerWeight     = ScriptFunction("net_camp", "22 02 07 00 00 6D 0D", "SetPlayerWeight")

---@param mountHandle integer
local function TriggerHorseBonding(mountHandle)
	_TriggerHorseBonding:Call(eScrValueType.Void, {
		{ eScrValueType.Int,     mountHandle },
		{ eScrValueType.Pointer, ScriptGlobal(1903838):GetPointer() --[[ ?? Inventory something ]] },
		{ eScrValueType.Int,     7 --[[ horse pat interaction ]] },
		{ eScrValueType.Int,     0 },
	})
end

---@param points float
---@param doSaveGlobals boolean
local function SetPlayerWeight(points, doSaveGlobals)
	local iParam1 = 0
	if (doSaveGlobals && lastGlobalSaveTrigger:HasElapsed(3e5 --[[ 5 mins ]])) then
		lastGlobalSaveTrigger:Reset()
		iParam1 = 1
	end

	_SetPlayerWeight:Call(eScrValueType.Void, {
		{ eScrValueType.Float, points },
		{ eScrValueType.Int,   iParam1 },
	})
end

return {
	TriggerHorseBonding = TriggerHorseBonding,
	SetPlayerWeight     = SetPlayerWeight
}
