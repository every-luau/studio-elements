const fluid = require("@pkg/fluid")

--[=[
	@class overlayStack

	The overlays that are open and cover what is under them. `MouseEnter` goes
	through them, so `useHover` asks here whether an object is really the one
	under the pointer.
]=]

export type Layer = { Host: Instance, Frame: GuiObject }

const layers = fluid.source({} :: { Layer })

local function getDepth(instance: Instance, host: Instance): number
	local current = instance
	while current.Parent and current.Parent ~= host do
		current = current.Parent
	end

	return if current.Parent == host and current:IsA("GuiObject") then current.ZIndex else 0
end

const keyListeners: { [(key: Enum.KeyCode) -> ()]: true } = {}

local closedAt = 0

const overlayStack = {}

--[=[
	@within overlayStack

	@param layer Layer
	@return () -> () -- removes it
]=]
function overlayStack.push(layer: Layer): () -> ()
	fluid.untrack(function()
		local nextLayers = table.clone(layers())
		table.insert(nextLayers, layer)
		layers(nextLayers)
	end)

	return function()
		closedAt = os.clock()

		fluid.untrack(function()
			local nextLayers = table.clone(layers())
			local index = table.find(nextLayers, layer)

			if index then
				table.remove(nextLayers, index)
				layers(nextLayers)
			end
		end)
	end
end

--[=[
	@within overlayStack

	Tells whether an open overlay stands between the pointer and `instance`.
	Reactive: it is read again when an overlay opens or closes.

	@param instance Instance
	@return boolean
]=]
function overlayStack.isCovered(instance: Instance): boolean
	for _, layer in layers() do
		local scope = if layer.Host:IsA("LayerCollector") then layer.Host else layer.Host.Parent
		if scope and instance:IsDescendantOf(scope) and getDepth(instance, layer.Host) < layer.Frame.ZIndex then
			return true
		end
	end

	return false
end

--[=[
	@within overlayStack

	Hands a key typed over an open overlay to whatever listens in it.

	@param key Enum.KeyCode
]=]
function overlayStack.sendKey(key: Enum.KeyCode)
	for listener in table.clone(keyListeners) do
		listener(key)
	end
end

--[=[
	@within overlayStack

	@param listener (key: Enum.KeyCode) -> ()
	@return () -> () -- removes it
]=]
function overlayStack.listen(listener: (key: Enum.KeyCode) -> ()): () -> ()
	keyListeners[listener] = true

	return function()
		keyListeners[listener] = nil
	end
end

--[=[
	@within overlayStack

	When the last layer closed. The key that closed it is not for what was under it.

	@return number
]=]
function overlayStack.getClosedAt(): number
	return closedAt
end

return table.freeze(overlayStack)
