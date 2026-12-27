const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const Alert = require("@components/Alert")
const Header = require("@components/Header")
const IconButton = require("@components/IconButton")
const Text = require("@components/Text")
const previewStory = require("@utils/previewStory")

const create = fluid.create

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				return create("Frame")({
					Name = "Page",
					Size = UDim2.fromOffset(320, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 10),
					}),
					Header({
						LayoutOrder = 1,
						Text = "Export",
						Description = "Choose what goes in the file.",
						Icon = "gear",
						Trailing = IconButton({ Icon = "x", Tooltip = "Close" } :: any),
					}),
					Header({ LayoutOrder = 2, Level = 2, Text = "Format", Description = "The file Blender will open." }),
					Text({
						LayoutOrder = 3,
						Text = "Each model is saved on its own, with its materials and its colors.",
					}),
					Header({ LayoutOrder = 4, Level = 3, Text = "Animations" }),
					Text({ LayoutOrder = 5, Variant = "Muted", Text = "Only the ones that play in the game." }),
					Text({ LayoutOrder = 6, Variant = "Quote", Text = "Long animations make the file much bigger." }),
					Text({ LayoutOrder = 7, Variant = "Code", Text = "workspace.House.Door" }),
					Text({ LayoutOrder = 8, Variant = "Caption", Text = "Last export: yesterday" }),
					Alert({ LayoutOrder = 9, Text = "Hold Shift to export everything" }),
					Alert({ LayoutOrder = 10, Variant = "Success", Text = "Exported 12 models" }),
					Alert({
						LayoutOrder = 11,
						Variant = "Warning",
						Text = "Nothing is selected",
						Description = "Select a model in the Explorer first.",
						Dismissed = function()
						end,
					}),
					Alert({ LayoutOrder = 12, Variant = "Error", Text = "The file could not be saved" }),
				})
			end
		)
	end,
})
