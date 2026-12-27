const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const Card = require("@components/Card")
const PropertyGrid = require("@components/PropertyGrid")
const previewStory = require("@utils/previewStory")

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local pinned = fluid.source({ "Color", "AnchorPoint" })
				local anchor = fluid.source(Vector2.new(0.5, 0.5))
				local enabled = fluid.source(true)
				local title = fluid.source("Main menu")
				local speed = fluid.source(16)
				local easing = fluid.source("Quad")
				local offset = fluid.source(Vector3.new(0, 4, 0))
				local color = fluid.source(Color3.fromRGB(71, 129, 255))
				local size = fluid.source(UDim2.new(1, -16, 0, 24))
				local target = fluid.source(nil :: Instance?)
				local gradient = fluid.source(
					ColorSequence.new(Color3.fromRGB(71, 129, 255), Color3.fromRGB(235, 85, 85))
				)

				local fade = fluid.source(NumberSequence.new(0, 1))
				local heights = fluid.source({ 4, 12 })
				local material = fluid.source(Enum.Material.Neon)

				return Card(
					{
						Size = UDim2.fromOffset(320, 500),
						AutomaticSize = Enum.AutomaticSize.None,
						PropertyGrid({
							Pinned = pinned(),
							PinnedChanged = pinned,
							Properties = {
								{ Name = "Enabled", Category = "General", Get = enabled, Set = enabled },
								{ Name = "Title", Category = "General", Get = title, Set = title },
								{
									Name = "Version",
									Category = "General",
									Get = function()
										return "1.4.0"
									end,
								},
								{ Name = "Speed", Category = "Motion", Min = 0, Max = 100, Get = speed, Set = speed },
								{
									Name = "Easing",
									Category = "Motion",
									Options = { "Linear", "Quad", "Quart" },
									Get = easing,
									Set = easing,
								},
								{ Name = "Offset", Category = "Motion", Get = offset, Set = offset },
								{ Name = "AnchorPoint", Category = "Motion", Get = anchor, Set = anchor },
								{ Name = "Size", Category = "Motion", Get = size, Set = size },
								{
									Name = "Heights",
									Category = "Motion",
									Get = function()
										return heights()[1]
									end,
									Set = function(height: number)
										heights({ height, height })
									end,
									IsMixed = function()
										return heights()[1] ~= heights()[2]
									end,
									Update = function(change: (height: number) -> number)
										heights({ change(heights()[1]), change(heights()[2]) })
									end,
								},
								{
									Name = "Target",
									Category = "Motion",
									ClassName = "BasePart",
									Get = target,
									Set = target,
								},
								{ Name = "Color", Category = "Look", Get = color, Set = color },
								{ Name = "Gradient", Category = "Look", Get = gradient, Set = gradient },
								{ Name = "Fade", Category = "Look", Get = fade, Set = fade },
								{ Name = "Material", Category = "Look", Get = material, Set = material },
							} :: any,
						}),
					} :: any
				)
			end
		)
	end,
})
