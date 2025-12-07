--!strict

--[[
	PolygonMesh.lua
    MIT License 
    
    	- Howhow @ https://github.com/howhow2315
    		" A mesh tile generator using Roblox's EditableMesh system.
				Converts a polygon outline into a gridded mesh with vertex color/normal handles."
]]

-- Note: This module is flawed and not fully thought through. However the base concept is strong and can easily be expanded upon

-- Services
local AssetService = game:GetService("AssetService")

-- Constants
local VERTEX_BASE_ID = 2^32
local COLOR_BASE_ID = 3 * VERTEX_BASE_ID
local NORMAL_BASE_ID = 2 * VERTEX_BASE_ID

-- References
local DOUBLE_SIDED_MESH = script:WaitForChild("MeshPart")

-- Types
export type Grid = {
	Coordinate: {[number]: {[number]: number}},
	Ordered: {[number]: Vector3},
	Min: Vector2,
	Max: Vector2,
	Size: Vector2
}

export type PolygonMesh = {
	Mesh: EditableMesh,
	Part: MeshPart,
	Grid: Grid,
	Spacing: number
}

-- Converts a 3D position to discrete grid coordinates using the given spacing.
local function Hash2D(pos: Vector3, spacing: number): (number, number)
	local x = math.floor(pos.X / spacing + 0.5)
	local z = math.floor(pos.Z / spacing + 0.5)
	return x, z
end

-- Adds a triangle to the mesh and assigns vertex-specific color/normal channels.
local function MakeTriangle(mesh: EditableMesh, v1: number, v2: number, v3: number)
	local Face = mesh:AddTriangle(VERTEX_BASE_ID+v1, VERTEX_BASE_ID+v3, VERTEX_BASE_ID+v2)
	mesh:SetFaceColors(Face, {COLOR_BASE_ID+v1, COLOR_BASE_ID+v3, COLOR_BASE_ID+v2})
	mesh:SetFaceNormals(Face, {NORMAL_BASE_ID+v1, NORMAL_BASE_ID+v3, NORMAL_BASE_ID+v2})				
end

-- Constructs an EditableMesh from a set of grid hashed 2D-aligned points.
local function CreateMeshFromGridPoints(points: {Vector3}, spacing: number): EditableMesh
	local mesh = AssetService:CreateEditableMesh()
	local grid = {}
	
	local i = 0
	for _, pos in pairs(points) do
		i += 1
		local x, z = Hash2D(pos, spacing)

		grid[x] = grid[x] or {}
		local x0 = grid[x]
		x0[z] = i

		mesh:AddVertex(pos)
		mesh:AddColor(Color3.new(0, 0, 0), 1)
		mesh:AddNormal(Vector3.yAxis)
	end
	
	local function GetSmallest(tbl)
		local smallest
		for v in tbl do
			if not smallest or v < smallest then
				smallest = v
			end
		end

		return smallest or 0
	end

	-- Loop over each grid cell and attempt to form one or two triangles with neighboring vertices
	for x: number, x0 in grid do
		for z: number, i1 in x0 do
			local x1 = grid[x + 1]
			local i3 = x0[z + 1]

			local i2 = x1 and x1[z]
			local i4 = x1 and x1[z + 1]
			
			-- Find the secret i5 from the base row
			if z == GetSmallest(x0) then				
				local i5 = x1 and x1[z - 1]
				if i2 and i5 then
					MakeTriangle(mesh, i1, i5, i2)
				end
			end

			if i2 and i3 then
				MakeTriangle(mesh, i1, i2, i3)
				if i4 then
					MakeTriangle(mesh, i2, i4, i3)
				end
			elseif i2 and i4 then
				MakeTriangle(mesh, i1, i2, i4)
			elseif i3 and i4 then
				MakeTriangle(mesh, i1, i4, i3)
			end
		end
	end

	return mesh
end

-- Gets the extents of a list of points
local function GetBoundingBox(points: {Vector3}): (Vector3, Vector3)
	local min = points[1]
	local max = points[1]

	for _, v in points do
		min = Vector3.new(
			math.min(min.X, v.X),
			math.min(min.Y, v.Y),
			math.min(min.Z, v.Z)
		)
		max = Vector3.new(
			math.max(max.X, v.X),
			math.max(max.Y, v.Y),
			math.max(max.Z, v.Z)
		)
	end

	return min, max
end

-- Standard even-odd winding test for 2D point-in-polygon.
local function PointInPolygon2D(point: Vector2, polygon: {Vector2}): boolean
	local inside = false
	local j = #polygon

	for i = 1, #polygon do
		local pi = polygon[i]
		local pj = polygon[j]
		if ((pi.Y > point.Y) ~= (pj.Y > point.Y)) and
			(point.X < (pj.X - pi.X) * (point.Y - pi.Y) / (pj.Y - pi.Y + 1e-10) + pi.X) then
			inside = not inside
		end
		j = i
	end

	return inside
end

-- Fills a 2D polygon with a uniform square grid of 3D vertices (XZ plane).
local function GenerateUniformPolygonGrid(corners: {Vector3}, spacing: number): Grid
	local polygon2D = {}
	for _, v in corners do
		table.insert(polygon2D, Vector2.new(v.X, v.Z))
	end

	local min, max = GetBoundingBox(corners)

	local grid: {[number]: {[number]: number}} = {}
	local ordered: {[number]: Vector3} = {}

	local i = 1
	local minX, maxX = min.X, max.X
	local minZ, maxZ = min.Z, max.Z
	
	for x = minX, maxX, spacing do
		grid[x] = {}
		for z = minZ, maxZ, spacing do
			local pos2D = Vector2.new(x, z)
			if PointInPolygon2D(pos2D, polygon2D) then
				local worldPos = Vector3.new(x, min.Y, z)
				grid[x][z] = i
				table.insert(ordered, worldPos)

				i += 1
			end
		end
	end
	
	return {
		Coordinate = grid,
		Ordered = ordered,
		Min = Vector2.new(minX, minZ),
		Max = Vector2.new(maxX, maxZ),
		Size = Vector2.new(maxX - minX, maxZ - minZ),
	}
end

-- Generates and returns a mesh part from a polygon outline.
local function CreateMeshPart(corners: {Vector3}, spacing: number, doubleSided: true?): PolygonMesh
	local grid = GenerateUniformPolygonGrid(corners, spacing)
	local mesh = CreateMeshFromGridPoints(grid.Ordered, spacing)
	local meshPart = AssetService:CreateMeshPartAsync(Content.fromObject(mesh))
	local part do
		if doubleSided then
			part = DOUBLE_SIDED_MESH:Clone()
			part:ApplyMesh(meshPart)
			part.Size = meshPart.Size
		else
			part = meshPart
		end
	end
		
	return {
		Mesh = mesh,
		Part = part,
		Grid = grid,
		Spacing = meshPart.Size.X
	}
end

return {
	new = CreateMeshPart
}