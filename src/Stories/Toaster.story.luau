const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const Button = require("@components/Button")
const Toaster = require("@components/Toaster")
const useToasts = require("@hooks/useToasts")
const previewStory = require("@utils/previewStory")

const create = fluid.create

const SAMPLES: { useToasts.ToastOptions } = {
	{ Text = "Copied to the clipboard" },
	{ Kind = "Success", Title = "Exported", Text = "12 modules written to ReplicatedStorage" },
	{ Kind = "Warning", Title = "Large selection", Text = "Changing 2,000 instances can take a few seconds" },
	{ Kind = "Error", Title = "Could not save", Text = "The place is not published yet", Duration = 0 },
}

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local toasts = useToasts()
				local buttons = {}

				for index, sample in SAMPLES do
					table.insert(
						buttons,
						Button({
							LayoutOrder = index,
							Text = sample.Kind or "Info",
							Activated = function()
								toasts.Show(sample)
							end,
						})
					)
				end

				return create("Frame")({
					Name = "Stack",
					AutomaticSize = Enum.AutomaticSize.XY,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 8),
					}),
					Toaster({ Toasts = toasts }),
					buttons,
					Button({
						LayoutOrder = #SAMPLES + 1,
						Text = "With an action",
						Activated = function()
							toasts.Show({
								Text = "Snippet deleted",
								Action = {
									Text = "Undo",
									Activated = function()
										toasts.Show({ Kind = "Success", Text = "Snippet restored" })
									end,
								},
							})
						end,
					}),
				})
			end
		)
	end,
})
