--!strict

--[[
	LiquidActor.lua
    MIT License 
    
    	- Howhow @ https://github.com/howhow2315
    		"A Roblox Actor that animates an EditableMesh to simulate water surface displacement.
				Uses a JONSWAP spectrum for wave motion and a gradient map to visualize wave height."
]]

-- Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Imports
local JONSWAP = require(ReplicatedStorage:WaitForChild("JONSWAP"))
local GradientMap = require(ReplicatedStorage:WaitForChild("GradientMap"))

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
	WaveScale: number,
	Position: Vector3,
	Polygon: PolygonMesh,
	WaveConfig: WaveConfig,
	Seed: number?,
}

-- References
local actor = script:GetActor()

-- Constants
local RENDER_RATE = 1 / (30) -- Less than 30fps causes tiling tearing
local SAMPLE_RATE = RENDER_RATE --1 / (10) -- Cannot properly tile if render and sample rates are different. Interpolation mismatches cause a seam

local VERTEX_BASE_ID = 2^32
local NORMAL_BASE_ID = 2 * VERTEX_BASE_ID
local COLOR_BASE_ID = 3 * VERTEX_BASE_ID

-- Initializes the liquid simulation with wave and mesh configuration.
-- This binds the actor to follow a target part and continuously deform the mesh surface.
actor:BindToMessage("Initialize", function(config)
	local follow: BasePart = config.Follow
	local waveScale = config.WaveScale or 1

	local polyMesh = config.Polygon
	local position = config.Position
	local part: BasePart = polyMesh.Part
	local mesh = polyMesh.Mesh
	local spacing: number = polyMesh.Spacing
	local spacing2 = spacing * 2
	local grid = polyMesh.Grid
	local vertices = grid.Ordered
	local verticeCount = #vertices
	local coordinates = grid.Coordinate

	local WaveSpectrum = JONSWAP.new(config.WaveConfig, config.Seed, waveScale)
	local peakHeight = WaveSpectrum.PeakHeight * waveScale

	local BlendedColor = GradientMap.new(config.Colors)

	task.desynchronize()

	-- Stored from last physics step
	local intializedAt = os.clock()
	local Previous: {[number]: Vector3} = table.create(verticeCount)
	local Next: {[number]: Vector3} = table.create(verticeCount)
	local LastUpdate = intializedAt

	for i, pos in ipairs(vertices) do
		Previous[i] = WaveSpectrum:Sample(intializedAt, Vector2.new(pos.X, pos.Z))
		Next[i] = WaveSpectrum:Sample(intializedAt + SAMPLE_RATE, Vector2.new(pos.X, pos.Z))
	end

	local displacements: {[number]: Vector3} = table.create(verticeCount)
	local worldPositions: {[number]: Vector3} = table.create(verticeCount)
	local colors: {[number]: Color3} = table.create(verticeCount)
	local normals: {[number]: Vector3} = table.create(verticeCount)

	local function Update(t: number)
		task.desynchronize()

		local fP = follow and follow.Position
		local add: Vector3 = fP and Vector3.new(fP.X, 0, fP.Z) + position or position

		--local alpha = math.clamp((t - LastUpdate) / SAMPLE_RATE, 0, 1)

		--local doCompute = alpha == 1
		--if doCompute then
		--	LastUpdate = t
		--	alpha = 0
		--end

		for i = 1, verticeCount do
			local pos: Vector3 = vertices[i]
			
			--if doCompute then
				--Previous[i] = Next[i]
				--Next[i] = WaveSpectrum:Sample(t, Vector2.new(pos.X + add.X, pos.Z + add.Z))
			--end

			local x, z = pos.X, pos.Z
			
			-- Interpolate vertex displacement and compute world position
			local disp = WaveSpectrum:Sample(t, Vector2.new(pos.X + add.X, pos.Z + add.Z)) --Previous[i]:Lerp(Next[i], alpha)
			local height = disp.Y
			local worldPos = Vector3.new(x, 0, z) + disp

			worldPositions[i] = worldPos
			colors[i] = BlendedColor:Get(height, peakHeight)
		end

		task.synchronize()

		if part.Position ~= add then
			part.Position = add
		end

		for i = 1, verticeCount do
			mesh:SetPosition(VERTEX_BASE_ID + i, worldPositions[i])
			mesh:SetColor(COLOR_BASE_ID + i, colors[i])
		end
	end
	
	-- Periodically update the mesh every RENDER_RATE seconds
	-- Keeps visuals smooth by interpolating between wave samples
	local lastUpdate = 0
	local function RenderStep()
		local timestamp = os.clock()
		if timestamp - lastUpdate > RENDER_RATE then
			lastUpdate = timestamp
			--debug.profilebegin("Liquid")
			Update(timestamp)
			--debug.profileend()
		end
	end
	
	-- Allows external scripts to connect, disconnect, or set follow target dynamically
	local connection: RBXScriptConnection?
	local function Connect()
		if not connection then
			connection = RunService.RenderStepped:Connect(RenderStep)
		end
	end

	local function Disconnect()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end
	
	-- Sets a new part for the mesh to follow cause its cool
	local function SetFollowPart(part: BasePart)
		follow = part
	end

	task.synchronize()

	actor:BindToMessage("Connect", Connect)
	actor:BindToMessage("Disconnect", Disconnect)
	actor:BindToMessage("SetFollowPart", SetFollowPart)

	actor:SetAttribute("Ready", true)
end)
actor:SetAttribute("Loaded", true)