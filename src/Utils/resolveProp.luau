const charm = require("@pkg/charm")
const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

local function isAtom(value: unknown): boolean
	return type(value) == "function" and debug.info(value :: any, "n") == "atomOper"
end

--[=[
	@class resolveProp
]=]

--[=[
	@within resolveProp

	Bridges a `CommonProps.UsedAs<T>` value onto Fluid's reactive graph.

	Charm and Fluid each track their own dependents independently, so a Charm
	atom read from inside a Fluid property binding would only ever apply its
	initial value - it never marks the binding dirty on later changes. This
	detects that case and bridges it onto Fluid's graph via `liquid.useAtom`;
	anything else (a plain value or an existing Fluid getter) passes through
	untouched.

	@param value T | Charm.Atom<T> | Fluid.UsedAs<T>
	@return Fluid.UsedAs<T>
]=]
local function resolveProp<T>(value: charm.Atom<T> | fluid.UsedAs<T>): fluid.UsedAs<T>
	if isAtom(value) then
		return liquid.useAtom(value :: charm.Atom<T>)
	end

	return value :: fluid.UsedAs<T>
end

return resolveProp
