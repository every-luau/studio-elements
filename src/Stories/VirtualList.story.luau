const liquid = require("@pkg/liquid")

const Card = require("@components/Card")
const Label = require("@components/Label")
const VirtualList = require("@components/VirtualList")
const previewStory = require("@utils/previewStory")

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local items = {}
				for index = 1, 10000 do
					items[index] = `Item {index}`
				end

				return Card(
					{
						Size = UDim2.fromOffset(280, 320),
						AutomaticSize = Enum.AutomaticSize.None,
						VirtualList(
							{
								Items = items,
								Render = function(getItem)
									return Label({
										Position = UDim2.fromOffset(8, 0),
										Size = UDim2.new(1, -8, 1, 0),
										AutomaticSize = Enum.AutomaticSize.None,
										TextXAlignment = Enum.TextXAlignment.Left,
										Text = function()
											return getItem() or ""
										end,
									})
								end,
							} :: any
						),
					} :: any
				)
			end
		)
	end,
})
