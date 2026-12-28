--[=[
	@class attributeTypes

	The types an attribute can have, with the value each one starts from.
]=]

--[=[
	@interface Definition
	@within attributeTypes
	.Name string
	.Type string
	.Choices { string }?
	.EnumType string?

	`Type` is one of `attributeTypes.Names`. "Custom enum" is a text that has to be
	one of `Choices`. "Instance" is read as an `InstanceHandle`. "Roblox enum" is an item of the enum named by `EnumType`.
]=]
export type Definition = {
	Name: string,
	Type: string,
	Choices: { string }?,
	EnumType: string?,
}

const CUSTOM_ENUM = "Custom enum"
const ROBLOX_ENUM = "Roblox enum"
const INSTANCE = "Instance"
const HANDLE = "InstanceHandle"
const MAX_LENGTH = 100

const DEFAULTS: { [string]: any } = {
	string = "",
	number = 0,
	boolean = false,
	Vector2 = Vector2.zero,
	Vector3 = Vector3.zero,
	UDim = UDim.new(),
	UDim2 = UDim2.new(),
	Color3 = Color3.new(1, 1, 1),
	BrickColor = BrickColor.new("Medium stone grey"),
	CFrame = CFrame.identity,
	NumberSequence = NumberSequence.new(1),
	ColorSequence = ColorSequence.new(Color3.new(1, 1, 1)),
}

const attributeTypes = {
	CustomEnum = CUSTOM_ENUM,
	RobloxEnum = ROBLOX_ENUM,
	Names = {
		"string",
		"number",
		"boolean",
		CUSTOM_ENUM,
		ROBLOX_ENUM,
		"Vector2",
		"Vector3",
		"UDim",
		"UDim2",
		"Color3",
		"BrickColor",
		"CFrame",
		"NumberSequence",
		"ColorSequence",
		INSTANCE,
	},
}

local function getItems(enumType: string?): { EnumItem }
	local ok, items = pcall(function()
		return (Enum :: any)[enumType or ""]:GetEnumItems()
	end)

	return if ok then items else {}
end

--[=[
	@within attributeTypes

	Why Roblox would refuse that name, or `nil` when it is fine.

	@param name string
	@return string?
]=]
function attributeTypes.getNameProblem(name: string): string?
	if name == "" then
		return "Give it a name"
	elseif #name > MAX_LENGTH then
		return `{MAX_LENGTH} characters at most`
	elseif string.find(name, "[^%w_%-%./]") then
		return "Only letters, digits and _ - . /"
	elseif string.sub(name, 1, 3) == "RBX" then
		return "RBX is kept for Roblox"
	end

	return nil
end

--[=[
	@within attributeTypes

	The value for an attribute of that definition: `value` when it already fits, what
	can be kept of it, or the value to start from.

	@param definition Definition
	@param value any
	@return any
]=]
function attributeTypes.convert(definition: Definition, value: any): any
	local kind = definition.Type
	if kind == CUSTOM_ENUM then
		local choices = definition.Choices or {}
		return if table.find(choices, value) then value else choices[1] or ""
	end

	if kind == ROBLOX_ENUM then
		local items = getItems(definition.EnumType)
		return if table.find(items, value) then value else items[1]
	end

	if typeof(value) == kind then
		return value
	elseif kind == "string" and value ~= nil then
		return if typeof(value) == "EnumItem" then value.Name else tostring(value)
	elseif kind == "number" then
		return tonumber(value) or DEFAULTS.number
	elseif kind == INSTANCE then
		return if typeof(value) == HANDLE then value:Get() or workspace else workspace
	elseif kind == "boolean" then
		return value == "true"
	end

	return DEFAULTS[kind]
end

--[=[
	@within attributeTypes

	The definition of an attribute that already exists.

	@param name string
	@param value any
	@param choices { string }?
	@return Definition
]=]
function attributeTypes.describe(name: string, value: any, choices: { string }?): Definition
	if typeof(value) == "EnumItem" then
		return { Name = name, Type = ROBLOX_ENUM, EnumType = tostring(value.EnumType) }
	elseif type(value) == "string" and choices then
		return { Name = name, Type = CUSTOM_ENUM, Choices = choices }
	end

	const kind = typeof(value) :: string
	return { Name = name, Type = if kind == HANDLE then INSTANCE else kind }
end

return table.freeze(attributeTypes)
