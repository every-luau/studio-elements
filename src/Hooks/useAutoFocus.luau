const fluid = require("@pkg/fluid")

--[=[
	@class useAutoFocus
]=]

const ATTEMPTS = 10

--[=[
	@within useAutoFocus

	Gives the focus to a text box each time `active` turns on, and takes it back when
	it turns off. Studio refuses the focus to a box that is not on screen yet, so it
	tries again for a few frames.

	@param active () -> boolean
	@param getBox () -> TextBox?
]=]
local function useAutoFocus(active: () -> boolean, getBox: () -> TextBox?)
	fluid.effect(function()
		if not active() then
			local box = getBox()
			if box then
				box:ReleaseFocus()
			end

			return
		end

		local thread = task.defer(function()
			for _ = 1, ATTEMPTS do
				local box = getBox()
				if box then
					box:CaptureFocus()

					if box:IsFocused() then
						return
					end
				end

				task.wait()
			end
		end)

		fluid.cleanup(function()
			if coroutine.status(thread) == "suspended" then
				task.cancel(thread)
			end
		end)
	end)
end

return useAutoFocus
