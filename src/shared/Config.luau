--!nocheck
-- PVPEAK global tuning. Change numbers here to rebalance the game.

local Config = {}

Config.Version = "v6 (organic mountain)" -- shown in the corner of the screen and in Output

-- Rounds
Config.MinPlayers = 1 -- 1 so you can test solo in Studio. Raise to 2+ for a live server.
Config.IntermissionTime = 15
Config.CountdownTime = 5
Config.RaceTime = 12 * 60
Config.ResultsTime = 10
Config.MaxFinishers = 3 -- round ends when this many players reach the peak
Config.RespawnTime = 4

-- Map
Config.DailyMap = true -- new mountain layout every 24h (like the reference game)
Config.FixedSeed = 1337 -- used when DailyMap = false
Config.Map = {
	Tiers = 16,
	PeakY = 880,
	BaseY = 10,
	WaterLevel = 6,
}

Config.MaxInventory = 6

-- Movement / stamina (client side)
Config.Stamina = {
	Max = 100,
	RegenPerSec = 24,
	RegenDelay = 0.7,
	WalkSpeed = 15,
	SprintSpeed = 24,
	SprintDrain = 10,
	JumpCost = 5,
	ClimbSpeed = 8,
	ClimbIdleDrain = 4,
	ClimbMoveDrain = 9,
	LungeCost = 14,
	IceMultiplier = 1.6,
	GreaseMultiplier = 3,
	ShoveCost = 15,
	ShoveCooldown = 1.6,
}

-- Survival stats (server side). Effective max stamina = 100 - Injury - Hunger - Cold
Config.Stats = {
	HungerPerSec = 0.12,
	ColdPerSec = 0.35,
	ColdRecoverPerSec = 3,
	CampfireRadius = 26,
	CampfireHealPerSec = 0.6,
	CampfireWarmPerSec = 8,
	FallSafeSpeed = 55,
	FallDamagePerSpeed = 0.42,
	KOThreshold = 97,
	RespawnHungerCap = 40,
}

-- Optional ambient audio. Paste sound asset ids from the Creator Store, e.g. "rbxassetid://1234567".
-- Left empty on purpose so the game never references audio you don't own.
Config.Sounds = {
	Shore = "",
	Jungle = "",
	Alpine = "",
	Caldera = "",
	Summit = "",
	Campfire = "",
	Hit = "",
	Finish = "",
}

return Config
