const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const ToggleButton = require("@components/ToggleButton")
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
				local snap = fluid.source(true)
				local search = fluid.source(false)
				local settings = fluid.source(false)

				return Stack(
					160,
					{
						ToggleButton({
							LayoutOrder = 1,
							Text = "Snap to grid",
							Value = snap,
							Disabled = disabled,
							Activated = snap,
						}),
						ToggleButton({
							LayoutOrder = 2,
							Icon = "magnifying-glass",
							Text = "Search in files",
							Value = search,
							Disabled = disabled,
							Activated = search,
						}),
						ToggleButton({
							LayoutOrder = 3,
							Icon = "gear",
							Value = settings,
							Disabled = disabled,
							Activated = settings,
						}),
					}
				)
			end
		)
	end,
})
