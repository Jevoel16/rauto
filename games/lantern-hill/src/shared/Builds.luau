export type Build = { id: string, name: string, price: number, income: number }

-- Saves store how many are built, so only add new ones at the end.
local Builds: { Build } = {
	{ id = "PaperBench", name = "Paper Bench", price = 0, income = 2 },
	{ id = "GluePot", name = "Glue Pot", price = 30, income = 2 },
	{ id = "InkDesk", name = "Ink Desk", price = 120, income = 6 },
	{ id = "Kiln", name = "Kiln", price = 700, income = 15 },
	{ id = "PaintRack", name = "Paint Rack", price = 2_400, income = 35 },
	{ id = "GlassOven", name = "Glass Oven", price = 7_500, income = 90 },
	{ id = "DryingLoft", name = "Drying Loft", price = 24_000, income = 250 },
	{ id = "RiverDock", name = "River Dock", price = 80_000, income = 700 },
	{ id = "FestivalStage", name = "Festival Stage", price = 260_000, income = 2_000 },
	{ id = "SkyLantern", name = "Sky Lantern", price = 900_000, income = 6_000 },
}

return Builds
