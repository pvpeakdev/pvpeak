--!nocheck
-- Zone definitions: terrain materials, hazards and the atmosphere each zone gets on the client.

local Zones = {}

Zones.List = {
	{
		Id = "Shore",
		Name = "THE SHORE",
		Subtitle = "Every climb begins with sand in your boots",
		MinY = -10000,
		Color = Color3.fromRGB(120, 205, 180),
		Wall = Enum.Material.Sandstone,
		Floor = Enum.Material.Grass,
		Alt = Enum.Material.Limestone,
		AltChance = 0.3,
		Cold = false,
		Light = { ClockTime = 16.7, Brightness = 2.6, OutdoorAmbient = Color3.fromRGB(132, 120, 112), ExposureCompensation = 0.1 },
		Atmosphere = { Density = 0.3, Offset = 0.15, Color = Color3.fromRGB(214, 188, 152), Decay = Color3.fromRGB(110, 122, 138), Glare = 0.35, Haze = 1.6 },
		Grade = { TintColor = Color3.fromRGB(255, 243, 228), Saturation = 0.12, Contrast = 0.1, Brightness = 0.02 },
		Bloom = 0.55,
		SunRays = 0.07,
		Particles = "Motes",
	},
	{
		Id = "Jungle",
		Name = "THE TANGLE",
		Subtitle = "Thick air. Sharp thorns. Watch your grip.",
		MinY = 160,
		Color = Color3.fromRGB(95, 170, 80),
		Wall = Enum.Material.Rock,
		Floor = Enum.Material.LeafyGrass,
		Alt = Enum.Material.Mud,
		AltChance = 0.25,
		Cold = false,
		Light = { ClockTime = 15.2, Brightness = 2.2, OutdoorAmbient = Color3.fromRGB(100, 120, 98), ExposureCompensation = 0 },
		Atmosphere = { Density = 0.47, Offset = 0.05, Color = Color3.fromRGB(150, 182, 140), Decay = Color3.fromRGB(70, 96, 76), Glare = 0.1, Haze = 2.4 },
		Grade = { TintColor = Color3.fromRGB(232, 255, 232), Saturation = 0.18, Contrast = 0.12, Brightness = -0.01 },
		Bloom = 0.65,
		SunRays = 0.12,
		Particles = "Fireflies",
	},
	{
		Id = "Alpine",
		Name = "THE FROSTLINE",
		Subtitle = "Ice bites. Stay near the fire.",
		MinY = 380,
		Color = Color3.fromRGB(150, 200, 240),
		Wall = Enum.Material.Slate,
		Floor = Enum.Material.Snow,
		Alt = Enum.Material.Ice,
		AltChance = 0.35,
		Cold = true,
		ColdMult = 1,
		Light = { ClockTime = 14.3, Brightness = 3, OutdoorAmbient = Color3.fromRGB(140, 150, 172), ExposureCompensation = 0.15 },
		Atmosphere = { Density = 0.42, Offset = 0.2, Color = Color3.fromRGB(202, 216, 236), Decay = Color3.fromRGB(150, 164, 190), Glare = 0.6, Haze = 1.3 },
		Grade = { TintColor = Color3.fromRGB(228, 238, 255), Saturation = -0.15, Contrast = 0.08, Brightness = 0.03 },
		Bloom = 0.8,
		SunRays = 0.05,
		Particles = "Snow",
	},
	{
		Id = "Caldera",
		Name = "THE ASHEN CALDERA",
		Subtitle = "The mountain breathes fire.",
		MinY = 620,
		Color = Color3.fromRGB(235, 110, 60),
		Wall = Enum.Material.Basalt,
		Floor = Enum.Material.Ground,
		Alt = Enum.Material.CrackedLava,
		AltChance = 0.14,
		Cold = false,
		Light = { ClockTime = 17.9, Brightness = 2, OutdoorAmbient = Color3.fromRGB(130, 92, 80), ExposureCompensation = 0 },
		Atmosphere = { Density = 0.55, Offset = 0.1, Color = Color3.fromRGB(196, 124, 92), Decay = Color3.fromRGB(92, 42, 32), Glare = 0.2, Haze = 2.8 },
		Grade = { TintColor = Color3.fromRGB(255, 222, 205), Saturation = 0.05, Contrast = 0.18, Brightness = -0.02 },
		Bloom = 0.9,
		SunRays = 0.15,
		Particles = "Embers",
	},
	{
		Id = "Summit",
		Name = "THE PEAK",
		Subtitle = "Only one stands here first.",
		MinY = 840,
		Color = Color3.fromRGB(255, 225, 140),
		Wall = Enum.Material.Rock,
		Floor = Enum.Material.Snow,
		Alt = Enum.Material.Basalt,
		AltChance = 0.3,
		Cold = true,
		ColdMult = 1.4,
		Light = { ClockTime = 17.4, Brightness = 3.2, OutdoorAmbient = Color3.fromRGB(150, 140, 160), ExposureCompensation = 0.2 },
		Atmosphere = { Density = 0.24, Offset = 0.4, Color = Color3.fromRGB(226, 206, 255), Decay = Color3.fromRGB(120, 110, 160), Glare = 1.2, Haze = 0.6 },
		Grade = { TintColor = Color3.fromRGB(255, 246, 236), Saturation = 0.08, Contrast = 0.12, Brightness = 0.04 },
		Bloom = 0.7,
		SunRays = 0.2,
		Particles = "Summit",
	},
}

Zones.ById = {}
for index, zone in Zones.List do
	zone.Index = index
	Zones.ById[zone.Id] = zone
end

function Zones.GetZoneForY(y)
	for i = #Zones.List, 1, -1 do
		local zone = Zones.List[i]
		if y >= zone.MinY then
			return zone, i
		end
	end
	return Zones.List[1], 1
end

return Zones
