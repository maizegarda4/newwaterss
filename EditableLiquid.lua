--!strict

--[[
	Liquid.lua
    MIT License 
    
    	- Howhow @ https://github.com/howhow2315
    		"A simple wrapper for managing a LiquidActor instance."
]]

-- Services
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- References
local RunContext = RunService:IsServer() and game:GetService("ServerScriptService") 
	or game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
local Controller = script:WaitForChild("LiquidActor")
local WaitForAttribute = require(ReplicatedStorage:WaitForChild("WaitForAttribute"))

-- Types
type Grid = {
	Coordinate: {[number]: {[number]: number}},
	Ordered: {[number]: Vector3},
	Min: Vector2,
	Max: Vector2,
	Size: Vector2
}

type PolygonMesh = {
	Mesh: EditableMesh,
	Part: MeshPart,
	Grid: Grid,
	Spacing: number
}

type WaveConfig = {
	count: number,
	deltaF: number,
	peakFrequency: number,
	alpha: number,
	gamma: number,
	scale: number
}

type LiquidConfig = {
	Colors: {Color3},
	Position: Vector3,
	Polygon: PolygonMesh,
	WaveConfig: WaveConfig,
	Seed: number?,
	WaveScale: number?,
}

-- Class
local Liquid = {}
Liquid.__index = Liquid
Liquid.__type = "Liquid"

-- Creates and initializes a new LiquidActor controller.
function Liquid.new(config: LiquidConfig)
	local self = setmetatable({}, Liquid)
	
	-- References
	local actor: Actor = Instance.new("Actor")
	self.Actor = actor

	local controller = Controller:Clone()
	controller.Parent = actor
	
	actor.Parent = RunContext
	controller.Enabled = true
	
	WaitForAttribute(actor, "Loaded")
	actor:SendMessage("Initialize", config)
	
	-- Wait until the LiquidActor reports it's ready before returning
	WaitForAttribute(actor, "Ready")
	self:SetEnabled(true)
	
	return self
end

-- Enables or disables mesh updates by binding or unbinding the render step
function Liquid:SetEnabled(state: boolean)
	if state then
		self.Actor:SendMessage("Connect")
	else
		self.Actor:SendMessage("Disconnect")
	end
end

-- Updates the follow target used to offset wave sampling in world space
function Liquid:SetFollowPart(part: BasePart)
	self.Actor:SendMessage("SetFollowPart", part)
end

return Liquid