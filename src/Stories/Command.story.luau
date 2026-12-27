const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Button = require("@components/Button")
const Command = require("@components/Command")
const Label = require("@components/Label")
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
				local open = fluid.source(false)
				local last = fluid.source("Nothing yet")

				return Stack(
					140,
					{
						Button({
							LayoutOrder = 1,
							Text = "Open palette",
							Disabled = disabled,
							Activated = function()
								open(true)
							end,
						}),
						Label({ LayoutOrder = 2, Text = last, TextColor = "Muted" }),
						Command({
							Open = open,
							Activated = last,
							Dismissed = function()
								open(false)
							end,
							Options = {
								{
									Value = "NewScript",
									Text = "New script",
									Icon = "square-code",
									Group = "Create",
									Shortcut = "Ctrl+N",
								},
								{ Value = "NewModule", Text = "New module", Icon = "cube", Group = "Create" },
								{
									Value = "Find",
									Text = "Find in files",
									Icon = "magnifying-glass",
									Group = "Edit",
									Shortcut = "Ctrl+Shift+F",
								},
								{
									Value = "Delete",
									Text = "Delete selection",
									Icon = "trash-can",
									Group = "Edit",
									Shortcut = "Del",
								},
								{ Value = "Settings", Text = "Open settings", Icon = "gear", Group = "Window" },
							},
						}),
					}
				)
			end
		)
	end,
})
