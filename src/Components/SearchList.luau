--[=[
	@class SearchList

	A search box on top of an `OptionList`, the inside of `Combobox` and
	`Command`. The box takes the keyboard focus when the list opens, and is
	emptied for the next time. The up and down arrows move in the list while you type.
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Icons = require("@config/Icons")
const Theme = require("@config/Theme")

const useAutoFocus = require("@hooks/useAutoFocus")
const normalizeOptions = require("@utils/normalizeOptions")

const Input = require("@components/Input")
const OptionList = require("@components/OptionList")
const Separator = require("@components/Separator")

const create = fluid.create

const SEARCH_HEIGHT = 28

--[=[
	@interface Props
	@within SearchList
	.Options CommonProps.UsedAs<{ normalizeOptions.OptionLike }>
	.Active () -> boolean
	.Activated (option: normalizeOptions.Option) -> ()
	.Value CommonProps.UsedAs<any>
	.Typed (() -> string)?
	.Placeholder CommonProps.UsedAs<string>?
	.EmptyText string?
	.MaxHeight number?
	.SearchHeight number?
	.Theme Theme.Palette?

	`Typed` is what the search starts with each time it opens.
]=]
export type Props = {
	Options: CommonProps.UsedAs<{ normalizeOptions.OptionLike }>,
	Active: () -> boolean,
	Activated: (option: normalizeOptions.Option) -> (),
	Value: CommonProps.UsedAs<any>,
	Typed: (() -> string)?,
	Placeholder: CommonProps.UsedAs<string>?,
	EmptyText: string?,
	MaxHeight: number?,
	SearchHeight: number?,
	Theme: Theme.Palette?,
}

--[=[
	@within SearchList

	@param props SearchList.Props
	@return { Instance }
]=]
local function SearchList(props: Props): { Instance }
	local query = fluid.source("")
	local searchBox: TextBox? = nil
	local controller: OptionList.Controller? = nil

	local function move(direction: number)
		if controller and props.Active() then
			controller.Move(direction)
		end
	end

	local search = create("Frame")({
		Name = "Search",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, props.SearchHeight or SEARCH_HEIGHT),
		BackgroundTransparency = 1,
		create("UIPadding")({
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 8),
		}),
		Input(
			{
				Size = UDim2.fromScale(1, 1),
				Bare = true,
				Clearable = true,
				Icon = Icons.Search,
				Placeholder = props.Placeholder or "Search anything here...",
				Value = query,
				Changed = query,
				Arrows = move,
				Tabbed = move,
				Theme = props.Theme,
				Committed = function(_text: string, enterPressed: boolean)
					if enterPressed and controller and props.Active() then
						controller.Submit()
					end
				end,
				Ref = function(box: TextBox)
					searchBox = box
				end,
			} :: any
		),
	})

	local results = create("Frame")({
		Name = "Results",
		LayoutOrder = 3,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		OptionList({
			Options = props.Options,
			Value = props.Value,
			Active = props.Active,
			Query = query,
			MaxHeight = props.MaxHeight,
			EmptyText = props.EmptyText,
			Theme = props.Theme,
			Activated = props.Activated,
			Ref = function(nextController)
				controller = nextController
			end,
		}),
	})

	useAutoFocus(
		props.Active,
		function()
			return searchBox
		end
	)

	fluid.effect(function()
		if props.Active() then
			query(if props.Typed then props.Typed() else "")
		end
	end)

	return {
		search,
		Separator({ LayoutOrder = 2, Theme = props.Theme } :: any),
		results,
	}
end

return SearchList
