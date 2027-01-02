# StudioElements

A UI kit for Roblox Studio plugins, styled after the ScriptingPlus window.
Every component follows the Studio theme, dark or light, and moves only when it
helps: short fades, folds and slides.

Each one has a story in `src/Stories`, to open with UI Labs. The `Showcase`
story puts them together in one plugin window.

Documentation: https://every-luau.github.io/studio-elements

## Install

StudioElements is not on a registry yet. Build it from this repository, with
[embr](https://github.com/ember-luau/ember/releases/latest):

```console
git clone https://github.com/every-luau/studio-elements.git
cd studio-elements
embr install
embr run build
```

This makes `game.rbxl`. Open it in Studio and copy `ServerStorage.studio_elements`
into your plugin.

## Component List

Ordered from most to least important for a Studio plugin.

### Tier 1 - foundational (everything else sits on these)

- ✅ Background
- ✅ Label - [shadcn](https://ui.shadcn.com/docs/components/label)
- ✅ Separator - [shadcn](https://ui.shadcn.com/docs/components/separator)
- ✅ Button - [shadcn](https://ui.shadcn.com/docs/components/button)
- ✅ Button Group - [shadcn](https://ui.shadcn.com/docs/components/button-group)
- ✅ Card - [shadcn](https://ui.shadcn.com/docs/components/card)
- ✅ ScrollFrame - closest shadcn equivalent: [Scroll Area](https://ui.shadcn.com/docs/components/scroll-area)
- ✅ Property - no shadcn equivalent, Studio-specific (name + value + editor row)
- ✅ Category / Section (Properties Category) - closest shadcn equivalent: [Accordion](https://ui.shadcn.com/docs/components/accordion)

- ✅ Header - no shadcn equivalent (closest: [Typography](https://ui.shadcn.com/docs/components/typography)): a title of level 1, 2 or 3, with a description, an icon and buttons
- ✅ Text - closest shadcn equivalent: [Typography](https://ui.shadcn.com/docs/components/typography). `Variant` picks the size and the color: `Body`, `Lead`, `Strong`, `Muted`, `Caption`, `Code`, `Quote`
- ✅ Alert - [shadcn](https://ui.shadcn.com/docs/components/alert): a tip, a success, a warning or an error

### Tier 2 - core interactive primitives

- ✅ Checkbox - [shadcn](https://ui.shadcn.com/docs/components/checkbox)
- ✅ Input - [shadcn](https://ui.shadcn.com/docs/components/input)
- ✅ Text Area (`TextArea`) - [shadcn](https://ui.shadcn.com/docs/components/textarea)
- ✅ Code Editor (`CodeEditor`) - no shadcn equivalent: line numbers, Luau colors, automatic indentation, suggestions from the real API of the engine, and what is wrong underlined while you type
- ✅ Numeric Input - same primitive as Input, Roblox-specific (Vector3/UDim2/number editing). Takes calculations: `16*2`, `+=5`
- ✅ Vector Input (`VectorInput`) - Roblox-specific: a vector or a `UDim2` in one field, each axis with its letter and color
- ✅ Switch - [shadcn](https://ui.shadcn.com/docs/components/switch)
- ✅ Toggle Button - closest shadcn equivalent: [Toggle](https://ui.shadcn.com/docs/components/toggle)
- ✅ Dropdown - closest shadcn equivalent: [Select](https://ui.shadcn.com/docs/components/select) or [Dropdown Menu](https://ui.shadcn.com/docs/components/dropdown-menu)
- ✅ Slider - [shadcn](https://ui.shadcn.com/docs/components/slider)
- ✅ Radio Button - closest shadcn equivalent: [Radio Group](https://ui.shadcn.com/docs/components/radio-group)

### Tier 3 - feedback, navigation & resizing

- ✅ Tooltip - [shadcn](https://ui.shadcn.com/docs/components/tooltip)
- ✅ Progress Bar - [shadcn](https://ui.shadcn.com/docs/components/progress)
- ✅ Loading Dots - no core shadcn equivalent (closest: [Skeleton](https://ui.shadcn.com/docs/components/skeleton))
- ✅ Nav. Bar (`NavBar`) - closest shadcn equivalent: [Tabs](https://ui.shadcn.com/docs/components/tabs). The list of tabs can change, and they share the whole width
- ✅ Resizable - [shadcn](https://ui.shadcn.com/docs/components/resizable). Nest one in another for a grid: the corner where two handles meet drags both. A panel has a minimum, and hides when it is dragged under half of it

### Tier 4 - overlays & composites

- ✅ Toaster - [shadcn](https://ui.shadcn.com/docs/components/sonner). Add messages with the `useToasts` hook
- ✅ Dialog - [shadcn](https://ui.shadcn.com/docs/components/dialog)
- ✅ Badge - [shadcn](https://ui.shadcn.com/docs/components/badge). Soft, solid or outlined, with an icon, a dot or a cross to remove it
- ✅ Combobox - [shadcn](https://ui.shadcn.com/docs/components/combobox)
- ✅ Sheet - [shadcn](https://ui.shadcn.com/docs/components/sheet)
- ✅ Drawer - [shadcn](https://ui.shadcn.com/docs/components/drawer)
- ✅ Hover Card - [shadcn](https://ui.shadcn.com/docs/components/hover-card)

### Tier 5 - niche / rare in a Studio plugin context

- ✅ Color Picker - no core shadcn component (community recipe only). Writes the numbers as RGB, Hex, HSV, HSL or `Color3`
- ✅ Command - [shadcn](https://ui.shadcn.com/docs/components/command)
- ✅ Carousel - [shadcn](https://ui.shadcn.com/docs/components/carousel)
- ✅ Date Picker - closest shadcn equivalent: [Calendar](https://ui.shadcn.com/docs/components/calendar) (shadcn's date picker is a Calendar + Popover recipe, not a standalone component)
- ✅ Number Sequence Picker - Roblox-specific (NumberSequence editing), no shadcn equivalent
- ✅ Color Sequence Picker - Roblox-specific (ColorSequence editing), no shadcn equivalent
- ✅ Instance Picker - Roblox-specific: click the field, then an instance in the Explorer
- ✅ Anchor Point (`AnchorPointField`) - Roblox-specific: a button with the value, that opens a picture of the object to drag the point on, by steps of 0.25, and a field to type any value: `0.1, 0.5`

### Studio panels

What it takes to build your own Explorer, Properties or Output:

- `TreeView`: a tree with icons, indent guides, Ctrl and Shift selection, a rectangle to select several rows, parents that stay in view, renaming, dragging, a filter and the arrow keys
- `PropertyGrid`: rows grouped in sections, with the editor that suits each value. Click a value to edit it, or use the arrows, Enter and the keyboard. Vectors unfold into one row per number, values that differ show a dash, and one line shares the room between names and values in every section. With `Pinned`, a row can also show at the very top. Drag the name of a number to change it, and right click a name to copy its value, as text or as Luau code, or to put the default back
- `PropertyRow`: one row of it, on its own
- `TagEditor`: the tags as pills, with a button that adds one
- `AttributeEditor`: a row per attribute, and a form to add, rename or retype one. An attribute can be an enum of your own, with the values you list
- `LogView`: messages with a color and an icon per kind, a time and a count. A click shows the whole text and its stack trace, and it follows the last line
- `VirtualList`: a scrolling list that only builds the rows on screen
- `Toolbar` and `IconButton`: the strip at the top of a panel
- `ContextMenu`: the menu of a right click

They know nothing about instances. The hooks that read the selection, the tree, the
properties or the Output of Studio are in [plugin-framework](https://github.com/every-luau/plugin-framework), which this
kit comes with.

```lua
Resizable({
	Panels = {
		{
			Render = function()
				return TreeView({
					Roots = { workspace },
					GetChildren = function(item)
						return item:GetChildren()
					end,
					GetText = function(item)
						return item.Name
					end,
					Selected = selected,
					SelectionChanged = selected,
				})
			end,
		},
		{
			Render = function()
				return PropertyGrid({
					Properties = {
						{ Name = "Speed", Category = "Motion", Min = 0, Get = speed, Set = speed },
					},
				})
			end,
		},
	},
})
```

### Search

The filter of `PropertyGrid`, and the one of `TreeView` with the `Matches` of
plugin-framework, understand more than names. Words that follow each other all have to match, and `or`
and parentheses work in both.

| In the tree | Finds |
| --- | --- |
| `is:BasePart` | a class, and the ones that inherit from it |
| `tag:Door` | a tag |
| `Transparency > 0.5` | a property or an attribute: `=`, `~=`, `>`, `>=`, `<`, `<=` |
| `Size.X = 4` | one part of a value |
| `Cart.*`, `Cart.**` | the children, or everything inside |

| In the properties | Finds |
| --- | --- |
| `modified` | what is not at its default value |
| `mixed` | what differs in the selection |
| `> 10`, `Size.X > 4` | a value |
| `is:pinned`, `is:readonly`, `is:Color3` | a state or a type |

### Copy and paste

`CopyButton` puts a text in the clipboard, and `CodeEditor` has one with `Copyable`.
Roblox does not let plugins do it, so the kit presses Ctrl+C for the user in a hidden
box. It has only been tried on Windows, and could stop working with a Studio update.

Nothing can read the clipboard: `PasteButton` opens a small field that is ready to
receive, and the user presses Ctrl+V.

### Icons

`Icon` draws any of the 826 icons Studio ships with, outlined or filled, by its
name. Every `Icon` prop of the kit takes the same values:

```lua
Button({ Text = "Delete", Icon = "trash-can" })
Button({ Text = "Favorite", Icon = "star-filled" })
Button({ Text = "Mine", Icon = "rbxassetid://18786011824" })

ContextMenu({
	Options = {
		{ Text = "Copy", Icon = "two-stacked-squares" },
		{ Text = "Rename", Icon = "pencil" },
	},
	-- ...
})
```

The `Icon` story shows them all with a search box: click one, then copy its name
from the field below. In a plugin, `IconPicker` is a field to choose one, and
`IconGrid` the grid inside it.

Roblox does not document this font, so an icon can change with a Studio update.
`node scripts/builder-icons.mjs` rebuilds the list from the installed Studio.

### Extras

Pieces the list above is built from, also exported:

- `MenuButton`: the wide menu row with an icon, a description and an arrow
- `RadioGroup`: a set of radio buttons that share one value
- `Popover`: an anchored panel for any content
- `SequenceField`: the field that opens a sequence picker in a popup
- `Calendar`: the month grid inside Date Picker
- `ColorPanel`: the color area inside Color Picker
- `AnchorPointPicker`: the square inside Anchor Point

## Keyboard

Roblox only sends key presses to a plugin window through the element under the
pointer. Escape, Enter and the arrow keys therefore work in an open popup while
the pointer is over the window, and the arrow keys do nothing while a text field
has focus. Two components work around it: Up and Down move in the suggestions of
`CodeEditor`, except Up on the first line of the code, and in the list of `Command`
and `Combobox` while you type in the search. `Arrows` of `Input` does the same for
your own list.

## License

MIT. See [LICENSE](LICENSE). Installed packages keep their own licenses.
