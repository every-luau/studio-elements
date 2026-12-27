const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const ContextMenu = require("@components/ContextMenu")
const Label = require("@components/Label")
const previewStory = require("@utils/previewStory")

const create = fluid.create

const OPTIONS = {
	{ Text = "Copy", Shortcut = "Ctrl+C", Icon = "two-stacked-squares" },
	{ Text = "Paste Into", Shortcut = "Ctrl+Shift+V", Icon = "clipboard-pencil", Disabled = true },
	{ Text = "Duplicate", Shortcut = "Ctrl+D", Icon = "stacked-squares-plus" },
	{ Text = "Rename", Shortcut = "F2", Icon = "pencil" },
	{ Text = "Group", Shortcut = "Ctrl+G", Icon = "folder" },
	{ Text = "Zoom to", Shortcut = "F", Icon = "frame-corners" },
	{ Text = "Delete", Shortcut = "Del", Icon = "trash-can" },
}

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local open = fluid.source(false)
				local point = fluid.source(Vector2.zero)
				local last = fluid.source("Right-click here")

				return create("TextButton")({
					Name = "Area",
					Size = UDim2.fromOffset(280, 200),
					BackgroundTransparency = 1,
					Text = "",
					MouseButton2Up = function(x: number, y: number)
						point(Vector2.new(x, y))
						open(true)
					end,
					Label({
						Size = UDim2.fromScale(1, 1),
						AutomaticSize = Enum.AutomaticSize.None,
						Text = last,
						TextColor = "Muted",
					}),
					ContextMenu({
						Open = open,
						Point = point,
						Options = OPTIONS,
						Activated = last,
						Dismissed = function()
							open(false)
						end,
					}),
				})
			end
		)
	end,
})
