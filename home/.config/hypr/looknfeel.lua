-- Change the default Omarchy look'n'feel.

-- https://wiki.hypr.land/Configuring/Basics/Variables/#general
hl.config({
	general = {
		-- Window and border gaps
		gaps_in = 2,
		gaps_out = 2,
		border_size = 4,

		-- Change to niri-like side-scrolling layout.
		layout = "scrolling",
	},
	scrolling = {
		-- See only one column per screen instead of two.
		column_width = 0.97,
	},
	decoration = {
		-- Use round window corners.
		rounding = 6,

		-- Dim unfocused windows (0.0 = no dim, 1.0 = fully dimmed).
		-- dim_inactive = true,
		dim_strength = 0.5,
	},
})

-- https://wiki.hypr.land/Configuring/Basics/Variables/#decoration

-- https://wiki.hypr.land/Configuring/Basics/Variables/#animations
-- hl.config({
--   animations = {
--     -- Disable all animations.
--     enabled = false,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#layout
-- hl.config({
--   layout = {
--     -- Avoid overly wide single-window layouts on wide screens.
--     single_window_aspect_ratio = { 1, 1 },
--   },
-- })

-- https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/

-- Make all windows fully opaque, focused or not (overrides Omarchy's default and browser opacity).
o.window(".*", { opacity = "1 1" })
