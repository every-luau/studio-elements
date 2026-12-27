--[=[
	@class Backdrop

	The black veil under a dialog, a sheet or a drawer. It darkens with the
	overlay it belongs to, blocks what is behind, and reports clicks.
]=]

const fluid = require("@pkg/fluid")

const create = fluid.create

--[=[
	@interface Props
	@within Backdrop
	.Alpha () -> number
	.Opacity number
	.Activated (() -> ())?
]=]
export type Props = {
	Alpha: () -> number,
	Opacity: number,
	Activated: (() -> ())?,
}

--[=[
	@within Backdrop

	@param props Backdrop.Props
	@return TextButton
]=]
local function Backdrop(props: Props)
	return create("TextButton")({
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(),
		BackgroundTransparency = function()
			return 1 - props.Opacity * math.clamp(props.Alpha(), 0, 1)
		end,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Activated = function()
			if props.Activated then
				props.Activated()
			end
		end,
	})
end

return Backdrop
