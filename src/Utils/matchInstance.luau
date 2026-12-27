const ReflectionService = game:GetService("ReflectionService")

const compareValue = require("@utils/compareValue")
const matchQuery = require("@utils/matchQuery")
const parseQuery = require("@utils/parseQuery")

--[=[
	@class matchInstance
]=]

const FILTERS = { "is", "tag" }

const propertyNames: { [string]: { [string]: string } } = {}

local classNames: { [string]: string }? = nil
local lastText = ""
local lastQuery: parseQuery.Query? = nil

local function getClassName(name: string): string?
	if not classNames then
		local names = {}
		for _, class in ReflectionService:GetClasses() do
			names[string.lower(class.Name)] = class.Name
		end

		classNames = names
	end

	return (classNames :: any)[string.lower(name)]
end

local function getPropertyName(className: string, name: string): string?
	if not propertyNames[className] then
		local names = {}
		for _, property in ReflectionService:GetPropertiesOfClass(className) or {} do
			names[string.lower(property.Name)] = property.Name
		end

		propertyNames[className] = names
	end

	return propertyNames[className][string.lower(name)]
end

local function read(instance: Instance, name: string): any
	local property = getPropertyName(instance.ClassName, name)
	if not property then
		return instance:GetAttribute(name)
	end

	local ok, value = pcall(function()
		return (instance :: any)[property]
	end)

	return if ok then value else nil
end

local function hasTag(instance: Instance, name: string): boolean
	for _, tag in instance:GetTags() do
		if string.lower(tag) == string.lower(name) then
			return true
		end
	end

	return false
end

local function isInside(instance: Instance?, segments: { string }, index: number): boolean
	if index == 0 then
		return true
	end

	if not instance then
		return false
	end

	if segments[index] == "**" then
		local ancestor: Instance? = instance
		while ancestor do
			if isInside(ancestor, segments, index - 1) then
				return true
			end

			ancestor = ancestor.Parent
		end

		return false
	end

	if segments[index] ~= "*" and string.lower(instance.Name) ~= segments[index] then
		return false
	end

	return isInside(instance.Parent, segments, index - 1)
end

local function matchesPath(instance: Instance, path: string): boolean
	local segments = string.split(string.lower(path), ".")
	local last = segments[#segments]

	if #segments < 2 or last == "" then
		return false
	end

	if last == "*" or last == "**" then
		segments[#segments] = last
		return isInside(instance.Parent, segments, #segments - (if last == "*" then 1 else 0))
	end

	return string.find(string.lower(instance.Name), last, 1, true) ~= nil
		and isInside(instance.Parent, segments, #segments - 1)
end

local function test(instance: Instance, leaf: any): boolean
	if leaf.Kind == "Text" then
		return string.find(string.lower(instance.Name), string.lower(leaf.Text), 1, true) ~= nil
			or (not leaf.Quoted and matchesPath(instance, leaf.Text))
	end

	if leaf.Kind == "Filter" then
		if leaf.Name == "tag" then
			return hasTag(instance, leaf.Value)
		end

		local className = getClassName(leaf.Value)
		return className ~= nil and instance:IsA(className)
	end

	local fields = string.split(leaf.Path, ".")
	local value = if leaf.Path == "" then nil else read(instance, table.remove(fields, 1) :: string)
	value = if value == nil then nil else compareValue.follow(value, fields)

	return value ~= nil and compareValue.test(value, leaf.Operator, leaf.Value)
end

--[=[
	@within matchInstance

	Tells whether an instance fits a search written like in the Explorer of
	Studio: `door`, `is:BasePart`, `tag:Enemy`, `Transparency > 0.5`, `Cart.*`. A
	comparison also looks at the attributes. See `parseQuery` for the syntax.

	@param instance Instance
	@param text string
	@return boolean
]=]
local function matchInstance(instance: Instance, text: string): boolean
	if text ~= lastText then
		lastText = text
		lastQuery = parseQuery(text, FILTERS)
	end

	local ok, result = pcall(
		matchQuery,
		lastQuery,
		function(leaf)
			return test(instance, leaf)
		end
	)

	return ok and result
end

return matchInstance
