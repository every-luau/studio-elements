const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Dropdown = require("@components/Dropdown")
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
				local quote = fluid.source("Double")
				local action = fluid.source(nil :: string?)

				return Stack(
					220,
					{
						Dropdown({
							LayoutOrder = 1,
							Value = quote,
							Options = { "Double", "Single", "Backtick" },
							Disabled = disabled,
							Changed = quote,
						}),
						Dropdown({
							LayoutOrder = 2,
							Value = action,
							Placeholder = "Pick an action",
							Disabled = disabled,
							Changed = action,
							Options = {
								{ Value = "New", Text = "New", Icon = "plus-large", Group = "Edit" },
								{ Value = "Delete", Text = "Delete", Icon = "trash-can", Group = "Edit" },
								{ Value = "Settings", Text = "Settings", Icon = "gear", Group = "Window" },
								{
									Value = "About",
									Text = "About",
									Icon = "circle-i",
									Group = "Window",
									Disabled = true,
								},
							},
						}),
					}
				)
			end
		)
	end,
})
