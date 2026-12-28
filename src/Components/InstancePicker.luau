--[=[
	@class InstancePicker

	Field that holds an instance, such as the `PrimaryPart` of a model. Click it,
	then click an instance in the Explorer or in the viewport. Click it again to
	give up.

	```luau
	InstancePicker({
		Value = target,
		ClassName = "BasePart",
		Changed = target,
	})
	```
]=]

const StudioService = game:GetService("StudioService")

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const pickInstance = require("@utils/pickInstance")
const resolveProp = require("@utils/resolveProp")

const FieldButton = require("@components/FieldButton")
const Icon = require("@components/Icon")

const create = fluid.create

const ICON_SIZE = 16
const ACTION_SIZE = 14

--[=[
	@interface Props
	@within InstancePicker
	.Value CommonProps.UsedAs<Instance?>
	.ClassName string?
	.Filter ((instance: Instance) -> boolean)?
	.Placeholder CommonProps.UsedAs<string>?
	.Clearable boolean?
	.Bare boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((instance: Instance?) -> ())?
	.OpenRef ((open: () -> ()) -> ())?
	.Theme Theme.Palette?

	`ClassName` and `Filter` refuse the instances that do not fit. `Clearable`
	(defaults to `true`) shows a cross that empties the field. The selection of
	Studio is put back once an instance is picked.

	`OpenRef` receives the function that opens it.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<Instance?>,
	ClassName: string?,
	Filter: ((instance: Instance) -> boolean)?,
	Placeholder: CommonProps.UsedAs<string>?,
	Clearable: boolean?,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((instance: Instance?) -> ())?,
	OpenRef: ((open: () -> ()) -> ())?,
	Theme: Theme.Palette?,
}

local function readName(instance: Instance): string
	local ok, name = pcall(function()
		return instance.Name
	end)

	return if ok then name else "?"
end

--[=[
	@within InstancePicker

	@param props InstancePicker.Props
	@return TextButton
]=]
local function InstancePicker(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value) :: any
	local disabled = resolveProp(props.Disabled)
	local placeholder = resolveProp(props.Placeholder)

	local picking = fluid.source(false)
	local refused = fluid.source(false)
	local name = fluid.source("")
	local cancel: (() -> ())? = nil

	local function getInstance(): Instance?
		return fluid.read(value)
	end

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function accepts(instance: Instance): boolean
		local fits = not props.ClassName or instance:IsA(props.ClassName)
		return fits and (not props.Filter or props.Filter(instance))
	end

	local function set(instance: Instance?)
		if props.Changed then
			props.Changed(instance)
		end
	end

	local function toggle()
		if cancel then
			cancel()
			return
		end

		refused(false)
		picking(true)

		cancel = pickInstance.start(
			function(instance)
				local accepted = accepts(instance)
				refused(not accepted)

				return accepted
			end,
			function(instance)
				cancel = nil
				picking(false)

				if instance then
					set(instance)
				end
			end
		)
	end

	fluid.cleanup(function()
		if cancel then
			cancel()
		end
	end)

	fluid.effect(function()
		local instance = getInstance()
		if not instance then
			name("")
			return
		end

		name(readName(instance))

		local ok, signal = pcall(instance.GetPropertyChangedSignal, instance, "Name")
		if ok then
			fluid.cleanup(
				signal:Connect(function()
					name(readName(instance))
				end)
			)
		end
	end)

	local function getHint(): string
		if not picking() then
			return fluid.read(placeholder) or "none"
		end

		return if refused() then `Pick a {props.ClassName or "different instance"}` else "Select an instance..."
	end

	local function Action()
		local hovering, bindHover = useHover()

		local function canClear(): boolean
			return props.Clearable ~= false and getInstance() ~= nil and not picking() and not isDisabled()
		end

		local color = useAnimation(function()
			if picking() then
				return palette().Selected
			end

			return if hovering() and canClear() then palette().Text else palette().TextMuted
		end)

		return create("TextButton")({
			Name = "Action",
			LayoutOrder = 3,
			Size = UDim2.fromOffset(ACTION_SIZE, ACTION_SIZE),
			BackgroundTransparency = 1,
			Text = "",
			Visible = function()
				return not isDisabled()
			end,
			Activated = function()
				if canClear() then
					set(nil)
				else
					toggle()
				end
			end,
			bindHover,
			Icon({
				Icon = function()
					return if canClear() then "x" else "crosshairs"
				end,
				IconSize = ACTION_SIZE,
				Color = color,
				Theme = props.Theme,
			}),
		})
	end

	if props.OpenRef then
		props.OpenRef(function()
			toggle()
		end)
	end

	return FieldButton(
		{
			Name = props.Name or "InstancePicker",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Open = picking,
			Caret = false,
			Text = function()
				return if picking() then "" else name()
			end,
			Placeholder = getHint,
			Bare = props.Bare,
			Disabled = props.Disabled,
			Theme = props.Theme,
			Leading = Icon({
				LayoutOrder = 1,
				IconSize = ICON_SIZE,
				Icon = function()
					local instance = getInstance()
					return if instance then StudioService:GetClassIcon(instance.ClassName) :: any else nil
				end,
				Visible = function()
					return getInstance() ~= nil and not picking()
				end,
				Theme = props.Theme,
			}),
			Trailing = Action(),
			Activated = toggle,
			childrenOf(props),
		} :: any
	)
end

return InstancePicker
