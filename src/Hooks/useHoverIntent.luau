const fluid = require("@pkg/fluid")

--[=[
	@class useHoverIntent
]=]

--[=[
	@within useHoverIntent

	Becomes true once the pointer has rested on `target` for `openDelay` seconds,
	and false `closeDelay` seconds after it left. `hold` keeps it true, for a
	card the pointer has moved into.

	@param target () -> GuiObject?
	@param openDelay number
	@param closeDelay number
	@param hold (() -> boolean)?
	@return () -> boolean
]=]
local function useHoverIntent(target: () -> GuiObject?, openDelay: number, closeDelay: number, hold: (() -> boolean)?): () -> boolean
	local hovering = fluid.source(false)
	local open = fluid.source(false)
	local pending: thread? = nil

	local function cancel()
		if pending then
			task.cancel(pending)
			pending = nil
		end
	end

	fluid.effect(function()
		local object = target()
		if not object then
			hovering(false)
			return
		end

		fluid.cleanup(
			object.MouseEnter:Connect(function()
				hovering(true)
			end)
		)

		fluid.cleanup(
			object.MouseLeave:Connect(function()
				hovering(false)
			end)
		)
	end)

	fluid.effect(function()
		local wanted = hovering() or (hold ~= nil and hold())
		cancel()

		pending = task.delay(
			if wanted then openDelay else closeDelay,
			function()
				pending = nil
				open(wanted)
			end
		)
	end)

	fluid.cleanup(cancel)

	return open
end

return useHoverIntent
