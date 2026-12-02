--!nocheck
-- Every item in PVPEAK. Kind: "weapon" | "sabotage" | "aid" | "food"

local ItemDefs = {
	-- Weapons
	IcePick = {
		Name = "Ice Pick",
		Kind = "weapon",
		Cooldown = 0.9,
		Tip = "Swing to knock nearby rivals off the wall. Also cuts ropes and pitons.",
	},
	Slingshot = {
		Name = "Slingshot",
		Kind = "weapon",
		Cooldown = 0.8,
		Uses = 12,
		Tip = "Aim and fire. A good shot peels a climber right off the rock.",
	},
	GaleHorn = {
		Name = "Gale Horn",
		Kind = "weapon",
		Cooldown = 2,
		Uses = 3,
		Tip = "A blast of wind that throws everyone in front of you off their feet.",
	},

	-- Sabotage
	GreaseJar = {
		Name = "Grease Jar",
		Kind = "sabotage",
		Cooldown = 1,
		Uses = 2,
		Tip = "Throw it at a wall or path. Anyone climbing through it slips and burns stamina.",
	},
	BearTrap = {
		Name = "Bear Trap",
		Kind = "sabotage",
		Cooldown = 1,
		Uses = 1,
		Tip = "Set it on a ledge. It snaps shut on the next rival who steps on it.",
	},
	Boulder = {
		Name = "Boulder",
		Kind = "sabotage",
		Cooldown = 1,
		Uses = 1,
		Tip = "Roll it off a ledge and let gravity deal with whoever is below.",
	},
	SlickPeel = {
		Name = "Slick Peel",
		Kind = "sabotage",
		Cooldown = 0.6,
		Uses = 2,
		Tip = "Drop it on a narrow ledge. Classic.",
	},

	-- Climbing aids
	Rope = {
		Name = "Rope",
		Kind = "aid",
		Cooldown = 1,
		Uses = 1,
		Tip = "Stand at a ledge edge, face out and drop a rope. Anyone can use it, and anyone can cut it.",
	},
	Piton = {
		Name = "Piton",
		Kind = "aid",
		Cooldown = 0.8,
		Uses = 3,
		Tip = "While climbing, hammer in a tiny foothold to rest on.",
	},
	GrappleHook = {
		Name = "Grappling Hook",
		Kind = "aid",
		Cooldown = 1.5,
		Uses = 3,
		Tip = "Aim at rock up to 70 studs away and get yanked toward it.",
	},

	-- More weapons & sabotage
	Bola = {
		Name = "Bola",
		Kind = "weapon",
		Cooldown = 1.2,
		Uses = 3,
		Tip = "Throw it at a rival. They get tangled, lose their grip and fall.",
	},
	SmokeBomb = {
		Name = "Smoke Bomb",
		Kind = "sabotage",
		Cooldown = 1,
		Uses = 2,
		Tip = "Throw it to fill an area with thick smoke. Good for hiding, better for confusing.",
	},
	FrostFlask = {
		Name = "Frost Flask",
		Kind = "sabotage",
		Cooldown = 1,
		Uses = 2,
		Tip = "Throw it at a wall. The rock freezes over and drains climbers' stamina fast.",
	},

	-- Food & medicine
	Berries = { Name = "Wild Berries", Kind = "food", Cooldown = 0.5, Uses = 1, Tip = "Takes the edge off hunger." },
	TrailBar = { Name = "Trail Bar", Kind = "food", Cooldown = 0.5, Uses = 1, Tip = "A dense, filling snack. Cures a lot of hunger." },
	EnergyDrink = { Name = "Summit Fizz", Kind = "food", Cooldown = 0.5, Uses = 1, Tip = "10 seconds of free stamina. Do something reckless." },
	Bandage = { Name = "Bandage", Kind = "food", Cooldown = 0.5, Uses = 1, Tip = "Patches up injuries." },
	HotCocoa = { Name = "Hot Cocoa", Kind = "food", Cooldown = 0.5, Uses = 1, Tip = "Warms you up and keeps the cold away for a while." },
	OddMushroom = { Name = "Odd Mushroom", Kind = "food", Cooldown = 0.5, Uses = 1, Tip = "Probably fine. Probably." },
}

ItemDefs.KindColors = {
	weapon = Color3.fromRGB(255, 120, 90),
	sabotage = Color3.fromRGB(200, 120, 255),
	aid = Color3.fromRGB(120, 200, 255),
	food = Color3.fromRGB(140, 235, 120),
}

return ItemDefs
