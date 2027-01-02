const getTypedKey = require("@utils/getTypedKey")

--[=[
	@class getShortcut
]=]

const MODIFIERS: { [Enum.KeyCode]: true } = {
	[Enum.KeyCode.LeftControl] = true,
	[Enum.KeyCode.RightControl] = true,
	[Enum.KeyCode.LeftAlt] = true,
	[Enum.KeyCode.RightAlt] = true,
	[Enum.KeyCode.LeftShift] = true,
	[Enum.KeyCode.RightShift] = true,
	[Enum.KeyCode.LeftMeta] = true,
	[Enum.KeyCode.RightMeta] = true,
	[Enum.KeyCode.LeftSuper] = true,
	[Enum.KeyCode.RightSuper] = true,
}

--[=[
	@within getShortcut

	The name of a key combination, such as `Ctrl+Shift+V` or `Delete`, or `nil` while only
	modifiers are held. They go in the order Ctrl, Alt, Shift, and Cmd counts as Ctrl. A
	letter is the one written on the key, whatever the keyboard.

	@param key Enum.KeyCode
	@param input InputObject
	@return string?
]=]
local function getShortcut(key: Enum.KeyCode, input: InputObject): string?
	if MODIFIERS[key] or key == Enum.KeyCode.Unknown then
		return nil
	end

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

return getShortcut
