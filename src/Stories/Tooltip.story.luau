const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Button = require("@components/Button")
const Tooltip = require("@components/Tooltip")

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
				return Stack(
					120,
					{
						Button({
							LayoutOrder = 1,
							Text = "Hover me",
							Disabled = disabled,
							Tooltip({ Text = "Save the place", Shortcut = "Ctrl+S" }),
						}),
						Button({
							LayoutOrder = 2,
							Text = "Right side",
							Disabled = disabled,
							Tooltip({
								Text = "Tooltips move to the other side when there is no room for them.",
								Side = "Right",
							}),
						}),
					}
				)
			end
		)
	end,
})
