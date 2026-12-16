--[[
// BOOL func_333(var uParam0, int iParam1, var uParam2, int iParam3, int iParam4) Position - 0xF642 (63042) Hash - 0x74E5D63F ^0xCD5B6AB3

	uParam0 is a char buffer that gets assigned a poker card object model based on iParam3 and iParam1 in a big ass switch statement
	iParam3 determines the model variation. cards are tied to which town the poker game is hosted at (or something like that). models are suffixed with
	town code names (ex: "p_crd_10_c01x_van" = 10 of clubs, van horn)

We need to follow iParam1 to figure out what cards each player has. iParam1 is card number and iParam1.f_1 is card suit

- numbers:
	2 .. 14 (14 = ace)
- suits:
	0: hearts
	1: diamonds
	2: spades
	3: clubs

iParam1 seems to be uLocal_23->f_2781->f_617[i / * 9 * /][j / * 2 * /] where i = 0, 5 && j = 0, 1
]]

local _F = string.format
local PokerCardData = {
	Suits   = { -- index w/ cardSuit + 1
		"Hearts",
		"Diamonds",
		"Spades",
		"Clubs",
	},
	Numbers = { -- index w/ cardNum - 1
		"Duce",
		"Three",
		"Foor",
		"Five",
		"Six",
		"Seven",
		"Eight",
		"Nine",
		"Ten",
		"Jack",
		"Queen",
		"King",
		"Ace",
	},
}

---@param suit integer
---@param num integer
---@return string
local function GetCardName(suit, num)
	local suitName = PokerCardData.Suits[suit + 1] or "Unknown"
	local cardName = PokerCardData.Numbers[num - 1] or "Unknown"
	return _F("%s of %s", cardName, suitName)
end


return function()
	if (not Script.IsActive("tg_p")) then
		ImGui.Text("Please join a poker session")
		return
	end

	local PlayerCardsLocal = ScriptLocal("tg_p", 23):At(2781):At(617)
	local TableCardsLocal  = ScriptLocal("tg_p", 23):At(2781):At(672)

	ImGui.Text("Deck Cards:")
	for i = 0, 4 do
		local cardNum  = TableCardsLocal:At(i, 2):ReadInt()
		local cardSuit = TableCardsLocal:At(i, 2):At(1):ReadInt()
		ImGui.Text(GetCardName(cardSuit, cardNum))
		ImGui.Separator()
	end

	ImGui.Separator()
	ImGui.Spacing()
	for i = 0, 5 do
		local card1Local = PlayerCardsLocal:At(i, 9):At(0, 2)
		local card2Local = PlayerCardsLocal:At(i, 9):At(1, 2)
		local card1Num   = card1Local:ReadInt()
		local card2Num   = card2Local:ReadInt()
		if (card1Num < 2 || card2Num < 2) then
			continue
		end

		local card1Suit = card1Local:At(1):ReadInt()
		local card2Suit = card2Local:At(1):ReadInt()
		local card1Name = GetCardName(card1Suit, card1Num)
		local card2Name = GetCardName(card2Suit, card2Num)
		ImGui.Text("Player %d:", i)
		ImGui.BulletText("%s | %s", card1Name, card2Name)
		ImGui.Separator()
	end
end
