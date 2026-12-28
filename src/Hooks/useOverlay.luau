const fluid = require("@pkg/fluid")

const Motion = require("@config/Motion")

const useAnimation = require("@hooks/useAnimation")
const useKeys = require("@hooks/useKeys")
const captureContexts = require("@utils/captureContexts")
const overlayStack = require("@utils/overlayStack")

const create = fluid.create

const HOST_NAME = "Overlays"
const BASE_ZINDEX = 100

local openCount = 0

--[=[
	@class useOverlay
]=]

--[=[
	@interface OverlayContext
	@within useOverlay
	.Alpha () -> number
	.Size () -> Vector2
	.Position () -> Vector2
	.Anchor () -> GuiObject?

	What an overlay is built with. `Alpha` goes from 0 (closed) to 1 (open) with
	the transition of the overlay. `Size` and `Position`
	describe the layer it fills. `Anchor` is the object the overlay was dropped
	in.
]=]
export type OverlayContext = {
	Alpha: () -> number,
	Size: () -> Vector2,
	Position: () -> Vector2,
	Anchor: () -> GuiObject?,
}

--[=[
	@interface OverlayOptions
	@within useOverlay
	.Name string
	.Open () -> boolean
	.Transition (Motion.Transition | () -> Motion.Transition)?
	.Escape (() -> ())?
	.Covers boolean?
	.Build (context: OverlayContext) -> { any }

	`Transition` fades in and out by default. `Covers` (defaults to `true`) keeps what is under the overlay from reacting to
	the pointer. Turn it off for a tooltip, or a panel that leaves the page usable.
]=]
export type OverlayOptions = {
	Name: string,
	Open: () -> boolean,
	Transition: (Motion.Transition | (() -> Motion.Transition))?,
	Escape: (() -> ())?,
	Covers: boolean?,
	Build: (context: OverlayContext) -> { any },
}

local function findHost(marker: Instance): Instance?
	local ancestor = marker.Parent
	while ancestor do
		local host = ancestor:FindFirstChild(HOST_NAME)
		if host and host:IsA("Frame") then
			return host
		end

		if ancestor:IsA("LayerCollector") then
			return ancestor
		end

		ancestor = ancestor.Parent
	end

	return nil
end

--[=[
	@within useOverlay

	Draws something above everything else: a popup, a dialog, a sheet. Returns an
	empty marker to put in the tree, which decides where the overlay lives: it
	fills the closest `Background`, or the whole plugin window without one.

	The content is built the first time the overlay opens, then kept, so its
	state survives being closed.

	@param options OverlayOptions
	@return Folder
]=]
local function useOverlay(options: OverlayOptions): Folder
	local provide = captureContexts()

	local host = fluid.source(nil :: Instance?)
	local anchor = fluid.source(nil :: GuiObject?)
	local mounted = fluid.source(false)
	local zIndex = fluid.source(BASE_ZINDEX)
	local layerSize = fluid.source(Vector2.zero)
	local layerPosition = fluid.source(Vector2.zero)

	local alpha = useAnimation(
		function()
			return if options.Open() and mounted() then 1 else 0
		end,
		options.Transition
			or function()
				return if options.Open() then Motion.FadeIn else Motion.FadeOut
			end
	)

	local marker = create("Folder")({ Name = options.Name })

	local function refresh()
		local parent = marker.Parent
		anchor(if parent and parent:IsA("GuiObject") then parent else nil)
		host(findHost(marker))
	end

	fluid.cleanup(marker.AncestryChanged:Connect(refresh))

	fluid.effect(function()
		if options.Open() and host() then
			openCount += 1
			zIndex(BASE_ZINDEX + openCount)
			mounted(true)
		end
	end)

	fluid.effect(function()
		if not mounted() then
			return
		end

		fluid.untrack(function()
			provide(function()
				local bindKeys = useKeys(function(key)
					if not options.Open() then
						return
					end

					if key == Enum.KeyCode.Escape and options.Escape then
						options.Escape()
					elseif options.Covers ~= false then
						overlayStack.sendKey(key)
					end
				end)

				local layer = create("Frame")({
					Name = options.Name,
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					ZIndex = zIndex,
					Visible = function()
						return options.Open() or alpha() > 0.002
					end,
					Parent = host,
					bindKeys,
					fluid.changed("AbsoluteSize", layerSize),
					fluid.changed("AbsolutePosition", layerPosition),
					options.Build({
						Alpha = alpha,
						Size = layerSize,
						Position = layerPosition,
						Anchor = anchor,
					}),
				})

				fluid.cleanup(layer)

				if options.Covers == false then
					return
				end

				fluid.effect(function()
					local parent = host()
					if options.Open() and parent then
						fluid.cleanup(overlayStack.push({ Host = parent, Frame = layer }))
					end
				end)
			end)
		end)
	end)

	return marker
end

return useOverlay
