const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Button = require("@components/Button")
const Label = require("@components/Label")
const Sheet = require("@components/Sheet")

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
				local full = fluid.source(false)
				local narrow = fluid.source(false)

				local function page()
					return Label({
						Size = UDim2.fromScale(1, 1),
						AutomaticSize = Enum.AutomaticSize.None,
						Text = "Click the top bar to go back",
						TextColor = "Muted",
					})
				end

				return Stack(
					140,
					{
						Button({
							LayoutOrder = 1,
							Text = "Open page",
							Disabled = disabled,
							Activated = function()
								full(true)
							end,
						}),
						Button({
							LayoutOrder = 2,
							Text = "Open side panel",
							Disabled = disabled,
							Activated = function()
								narrow(true)
							end,
						}),
						Sheet({
							Open = full,
							Title = "Custom Snippets",
							Count = function()
								return "12"
							end,
							Dismissed = function()
								full(false)
							end,
							Render = page,
						}),
						Sheet({
							Open = narrow,
							Title = "Outline",
							Side = "Left",
							Width = 220,
							Dismissed = function()
								narrow(false)
							end,
							Render = page,
						}),
					}
				)
			end
		)
	end,
})
