const fluid = require("@pkg/fluid")

const useKeys = require("@hooks/useKeys")
const getTypedKey = require("@utils/getTypedKey")
const overlayStack = require("@utils/overlayStack")
const textFocus = require("@utils/textFocus")

--[=[
	@class useShortcuts
]=]

local function getName(key: Enum.KeyCode, input: InputObject): string
	const parts: { string } = {}

	if input:IsModifierKeyDown(Enum.ModifierKey.Ctrl) or input:IsModifierKeyDown(Enum.ModifierKey.Meta) then
		table.insert(parts, "Ctrl")
	end

	if input:IsModifierKeyDown(Enum.ModifierKey.Alt) then
		table.insert(parts, "Alt")
	end

	if input:IsModifierKeyDown(Enum.ModifierKey.Shift) then
		table.insert(parts, "Shift")
	end

	const typed = getTypedKey(key, true)
	table.insert(parts, if typed and string.match(typed, "^%a$") then typed else key.Name)

	return table.concat(parts, "+")
end

--[=[
	@within useShortcuts

	Runs a function for each key combination, such as `Ctrl+Shift+V` or `Delete`. The
	modifiers go in the order Ctrl, Alt, Shift, and Cmd counts as Ctrl. A letter is the one
	written on the key, whatever the keyboard. Nothing runs while somebody types in a
	field, or while a menu or a dialog is open.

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

	@param shortcuts { [string]: () -> () }
	@return { fluid.Action }
]=]
local function useShortcuts(shortcuts: { [string]: () -> () }): { fluid.Action }
	local object: Instance? = nil

	return {
		fluid.action(function(instance: Instance)
			object = instance
		end),
		useKeys(function(key, input)
			const run = shortcuts[getName(key, input)]
			if not run or not object or textFocus.isBusy() then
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
