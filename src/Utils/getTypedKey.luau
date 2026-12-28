const UserInputService = game:GetService("UserInputService")

const FIRST_PRINTABLE = 33
const LAST_PRINTABLE = 126
const LETTERS = "^%a$"
const DIGITS = "^%d$"
const SIGNS = "^[%-%+%*/%(%)%.,=]$"

const DIGIT_KEYS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Zero] = "0",
	[Enum.KeyCode.One] = "1",
	[Enum.KeyCode.Two] = "2",
	[Enum.KeyCode.Three] = "3",
	[Enum.KeyCode.Four] = "4",
	[Enum.KeyCode.Five] = "5",
	[Enum.KeyCode.Six] = "6",
	[Enum.KeyCode.Seven] = "7",
	[Enum.KeyCode.Eight] = "8",
	[Enum.KeyCode.Nine] = "9",
}

const KEYPAD_KEYS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.KeypadZero] = "0",
	[Enum.KeyCode.KeypadOne] = "1",
	[Enum.KeyCode.KeypadTwo] = "2",
	[Enum.KeyCode.KeypadThree] = "3",
	[Enum.KeyCode.KeypadFour] = "4",
	[Enum.KeyCode.KeypadFive] = "5",
	[Enum.KeyCode.KeypadSix] = "6",
	[Enum.KeyCode.KeypadSeven] = "7",
	[Enum.KeyCode.KeypadEight] = "8",
	[Enum.KeyCode.KeypadNine] = "9",
	[Enum.KeyCode.KeypadPeriod] = ".",
	[Enum.KeyCode.KeypadDivide] = "/",
	[Enum.KeyCode.KeypadMultiply] = "*",
	[Enum.KeyCode.KeypadMinus] = "-",
	[Enum.KeyCode.KeypadPlus] = "+",
	[Enum.KeyCode.KeypadEquals] = "=",
}

--[=[
	@class getTypedKey
	@ignore
]=]

--[=[
	@within getTypedKey

	What a key writes, or `nil` for a key that writes nothing. A `KeyCode` is a place on
	the keyboard and not a character: the first key of the digits is `One` everywhere, and
	writes `&` on an AZERTY keyboard. For a number, this key gives `1` with or without Shift.

	@param key Enum.KeyCode
	@param isShifted boolean
	@param isNumber boolean? -- only what a number can start with
	@return string?
]=]
local function getTypedKey(key: Enum.KeyCode, isShifted: boolean, isNumber: boolean?): string?
	if KEYPAD_KEYS[key] then
		return KEYPAD_KEYS[key]
	end

	if key.Value < FIRST_PRINTABLE or key.Value > LAST_PRINTABLE then
		return nil
	end

	const digit = DIGIT_KEYS[key]
	const text = UserInputService:GetStringForKeyCode(key)

	if digit and (isShifted or isNumber) and not string.match(text, DIGITS) then
		return if isNumber and not isShifted and string.match(text, SIGNS) then text else digit
	end

	if isNumber then
		if isShifted and text == ";" then
			return "."
		end

		return if string.match(text, DIGITS) or string.match(text, SIGNS) then text else nil
	end

	if not string.match(text, LETTERS) then
		return text
	end

	return if isShifted then string.upper(text) else string.lower(text)
end

return getTypedKey
