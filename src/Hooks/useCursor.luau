const fluid = require("@pkg/fluid")

const Cursor = require("@config/Cursor")
const PluginContext = require("@contexts/PluginContext")

--[=[
	@class useCursor
]=]

--[=[
	@type SetCursor (icon: string?, held: boolean?) -> ()
	@within useCursor
]=]
export type SetCursor = (icon: string?, held: boolean?) -> ()

type Request = { Icon: string, Held: boolean }

const requests: { Request } = {}

local function getIcon(): string
	for index = #requests, 1, -1 do
		if requests[index].Held then
			return requests[index].Icon
		end
	end

	local top = requests[#requests]
	return if top then top.Icon else Cursor.Arrow
end

--[=[
	@within useCursor

	Sets the plugin's mouse cursor via `PluginContext.Plugin:GetMouse().Icon`
	(this only works inside a real Studio plugin, hence going through
	`PluginContext` rather than `UserInputService`). A no-op setter is returned
	if no `PluginContext` was provided (e.g. in a story/preview), so callers
	don't need to guard it.

	The last component that asked for a cursor gets it. Calling the setter with
	`nil` gives the cursor back to the one before, or to `Cursor.Arrow`. Pass
	`held` during a drag, so that what the pointer passes over cannot take it.

	```lua
	local setCursor = useCursor()
	setCursor(if dragging() or hovering() then Cursor.SizeEW else nil, dragging())
	```

	@return SetCursor
]=]
local function useCursor(): SetCursor
	local context = PluginContext.Consume()
	if not context or not context.Plugin then
		return function()
		end
	end

	local plugin = context.Plugin
	local request: Request = { Icon = Cursor.Arrow, Held = false }

	local function setCursor(icon: string?, held: boolean?)
		local index = table.find(requests, request)
		local isHeld = held == true

		if index and (not icon or request.Icon ~= icon) then
			table.remove(requests, index)
			index = nil
		elseif not index and not icon then
			return
		end

		if icon then
			request.Icon = icon
			request.Held = isHeld

			if not index then
				table.insert(requests, request)
			end
		end

		plugin:GetMouse().Icon = getIcon()
	end

	fluid.cleanup(function()
		setCursor(nil)
	end)

	return setCursor
end

return useCursor
