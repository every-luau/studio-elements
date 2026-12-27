const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const RadioGroup = require("@components/RadioGroup")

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
				local style = fluid.source("Relative")
				local quote = fluid.source("Double")

				return Stack(
					240,
					{
						RadioGroup({
							LayoutOrder = 1,
							Value = style,
							Disabled = disabled,
							Changed = style,
							Options = {
								{ Value = "Relative", Text = "Relative paths", Description = "script.Parent.Module" },
								{
									Value = "Absolute",
									Text = "Absolute paths",
									Description = "game.ReplicatedStorage.Module",
								},
								{
									Value = "Alias",
									Text = "Aliases",
									Description = "Not available yet",
									Disabled = true,
								},
							},
						}),
						RadioGroup({
							LayoutOrder = 2,
							Orientation = "Horizontal",
							Value = quote,
							Disabled = disabled,
							Changed = quote,
							Options = { "Double", "Single", "Backtick" },
						}),
					}
				)
			end
		)
	end,
})
