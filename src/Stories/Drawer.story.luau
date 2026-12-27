const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Button = require("@components/Button")
const Drawer = require("@components/Drawer")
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
				local modal = fluid.source(false)
				local info = fluid.source(false)

				local function description()
					return Label({
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Text = "Suggests every module of the game while you type, and writes the require for you.",
						TextColor = "Muted",
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Left,
					})
				end

				return Stack(
					140,
					{
						Button({
							LayoutOrder = 1,
							Text = "Open drawer",
							Disabled = disabled,
							Activated = function()
								modal(true)
							end,
						}),
						Button({
							LayoutOrder = 2,
							Text = "Explain setting",
							Disabled = disabled,
							Activated = function()
								info(not info())
							end,
						}),
						Drawer({
							Open = modal,
							Title = "Modules autocomplete",
							Dismissed = function()
								modal(false)
							end,
							Render = description,
						}),
						Drawer({
							Open = info,
							Title = "Modules autocomplete",
							Icon = "circle-i",
							Modal = false,
							Dismissed = function()
								info(false)
							end,
							Render = description,
						}),
					}
				)
			end
		)
	end,
})
