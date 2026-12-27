const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const ColorPanel = require("@components/ColorPanel")

const previewStory = require("@utils/previewStory")

const create = fluid.create

local function Stack(width: number, children: { any }): Frame
	return create("Frame")({
		Name = "Stack",
		Size = UDim2.fromOffset(width, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		create("UIListLayout")({
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 12),
		}),
		children,
	})
end

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local color = fluid.source(Color3.fromRGB(71, 129, 255))
				return Stack(
					220,
					{
						ColorPanel({ Value = color, Changed = color }),
					}
				)
			end
		)
	end,
})
