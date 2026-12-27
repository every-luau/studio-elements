const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Button = require("@components/Button")
const previewStory = require("@utils/previewStory")

const create = fluid.create

const ICON = "rbxassetid://18786011824"
const ICON_RECT_OFFSET = Vector2.new(1000, 0)
const ICON_RECT_SIZE = Vector2.new(16, 16)

const EXAMPLES = {
	{ name = "IconOnly", icon = true },
	{ name = "Text", text = "Example Text" },
	{ name = "LongerText", text = "Example Longer Text" },
	{ name = "TwoLines", text = "Example Text\nover two lines" },
	{ name = "TextWithIcon", text = "Example Text with Icon", icon = true },
	{ name = "ThreeLinesWithIcon", text = "Example Text\nover three lines\nwith Icon", icon = true },
	{ name = "StudioIcon", text = "Icon by Name", glyph = "star-filled" },
	{ name = "WithArrow", text = "Example Text", arrow = true },
	{ name = "WithDescription", text = "Example Text", description = "With a description below" },
	{
		name = "Everything",
		text = "Example Text",
		description = "Icon, description, and arrow together",
		icon = true,
		arrow = true,
	},
}

return liquid.createFluidStory({
	controls = {
		Disabled = uiLabs.Boolean(false),
		PressAnimation = uiLabs.Boolean(true),
	},
	render = function(props)
		return previewStory(
			nil,
			function()
				return create("Frame")({
					Size = UDim2.fromOffset(0, 0),
					AutomaticSize = Enum.AutomaticSize.XY,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 8),
					}),
					liquid.forValues(
						EXAMPLES,
						function(example)
							return Button({
								Name = example.name,
								Text = example.text,
								Description = example.description,
								Icon = if example.icon then ICON else example.glyph,
								IconRectOffset = if example.icon then ICON_RECT_OFFSET else nil,
								IconRectSize = if example.icon then ICON_RECT_SIZE else nil,
								Arrow = example.arrow,
								Disabled = props.controls.Disabled,
								PressAnimation = props.controls.PressAnimation,
								Activated = function()
									print(`{example.name} activated`)
								end,
							})
						end
					),
				})
			end
		)
	end,
})
