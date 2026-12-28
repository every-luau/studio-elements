--[=[
	@class TagEditor

	The tags of something: a pill for each, a cross to remove it, and a button that
	adds one, among the tags already used or with a new name.

	```luau
	TagEditor({
		Tags = { "Door", "Enemy" },
		Suggestions = { "Light" },
		Added = function(name)
			instance:AddTag(name)
		end,
		Removed = function(name)
			instance:RemoveTag(name)
		end,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const useAutoFocus = require("@hooks/useAutoFocus")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const forValues = require("@utils/forValues")
const normalizeOptions = require("@utils/normalizeOptions")
const resolveProp = require("@utils/resolveProp")

const Badge = require("@components/Badge")
const IconButton = require("@components/IconButton")
const Input = require("@components/Input")
const Label = require("@components/Label")
const OptionList = require("@components/OptionList")
const Popover = require("@components/Popover")
const Section = require("@components/Section")
const Separator = require("@components/Separator")

const create = fluid.create

const PADDING_X = 12
const PADDING_Y = 7
const GAP = 4
const BUTTON_SIZE = 20
const POPUP_WIDTH = 200
const POPUP_PADDING = 6
const LIST_HEIGHT = 160
const MAX_LENGTH = 100
const NEW_GROUP = "New"
const USED_GROUP = "Already used"

--[=[
	@interface Tag
	@within TagEditor
	.Name string
	.IsMixed boolean?

	`IsMixed` is for a tag that only a part of the selection has: its pill is an
	outline, and a click on it gives the tag to all.
]=]
export type Tag = { Name: string, IsMixed: boolean? }

--[=[
	@interface Props
	@within TagEditor
	.Tags CommonProps.UsedAs<{ string | Tag }>
	.Suggestions CommonProps.UsedAs<{ string }>?
	.Added ((name: string) -> ())?
	.Removed ((name: string) -> ())?
	.Text string?
	.EmptyText string?
	.Disabled CommonProps.UsedAs<boolean>?
	.Theme Theme.Palette?

	`Text` is the title of the section, "Tags" by default.
]=]
export type Props = CommonProps.CommonProps & {
	Tags: CommonProps.UsedAs<{ string | Tag }>,
	Suggestions: CommonProps.UsedAs<{ string }>?,
	Added: ((name: string) -> ())?,
	Removed: ((name: string) -> ())?,
	Text: string?,
	EmptyText: string?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Theme: Theme.Palette?,
}

--[=[
	@within TagEditor

	@param props TagEditor.Props
	@return Frame
]=]
local function TagEditor(props: Props)
	local palette = usePalette(props.Theme)
	local tagsProp = resolveProp(props.Tags) :: any
	local suggestions = resolveProp(props.Suggestions) :: any
	local disabled = resolveProp(props.Disabled)

	local expanded = fluid.source(true)
	local open = fluid.source(false)
	local query = fluid.source("")
	local searchBox: TextBox? = nil
	local controller: OptionList.Controller? = nil

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local tags = fluid.derive(function(): { [string]: boolean }
		local result: { [string]: boolean } = {}
		for _, tag in fluid.read(tagsProp) do
			if type(tag) == "string" then
				result[tag] = false
			else
				result[tag.Name] = tag.IsMixed == true
			end
		end

		return result
	end)

	local names = fluid.derive(function(): { string }
		local result: { string } = {}
		for name in tags() do
			table.insert(result, name)
		end

		table.sort(result)

		return result
	end)

	local function add(name: string)
		local trimmed = string.match(name, "^%s*(.-)%s*$") :: string
		if trimmed == "" or #trimmed > MAX_LENGTH or isDisabled() then
			return
		end

		if tags()[trimmed] ~= false and props.Added then
			props.Added(trimmed)
		end
	end

	local options = fluid.derive(function(): { normalizeOptions.OptionLike }
		local result: { normalizeOptions.OptionLike } = {}
		local typed = string.match(query(), "^%s*(.-)%s*$") :: string
		local known = fluid.read(suggestions) or {}

		for _, name: string in known do
			if tags()[name] ~= false then
				table.insert(result, { Value = name, Text = name, Icon = "tag", Group = USED_GROUP })
			end
		end

		if typed ~= "" and not table.find(known, typed) and tags()[typed] == nil then
			table.insert(result, { Value = typed, Text = `Create "{typed}"`, Icon = "plus-small", Group = NEW_GROUP })
		end

		return result
	end)

	local function Pill(name: string)
		local function isMixed(): boolean
			return tags()[name] == true
		end

		return create("TextButton")({
			Name = name,
			LayoutOrder = function()
				return table.find(names(), name) or 0
			end,
			Size = UDim2.fromOffset(0, 18),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = "",
			Active = isMixed,
			Activated = function()
				if isMixed() then
					add(name)
				end
			end,
			Badge({
				Text = name,
				Variant = "Accent",
				Appearance = function()
					return if isMixed() then "Outline" else "Soft"
				end,
				Theme = props.Theme,
				Removed = if props.Removed then function()
						if props.Removed and not isDisabled() then
							props.Removed(name)
						end
					end
					else nil,
			}),
		})
	end

	local function Popup()
		useAutoFocus(
			open,
			function()
				return searchBox
			end
		)

		fluid.effect(function()
			if open() then
				query("")
			end
		end)

		return
			Input(
				{
					LayoutOrder = 1,
					Placeholder = "Find or create a tag",
					Value = query,
					Changed = query,
					Theme = props.Theme,
					Ref = function(box: TextBox)
						searchBox = box
					end,
					Committed = function(_text: string, enterPressed: boolean)
						if enterPressed and controller and open() then
							controller.Submit()
						end
					end,
				} :: any
			),
			create("Frame")({
				Name = "Results",
				LayoutOrder = 2,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				OptionList({
					Options = options,
					Active = open,
					Value = nil :: any,
					Query = query,
					MaxHeight = LIST_HEIGHT,
					EmptyText = "Type a name",
					Theme = props.Theme,
					Ref = function(nextController)
						controller = nextController
					end,
					Activated = function(option)
						open(false)
						add(option.Value)
					end,
				}),
			})
	end

	return Section(
		{
			Name = props.Name or "TagEditor",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Text = props.Text or "Tags",
			Expanded = expanded,
			Activated = expanded,
			Theme = props.Theme,
			Trailing = if props.Added then IconButton(
					{
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE),
						Icon = "plus-small",
						Tooltip = function()
							return if open() then "" else "Add a tag"
						end,
						Disabled = disabled,
						Selected = open,
						Activated = function()
							open(not open())
						end,
						Theme = props.Theme,
						Popover({
							Name = "TagPopup",
							Open = open,
							Align = "End",
							Padding = POPUP_PADDING,
							Spacing = POPUP_PADDING,
							Width = POPUP_WIDTH,
							Theme = props.Theme,
							Dismissed = function()
								open(false)
							end,
							Render = Popup,
						}),
					} :: any
				)
				else nil,
			create("Frame")({
				Name = "Pills",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = function()
					return palette().Background
				end,
				BorderSizePixel = 0,
				create("UIPadding")({
					PaddingLeft = UDim.new(0, PADDING_X),
					PaddingRight = UDim.new(0, PADDING_X),
					PaddingTop = UDim.new(0, PADDING_Y),
					PaddingBottom = UDim.new(0, PADDING_Y),
				}),
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, GAP),
					Wraps = true,
				}),
				forValues(names, Pill),
				Label({
					Name = "Empty",
					Size = UDim2.fromOffset(0, 18),
					AutomaticSize = Enum.AutomaticSize.X,
					Text = props.EmptyText or "No tags",
					TextColor = "Muted",
					Visible = function()
						return #names() == 0
					end,
					Theme = props.Theme,
				}),
			}),
			Separator({
				LayoutOrder = 1,
				Color = function()
					return palette().RowLine
				end,
				Theme = props.Theme,
			}),
			childrenOf(props),
		} :: any
	)
end

return TagEditor
