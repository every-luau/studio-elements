const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")

--[=[
	@class useFieldStyle
]=]

--[=[
	@interface FieldState
	@within useFieldStyle
	.Hovering () -> boolean
	.Focused () -> boolean
	.Disabled () -> boolean
	.Invalid (() -> boolean)?
	.Bare (() -> boolean)?
]=]
export type FieldState = {
	Hovering: () -> boolean,
	Focused: () -> boolean,
	Disabled: () -> boolean,
	Invalid: (() -> boolean)?,
	Bare: (() -> boolean)?,
}

--[=[
	@interface FieldStyle
	@within useFieldStyle
	.Fill () -> Color3
	.FillTransparency () -> number
	.Border () -> Color3
	.BorderTransparency () -> number
]=]
export type FieldStyle = {
	Fill: () -> Color3,
	FillTransparency: () -> number,
	Border: () -> Color3,
	BorderTransparency: () -> number,
}

const DISABLED_TRANSPARENCY = 0.5

--[=[
	@within useFieldStyle

	The animated fill and border shared by everything you type or pick a value
	in, so that a text box, a dropdown and a date all react the same way. A bare
	field shows neither until it is focused, for one that sits in the value cell
	of a `Property`.

	@param palette () -> Theme.Palette
	@param state FieldState
	@return FieldStyle
]=]
local function useFieldStyle(palette: () -> Theme.Palette, state: FieldState): FieldStyle
	local function isBare(): boolean
		return state.Bare ~= nil and state.Bare()
	end

	local function isHovered(): boolean
		return state.Hovering() and not state.Disabled()
	end

	local fill = useAnimation(function()
		return if isHovered() and not state.Focused() then palette().RowHover else palette().Background
	end)

	local fillTransparency = useAnimation(function()
		if isBare() then
			return 1
		end

		return if state.Disabled() then DISABLED_TRANSPARENCY else 0
	end)

	local border = useAnimation(function()
		if state.Invalid and state.Invalid() then
			return palette().Error
		end

		return if state.Focused() then palette().Selected else palette().Border
	end)

	local borderTransparency = useAnimation(function()
		if isBare() then
			return 1
		end

		return if state.Disabled() then DISABLED_TRANSPARENCY else 0
	end)

	return {
		Fill = fill,
		FillTransparency = fillTransparency,
		Border = border,
		BorderTransparency = borderTransparency,
	}
end

return useFieldStyle
