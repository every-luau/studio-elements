const fluid = require("@pkg/fluid")

const forValues = require("@utils/forValues")

--[=[
	@class mountWhen
	@ignore
]=]

const NOTHING = {}
const ONCE = { "Content" }

--[=[
	@within mountWhen

	Builds something the first time `active` is true, then keeps it. A row that is
	never hovered does not pay for its buttons.

	@param active () -> boolean
	@param build () -> any
	@return () -> { any }
]=]
local function mountWhen(active: () -> boolean, build: () -> any): () -> { any }
	local built = fluid.source(fluid.untrack(active))

	if not fluid.untrack(built) then
		fluid.effect(function()
			if active() then
				built(true)
			end
		end)
	end

	return forValues(
		function()
			return if built() then ONCE else NOTHING
		end,
		build
	)
end

return mountWhen
