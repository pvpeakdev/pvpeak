--!nocheck
-- PVPEAK server entry point.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

Players.CharacterAutoLoads = false

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
Net.CreateAll()

local Server = script.Parent
local MapBuilder = require(Server.MapBuilder)
local Stats = require(Server.Stats)
local Items = require(Server.Items)
local Actions = require(Server.Actions)
local Hazards = require(Server.Hazards)
local Round = require(Server.Round)

local seed = if Config.DailyMap then math.floor(os.time() / 86400) else Config.FixedSeed
ReplicatedStorage:SetAttribute("Seed", seed)
ReplicatedStorage:SetAttribute("Phase", "Loading")

print("[PVPEAK] Server starting, version " .. Config.Version)
local t0 = os.clock()
local map = MapBuilder.Build(seed)
print(string.format("[PVPEAK] Mountain #%d built in %.1fs", seed, os.clock() - t0))

Stats.Init(map)
Items.Init(map)
Items.ResetRound() -- loot is out from the start so you can explore during intermission
Actions.Init()
Hazards.Init(map)
Round.Init(map)

ReplicatedStorage:SetAttribute("MapReady", true)
