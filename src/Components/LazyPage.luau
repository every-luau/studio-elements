--[=[
	@class LazyPage

	Frame whose content is only built the first time it is shown, then kept, so
	that a page nobody opens costs nothing and one you come back to has not lost
	its state. Used by `NavBar` and `Carousel`.
]=]

const fluid = require("@pkg/fluid")

const captureContexts = require("@utils/captureContexts")

const create = fluid.create

--[=[
	@interface Props
	@within LazyPage
	.Name string
	.Shown () -> boolean
	.Position (() -> UDim2)?
	.Render () -> any
]=]
export type Props = {
	Name: string,
	Shown: () -> boolean,
	Position: (() -> UDim2)?,
	Render: () -> any,
}

--[=[
	@within LazyPage

	@param props LazyPage.Props
	@return Frame
]=]
local function LazyPage(props: Props)
	local provide = captureContexts()
	local mounted = fluid.source(false)

	local page = create("Frame")({
		Name = props.Name,
		Position = props.Position,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Visible = props.Shown,
	})

	fluid.effect(function()
		if props.Shown() then
			mounted(true)
		end
	end)

	fluid.effect(function()
		if not mounted() then
			return
		end

		fluid.untrack(function()
			provide(function()
				local content = create("Frame")({
					Name = "Content",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Parent = page,
					props.Render(),
				})

				fluid.cleanup(content)
			end)
		end)
	end)

	return page
end

return LazyPage
