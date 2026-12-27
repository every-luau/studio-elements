const ReflectionService = game:GetService("ReflectionService")

--[=[
	@class robloxApi

	What the engine itself says about its classes, services and enums, for the
	suggestions of `CodeEditor`. Each class is read once.
]=]

--[=[
	@interface Member
	@within robloxApi
	.Name string
	.Kind "Property" | "Method" | "Event" | "Function" | "Class" | "Enum" | "Variable" | "Keyword"
	.Type string?
	.Deprecated boolean?

	`Type` is what the member gives: the name of a class or of a datatype.
]=]
export type Member = {
	Name: string,
	Kind: "Property" | "Method" | "Event" | "Function" | "Class" | "Enum" | "Variable" | "Keyword",
	Type: string?,
	Deprecated: boolean?,
}

const LIBRARIES: { [string]: any } = {
	bit32 = bit32,
	buffer = buffer,
	coroutine = coroutine,
	debug = debug,
	math = math,
	os = os,
	string = string,
	table = table,
	task = task,
	utf8 = utf8,
	vector = vector,
	BrickColor = BrickColor,
	CFrame = CFrame,
	Color3 = Color3,
	ColorSequence = ColorSequence,
	ColorSequenceKeypoint = ColorSequenceKeypoint,
	DateTime = DateTime,
	Font = Font,
	Instance = Instance,
	NumberRange = NumberRange,
	NumberSequence = NumberSequence,
	NumberSequenceKeypoint = NumberSequenceKeypoint,
	OverlapParams = OverlapParams,
	Random = Random,
	Ray = Ray,
	RaycastParams = RaycastParams,
	Rect = Rect,
	Region3 = Region3,
	TweenInfo = TweenInfo,
	UDim = UDim,
	UDim2 = UDim2,
	Vector2 = Vector2,
	Vector3 = Vector3,
}

const DATATYPES: { [string]: string } = {
	BrickColor = "Color:Color3 Name:string Number:number",
	CFrame = "LookVector:Vector3 Position:Vector3 RightVector:Vector3 Rotation:CFrame UpVector:Vector3 X:number Y:number "
		.. "Z:number Inverse() Lerp() Orthonormalize() PointToObjectSpace() PointToWorldSpace() ToEulerAnglesXYZ() "
		.. "ToEulerAnglesYXZ() ToObjectSpace() ToWorldSpace() VectorToObjectSpace() VectorToWorldSpace()",
	Color3 = "B:number G:number R:number Lerp() ToHSV() ToHex()",
	EnumItem = "EnumType:Enum Name:string Value:number",
	NumberRange = "Max:number Min:number",
	RBXScriptConnection = "Connected:boolean Disconnect()",
	RBXScriptSignal = "Connect() ConnectParallel() Once() Wait()",
	RaycastResult = "Distance:number Instance:BasePart Material:EnumItem Normal:Vector3 Position:Vector3",
	UDim = "Offset:number Scale:number",
	UDim2 = "Height:UDim Width:UDim X:UDim Y:UDim Lerp()",
	Vector2 = "Magnitude:number Unit:Vector2 X:number Y:number Cross() Dot() Lerp() Max() Min()",
	Vector3 = "Magnitude:number Unit:Vector3 X:number Y:number Z:number Angle() Cross() Dot() FuzzyEq() Lerp() Max() Min()",
}

const robloxApi = {}

const membersOf: { [string]: { Member } | false } = {}

local classes: { Member }? = nil
local classSet: { [string]: true } = {}
local services: { Member } = {}
local creatable: { Member } = {}
local enums: { Member }? = nil

local function sortByName(first: Member, second: Member): boolean
	return first.Name < second.Name
end

local function getType(reflected: any): string?
	local name = if reflected then reflected.InstanceType or reflected.ScriptType else nil
	return if name == "EventInstance" then "RBXScriptSignal" elseif name == "..." then nil else name
end

local function getRank(owner: string?, class: string): number
	if owner == class then
		return 1
	end

	return if owner == "Instance" or owner == "Object" then 3 else 2
end

local function isDeprecated(entry: any): boolean
	return entry.Display ~= nil and entry.Display.DeprecationMessage ~= nil
end

const UNLISTED = { "Player" }

local function load()
	if classes then
		return
	end

	local list: { Member } = {}
	for _, class: any in ReflectionService:GetClasses() do
		classSet[class.Name] = true

		if isDeprecated(class) then
			continue
		end

		const member: Member = { Name = class.Name, Kind = "Class", Type = class.Name }
		table.insert(list, member)

		if class.Permits.GetService then
			table.insert(services, member)
		end

		if class.Permits.New then
			table.insert(creatable, member)
		end
	end

	for _, name in UNLISTED do
		if not classSet[name] and ReflectionService:GetMethodsOfClass(name) then
			classSet[name] = true
			table.insert(list, { Name = name, Kind = "Class", Type = name })
		end
	end

	table.sort(list, sortByName)
	table.sort(services, sortByName)
	table.sort(creatable, sortByName)
	classes = list
end

--[=[
	@within robloxApi
	@return { Member }
]=]
function robloxApi.getClasses(): { Member }
	load()
	return classes :: any
end

--[=[
	@within robloxApi

	The classes `game:GetService` takes.

	@return { Member }
]=]
function robloxApi.getServices(): { Member }
	load()
	return services
end

--[=[
	@within robloxApi

	The classes `Instance.new` takes.

	@return { Member }
]=]
function robloxApi.getCreatable(): { Member }
	load()
	return creatable
end

--[=[
	@within robloxApi
	@param name string
	@return boolean
]=]
function robloxApi.isClass(name: string): boolean
	load()
	return classSet[name] == true
end

--[=[
	@within robloxApi
	@param name string
	@return boolean
]=]
function robloxApi.isDatatype(name: string): boolean
	return DATATYPES[name] ~= nil
end

--[=[
	@within robloxApi

	The members of a class or a datatype: its own, then the ones it inherits. `nil` when the
	engine does not describe them.

	@param name string
	@return { Member }?
]=]
function robloxApi.getMembers(name: string): { Member }?
	if membersOf[name] ~= nil then
		return membersOf[name] or nil
	end

	local list: { Member } = {}
	local owners: { [Member]: string } = {}

	if DATATYPES[name] then
		for text in string.gmatch(DATATYPES[name], "%S+") do
			local property, kind = string.match(text, "^(%w+):(%w+)$")
			if property then
				table.insert(list, { Name = property, Kind = "Property", Type = kind })
			else
				table.insert(list, { Name = string.match(text, "^%w+") :: string, Kind = "Method" })
			end
		end
	elseif robloxApi.isClass(name) then
		local methods = ReflectionService:GetMethodsOfClass(name)
		if not methods then
			membersOf[name] = false
			return nil
		end

		for _, method: any in methods do
			local member: Member = {
				Name = method.Name,
				Kind = "Method",
				Type = getType(method.ReturnType),
				Deprecated = isDeprecated(method),
			}

			owners[member] = method.Owner
			table.insert(list, member)
		end

		for _, property: any in ReflectionService:GetPropertiesOfClass(name) or {} do
			local member: Member = {
				Name = property.Name,
				Kind = "Property",
				Type = getType(property.Type),
				Deprecated = isDeprecated(property),
			}

			owners[member] = property.Owner
			table.insert(list, member)
		end

		for _, event: any in ReflectionService:GetEventsOfClass(name) or {} do
			local member: Member = {
				Name = event.Name,
				Kind = "Event",
				Type = "RBXScriptSignal",
				Deprecated = isDeprecated(event),
			}

			owners[member] = event.Owner
			table.insert(list, member)
		end
	else
		membersOf[name] = false
		return nil
	end

	table.sort(
		list,
		function(first, second)
			local firstRank, secondRank = getRank(owners[first], name), getRank(owners[second], name)
			if firstRank ~= secondRank then
				return firstRank < secondRank
			end

			return first.Name < second.Name
		end
	)

	membersOf[name] = list

	return list
end

--[=[
	@within robloxApi

	The functions and the values of a library such as `math` or `Vector3`.

	@param name string
	@return { Member }?
]=]
function robloxApi.getLibrary(name: string): { Member }?
	local library = LIBRARIES[name]
	if not library then
		return nil
	end

	const key = `library {name}`
	if membersOf[key] then
		return membersOf[key] or nil
	end

	local list: { Member } = {}
	for member, value in library do
		table.insert(
			list,
			{
				Name = tostring(member),
				Kind = if type(value) == "function" then "Function" else "Property",
				Type = if type(value) == "function" and robloxApi.isDatatype(name) then name else typeof(value),
			}
		)
	end

	table.sort(list, sortByName)
	membersOf[key] = list

	return list
end

--[=[
	@within robloxApi
	@return { Member }
]=]
function robloxApi.getEnums(): { Member }
	if enums then
		return enums
	end

	local list: { Member } = {}
	for _, enumType in Enum:GetEnums() do
		table.insert(list, { Name = tostring(enumType), Kind = "Enum" })
	end

	table.sort(list, sortByName)
	enums = list

	return list
end

--[=[
	@within robloxApi

	The items of an enum, or `nil` when it does not exist.

	@param name string
	@return { Member }?
]=]
function robloxApi.getEnumItems(name: string): { Member }?
	local ok, enumType = pcall(function()
		return (Enum :: any)[name]
	end)

	if not ok then
		return nil
	end

	local list: { Member } = {}
	for _, item in enumType:GetEnumItems() do
		table.insert(list, { Name = item.Name, Kind = "Enum", Type = "EnumItem" })
	end

	return list
end

return table.freeze(robloxApi)
