local function rgb(red: number, green: number, blue: number): Color3
	return Color3.fromRGB(red, green, blue)
end

local M = Enum.Material

return {
	-- In the same order as Rarities.
	rarities = {
		rgb(196, 164, 124),
		rgb(122, 178, 96),
		rgb(82, 142, 204),
		rgb(168, 98, 196),
		rgb(240, 164, 52),
		rgb(232, 78, 88),
		rgb(196, 208, 255),
	},
	-- In the same order as the palette names in Kinds.
	palettes = {
		{ cap = rgb(226, 92, 48), accent = rgb(255, 204, 92), stem = rgb(244, 222, 190), material = M.Sand },
		{ cap = rgb(176, 220, 236), accent = rgb(88, 140, 196), stem = rgb(236, 244, 248), material = M.Ice },
		{ cap = rgb(124, 168, 74), accent = rgb(202, 214, 116), stem = rgb(196, 182, 140), material = M.Sand },
		{ cap = rgb(232, 168, 52), accent = rgb(122, 74, 34), stem = rgb(250, 232, 186), material = M.Marble },
		{ cap = rgb(124, 104, 176), accent = rgb(226, 142, 120), stem = rgb(204, 192, 214), material = M.Slate },
		{
			cap = rgb(248, 132, 112),
			accent = rgb(255, 232, 214),
			stem = rgb(250, 214, 196),
			material = M.SmoothPlastic,
		},
		{ cap = rgb(112, 122, 132), accent = rgb(220, 226, 230), stem = rgb(186, 190, 190), material = M.Slate },
		{ cap = rgb(156, 66, 136), accent = rgb(226, 168, 216), stem = rgb(224, 200, 216), material = M.Marble },
		{ cap = rgb(250, 226, 136), accent = rgb(214, 132, 62), stem = rgb(255, 246, 214), material = M.SmoothPlastic },
		{ cap = rgb(158, 76, 40), accent = rgb(84, 48, 36), stem = rgb(214, 176, 140), material = M.CorrodedMetal },
		{ cap = rgb(148, 220, 184), accent = rgb(36, 124, 108), stem = rgb(230, 246, 236), material = M.SmoothPlastic },
		{ cap = rgb(40, 42, 66), accent = rgb(112, 206, 220), stem = rgb(150, 152, 172), material = M.Marble },
		{ cap = rgb(232, 150, 170), accent = rgb(150, 40, 76), stem = rgb(250, 226, 230), material = M.Marble },
		{ cap = rgb(214, 190, 146), accent = rgb(130, 102, 74), stem = rgb(238, 224, 196), material = M.Sand },
		{ cap = rgb(76, 96, 122), accent = rgb(250, 220, 100), stem = rgb(176, 186, 196), material = M.Marble },
		{ cap = rgb(172, 216, 60), accent = rgb(56, 104, 44), stem = rgb(232, 240, 190), material = M.SmoothPlastic },
		{ cap = rgb(186, 30, 44), accent = rgb(250, 240, 226), stem = rgb(246, 222, 206), material = M.SmoothPlastic },
		{ cap = rgb(96, 168, 234), accent = rgb(250, 250, 240), stem = rgb(222, 236, 246), material = M.Marble },
		{ cap = rgb(190, 112, 66), accent = rgb(70, 158, 140), stem = rgb(232, 200, 170), material = M.Metal },
		{ cap = rgb(238, 232, 224), accent = rgb(190, 150, 206), stem = rgb(250, 248, 242), material = M.Marble },
		-- Only the secret mushroom.
		{ cap = rgb(58, 60, 112), accent = rgb(214, 224, 255), stem = rgb(206, 212, 236), material = M.Marble },
	},
}
