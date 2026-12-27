const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Combobox = require("@components/Combobox")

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
				local service = fluid.source("ReplicatedStorage")
				return Stack(
					220,
					{
						Combobox({
							Value = service,
							Placeholder = "Pick a service",
							Disabled = disabled,
							Changed = service,
							Options = {
								"Workspace",
								"Players",
								"Lighting",
								"ReplicatedFirst",
								"ReplicatedStorage",
								"ServerScriptService",
								"ServerStorage",
								"StarterGui",
								"StarterPack",
								"StarterPlayer",
								"SoundService",
								"TextChatService",
							},
						}),
					}
				)
			end
		)
	end,
})
