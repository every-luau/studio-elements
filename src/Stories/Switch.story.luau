const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Switch = require("@components/Switch")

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
	controls = {
		Disabled = uiLabs.Boolean(false),
	},
	render = function(props)
		local function disabled(): boolean
			return fluid.read(props.controls.Disabled) == true
		end

		return previewStory(
			nil,
			function()
				local first = fluid.source(true)
				local second = fluid.source(false)

				return Stack(
					60,
					{
						Switch({ LayoutOrder = 1, Value = first, Disabled = disabled, Activated = first }),
						Switch({ LayoutOrder = 2, Value = second, Disabled = disabled, Activated = second }),
					}
				)
			end
		)
	end,
})
