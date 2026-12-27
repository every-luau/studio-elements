const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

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
				local name = fluid.source("Baseplate")
				local query = fluid.source("")
				local hex = fluid.source("FF8800")

				return Stack(
					240,
					{
						Input({
							LayoutOrder = 1,
							Value = name,
							Placeholder = "Name",
							Disabled = disabled,
							Changed = name,
						}),
						Input({
							LayoutOrder = 2,
							Icon = "magnifying-glass",
							Placeholder = "Search anything here...",
							Clearable = true,
							Value = query,
							Disabled = disabled,
							Changed = query,
						}),
						Input({
							LayoutOrder = 3,
							Mono = true,
							SelectOnFocus = true,
							Value = hex,
							Disabled = disabled,
							Validate = function(text: string)
								return string.match(text, "^%x%x%x%x%x%x$") ~= nil
							end,
							Committed = hex,
						}),
						Input({ LayoutOrder = 4, Value = "Already taken", Invalid = true, Disabled = disabled }),
					}
				)
			end
		)
	end,
})
