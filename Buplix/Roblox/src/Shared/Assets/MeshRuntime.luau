--!strict
-- Builds MeshParts from original generated mesh modules.
-- EditableMesh content is session-only; source meshes stay in the repository.

local AssetService = game:GetService("AssetService")

local MeshRuntime = {}

-- Blender sources are authored in meters. Roblox characters are about 5 studs tall,
-- so one meter is converted to 3.57 studs.
local METERS_TO_STUDS = 3.57

local cache: { [string]: any } = {}
local imageCache: { [string]: any } = {}

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function decodeBase64(data: string): buffer
	local clean = string.gsub(data, "[^%w%+%/%=]", "")
	local outLen = math.floor(#clean * 3 / 4)
	if string.sub(clean, -2) == "==" then
		outLen -= 2
	elseif string.sub(clean, -1) == "=" then
		outLen -= 1
	end
	local buf = buffer.create(outLen)
	local write = 0
	local i = 1
	while i <= #clean do
		local c1 = string.find(B64, string.sub(clean, i, i), 1, true) or 1
		local c2 = string.find(B64, string.sub(clean, i + 1, i + 1), 1, true) or 1
		local c3ch = string.sub(clean, i + 2, i + 2)
		local c4ch = string.sub(clean, i + 3, i + 3)
		local c3 = if c3ch == "=" then 0 else (string.find(B64, c3ch, 1, true) or 1)
		local c4 = if c4ch == "=" then 0 else (string.find(B64, c4ch, 1, true) or 1)
		c1 -= 1
		c2 -= 1
		c3 -= 1
		c4 -= 1
		local n = bit32.lshift(c1, 18) + bit32.lshift(c2, 12) + bit32.lshift(c3, 6) + c4
		if write < outLen then
			buffer.writeu8(buf, write, bit32.rshift(n, 16))
			write += 1
		end
		if write < outLen then
			buffer.writeu8(buf, write, bit32.band(bit32.rshift(n, 8), 255))
			write += 1
		end
		if write < outLen then
			buffer.writeu8(buf, write, bit32.band(n, 255))
			write += 1
		end
		i += 4
	end
	return buf
end

local function loadModule(assetId: string)
	if cache[assetId] then
		return cache[assetId]
	end
	local folder = script.Parent:FindFirstChild("Meshes")
	assert(folder, "Mesh modules are missing. Run AssetGenerators/generate_assets.py")
	local module = folder:FindFirstChild(assetId)
	assert(module and module:IsA("ModuleScript"), "Missing original mesh " .. assetId)
	local payload = require(module)
	cache[assetId] = payload
	return payload
end

local function textureFor(payload: any)
	if imageCache[payload.texture] then
		return imageCache[payload.texture]
	end
	local size = payload.textureSize
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
	assert(image, "EditableImage budget exhausted")
	local pixels = decodeBase64(payload.rgba)
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), pixels)
	imageCache[payload.texture] = image
	return image
end

function MeshRuntime.create(assetId: string): MeshPart
	local payload = loadModule(assetId)
	local editable = AssetService:CreateEditableMesh()
	assert(editable, "EditableMesh budget exhausted")

	local vertexIds = table.create(payload.vertexCount)
	for i = 1, payload.vertexCount do
		local p = (i - 1) * 3
		vertexIds[i] = editable:AddVertex(Vector3.new(
			payload.positions[p + 1] * METERS_TO_STUDS,
			payload.positions[p + 2] * METERS_TO_STUDS,
			payload.positions[p + 3] * METERS_TO_STUDS
		))
	end

	local uvIds = table.create(payload.vertexCount)
	for i = 1, payload.vertexCount do
		local u = (i - 1) * 2
		uvIds[i] = editable:AddUV(Vector2.new(payload.uvs[u + 1], payload.uvs[u + 2]))
	end

	for t = 1, payload.triangleCount do
		local i = (t - 1) * 3
		local a = payload.triangles[i + 1] + 1
		local b = payload.triangles[i + 2] + 1
		local c = payload.triangles[i + 3] + 1
		local face = editable:AddTriangle(vertexIds[a], vertexIds[b], vertexIds[c])
		editable:SetFaceUVs(face, { uvIds[a], uvIds[b], uvIds[c] })
	end

	local part = AssetService:CreateMeshPartAsync(Content.fromObject(editable), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	part.Name = assetId
	part.Anchored = true
	part.CanCollide = true
	part.TextureContent = Content.fromObject(textureFor(payload))
	part:SetAttribute("AssetId", assetId)
	part:SetAttribute("OriginalAsset", true)
	return part
end

function MeshRuntime.has(assetId: string): boolean
	local folder = script.Parent:FindFirstChild("Meshes")
	return folder ~= nil and folder:FindFirstChild(assetId) ~= nil
end

return MeshRuntime
