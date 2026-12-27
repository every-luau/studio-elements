const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const CodeEditor = require("@components/CodeEditor")
const previewStory = require("@utils/previewStory")

const SAMPLE = [[
local Players = game:GetService("Players")

type Stats = { Coins: number, Name: string }

--[=[
	Gives coins to a player.
]=]
local function reward(player: Player, amount: number): Stats
	local stats: Stats = { Coins = 0x10 + amount * 1.5, Name = player.Name }

	if amount > 100 and player:IsDescendantOf(Players) then
		print(`{player.Name} got {math.floor(amount)} coins`)
	end

	return stats
end

for _, player in Players:GetPlayer() do
	reward(player, 250)
end

return reward]]

return liquid.createFluidStory({
	controls = {
		ReadOnly = uiLabs.Boolean(false),
		LineNumbers = uiLabs.Boolean(true),
	},
	render = function(props)
		return previewStory(
			nil,
			function()
				local source = fluid.source(SAMPLE)
				return CodeEditor(
					{
						Size = UDim2.new(1, -16, 1, -16),
						Value = source,
						Changed = source,
						ReadOnly = props.controls.ReadOnly,
						LineNumbers = fluid.untrack(function()
							return fluid.read(props.controls.LineNumbers) ~= false
						end),
						Copyable = true,
					} :: any
				)
			end
		)
	end,
})
