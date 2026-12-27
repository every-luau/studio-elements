--[=[
	@class Motion

	The timings every component animates with: short tweens that stop where they
	should. Colors and opacity fade, folds and panels slide, and nothing bounces or
	grows under the pointer.
]=]

const ripple = require("@pkg/ripple")

--[=[
	@interface Transition
	@within Motion
	.tween ripple.TweenOptions?
	.spring ripple.SpringOptions?

	One of the two, `spring` wins when both are set.
]=]
export type Transition = {
	tween: ripple.TweenOptions?,
	spring: ripple.SpringOptions?,
}

const Motion = {}

--[=[
	@within Motion
	@prop Fast Transition

	Hover and pressed colors.
]=]
Motion.Fast = { tween = { duration = 0.13, easing = "quadOut" } } :: Transition

--[=[
	@within Motion
	@prop Smooth Transition

	State changes: selected, disabled, focused.
]=]
Motion.Smooth = { tween = { duration = 0.18, easing = "quadOut" } } :: Transition

--[=[
	@within Motion
	@prop Slow Transition

	Backdrops and whole pages.
]=]
Motion.Slow = { tween = { duration = 0.24, easing = "quadOut" } } :: Transition

--[=[
	@within Motion
	@prop Glide Transition

	Folds, pages and panels.
]=]
Motion.Glide = { tween = { duration = 0.24, easing = "quartOut" } } :: Transition

--[=[
	@within Motion
	@prop Snappy Transition

	Popups, and thumbs that change side.
]=]
Motion.Snappy = { tween = { duration = 0.17, easing = "quartOut" } } :: Transition

--[=[
	@within Motion
	@prop FadeIn Transition

	What appears: popups, highlights, checks.
]=]
Motion.FadeIn = { tween = { duration = 0.14, easing = "quadOut" } } :: Transition

--[=[
	@within Motion
	@prop FadeOut Transition

	What goes away, a little slower than it came.
]=]
Motion.FadeOut = { tween = { duration = 0.22, easing = "quadOut" } } :: Transition

--[=[
	@within Motion
	@prop Follow Transition

	What tracks the pointer during a drag.
]=]
Motion.Follow = { tween = { duration = 0.05, easing = "quadOut" } } :: Transition

return table.freeze(Motion)
