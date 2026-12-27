const charm = require("@pkg/charm")
const fluid = require("@pkg/fluid")

--[=[
	@class CommonProps
]=]

--[=[
	@within CommonProps

	Any `CommonProps` field typed as `UsedAs<T>` may be passed as a plain
	`T`, a Fluid reactive getter, or a Charm atom - see `Utils.resolveProp`,
	which bridges an atom onto Fluid's own reactive graph so it still
	updates the instance.
]=]
export type UsedAs<T> = fluid.UsedAs<T> | charm.Atom<T>

--[=[
	@interface CommonProps
	@within CommonProps
	.Name string?
	.Size UsedAs<UDim2>?
	.Position UsedAs<UDim2>?
	.AnchorPoint UsedAs<Vector2>?
	.LayoutOrder UsedAs<number>?
	.Visible UsedAs<boolean>?
	.ZIndex UsedAs<number>?

	Prop surface shared by every public component in this library, so
	callers get the same handful of layout knobs (plus children/actions)
	everywhere instead of each component redeclaring them.
]=]
export type CommonProps = {
	Name: string?,
	Size: UsedAs<UDim2>?,
	Position: UsedAs<UDim2>?,
	AnchorPoint: UsedAs<Vector2>?,
	LayoutOrder: UsedAs<number>?,
	Visible: UsedAs<boolean>?,
	ZIndex: UsedAs<number>?,
	[number]: any,
}

return nil
