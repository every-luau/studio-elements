local Fluid = require("@pkg/fluid")

--[=[
	@class useToggle
]=]

--[=[
	@within useToggle

	Minimal boolean state helper shared by Switch, Bool, and Section.

	@param initial boolean?
	@return Fluid.Source<boolean>
	@return () -> ()
]=]
local function useToggle(initial: boolean?): (Fluid.Source<boolean>, () -> ())
	local value = Fluid.source(initial == true)

	local function toggle()
		value(not value())
	end

	return value, toggle
end

return useToggle
