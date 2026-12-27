const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Button = require("@components/Button")
const Dialog = require("@components/Dialog")
const Input = require("@components/Input")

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
				local confirming = fluid.source(false)
				local renaming = fluid.source(false)
				local name = fluid.source("Baseplate")

				return Stack(
					120,
					{
						Button({
							LayoutOrder = 1,
							Text = "Delete...",
							Disabled = disabled,
							Activated = function()
								confirming(true)
							end,
						}),
						Button({
							LayoutOrder = 2,
							Text = "Rename...",
							Disabled = disabled,
							Activated = function()
								renaming(true)
							end,
						}),
						Dialog({
							Open = confirming,
							Title = "Delete the snippet?",
							Description = "It will be gone from every place that uses it. This cannot be undone.",
							Dismissed = function()
								confirming(false)
							end,
							Actions = { { Text = "Cancel" }, { Text = "Delete", Variant = "Danger" } },
						}),
						Dialog({
							Open = renaming,
							Title = "Rename",
							Dismissed = function()
								renaming(false)
							end,
							Render = function()
								return Input({ Value = name, Changed = name })
							end,
							Actions = { { Text = "Cancel" }, { Text = "Rename", Variant = "Primary" } },
						}),
					}
				)
			end
		)
	end,
})
