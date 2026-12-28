const resolveIcon = require("@utils/resolveIcon")

--[=[
	@class normalizeOptions
]=]

--[=[
	@interface Option
	@within normalizeOptions
	.Value any
	.Text string
	.Description string?
	.Icon resolveIcon.IconLike?
	.Group string?
	.Shortcut string?
	.Disabled boolean?
	.Options ({ OptionLike } | () -> { OptionLike })?

	`Options` are the rows of a submenu, for `ContextMenu`.
]=]
export type Option = {
	Value: any,
	Text: string,
	Description: string?,
	Icon: resolveIcon.IconLike?,
	Group: string?,
	Shortcut: string?,
	Disabled: boolean?,
	Options: any?,
}

export type OptionLike = string | {
	Value: any,
	Text: string?,
	Description: string?,
	Icon: resolveIcon.IconLike?,
	Group: string?,
	Shortcut: string?,
	Disabled: boolean?,
	Options: any?,
}

--[=[
	@within normalizeOptions

	Turns the shorthand of a list of choices, where a string is both the value
	and the text, into full options.

	@param options { OptionLike }
	@return { Option }
]=]
local function normalizeOptions(options: { OptionLike }): { Option }
	local result: { Option } = {}
	for _, option in options do
		if type(option) == "string" then
			table.insert(result, { Value = option, Text = option })
			continue
		end

		local copy: any = table.clone(option)
		if copy.Value == nil then
			copy.Value = copy.Text
		end

		copy.Text = copy.Text or tostring(copy.Value)
		table.insert(result, copy)
	end

	return result
end

return normalizeOptions
