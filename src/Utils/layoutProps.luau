const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")

const resolveProp = require("@utils/resolveProp")

--[=[
	@class layoutProps
]=]

--[=[
	@within layoutProps

	The instance properties behind `CommonProps`, ready to be dropped as a child
	of `fluid.create`, which spreads nested tables.

	```lua
	create("Frame")({
		layoutProps(props, "Badge", UDim2.fromOffset(40, 18)),
		BorderSizePixel = 0,
	})
	```

	@param props CommonProps.CommonProps
	@param name string
	@param size fluid.UsedAs<UDim2>?
	@return { [string]: any }
]=]
local function layoutProps(props: CommonProps.CommonProps, name: string, size: fluid.UsedAs<UDim2>?): { [any]: any }
	return {
		Name = props.Name or name,
		Size = resolveProp(props.Size) or size,
		Position = resolveProp(props.Position),
		AnchorPoint = resolveProp(props.AnchorPoint),
		LayoutOrder = resolveProp(props.LayoutOrder),
		Visible = resolveProp(props.Visible),
		ZIndex = resolveProp(props.ZIndex),
	}
end

return layoutProps
