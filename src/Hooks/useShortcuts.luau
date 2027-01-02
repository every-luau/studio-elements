const fluid = require("@pkg/fluid")

const useKeys = require("@hooks/useKeys")
const getShortcut = require("@utils/getShortcut")
const overlayStack = require("@utils/overlayStack")
const textFocus = require("@utils/textFocus")

--[=[
	@class useShortcuts
]=]

--[=[
	@within useShortcuts

	Runs a function for each key combination, such as `Ctrl+Shift+V` or `Delete`, written
	like [getShortcut] does. Nothing runs while somebody types in a field, or while a menu
	or a dialog is open. For keys that can change, give a function that finds what to run.

	```lua
	Background({
		useShortcuts({
			["Ctrl+C"] = copy,
			["Ctrl+Shift+V"] = pasteInto,
		}),
	})
	```

	Attach it to something that fills the window: like `useKeys`, it only gets the keys
	pressed while the pointer is over it.

	@param shortcuts { [string]: () -> () } | (keys: string) -> (() -> ())?
	@return { fluid.Action }
]=]
local function useShortcuts(shortcuts: { [string]: () -> () } | (keys: string) -> (() -> ())?): { fluid.Action }
	local object: Instance? = nil

	return {
		fluid.action(function(instance: Instance)
			object = instance
		end),
		useKeys(function(key, input)
			const keys = getShortcut(key, input)
			if not keys or not object or textFocus.isBusy() then
				return
			end

			const run = if type(shortcuts) == "function" then shortcuts(keys) else shortcuts[keys]
			if not run then
				return
			end

			const isCovered = fluid.untrack(function()
				return overlayStack.isCovered(object :: any)
			end)

			if not isCovered then
				run()
			end
		end),
	}
end

return useShortcuts
