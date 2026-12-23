--!strict
-- Tunable gameplay values. Prices and timings here are fictional design choices.

local GameConfig = {
	ExperienceName = "Buplix — My Sub Shop",
	Slogan = "Where Slicing Is a Pleasure",
	MaxPlayers = 2,
	DefaultDifficulty = "Standard",
	ShiftMinutes = {
		Quick = 15,
		Standard = 30,
		Extended = 60,
	},
	CustomerSpawnSecondsSolo = 28,
	CustomerSpawnSecondsDuo = 18,
	PatienceSeconds = {
		Training = 240,
		Standard = 150,
		Realistic = 110,
	},
	InteractDistance = 10,
	SliceThicknessMm = {
		Shaved = 0.6,
		VeryThin = 1.0,
		Thin = 1.6,
		Regular = 2.4,
		Thick = 3.6,
	},
	-- Grams per slice at Regular thickness. Other thicknesses scale linearly.
	SliceGramsRegular = {
		Meat = 18,
		Cheese = 14,
	},
	LoafLengthMm = {
		Meat = 280,
		Cheese = 220,
	},
	PaperGrams = 4,
	ScaleCapacityLb = 30,
	ScaleDivisionLb = 0.01,
	LabelRollCount = 40,
	HalfMeatTargetOz = 3.0,
	WholeMeatTargetOz = 6.0,
	HalfCheeseTargetOz = 1.5,
	WholeCheeseTargetOz = 3.0,
	PortionTolerance = 0.18,
	StartingCashDisplay = false,
}

return GameConfig
