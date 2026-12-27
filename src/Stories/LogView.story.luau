const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const Button = require("@components/Button")
const LogView = require("@components/LogView")
const previewStory = require("@utils/previewStory")

const create = fluid.create

local function samples(): { LogView.Message }
	local now = os.time()
	return {
		{ Kind = "Output", Text = "Server started", Time = now },
		{ Kind = "Command", Text = "workspace.Baseplate.Transparency = 0.5", Time = now + 0.05 },
		{ Kind = "Info", Text = "Loaded 12 modules in 34 ms", Time = now + 0.12 },
		{ Kind = "Output", Text = "Waiting for players", Time = now + 0.5, Count = 6 },
		{ Kind = "Warning", Text = "Infinite yield possible on 'Workspace:WaitForChild(\"Map\")'", Time = now + 5.2 },
		{
			Kind = "Error",
			Text = "ServerScriptService.Round:42: attempt to index nil with 'Position'",
			Stack = { "Script 'ServerScriptService.Round', Line 42" },
			Time = now + 6.7,
		},
	}
end

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local messages = fluid.source(samples())
				local selected = fluid.source(nil :: LogView.Message?)

				return create("Frame")({
					Size = UDim2.fromOffset(460, 300),
					BackgroundTransparency = 1,
					LogView(
						{
							Size = UDim2.new(1, 0, 1, -40),
							Messages = messages,
							Selected = selected,
							Activated = selected,
						} :: any
					),
					Button(
						{
							AnchorPoint = Vector2.new(0, 1),
							Position = UDim2.fromScale(0, 1),
							Text = "Add a message",
							Activated = function()
								local nextMessages = table.clone(messages())
								table.insert(
									nextMessages,
									{ Kind = "Output", Text = `Message {#nextMessages + 1}`, Time = os.time() }
								)

								messages(nextMessages)
							end,
						} :: any
					),
				})
			end
		)
	end,
})
