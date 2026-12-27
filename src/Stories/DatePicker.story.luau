const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Calendar = require("@components/Calendar")
const DatePicker = require("@components/DatePicker")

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
				local release = fluid.source({ Year = 2026, Month = 12, Day = 24 } :: Calendar.Date)
				return Stack(
					198,
					{
						DatePicker({ LayoutOrder = 1, Value = release, Disabled = disabled, Changed = release }),
					}
				)
			end
		)
	end,
})
