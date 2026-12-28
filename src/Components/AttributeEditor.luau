--[=[
	@class AttributeEditor

	The attributes of something: a row for each with the editor that suits it, a gear
	to rename it, change its type or remove it, and a button that adds one. Besides
	the types of Roblox, an attribute can be an enum of your own: a list of values to
	choose from.

	```luau
	AttributeEditor({
		Attributes = {
			{ Name = "Damage", Definition = { Name = "Damage", Type = "number" }, Get = damage, Set = damage },
		},
		Saved = save,
		Removed = remove,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const useAutoFocus = require("@hooks/useAutoFocus")
const usePalette = require("@hooks/usePalette")
const attributeTypes = require("@utils/attributeTypes")
const childrenOf = require("@utils/childrenOf")
const forValues = require("@utils/forValues")
const resolveProp = require("@utils/resolveProp")

const Badge = require("@components/Badge")
const Button = require("@components/Button")
const Combobox = require("@components/Combobox")
const IconButton = require("@components/IconButton")
const Input = require("@components/Input")
const Label = require("@components/Label")
const Popover = require("@components/Popover")
const PropertyRow = require("@components/PropertyRow")
const Section = require("@components/Section")
const Separator = require("@components/Separator")

const create = fluid.create

const BUTTON_SIZE = 20
const POPUP_WIDTH = 220
const POPUP_PADDING = 8
const SPACING = 6
const EMPTY_HEIGHT = 32
const EMPTY_INSET = 12

--[=[
	@type Attribute PropertyRow.PropertyInfo & { Definition: attributeTypes.Definition }
	@within AttributeEditor
]=]
export type Attribute = PropertyRow.PropertyInfo & { Definition: attributeTypes.Definition }

--[=[
	@interface Props
	@within AttributeEditor
	.Attributes CommonProps.UsedAs<{ Attribute }>
	.Saved ((definition: attributeTypes.Definition, previousName: string?) -> ())?
	.Removed ((name: string) -> ())?
	.MenuOptions ((attribute: Attribute) -> { PropertyRow.MenuOption })?
	.Split CommonProps.UsedAs<number>?
	.SplitChanged ((split: number) -> ())?
	.Text string?
	.EmptyText string?
	.Disabled CommonProps.UsedAs<boolean>?
	.Theme Theme.Palette?

	`Saved` is called for a new attribute, without `previousName`, and for one whose
	name, type or list of values changes. Without it the attributes can only be
	edited. `MenuOptions` adds rows to the menu of a right click on an attribute. `Split` is the share of the names: give it the source of a
	`PropertyGrid` and their lines move together.
]=]
export type Props = CommonProps.CommonProps & {
	Attributes: CommonProps.UsedAs<{ Attribute }>,
	Saved: ((definition: attributeTypes.Definition, previousName: string?) -> ())?,
	Removed: ((name: string) -> ())?,
	MenuOptions: ((attribute: Attribute) -> { PropertyRow.MenuOption })?,
	Split: CommonProps.UsedAs<number>?,
	SplitChanged: ((split: number) -> ())?,
	Text: string?,
	EmptyText: string?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Theme: Theme.Palette?,
}

--[=[
	@within AttributeEditor

	@param props AttributeEditor.Props
	@return Frame
]=]
local function AttributeEditor(props: Props)
	local palette = usePalette(props.Theme)
	local attributes = resolveProp(props.Attributes) :: any
	local disabled = resolveProp(props.Disabled)

	local expanded = fluid.source(true)
	local open = fluid.source(false)
	local edited = fluid.source(nil :: string?)
	local anchor: GuiObject? = nil
	local addButton: GuiObject? = nil
	local nameBox: TextBox? = nil

	local name = fluid.source("")
	local kind = fluid.source("string")
	local choices = fluid.source({} :: { string })
	local typedChoice = fluid.source("")
	local enumType = fluid.source("Material")

	local owner = {}
	local selected = fluid.source(nil :: string?)
	local selectedPart = fluid.source(0)
	local unfolded = fluid.source({} :: { [string]: boolean })

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function getProblem(): string?
		local problem = attributeTypes.getNameProblem(name())
		if problem then
			return problem
		end

		for _, attribute: Attribute in fluid.read(attributes) do
			if attribute.Name == name() and attribute.Name ~= edited() then
				return "This name is taken"
			end
		end

		if kind() == attributeTypes.CustomEnum and #choices() == 0 and typedChoice() == "" then
			return "Add a value to the enum"
		end

		return nil
	end

	local function openForm(definition: attributeTypes.Definition?, from: GuiObject?)
		anchor = from
		edited(if definition then definition.Name else nil)
		name(if definition then definition.Name else "")
		kind(if definition then definition.Type else "string")
		choices(if definition then definition.Choices or {} else {})
		enumType(if definition then definition.EnumType or "Material" else "Material")
		typedChoice("")
		open(true)
	end

	local function addChoice()
		local choice = string.match(typedChoice(), "^%s*(.-)%s*$") :: string
		typedChoice("")

		if choice ~= "" and not table.find(choices(), choice) then
			local nextChoices = table.clone(choices())
			table.insert(nextChoices, choice)
			choices(nextChoices)
		end
	end

	local function save()
		if getProblem() or not props.Saved then
			return
		end

		addChoice()
		open(false)

		props.Saved(
			{
				Name = name(),
				Type = kind(),
				Choices = if kind() == attributeTypes.CustomEnum then choices() else nil,
				EnumType = if kind() == attributeTypes.RobloxEnum then enumType() else nil,
			},
			edited()
		)
	end

	local function isKind(expected: string): () -> boolean
		return function()
			return kind() == expected
		end
	end

	local function Choice(choice: string)
		return Badge(
			{
				LayoutOrder = function()
					return table.find(choices(), choice) or 0
				end,
				Text = choice,
				Variant = "Accent",
				Theme = props.Theme,
				Removed = function()
					local nextChoices = table.clone(choices())
					table.remove(nextChoices, table.find(nextChoices, choice))
					choices(nextChoices)
				end,
			} :: any
		)
	end

	local function Form()
		local choiceBox: TextBox? = nil

		useAutoFocus(
			function()
				return open()
			end,
			function()
				return nameBox
			end
		)

		return
			Input(
				{
					LayoutOrder = 1,
					Placeholder = "Name",
					Value = name,
					Changed = name,
					Theme = props.Theme,
					Ref = function(box: TextBox)
						nameBox = box
					end,
				} :: any
			),
			Combobox(
				{
					LayoutOrder = 2,
					SearchPlaceholder = "Find a type",
					Options = attributeTypes.Names,
					Value = kind,
					Changed = kind,
					Theme = props.Theme,
				} :: any
			),
			Combobox(
				{
					LayoutOrder = 3,
					Visible = isKind(attributeTypes.RobloxEnum),
					Options = fluid.derive(function()
						local names: { string } = {}

						if kind() ~= attributeTypes.RobloxEnum then
							return names
						end

						for _, item in Enum:GetEnums() do
							table.insert(names, tostring(item))
						end

						table.sort(names)

						return names
					end),
					Value = enumType,
					SearchPlaceholder = "Find an enum",
					Changed = enumType,
					Theme = props.Theme,
				} :: any
			),
			create("Frame")({
				Name = "Choices",
				LayoutOrder = 4,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Visible = isKind(attributeTypes.CustomEnum),
				create("UIListLayout")({
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, SPACING),
				}),
				create("Frame")({
					Name = "Pills",
					LayoutOrder = 1,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Visible = function()
						return #choices() > 0
					end,
					create("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 4),
						Wraps = true,
					}),
					forValues(choices, Choice),
				}),
				Input(
					{
						LayoutOrder = 2,
						Placeholder = "Add a value, then Enter",
						Value = typedChoice,
						Changed = typedChoice,
						Theme = props.Theme,
						Ref = function(box: TextBox)
							choiceBox = box
						end,
						Committed = function(_text: string, enterPressed: boolean)
							if not enterPressed then
								return
							end

							addChoice()

							task.defer(function()
								if choiceBox and open() then
									choiceBox:CaptureFocus()
								end
							end)
						end,
					} :: any
				),
			}),
			Label({
				Name = "Problem",
				LayoutOrder = 5,
				Size = UDim2.new(1, 0, 0, 16),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = function()
					return getProblem() or ""
				end,
				TextColor = "Muted",
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Visible = function()
					return getProblem() ~= nil
				end,
				Theme = props.Theme,
			}),
			create("Frame")({
				Name = "Actions",
				LayoutOrder = 6,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, SPACING),
				}),
				Button(
					{
						LayoutOrder = 1,
						Text = function()
							return if edited() then "Save" else "Add"
						end,
						Variant = "Primary",
						Disabled = function()
							return getProblem() ~= nil
						end,
						Activated = save,
						Theme = props.Theme,
					} :: any
				),
				Button(
					{
						LayoutOrder = 2,
						Text = "Remove",
						Variant = "Danger",
						Visible = function()
							return edited() ~= nil and props.Removed ~= nil
						end,
						Activated = function()
							local current = edited()
							open(false)

							if current and props.Removed then
								props.Removed(current)
							end
						end,
						Theme = props.Theme,
					} :: any
				),
			})
	end

	local function Row(attribute: Attribute, order: () -> number)
		local row: GuiObject? = nil
		return PropertyRow(
			{
				Info = attribute,
				LayoutOrder = order,
				Split = props.Split,
				SplitChanged = props.SplitChanged,
				Unfolded = function()
					return unfolded()[attribute.Name] == true
				end,
				UnfoldedChanged = function(isOpen: boolean)
					local nextUnfolded = table.clone(unfolded())
					nextUnfolded[attribute.Name] = isOpen
					unfolded(nextUnfolded)
				end,
				Owner = owner,
				SelectedPart = function()
					return if selected() == attribute.Name then selectedPart() else nil
				end,
				Activated = function(part: number)
					selected(attribute.Name)
					selectedPart(part)
				end,
				MenuOptions = function()
					local options = if props.MenuOptions then table.clone(props.MenuOptions(attribute)) else {}
					if isDisabled() then
						return options
					end

					if props.Saved then
						table.insert(
							options,
							{
								Text = "Edit the attribute",
								Icon = "pencil",
								Group = "Attribute",
								Shortcut = "F2",
								Activated = function()
									openForm(attribute.Definition, row)
								end,
							}
						)
					end

					if props.Removed then
						table.insert(
							options,
							{
								Text = "Remove",
								Icon = "trash-can",
								Group = "Attribute",
								Activated = function()
									if props.Removed then
										props.Removed(attribute.Name)
									end
								end,
							}
						)
					end

					return options
				end,
				Glyph = if props.Saved then "gear" else nil,
				RenameRequested = if props.Saved then function()
						openForm(attribute.Definition, row)
					end
					else nil,
				GlyphActivated = function()
					if not isDisabled() then
						openForm(attribute.Definition, row)
					end
				end,
				Theme = props.Theme,
				fluid.action(function(instance: Instance)
					row = instance :: GuiObject
				end),
			} :: any
		)
	end

	return Section(
		{
			Name = props.Name or "AttributeEditor",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Text = props.Text or "Attributes",
			Expanded = expanded,
			Activated = expanded,
			Theme = props.Theme,
			Trailing = if props.Saved then IconButton(
					{
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE),
						Icon = "plus-small",
						Tooltip = function()
							return if open() then "" else "Add an attribute"
						end,
						Disabled = disabled,
						Activated = function()
							openForm(nil, addButton)
						end,
						Theme = props.Theme,
						fluid.action(function(instance: Instance)
							addButton = instance :: GuiObject
						end),
						Popover({
							Name = "AttributePopup",
							Open = open,
							Anchor = function()
								return anchor
							end,
							Align = "End",
							Padding = POPUP_PADDING,
							Spacing = SPACING,
							Width = POPUP_WIDTH,
							Theme = props.Theme,
							Dismissed = function()
								open(false)
							end,
							Render = Form,
						}),
					} :: any
				)
				else nil,
			forValues(attributes, Row),
			create("Frame")({
				Name = "Empty",
				Size = UDim2.new(1, 0, 0, EMPTY_HEIGHT),
				BackgroundColor3 = function()
					return palette().Background
				end,
				BorderSizePixel = 0,
				Visible = function()
					return #fluid.read(attributes) == 0
				end,
				Separator({
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.fromScale(0, 1),
					Color = function()
						return palette().RowLine
					end,
					Theme = props.Theme,
				}),
				Label({
					Position = UDim2.fromOffset(EMPTY_INSET, 0),
					Size = UDim2.new(1, -EMPTY_INSET, 1, 0),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = props.EmptyText or "No attributes",
					TextColor = "Muted",
					TextXAlignment = Enum.TextXAlignment.Left,
					Theme = props.Theme,
				}),
			}),
			childrenOf(props),
		} :: any
	)
end

return AttributeEditor
