--!nocheck
-- PVPEAK client entry point.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Client = script.Parent

local Atmosphere = require(Client.Atmosphere)
local Movement = require(Client.Movement)
local HUD = require(Client.HUD)
local Tools = require(Client.Tools)
local CameraFX = require(Client.CameraFX)
local BodyCam = require(Client.BodyCam)
local Hotbar = require(Client.Hotbar)
local Birds = require(Client.Birds)

player.CameraMaxZoomDistance = 35

Atmosphere.Init()
HUD.Init(Movement, Atmosphere, BodyCam)
Hotbar.Init()

if not ReplicatedStorage:GetAttribute("MapReady") then
	ReplicatedStorage:GetAttributeChangedSignal("MapReady"):Wait()
end

Movement.Init()
Tools.Init(Movement)
CameraFX.Init(Movement)
BodyCam.Init()
Birds.Init()
