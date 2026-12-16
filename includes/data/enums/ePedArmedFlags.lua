---@enum ePedArmedFlags
local ePedArmedFlags = {
	PAF_NONE       = 0,
	PAF_MELEE      = (1 << 0),
	PAF_EXPLOSIVES = (1 << 1),
	PAF_RANGED     = (1 << 2),
	PAF_ANY        = (1 << 0) | (1 << 1) | (1 << 2),
}

return ePedArmedFlags
