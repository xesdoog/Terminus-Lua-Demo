return {
	---@class Config
	Config = {
		gui_toggle = "F5",
		ragdoll = "W",
		bounty_kidnapper = {
			Knockout = false,
			Hogtie   = false,
			Kill     = false,
		},
		entity_grabber = {
			enabled      = false,
			hotkey       = 0x46,
			max_distance = 0,
			entity_flags = 0x0,
			ped_options  = {
				Knockout = false,
				Hogtie   = false,
				Kill     = false
			},
		},
		syncshot = {
			enabled      = false,
			hotkey       = 0xA4,
			max_targets  = 5,
			max_distance = 0,
		}
	}
}
