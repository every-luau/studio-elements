const Selection = game:GetService("Selection")

--[=[
	@class pickInstance

	Takes the next instance selected in Studio. The selection is emptied while it
	waits, so that any instance can be picked, and put back afterwards.
	`isActive` tells who follows the selection to ignore what happens in between, so a panel that follows the
	selection does not change under the picker.
]=]

local cancelCurrent: (() -> ())? = nil

const pickInstance = {}

--[=[
	@within pickInstance

	`accept` can refuse an instance, and the wait goes on. Starting another pick
	cancels this one. `finished` gets `nil` when it was cancelled.

	@param accept (instance: Instance) -> boolean
	@param finished (instance: Instance?) -> ()
	@return () -> () -- cancels
]=]
function pickInstance.start(accept: (instance: Instance) -> boolean, finished: (instance: Instance?) -> ()): () -> ()
	if cancelCurrent then
		cancelCurrent()
	end

	local previous = Selection:Get()
	local connection: RBXScriptConnection? = nil

	local function finish(instance: Instance?)
		if not connection then
			return
		end

		connection:Disconnect()
		connection = nil
		cancelCurrent = nil

		Selection:Set(previous)
		finished(instance)
	end

	local function cancel()
		finish(nil)
	end

	cancelCurrent = cancel

	connection = Selection.SelectionChanged:Connect(function()
		local instance = Selection:Get()[1]
		if instance and accept(instance) then
			finish(instance)
		end
	end)

	Selection:Set({})

	return cancel
end

--[=[
	@within pickInstance

	@return boolean
]=]
function pickInstance.isActive(): boolean
	return cancelCurrent ~= nil
end

return table.freeze(pickInstance)
