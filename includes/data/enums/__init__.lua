-- We're doing this instead of dynamically loading all files from
-- the enums/ folder just for LuaLS hover information.

local Enums = {
	eAnimFlags             = require("includes.data.enums.eAnimFlags"),
	eAnimalType            = require("includes.data.enums.eAnimalType"),
	eEnterExitVehicleFlags = require("includes.data.enums.eEnterExitVehicleFlags"),
	ePedArmedFlags         = require("includes.data.enums.ePedArmedFlags"),
	ePedConfigFlags        = require("includes.data.enums.ePedConfigFlags"),
}

_G.Enums = Enums
return Enums
