const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const CopyButton = require("@components/CopyButton")
const Input = require("@components/Input")
const PasteButton = require("@components/PasteButton")
const previewStory = require("@utils/previewStory")

const create = fluid.create

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local text = fluid.source("Copy me")
				return create("Frame")({
					Name = "Row",
					Size = UDim2.fromOffset(240, 24),
					BackgroundTransparency = 1,
					create("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 4),
					}),
					Input({
						LayoutOrder = 1,
						Size = UDim2.fromOffset(180, 24),
						Value = text,
						Changed = text,
					}),
					CopyButton({ LayoutOrder = 2, Value = text }),
					PasteButton({ LayoutOrder = 3, Pasted = text }),
				})
			end
		)
	end,
})
