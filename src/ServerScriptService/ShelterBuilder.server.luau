--!strict
-- Procedurally constructs the 3D Whisker Haven Animal Shelter inside Workspace.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))

-- Remove placeholder edit-mode geometry if present
for _, name in ipairs({ "StarterFloor", "WelcomeArch", "ShelterWorld" }) do
	local existing = workspace:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
end

local world = Instance.new("Folder")
world.Name = "ShelterWorld"
world.Parent = workspace

local npcFolder = Instance.new("Folder")
npcFolder.Name = "NPCs"
npcFolder.Parent = world

local promptsFolder = Instance.new("Folder")
promptsFolder.Name = "InteractiveSpots"
promptsFolder.Parent = world

local giftsFolder = Instance.new("Folder")
giftsFolder.Name = "CollectibleGifts"
giftsFolder.Parent = world

-- Configure cozy daylight lighting
Lighting.ClockTime = 14.5
Lighting.Brightness = 2.1
Lighting.Ambient = Color3.fromRGB(165, 146, 134)
Lighting.OutdoorAmbient = Color3.fromRGB(178, 162, 148)
Lighting.ColorShift_Top = Color3.fromRGB(255, 240, 214)
Lighting.FogEnd = 450

local function makePart(props: {
	name: string?,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	canCollide: boolean?,
	shape: Enum.PartType?,
	parent: Instance?,
}): Part
	local part = Instance.new("Part")
	part.Name = props.name or "Part"
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = props.size
	part.CFrame = props.cframe
	part.Color = props.color
	part.Material = props.material or Enum.Material.SmoothPlastic
	part.Transparency = props.transparency or 0
	part.CanCollide = if props.canCollide ~= nil then props.canCollide else true
	if props.shape then
		part.Shape = props.shape
	end
	part.Parent = props.parent or world
	return part
end

local function makeWedge(props: {
	name: string?,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	canCollide: boolean?,
	parent: Instance?,
}): WedgePart
	local wedge = Instance.new("WedgePart")
	wedge.Name = props.name or "Wedge"
	wedge.Anchored = true
	wedge.TopSurface = Enum.SurfaceType.Smooth
	wedge.BottomSurface = Enum.SurfaceType.Smooth
	wedge.Size = props.size
	wedge.CFrame = props.cframe
	wedge.Color = props.color
	wedge.Material = props.material or Enum.Material.SmoothPlastic
	wedge.CanCollide = if props.canCollide ~= nil then props.canCollide else false
	wedge.Parent = props.parent or world
	return wedge
end

local function addSign(part: BasePart, face: Enum.NormalId, titleText: string, subText: string?, bgColor: Color3?, textColor: Color3?)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.CanvasSize = Vector2.new(420, 140)
	sg.Parent = part

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = bgColor or Color3.fromRGB(255, 246, 232)
	frame.BorderSizePixel = 0
	frame.Parent = sg

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = Color3.fromRGB(168, 118, 86)
	stroke.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0.58, 0)
	title.Position = UDim2.new(0, 8, 0.06, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextColor3 = textColor or Color3.fromRGB(68, 42, 34)
	title.Text = titleText
	title.Parent = frame

	if subText and subText ~= "" then
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -16, 0.34, 0)
		sub.Position = UDim2.new(0, 8, 0.62, 0)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.GothamMedium
		sub.TextScaled = true
		sub.TextColor3 = Color3.fromRGB(124, 78, 64)
		sub.Text = subText
		sub.Parent = frame
	end
end

local function addCeilingBeamAndLantern(centerPos: Vector3, spanSize: Vector3)
	makePart({
		name = "CeilingBeam",
		size = spanSize,
		cframe = CFrame.new(centerPos),
		color = Color3.fromRGB(154, 108, 76),
		material = Enum.Material.Wood,
	})
	makePart({
		name = "LanternCord",
		size = Vector3.new(0.25, 1.8, 0.25),
		cframe = CFrame.new(centerPos - Vector3.new(0, 1.2, 0)),
		color = Color3.fromRGB(92, 68, 56),
		canCollide = false,
	})
	local bulb = makePart({
		name = "PendantLantern",
		size = Vector3.new(1.5, 1.1, 1.5),
		cframe = CFrame.new(centerPos - Vector3.new(0, 2.3, 0)),
		color = Color3.fromRGB(255, 232, 178),
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		canCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 228, 178)
	light.Range = 32
	light.Brightness = 0.85
	light.Parent = bulb
end

-- ============================================================================
-- 0. OUTDOOR GRASSY GROUNDS, TREES & FLUFFY CLOUDS
-- ============================================================================
makePart({
	name = "OutdoorGround",
	size = Vector3.new(260, 2, 260),
	cframe = CFrame.new(0, -2.2, 0),
	color = Color3.fromRGB(132, 188, 114),
	material = Enum.Material.Grass,
})

local treePositions = {
	Vector3.new(-28, 0, -78),
	Vector3.new(0, 0, -84),
	Vector3.new(28, 0, -76),
	Vector3.new(-32, 0, 74),
	Vector3.new(32, 0, 72),
	Vector3.new(78, 0, -28),
	Vector3.new(80, 0, 26),
	Vector3.new(-78, 0, -28),
	Vector3.new(-78, 0, 28),
}
for idx, tPos in ipairs(treePositions) do
	makePart({
		name = "TreeTrunk_" .. tostring(idx),
		size = Vector3.new(2.4, 9, 2.4),
		cframe = CFrame.new(tPos + Vector3.new(0, 3.5, 0)),
		color = Color3.fromRGB(142, 98, 68),
		material = Enum.Material.Wood,
	})
	local leafColor = if idx % 3 == 0
		then Color3.fromRGB(246, 184, 198)
		elseif idx % 2 == 0
		then Color3.fromRGB(122, 194, 116)
		else Color3.fromRGB(146, 208, 128)
	makePart({
		name = "TreeCanopy_" .. tostring(idx),
		size = Vector3.new(9.5, 8.5, 9.5),
		cframe = CFrame.new(tPos + Vector3.new(0, 10, 0)),
		color = leafColor,
		shape = Enum.PartType.Ball,
		canCollide = false,
	})
end

local cloudCoords = {
	Vector3.new(-45, 42, -95),
	Vector3.new(20, 48, -105),
	Vector3.new(65, 44, -60),
	Vector3.new(-60, 46, 85),
	Vector3.new(35, 45, 95),
}
for idx, cPos in ipairs(cloudCoords) do
	for j = -1, 1 do
		makePart({
			name = "CloudPuff_" .. tostring(idx) .. "_" .. tostring(j),
			size = Vector3.new(12 - math.abs(j) * 2.5, 4.5, 8),
			cframe = CFrame.new(cPos + Vector3.new(j * 6, math.abs(j) * -0.7, 0)),
			color = Color3.fromRGB(252, 250, 255),
			transparency = 0.12,
			canCollide = false,
		})
	end
end

local function addRoomLight(position: Vector3, color: Color3?, range: number?, brightness: number?)
	local holder = makePart({
		name = "RoomLightHolder",
		size = Vector3.new(1.2, 0.4, 1.2),
		cframe = CFrame.new(position),
		color = Color3.fromRGB(255, 242, 206),
		material = Enum.Material.Neon,
		canCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Color = color or Color3.fromRGB(255, 236, 205)
	light.Range = range or 48
	light.Brightness = brightness or 1.4
	light.Parent = holder
end

-- Build archway wall with wide doorway opening (width 36, height 14, door width 14, door height 10)
local function buildWallWithDoor(centerPos: Vector3, rotateYDeg: number, wallColor: Color3)
	local baseCf = CFrame.new(centerPos) * CFrame.Angles(0, math.rad(rotateYDeg), 0)
	-- Left pillar
	makePart({
		name = "WallLeft",
		size = Vector3.new(11, 14, 2),
		cframe = baseCf * CFrame.new(-12.5, 7, 0),
		color = wallColor,
	})
	-- Right pillar
	makePart({
		name = "WallRight",
		size = Vector3.new(11, 14, 2),
		cframe = baseCf * CFrame.new(12.5, 7, 0),
		color = wallColor,
	})
	-- Top header above arch
	makePart({
		name = "WallHeader",
		size = Vector3.new(14, 4, 2),
		cframe = baseCf * CFrame.new(0, 12, 0),
		color = wallColor,
	})
	-- Wooden arch trim
	makePart({
		name = "ArchTrim",
		size = Vector3.new(14.6, 0.7, 2.3),
		cframe = baseCf * CFrame.new(0, 10.2, 0),
		color = Color3.fromRGB(168, 122, 86),
		material = Enum.Material.Wood,
	})
end

-- ============================================================================
-- 1. CENTRAL ADOPTION HALL (0, 0, 0)
-- ============================================================================
makePart({
	name = "HallFloor",
	size = Vector3.new(40, 2, 40),
	cframe = CFrame.new(0, -1, 0),
	color = Color3.fromRGB(236, 208, 174),
	material = Enum.Material.WoodPlanks,
})

-- Decorative pastel center rug
makePart({
	name = "HallRug",
	size = Vector3.new(18, 0.16, 18),
	cframe = CFrame.new(0, 0.08, 0),
	color = Color3.fromRGB(246, 224, 228),
	material = Enum.Material.Fabric,
})
makePart({
	name = "HallRugTrim",
	size = Vector3.new(14, 0.18, 14),
	cframe = CFrame.new(0, 0.1, 0),
	color = Color3.fromRGB(234, 178, 188),
	material = Enum.Material.Fabric,
})

-- Ensure spawn is right in the center hall
local existingSpawn = workspace:FindFirstChildOfClass("SpawnLocation")
if existingSpawn then
	existingSpawn.CFrame = CFrame.new(0, 0.5, 9)
	existingSpawn.Transparency = 1
	existingSpawn.CanCollide = false
else
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = CFrame.new(0, 0.5, 9)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Parent = world
end

-- 4 Archway entrances to the wings
buildWallWithDoor(Vector3.new(0, 0, -20), 0, Color3.fromRGB(252, 240, 224))
buildWallWithDoor(Vector3.new(20, 0, 0), 90, Color3.fromRGB(252, 240, 224))
buildWallWithDoor(Vector3.new(-20, 0, 0), 90, Color3.fromRGB(252, 240, 224))
buildWallWithDoor(Vector3.new(0, 0, 20), 0, Color3.fromRGB(252, 240, 224))

-- Directional signs above the 4 wings
local northSign = makePart({
	name = "NorthWingSign",
	size = Vector3.new(11, 2.4, 0.4),
	cframe = CFrame.new(0, 11.8, -18.7),
	color = Color3.fromRGB(255, 246, 232),
	canCollide = false,
})
addSign(northSign, Enum.NormalId.Back, "SUNROOM SILL", "Sir Barnaby & Lady Evelyn", Color3.fromRGB(255, 244, 214))

local eastSign = makePart({
	name = "EastWingSign",
	size = Vector3.new(11, 2.4, 0.4),
	cframe = CFrame.new(18.7, 11.8, 0) * CFrame.Angles(0, math.rad(-90), 0),
	color = Color3.fromRGB(255, 246, 232),
	canCollide = false,
})
addSign(eastSign, Enum.NormalId.Back, "COZY BLANKET NOOK", "Biscuit & Chef Marco", Color3.fromRGB(252, 234, 218))

local westSign = makePart({
	name = "WestWingSign",
	size = Vector3.new(11, 2.4, 0.4),
	cframe = CFrame.new(-18.7, 11.8, 0) * CFrame.Angles(0, math.rad(90), 0),
	color = Color3.fromRGB(255, 246, 232),
	canCollide = false,
})
addSign(westSign, Enum.NormalId.Back, "PLAYROOM JUNGLE", "Miso & Leo", Color3.fromRGB(228, 248, 238))

local southSign = makePart({
	name = "SouthWingSign",
	size = Vector3.new(11, 2.4, 0.4),
	cframe = CFrame.new(0, 11.8, 18.7) * CFrame.Angles(0, math.rad(180), 0),
	color = Color3.fromRGB(255, 246, 232),
	canCollide = false,
})
addSign(southSign, Enum.NormalId.Back, "CATIO GARDEN", "Nyx & Maya", Color3.fromRGB(224, 238, 248))

-- Adoption Reception Desk (NE corner-ish of center hall)
local deskBase = makePart({
	name = "AdoptionDesk",
	size = Vector3.new(10, 3.2, 3.8),
	cframe = CFrame.new(0, 1.6, -11.5),
	color = Color3.fromRGB(168, 116, 82),
	material = Enum.Material.Wood,
})
makePart({
	name = "AdoptionDeskTop",
	size = Vector3.new(10.6, 0.4, 4.4),
	cframe = CFrame.new(0, 3.4, -11.5),
	color = Color3.fromRGB(248, 236, 218),
})
addSign(deskBase, Enum.NormalId.Back, "ADOPTION DESK", "Bonded Pairs Welcome!", Color3.fromRGB(255, 236, 240), Color3.fromRGB(158, 42, 68))

local deskPrompt = Instance.new("ProximityPrompt")
deskPrompt.Name = "AdoptionDeskPrompt"
deskPrompt.ActionText = "Start Adoption Ceremony"
deskPrompt.ObjectText = "Whisker Haven Reception"
deskPrompt.MaxActivationDistance = 12
deskPrompt.RequiresLineOfSight = false
deskPrompt.Parent = deskBase

-- Grooming Mirror (+Charm activity) in Hall
local mirrorStand = makePart({
	name = "GroomingMirror",
	size = Vector3.new(4, 5.5, 0.8),
	cframe = CFrame.new(-13, 2.75, -13) * CFrame.Angles(0, math.rad(45), 0),
	color = Color3.fromRGB(184, 134, 92),
	material = Enum.Material.Wood,
})
makePart({
	name = "MirrorGlass",
	size = Vector3.new(3.2, 4.6, 0.9),
	cframe = mirrorStand.CFrame,
	color = Color3.fromRGB(204, 238, 250),
	material = Enum.Material.Glass,
	canCollide = false,
})
local mirrorPrompt = Instance.new("ProximityPrompt")
mirrorPrompt.Name = "Activity_charm"
mirrorPrompt.ActionText = "Groom Whiskers (+Charm)"
mirrorPrompt.ObjectText = "Fancy Vanity Mirror"
mirrorPrompt.MaxActivationDistance = 10
mirrorPrompt.RequiresLineOfSight = false
mirrorPrompt.Parent = mirrorStand

-- Warm Milk Bar (+35% Bond Buff) in East side of Central Hall
local milkBar = makePart({
	name = "MilkBar",
	size = Vector3.new(5.5, 2.4, 2.8),
	cframe = CFrame.new(13.5, 1.2, -10) * CFrame.Angles(0, math.rad(-35), 0),
	color = Color3.fromRGB(246, 224, 198),
	material = Enum.Material.Wood,
})
makePart({
	name = "MilkBarTop",
	size = Vector3.new(5.9, 0.35, 3.2),
	cframe = milkBar.CFrame * CFrame.new(0, 1.35, 0),
	color = Color3.fromRGB(255, 248, 240),
})
for _, xOff in ipairs({ -1.6, 0, 1.6 }) do
	makePart({
		name = "MilkBowl",
		size = Vector3.new(1.0, 0.45, 1.0),
		cframe = milkBar.CFrame * CFrame.new(xOff, 1.72, 0.2),
		color = Color3.fromRGB(234, 152, 168),
		canCollide = false,
	})
	makePart({
		name = "WarmMilk",
		size = Vector3.new(0.8, 0.22, 0.8),
		cframe = milkBar.CFrame * CFrame.new(xOff, 1.88, 0.2),
		color = Color3.fromRGB(255, 252, 244),
		material = Enum.Material.Neon,
		canCollide = false,
	})
end
addSign(milkBar, Enum.NormalId.Front, "MILK BAR", "+35% Bond Buff", Color3.fromRGB(255, 244, 246), Color3.fromRGB(168, 72, 96))
local milkPrompt = Instance.new("ProximityPrompt")
milkPrompt.Name = "Activity_milk"
milkPrompt.ActionText = "Sip Warm Milk (+35% Bond Buff)"
milkPrompt.ObjectText = "Whisker Milk Bar"
milkPrompt.MaxActivationDistance = 10
milkPrompt.RequiresLineOfSight = false
milkPrompt.Parent = milkBar

addCeilingBeamAndLantern(Vector3.new(0, 14.5, 0), Vector3.new(38, 1.2, 1.6))
addRoomLight(Vector3.new(0, 13, 0), Color3.fromRGB(255, 240, 214), 52, 1.5)

-- ============================================================================
-- 2. NORTH WING: SUNROOM SILL (0, 0, -44) — Sir Barnaby & Lady Evelyn
-- ============================================================================
makePart({
	name = "SunroomFloor",
	size = Vector3.new(38, 2, 46),
	cframe = CFrame.new(0, -1, -44),
	color = Color3.fromRGB(246, 224, 184),
	material = Enum.Material.WoodPlanks,
})
-- Sunroom side walls & tall sunlit bay windows
makePart({
	name = "SunroomWallWest",
	size = Vector3.new(2, 14, 46),
	cframe = CFrame.new(-18, 7, -44),
	color = Color3.fromRGB(255, 246, 228),
})
makePart({
	name = "SunroomWallEast",
	size = Vector3.new(2, 14, 46),
	cframe = CFrame.new(18, 7, -44),
	color = Color3.fromRGB(255, 246, 228),
})
makePart({
	name = "SunroomWindowBase",
	size = Vector3.new(36, 3.2, 2),
	cframe = CFrame.new(0, 1.6, -66),
	color = Color3.fromRGB(244, 232, 212),
})
makePart({
	name = "SunroomBayWindow",
	size = Vector3.new(32, 10, 0.6),
	cframe = CFrame.new(0, 8.2, -66),
	color = Color3.fromRGB(184, 232, 250),
	material = Enum.Material.Glass,
	transparency = 0.45,
})
-- Window mullions
for _, mx in ipairs({ -16, -8, 0, 8, 16 }) do
	makePart({
		name = "SunroomMullion",
		size = Vector3.new(0.55, 10.2, 0.8),
		cframe = CFrame.new(mx, 8.2, -66),
		color = Color3.fromRGB(246, 238, 226),
	})
end
-- Sunroom Lounger (+Charm spot)
local sunLounger = makePart({
	name = "SunroomLounger",
	size = Vector3.new(4.8, 0.9, 4.8),
	cframe = CFrame.new(-10, 0.45, -52),
	color = Color3.fromRGB(255, 224, 152),
	material = Enum.Material.Fabric,
})
local sunPrompt = Instance.new("ProximityPrompt")
sunPrompt.Name = "Activity_charm_sun"
sunPrompt.ActionText = "Bask in Sunbeam (+Charm)"
sunPrompt.ObjectText = "Golden Sunbeam Cushion"
sunPrompt.MaxActivationDistance = 10
sunPrompt.RequiresLineOfSight = false
sunPrompt.Parent = sunLounger
addCeilingBeamAndLantern(Vector3.new(0, 14.5, -44), Vector3.new(36, 1.1, 1.4))
-- Golden sunbeam patches on floor
for i = -1, 1 do
	makePart({
		name = "SunbeamPatch" .. tostring(i),
		size = Vector3.new(7.5, 0.08, 12),
		cframe = CFrame.new(i * 10, 0.05, -52) * CFrame.Angles(0, math.rad(12), 0),
		color = Color3.fromRGB(255, 236, 152),
		material = Enum.Material.Neon,
		transparency = 0.65,
		canCollide = false,
	})
end
-- Velvet window cushion
local velvetCushion = makePart({
	name = "SunroomVelvetCushion",
	size = Vector3.new(12, 1.4, 5),
	cframe = CFrame.new(0, 2.8, -62),
	color = Color3.fromRGB(158, 42, 68),
	material = Enum.Material.Fabric,
})
-- Potted cat-grass planters
for _, xPos in ipairs({ -13, 13 }) do
	makePart({
		name = "PlanterPot",
		size = Vector3.new(3, 2.4, 3),
		cframe = CFrame.new(xPos, 1.2, -61),
		color = Color3.fromRGB(214, 134, 96),
	})
	makePart({
		name = "CatGrass",
		size = Vector3.new(3.4, 2.2, 3.4),
		cframe = CFrame.new(xPos, 3.2, -61),
		color = Color3.fromRGB(112, 184, 98),
		material = Enum.Material.Grass,
	})
end
addRoomLight(Vector3.new(0, 12, -48), Color3.fromRGB(255, 240, 194), 56, 1.7)

-- ============================================================================
-- 3. EAST WING: COZY BLANKET NOOK (44, 0, 0) — Biscuit & Chef Marco
-- ============================================================================
makePart({
	name = "NookFloor",
	size = Vector3.new(46, 2, 38),
	cframe = CFrame.new(44, -1, 0),
	color = Color3.fromRGB(244, 214, 194),
	material = Enum.Material.WoodPlanks,
})
makePart({
	name = "NookWallNorth",
	size = Vector3.new(46, 14, 2),
	cframe = CFrame.new(44, 7, -18),
	color = Color3.fromRGB(252, 234, 218),
})
makePart({
	name = "NookWallSouth",
	size = Vector3.new(46, 14, 2),
	cframe = CFrame.new(44, 7, 18),
	color = Color3.fromRGB(252, 234, 218),
})
makePart({
	name = "NookWallEast",
	size = Vector3.new(2, 14, 38),
	cframe = CFrame.new(66, 7, 0),
	color = Color3.fromRGB(252, 234, 218),
})
-- Giant patchwork quilt bed
local quiltBed = makePart({
	name = "QuiltBedBase",
	size = Vector3.new(14, 1.4, 12),
	cframe = CFrame.new(54, 0.7, 0),
	color = Color3.fromRGB(238, 178, 134),
	material = Enum.Material.Fabric,
})
makePart({
	name = "QuiltPillow1",
	size = Vector3.new(4.2, 1.2, 3.6),
	cframe = CFrame.new(58, 1.8, -3) * CFrame.Angles(0, math.rad(15), 0),
	color = Color3.fromRGB(168, 206, 162),
	material = Enum.Material.Fabric,
})
makePart({
	name = "QuiltPillow2",
	size = Vector3.new(4.2, 1.2, 3.6),
	cframe = CFrame.new(58, 1.8, 3) * CFrame.Angles(0, math.rad(-12), 0),
	color = Color3.fromRGB(246, 204, 146),
	material = Enum.Material.Fabric,
})
-- Cozy Nap Pillow (+Cozy activity)
local napPillow = makePart({
	name = "NapPillowSpot",
	size = Vector3.new(4.8, 1.2, 4.8),
	cframe = CFrame.new(36, 0.6, 10),
	color = Color3.fromRGB(244, 192, 174),
	material = Enum.Material.Fabric,
})
local napPrompt = Instance.new("ProximityPrompt")
napPrompt.Name = "Activity_cozy"
napPrompt.ActionText = "Knead Blanket (+Cozy)"
napPrompt.ObjectText = "Fluffy Quilt Cushion"
napPrompt.MaxActivationDistance = 10
napPrompt.RequiresLineOfSight = false
napPrompt.Parent = napPillow

-- Glowing fairy lights overhead
for z = -12, 12, 6 do
	makePart({
		name = "FairyLightBulb",
		size = Vector3.new(0.8, 0.8, 0.8),
		cframe = CFrame.new(50, 10.5, z),
		color = Color3.fromRGB(255, 224, 142),
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		canCollide = false,
	})
end
addCeilingBeamAndLantern(Vector3.new(48, 14.5, 0), Vector3.new(1.4, 1.1, 36))
addRoomLight(Vector3.new(48, 11, 0), Color3.fromRGB(255, 224, 184), 56, 1.6)

-- ============================================================================
-- 4. WEST WING: PLAYROOM JUNGLE (-44, 0, 0) — Miso & Leo
-- ============================================================================
makePart({
	name = "PlayroomFloor",
	size = Vector3.new(46, 2, 38),
	cframe = CFrame.new(-44, -1, 0),
	color = Color3.fromRGB(224, 238, 226),
	material = Enum.Material.WoodPlanks,
})
makePart({
	name = "PlayroomWallNorth",
	size = Vector3.new(46, 14, 2),
	cframe = CFrame.new(-44, 7, -18),
	color = Color3.fromRGB(244, 246, 238),
})
makePart({
	name = "PlayroomWallSouth",
	size = Vector3.new(46, 14, 2),
	cframe = CFrame.new(-44, 7, 18),
	color = Color3.fromRGB(244, 246, 238),
})
makePart({
	name = "PlayroomWallWest",
	size = Vector3.new(2, 14, 38),
	cframe = CFrame.new(-66, 7, 0),
	color = Color3.fromRGB(244, 246, 238),
})

-- Climbable Multi-Tier 3D Cat Tree
makePart({
	name = "CatTreeBase",
	size = Vector3.new(8, 1.2, 8),
	cframe = CFrame.new(-56, 0.6, -9),
	color = Color3.fromRGB(234, 198, 158),
	material = Enum.Material.Fabric,
})
makePart({
	name = "CatTreePost1",
	size = Vector3.new(1.6, 5, 1.6),
	cframe = CFrame.new(-56, 3.2, -9),
	color = Color3.fromRGB(198, 164, 118),
})
makePart({
	name = "CatTreeStep1",
	size = Vector3.new(5.5, 0.8, 5.5),
	cframe = CFrame.new(-53.5, 3.2, -7.5),
	color = Color3.fromRGB(244, 178, 152),
	material = Enum.Material.Fabric,
})
makePart({
	name = "CatTreeStep2",
	size = Vector3.new(5.5, 0.8, 5.5),
	cframe = CFrame.new(-56.5, 6.0, -9.5),
	color = Color3.fromRGB(168, 212, 184),
	material = Enum.Material.Fabric,
})
makePart({
	name = "CatTreeTopPerch",
	size = Vector3.new(6, 0.9, 6),
	cframe = CFrame.new(-54, 9.0, -11),
	color = Color3.fromRGB(244, 206, 128),
	material = Enum.Material.Fabric,
})

-- Walkable Cardboard Castle Fort
makePart({
	name = "CastleWallBack",
	size = Vector3.new(10, 5.5, 0.8),
	cframe = CFrame.new(-56, 2.75, 12),
	color = Color3.fromRGB(198, 156, 106),
	material = Enum.Material.Cardboard,
})
makePart({
	name = "CastleWallLeft",
	size = Vector3.new(0.8, 5.5, 8),
	cframe = CFrame.new(-60.6, 2.75, 8.4),
	color = Color3.fromRGB(198, 156, 106),
	material = Enum.Material.Cardboard,
})
makePart({
	name = "CastleWallRight",
	size = Vector3.new(0.8, 5.5, 8),
	cframe = CFrame.new(-51.4, 2.75, 8.4),
	color = Color3.fromRGB(198, 156, 106),
	material = Enum.Material.Cardboard,
})
makePart({
	name = "CastleBanner",
	size = Vector3.new(6, 1.8, 0.4),
	cframe = CFrame.new(-56, 6.2, 11.8),
	color = Color3.fromRGB(238, 122, 108),
	canCollide = false,
})
addSign(world:FindFirstChild("CastleBanner") :: BasePart, Enum.NormalId.Front, "FORT MISO", "Zoomies Welcome!", Color3.fromRGB(255, 232, 224))

-- Giant Yarn Balls (interactive physics props cats can push around!)
local yarnBall1 = makePart({
	name = "GiantYarnBall1",
	size = Vector3.new(3.4, 3.4, 3.4),
	cframe = CFrame.new(-42, 1.8, 9),
	color = Color3.fromRGB(224, 92, 118),
	shape = Enum.PartType.Ball,
	material = Enum.Material.Fabric,
})
yarnBall1.CustomPhysicalProperties = PhysicalProperties.new(0.45, 0.35, 0.65, 1, 1)
yarnBall1.Anchored = false

local yarnBall2 = makePart({
	name = "GiantYarnBall2",
	size = Vector3.new(2.8, 2.8, 2.8),
	cframe = CFrame.new(-39, 1.5, 11.5),
	color = Color3.fromRGB(118, 186, 224),
	shape = Enum.PartType.Ball,
	material = Enum.Material.Fabric,
})
yarnBall2.CustomPhysicalProperties = PhysicalProperties.new(0.4, 0.35, 0.65, 1, 1)
yarnBall2.Anchored = false

addCeilingBeamAndLantern(Vector3.new(-48, 14.5, 0), Vector3.new(1.4, 1.1, 36))

-- Scratching Post (+Chaos activity)
local scratchPost = makePart({
	name = "ScratchingPost",
	size = Vector3.new(2.2, 5.2, 2.2),
	cframe = CFrame.new(-35, 2.6, -11),
	color = Color3.fromRGB(214, 178, 124),
	material = Enum.Material.Fabric,
})
local scratchPrompt = Instance.new("ProximityPrompt")
scratchPrompt.Name = "Activity_chaos"
scratchPrompt.ActionText = "Claw Scratching Post (+Chaos)"
scratchPrompt.ObjectText = "Sisal Scratching Tower"
scratchPrompt.MaxActivationDistance = 10
scratchPrompt.RequiresLineOfSight = false
scratchPrompt.Parent = scratchPost

addRoomLight(Vector3.new(-48, 12, 0), Color3.fromRGB(255, 246, 226), 56, 1.6)

-- ============================================================================
-- 5. SOUTH WING: CATIO GARDEN (0, 0, 44) — Nyx & Maya
-- ============================================================================
makePart({
	name = "CatioFloor",
	size = Vector3.new(38, 2, 46),
	cframe = CFrame.new(0, -1, 44),
	color = Color3.fromRGB(204, 212, 206),
	material = Enum.Material.Cobblestone,
})
-- Open-air slatted wooden fencing around Catio
for z = 24, 64, 5 do
	makePart({
		name = "CatioPostWest",
		size = Vector3.new(1.2, 10, 1.2),
		cframe = CFrame.new(-18, 5, z),
		color = Color3.fromRGB(142, 102, 74),
		material = Enum.Material.Wood,
	})
	makePart({
		name = "CatioPostEast",
		size = Vector3.new(1.2, 10, 1.2),
		cframe = CFrame.new(18, 5, z),
		color = Color3.fromRGB(142, 102, 74),
		material = Enum.Material.Wood,
	})
end
makePart({
	name = "CatioFenceWest",
	size = Vector3.new(0.4, 3.6, 46),
	cframe = CFrame.new(-18, 1.8, 44),
	color = Color3.fromRGB(154, 114, 82),
	material = Enum.Material.Wood,
})
makePart({
	name = "CatioFenceEast",
	size = Vector3.new(0.4, 3.6, 46),
	cframe = CFrame.new(18, 1.8, 44),
	color = Color3.fromRGB(154, 114, 82),
	material = Enum.Material.Wood,
})
makePart({
	name = "CatioFenceSouth",
	size = Vector3.new(38, 3.6, 0.8),
	cframe = CFrame.new(0, 1.8, 66.5),
	color = Color3.fromRGB(154, 114, 82),
	material = Enum.Material.Wood,
})
-- Planter boxes & Lavender bushes
for _, xPos in ipairs({ -12, 12 }) do
	makePart({
		name = "CatioPlanter",
		size = Vector3.new(7, 2.2, 5),
		cframe = CFrame.new(xPos, 1.1, 56),
		color = Color3.fromRGB(156, 112, 78),
		material = Enum.Material.Wood,
	})
	makePart({
		name = "CatioFoliage",
		size = Vector3.new(6.2, 2.0, 4.2),
		cframe = CFrame.new(xPos, 2.8, 56),
		color = Color3.fromRGB(98, 168, 106),
		material = Enum.Material.Grass,
	})
	makePart({
		name = "LavenderBloom",
		size = Vector3.new(4.4, 1.2, 2.4),
		cframe = CFrame.new(xPos, 3.9, 56),
		color = Color3.fromRGB(168, 132, 218),
		canCollide = false,
	})
end
-- Jumpable Catio Shelf Steps
makePart({
	name = "CatioShelfLow",
	size = Vector3.new(5, 0.8, 4),
	cframe = CFrame.new(-14, 3.5, 42),
	color = Color3.fromRGB(178, 136, 98),
	material = Enum.Material.Wood,
})
makePart({
	name = "CatioShelfHigh",
	size = Vector3.new(6, 0.8, 4.5),
	cframe = CFrame.new(-14, 6.4, 48),
	color = Color3.fromRGB(178, 136, 98),
	material = Enum.Material.Wood,
})
addRoomLight(Vector3.new(0, 12, 46), Color3.fromRGB(224, 238, 255), 56, 1.5)

-- ============================================================================
-- 6. BUILD 4 ANIMATED BLOCKY 3D CAT BACHELORS + RIVAL DUCHESS CLEO
-- ============================================================================
local animatedCats = {}
local animatedHumans = {}
local rivalRig: any = nil

local function createCatNPC(catId: string, basePos: Vector3, yawDeg: number)
	local catInfo = GameData.CATS[catId]
	local model = Instance.new("Model")
	model.Name = "Cat_" .. catId
	model.Parent = npcFolder

	local rootCf = CFrame.new(basePos) * CFrame.Angles(0, math.rad(yawDeg), 0)

	local torso = makePart({
		name = "Torso",
		size = Vector3.new(2.3, 1.6, 3.2),
		cframe = rootCf * CFrame.new(0, 1.4, 0),
		color = catInfo.color,
		parent = model,
	})
	model.PrimaryPart = torso

	local head = makePart({
		name = "Head",
		size = Vector3.new(2.2, 2.0, 2.1),
		cframe = rootCf * CFrame.new(0, 2.6, -1.2),
		color = catInfo.color,
		parent = model,
	})
	local headBase = head.CFrame
	local headParts: { { part: BasePart, rel: CFrame } } = {}
	local function addHeadPart(p: BasePart)
		table.insert(headParts, { part = p, rel = headBase:ToObjectSpace(p.CFrame) })
	end

	-- Calico patches for Miso
	if catId == "miso" then
		local pOrange = makePart({
			name = "PatchOrange",
			size = Vector3.new(1.1, 1.1, 1.2),
			cframe = headBase * CFrame.new(0.65, 0.5, 0.1),
			color = Color3.fromRGB(242, 152, 82),
			canCollide = false,
			parent = model,
		})
		addHeadPart(pOrange)
		makePart({
			name = "PatchSlate",
			size = Vector3.new(1.2, 0.9, 1.4),
			cframe = torso.CFrame * CFrame.new(-0.65, 0.45, 0.4),
			color = Color3.fromRGB(98, 102, 118),
			canCollide = false,
			parent = model,
		})
	end

	-- Nyx's white chest star
	if catId == "nyx" then
		makePart({
			name = "ChestStar",
			size = Vector3.new(0.9, 0.9, 0.25),
			cframe = rootCf * CFrame.new(0, 1.5, -1.62),
			color = Color3.fromRGB(246, 246, 250),
			canCollide = false,
			parent = model,
		})
	end

	-- Pointed ears (tracked with head!)
	local leftEarColor = if catId == "miso" then Color3.fromRGB(242, 152, 82) else catInfo.color
	local rightEarColor = if catId == "miso" then Color3.fromRGB(98, 102, 118) else catInfo.color
	local leftEar = makeWedge({
		name = "LeftEar",
		size = Vector3.new(0.6, 0.85, 0.7),
		cframe = headBase * CFrame.new(-0.68, 1.35, 0.1),
		color = leftEarColor,
		parent = model,
	})
	local rightEar = makeWedge({
		name = "RightEar",
		size = Vector3.new(0.6, 0.85, 0.7),
		cframe = headBase * CFrame.new(0.68, 1.35, 0.1),
		color = rightEarColor,
		parent = model,
	})
	addHeadPart(leftEar)
	addHeadPart(rightEar)

	-- Eyes (Miso has heterochromia! Tracked with head + blinking)
	local leftEyeColor = catInfo.eyeColor
	local rightEyeColor = if catId == "miso" then Color3.fromRGB(246, 178, 52) else catInfo.eyeColor
	local leftEye = makePart({
		name = "LeftEye",
		size = Vector3.new(0.36, 0.42, 0.18),
		cframe = headBase * CFrame.new(-0.48, 0.15, -1.04),
		color = leftEyeColor,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = model,
	})
	local rightEye = makePart({
		name = "RightEye",
		size = Vector3.new(0.36, 0.42, 0.18),
		cframe = headBase * CFrame.new(0.48, 0.15, -1.04),
		color = rightEyeColor,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = model,
	})
	addHeadPart(leftEye)
	addHeadPart(rightEye)

	-- Pink nose (tracked with head!)
	local nose = makePart({
		name = "Nose",
		size = Vector3.new(0.34, 0.24, 0.18),
		cframe = headBase * CFrame.new(0, -0.22, -1.06),
		color = Color3.fromRGB(242, 138, 152),
		canCollide = false,
		parent = model,
	})
	addHeadPart(nose)

	-- Collar + Signature Accessory
	makePart({
		name = "Collar",
		size = Vector3.new(2.2, 0.34, 2.0),
		cframe = rootCf * CFrame.new(0, 1.95, -1.1),
		color = catInfo.accentColor,
		canCollide = false,
		parent = model,
	})
	if catId == "barnaby" then
		makePart({
			name = "BowtieCenter",
			size = Vector3.new(0.95, 0.45, 0.35),
			cframe = rootCf * CFrame.new(0, 1.78, -2.15),
			color = catInfo.accentColor,
			canCollide = false,
			parent = model,
		})
	elseif catId == "miso" then
		makePart({
			name = "GoldBell",
			size = Vector3.new(0.44, 0.44, 0.44),
			cframe = rootCf * CFrame.new(0, 1.68, -2.12),
			color = Color3.fromRGB(248, 206, 68),
			shape = Enum.PartType.Ball,
			material = Enum.Material.Neon,
			canCollide = false,
			parent = model,
		})
	end

	-- 4 Paws
	for _, offset in ipairs({
		Vector3.new(-0.75, 0.45, -1.05),
		Vector3.new(0.75, 0.45, -1.05),
		Vector3.new(-0.75, 0.45, 1.05),
		Vector3.new(0.75, 0.45, 1.05),
	}) do
		makePart({
			name = "Paw",
			size = Vector3.new(0.65, 0.9, 0.65),
			cframe = rootCf * CFrame.new(offset),
			color = catInfo.color,
			canCollide = false,
			parent = model,
		})
	end

	-- Tail (animated)
	local tail = makePart({
		name = "Tail",
		size = Vector3.new(0.5, 0.5, 2.2),
		cframe = rootCf * CFrame.new(0, 2.0, 2.3) * CFrame.Angles(math.rad(32), 0, 0),
		color = catInfo.color,
		canCollide = false,
		parent = model,
	})

	-- Overhead BillboardGui with LiveMeterLabel
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(186, 76)
	bb.StudsOffset = Vector3.new(0, 4.9, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 44
	bb.Parent = torso

	local pill = Instance.new("Frame")
	pill.Name = "StatusPill"
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.fromRGB(255, 248, 238)
	pill.BackgroundTransparency = 0.06
	pill.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = pill

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = catInfo.accentColor
	stroke.Parent = pill

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -10, 0.38, 0)
	nameLbl.Position = UDim2.new(0, 5, 0.04, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextScaled = true
	nameLbl.TextColor3 = Color3.fromRGB(58, 36, 30)
	nameLbl.Text = "♥ " .. catInfo.name
	nameLbl.Parent = pill

	local subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.new(1, -10, 0.28, 0)
	subLbl.Position = UDim2.new(0, 5, 0.40, 0)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.GothamMedium
	subLbl.TextScaled = true
	subLbl.TextColor3 = Color3.fromRGB(130, 82, 74)
	subLbl.Text = catInfo.title
	subLbl.Parent = pill

	local meterLbl = Instance.new("TextLabel")
	meterLbl.Name = "LiveMeterLabel"
	meterLbl.Size = UDim2.new(1, -10, 0.28, 0)
	meterLbl.Position = UDim2.new(0, 5, 0.68, 0)
	meterLbl.BackgroundTransparency = 1
	meterLbl.Font = Enum.Font.GothamBold
	meterLbl.TextScaled = true
	meterLbl.TextColor3 = Color3.fromRGB(204, 72, 108)
	meterLbl.Text = "♥ 10/75"
	meterLbl.Parent = pill

	-- ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CatPrompt_" .. catId
	prompt.ActionText = "Flirt / Talk to " .. catInfo.name
	prompt.ObjectText = catInfo.fullName
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso

	table.insert(animatedCats, {
		head = head,
		headBase = headBase,
		headParts = headParts,
		eyes = { leftEye, rightEye },
		tail = tail,
		tailBase = tail.CFrame,
		phase = #animatedCats * 1.4,
	})
end

-- Place the 4 Cat Bachelors in their signature rooms
createCatNPC("barnaby", Vector3.new(0, 3.5, -62), 0)       -- Perched on Sunroom velvet cushion
createCatNPC("biscuit", Vector3.new(54, 1.4, 0), 90)       -- On Cozy Blanket Nook quilt
createCatNPC("nyx", Vector3.new(-12, 3.9, 56), -125)      -- Perched on Catio planter
createCatNPC("miso", Vector3.new(-55, 0, 8), -90)          -- Beside Cardboard Castle Fort

-- Rival Show-Cat: Duchess Cleo (relocatable via TargetWingPos/TargetWingYaw attributes)
local function createRivalCleo(startPos: Vector3, startYaw: number)
	local rival = GameData.RIVAL
	local model = Instance.new("Model")
	model.Name = "Cat_rival_cleo"
	model:SetAttribute("TargetWingPos", startPos)
	model:SetAttribute("TargetWingYaw", startYaw)
	model.Parent = npcFolder

	local rootCf = CFrame.new(startPos) * CFrame.Angles(0, math.rad(startYaw), 0)
	local bodyParts: { { part: BasePart, rel: CFrame } } = {}
	local function trackBody(p: BasePart)
		table.insert(bodyParts, { part = p, rel = rootCf:ToObjectSpace(p.CFrame) })
	end

	local torso = makePart({
		name = "Torso",
		size = Vector3.new(2.2, 1.55, 3.1),
		cframe = rootCf * CFrame.new(0, 1.4, 0),
		color = rival.color,
		parent = model,
	})
	model.PrimaryPart = torso
	trackBody(torso)

	local head = makePart({
		name = "Head",
		size = Vector3.new(2.1, 1.95, 2.0),
		cframe = rootCf * CFrame.new(0, 2.6, -1.2),
		color = rival.color,
		parent = model,
	})
	local headRelToRoot = rootCf:ToObjectSpace(head.CFrame)
	local headBase = head.CFrame
	local headParts: { { part: BasePart, rel: CFrame } } = {}
	local function trackHead(p: BasePart)
		table.insert(headParts, { part = p, rel = headBase:ToObjectSpace(p.CFrame) })
	end

	local leftEar = makeWedge({
		name = "LeftEar",
		size = Vector3.new(0.58, 0.85, 0.68),
		cframe = headBase * CFrame.new(-0.65, 1.32, 0.1),
		color = rival.color,
		parent = model,
	})
	local rightEar = makeWedge({
		name = "RightEar",
		size = Vector3.new(0.58, 0.85, 0.68),
		cframe = headBase * CFrame.new(0.65, 1.32, 0.1),
		color = rival.color,
		parent = model,
	})
	trackHead(leftEar)
	trackHead(rightEar)

	local tiara = makePart({
		name = "Tiara",
		size = Vector3.new(0.85, 0.42, 0.65),
		cframe = headBase * CFrame.new(0, 1.18, -0.15),
		color = rival.accentColor,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = model,
	})
	trackHead(tiara)

	local leftEye = makePart({
		name = "LeftEye",
		size = Vector3.new(0.36, 0.42, 0.18),
		cframe = headBase * CFrame.new(-0.46, 0.15, -1.0),
		color = rival.eyeColor,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = model,
	})
	local rightEye = makePart({
		name = "RightEye",
		size = Vector3.new(0.36, 0.42, 0.18),
		cframe = headBase * CFrame.new(0.46, 0.15, -1.0),
		color = rival.eyeColor,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = model,
	})
	trackHead(leftEye)
	trackHead(rightEye)

	local nose = makePart({
		name = "Nose",
		size = Vector3.new(0.32, 0.22, 0.18),
		cframe = headBase * CFrame.new(0, -0.22, -1.02),
		color = Color3.fromRGB(242, 138, 162),
		canCollide = false,
		parent = model,
	})
	trackHead(nose)

	local collar = makePart({
		name = "Collar",
		size = Vector3.new(2.1, 0.34, 1.95),
		cframe = rootCf * CFrame.new(0, 1.95, -1.1),
		color = rival.accentColor,
		canCollide = false,
		parent = model,
	})
	trackBody(collar)

	for _, offset in ipairs({
		Vector3.new(-0.72, 0.45, -1.0),
		Vector3.new(0.72, 0.45, -1.0),
		Vector3.new(-0.72, 0.45, 1.0),
		Vector3.new(0.72, 0.45, 1.0),
	}) do
		local paw = makePart({
			name = "Paw",
			size = Vector3.new(0.62, 0.9, 0.62),
			cframe = rootCf * CFrame.new(offset),
			color = rival.color,
			canCollide = false,
			parent = model,
		})
		trackBody(paw)
	end

	local tail = makePart({
		name = "Tail",
		size = Vector3.new(0.48, 0.48, 2.2),
		cframe = rootCf * CFrame.new(0, 2.0, 2.25) * CFrame.Angles(math.rad(35), 0, 0),
		color = rival.color,
		canCollide = false,
		parent = model,
	})
	local tailRelToRoot = rootCf:ToObjectSpace(tail.CFrame)

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 62)
	bb.StudsOffset = Vector3.new(0, 4.8, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 46
	bb.Parent = torso

	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.fromRGB(252, 244, 255)
	pill.BackgroundTransparency = 0.06
	pill.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = pill

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = rival.accentColor
	stroke.Parent = pill

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -10, 0.56, 0)
	nameLbl.Position = UDim2.new(0, 5, 0.04, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextScaled = true
	nameLbl.TextColor3 = Color3.fromRGB(88, 52, 128)
	nameLbl.Text = "👑 " .. rival.name
	nameLbl.Parent = pill

	local subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.new(1, -10, 0.36, 0)
	subLbl.Position = UDim2.new(0, 5, 0.58, 0)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.GothamMedium
	subLbl.TextScaled = true
	subLbl.TextColor3 = Color3.fromRGB(168, 124, 42)
	subLbl.Text = rival.title
	subLbl.Parent = pill

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RivalPrompt"
	prompt.ActionText = "Out-Charm Rival!"
	prompt.ObjectText = rival.name
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = torso

	rivalRig = {
		model = model,
		prompt = prompt,
		head = head,
		headRelToRoot = headRelToRoot,
		headBase = headBase,
		headParts = headParts,
		eyes = { leftEye, rightEye },
		tail = tail,
		tailRelToRoot = tailRelToRoot,
		tailBase = tail.CFrame,
		bodyParts = bodyParts,
		lastPos = startPos,
		lastYaw = startYaw,
		phase = 4.2,
	}
end

createRivalCleo(Vector3.new(13, 0, 12), -145)

-- ============================================================================
-- 7. BUILD 4 STYLIZED 3D HUMAN ADOPTER NPCS + RECEPTIONIST CLARA
-- ============================================================================
local function createHumanNPC(humanId: string, basePos: Vector3, yawDeg: number)
	local info = GameData.HUMANS[humanId]
	local model = Instance.new("Model")
	model.Name = "Human_" .. humanId
	model.Parent = npcFolder

	local rootCf = CFrame.new(basePos) * CFrame.Angles(0, math.rad(yawDeg), 0)

	local torso = makePart({
		name = "Torso",
		size = Vector3.new(2.2, 2.4, 1.2),
		cframe = rootCf * CFrame.new(0, 3.2, 0),
		color = info.coatColor,
		parent = model,
	})
	model.PrimaryPart = torso

	local head = makePart({
		name = "Head",
		size = Vector3.new(1.5, 1.5, 1.5),
		cframe = rootCf * CFrame.new(0, 5.2, 0),
		color = info.skinColor,
		parent = model,
	})
	local headBase = head.CFrame
	local headParts: { { part: BasePart, rel: CFrame } } = {}
	local function addHeadPart(p: BasePart)
		table.insert(headParts, { part = p, rel = headBase:ToObjectSpace(p.CFrame) })
	end

	-- Hair / Hat (tracked with head!)
	local hair = makePart({
		name = "Hair",
		size = Vector3.new(1.68, 0.72, 1.68),
		cframe = headBase * CFrame.new(0, 0.55, 0.05),
		color = info.hairColor,
		canCollide = false,
		parent = model,
	})
	addHeadPart(hair)

	if humanId == "marco" then
		local chefHat = makePart({
			name = "ChefHat",
			size = Vector3.new(1.3, 1.3, 1.3),
			cframe = headBase * CFrame.new(0, 1.25, 0),
			color = Color3.fromRGB(252, 252, 254),
			canCollide = false,
			parent = model,
		})
		addHeadPart(chefHat)
	elseif humanId == "evelyn" then
		makePart({
			name = "Pearls",
			size = Vector3.new(1.3, 0.25, 1.26),
			cframe = rootCf * CFrame.new(0, 4.1, -0.05),
			color = Color3.fromRGB(252, 248, 244),
			canCollide = false,
			parent = model,
		})
	elseif humanId == "maya" then
		local beanie = makePart({
			name = "Beanie",
			size = Vector3.new(1.62, 0.68, 1.62),
			cframe = headBase * CFrame.new(0, 0.85, 0.1),
			color = Color3.fromRGB(218, 92, 108),
			canCollide = false,
			parent = model,
		})
		addHeadPart(beanie)
	elseif humanId == "leo" then
		local headphones = makePart({
			name = "Headphones",
			size = Vector3.new(1.86, 0.6, 0.5),
			cframe = headBase * CFrame.new(0, 0.15, 0),
			color = Color3.fromRGB(48, 52, 64),
			canCollide = false,
			parent = model,
		})
		addHeadPart(headphones)
	end

	-- Eyes (tracked with head!)
	local eyeL = makePart({
		name = "EyeL",
		size = Vector3.new(0.22, 0.28, 0.12),
		cframe = headBase * CFrame.new(-0.34, 0.08, -0.74),
		color = Color3.fromRGB(42, 32, 30),
		canCollide = false,
		parent = model,
	})
	local eyeR = makePart({
		name = "EyeR",
		size = Vector3.new(0.22, 0.28, 0.12),
		cframe = headBase * CFrame.new(0.34, 0.08, -0.74),
		color = Color3.fromRGB(42, 32, 30),
		canCollide = false,
		parent = model,
	})
	addHeadPart(eyeL)
	addHeadPart(eyeR)

	-- Arms & Legs
	makePart({
		name = "LeftArm",
		size = Vector3.new(0.85, 2.2, 0.9),
		cframe = rootCf * CFrame.new(-1.58, 3.2, 0),
		color = info.coatColor,
		canCollide = false,
		parent = model,
	})
	makePart({
		name = "RightArm",
		size = Vector3.new(0.85, 2.2, 0.9),
		cframe = rootCf * CFrame.new(1.58, 3.2, 0),
		color = info.coatColor,
		canCollide = false,
		parent = model,
	})
	makePart({
		name = "LeftLeg",
		size = Vector3.new(0.95, 2.0, 1.0),
		cframe = rootCf * CFrame.new(-0.54, 1.0, 0),
		color = Color3.fromRGB(64, 68, 86),
		parent = model,
	})
	makePart({
		name = "RightLeg",
		size = Vector3.new(0.95, 2.0, 1.0),
		cframe = rootCf * CFrame.new(0.54, 1.0, 0),
		color = Color3.fromRGB(64, 68, 86),
		parent = model,
	})

	-- Overhead BillboardGui with LiveMeterLabel
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(216, 76)
	bb.StudsOffset = Vector3.new(0, 4.5, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 44
	bb.Parent = torso

	local pill = Instance.new("Frame")
	pill.Name = "StatusPill"
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.fromRGB(246, 248, 255)
	pill.BackgroundTransparency = 0.06
	pill.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = pill

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = info.coatColor
	stroke.Parent = pill

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -10, 0.38, 0)
	nameLbl.Position = UDim2.new(0, 5, 0.04, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextScaled = true
	nameLbl.TextColor3 = Color3.fromRGB(42, 46, 66)
	nameLbl.Text = "★ " .. info.name
	nameLbl.Parent = pill

	local subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.new(1, -10, 0.28, 0)
	subLbl.Position = UDim2.new(0, 5, 0.40, 0)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.GothamMedium
	subLbl.TextScaled = true
	subLbl.TextColor3 = Color3.fromRGB(116, 74, 108)
	subLbl.Text = "Wants: " .. info.wantedCatName
	subLbl.Parent = pill

	local meterLbl = Instance.new("TextLabel")
	meterLbl.Name = "LiveMeterLabel"
	meterLbl.Size = UDim2.new(1, -10, 0.28, 0)
	meterLbl.Position = UDim2.new(0, 5, 0.68, 0)
	meterLbl.BackgroundTransparency = 1
	meterLbl.Font = Enum.Font.GothamBold
	meterLbl.TextScaled = true
	meterLbl.TextColor3 = Color3.fromRGB(122, 88, 138)
	meterLbl.Text = "★ 10/75"
	meterLbl.Parent = pill

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "HumanPrompt_" .. humanId
	prompt.ActionText = "Impress " .. info.name
	prompt.ObjectText = info.name .. " (" .. info.title .. ")"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso

	table.insert(animatedHumans, {
		head = head,
		headBase = headBase,
		headParts = headParts,
		phase = #animatedHumans * 1.7,
	})
end

-- Place each Human Adopter in the same room watching their favorite cat!
createHumanNPC("evelyn", Vector3.new(9, 0, -52), 20)     -- Sunroom Sill
createHumanNPC("marco", Vector3.new(44, 0, -10), -135)   -- Cozy Blanket Nook
createHumanNPC("maya", Vector3.new(10, 0, 44), 55)       -- Catio Garden
createHumanNPC("leo", Vector3.new(-42, 0, -9), 135)      -- Playroom Jungle

-- Friendly Shelter Host NPC (Nurse Clara) behind the Adoption Desk
do
	local claraModel = Instance.new("Model")
	claraModel.Name = "Host_NurseClara"
	claraModel.Parent = npcFolder
	local rootCf = CFrame.new(0, 0, -14.2) * CFrame.Angles(0, math.rad(180), 0)
	local claraTorso = makePart({
		name = "Torso",
		size = Vector3.new(2.2, 2.4, 1.2),
		cframe = rootCf * CFrame.new(0, 3.2, 0),
		color = Color3.fromRGB(118, 186, 152),
		parent = claraModel,
	})
	claraModel.PrimaryPart = claraTorso
	local claraHead = makePart({
		name = "Head",
		size = Vector3.new(1.5, 1.5, 1.5),
		cframe = rootCf * CFrame.new(0, 5.2, 0),
		color = Color3.fromRGB(246, 212, 186),
		parent = claraModel,
	})
	local claraHeadBase = claraHead.CFrame
	local claraParts: { { part: BasePart, rel: CFrame } } = {}
	local function addClaraHead(p: BasePart)
		table.insert(claraParts, { part = p, rel = claraHeadBase:ToObjectSpace(p.CFrame) })
	end
	addClaraHead(makePart({
		name = "Hair",
		size = Vector3.new(1.66, 0.72, 1.66),
		cframe = claraHeadBase * CFrame.new(0, 0.55, 0.05),
		color = Color3.fromRGB(142, 86, 62),
		canCollide = false,
		parent = claraModel,
	}))
	addClaraHead(makePart({
		name = "EyeL",
		size = Vector3.new(0.22, 0.28, 0.12),
		cframe = claraHeadBase * CFrame.new(-0.34, 0.08, -0.74),
		color = Color3.fromRGB(42, 32, 30),
		canCollide = false,
		parent = claraModel,
	}))
	addClaraHead(makePart({
		name = "EyeR",
		size = Vector3.new(0.22, 0.28, 0.12),
		cframe = claraHeadBase * CFrame.new(0.34, 0.08, -0.74),
		color = Color3.fromRGB(42, 32, 30),
		canCollide = false,
		parent = claraModel,
	}))
	makePart({
		name = "LeftArm",
		size = Vector3.new(0.85, 2.2, 0.9),
		cframe = rootCf * CFrame.new(-1.58, 3.2, 0),
		color = Color3.fromRGB(118, 186, 152),
		canCollide = false,
		parent = claraModel,
	})
	makePart({
		name = "RightArm",
		size = Vector3.new(0.85, 2.2, 0.9),
		cframe = rootCf * CFrame.new(1.58, 3.2, 0),
		color = Color3.fromRGB(118, 186, 152),
		canCollide = false,
		parent = claraModel,
	})
	makePart({
		name = "Clipboard",
		size = Vector3.new(1.0, 1.3, 0.18),
		cframe = rootCf * CFrame.new(1.4, 3.1, -0.7) * CFrame.Angles(math.rad(-25), 0, 0),
		color = Color3.fromRGB(204, 156, 108),
		canCollide = false,
		parent = claraModel,
	})
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(180, 48)
	bb.StudsOffset = Vector3.new(0, 4.2, 0)
	bb.MaxDistance = 38
	bb.Parent = claraTorso
	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.fromRGB(255, 248, 238)
	pill.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = pill
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -10, 1, 0)
	lbl.Position = UDim2.new(0, 5, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.fromRGB(72, 134, 102)
	lbl.Text = "📋 Nurse Clara (Host)"
	lbl.Parent = pill

	table.insert(animatedHumans, {
		head = claraHead,
		headBase = claraHeadBase,
		headParts = claraParts,
		phase = 2.5,
	})
end

-- ============================================================================
-- 8. COLLECTIBLE SHELTER GIFTS & MOVING INTERACTIVE PROPS
-- ============================================================================
local giftSpots = {
	{ giftId = "sardine", pos = Vector3.new(14, 1.4, -12) },    -- Adoption Hall NE
	{ giftId = "yarn", pos = Vector3.new(-11, 1.4, -46) },      -- Sunroom Sill
	{ giftId = "feather", pos = Vector3.new(11, 1.4, -38) },    -- Sunroom Sill
	{ giftId = "box", pos = Vector3.new(58, 1.4, 11) },         -- Blanket Nook
	{ giftId = "sardine", pos = Vector3.new(46, 1.4, 12) },     -- Blanket Nook
	{ giftId = "silvervine", pos = Vector3.new(-14, 7.6, 48) }, -- Atop Catio High Shelf!
	{ giftId = "catnip", pos = Vector3.new(-54, 10.3, -11) },   -- Atop Cat Tree Top Perch!
	{ giftId = "feather", pos = Vector3.new(-56, 1.4, 10) },    -- Inside Cardboard Castle!
}

local animatedGifts = {}
for idx, spot in ipairs(giftSpots) do
	local giftInfo = GameData.GIFTS[spot.giftId]
	local orb = makePart({
		name = "GiftSpot_" .. tostring(idx),
		size = Vector3.new(1.5, 1.5, 1.5),
		cframe = CFrame.new(spot.pos),
		color = giftInfo.color,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = giftsFolder,
	})
	orb:SetAttribute("GiftId", spot.giftId)

	local glow = Instance.new("PointLight")
	glow.Color = giftInfo.color
	glow.Range = 9
	glow.Brightness = 1.2
	glow.Parent = orb

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(140, 38)
	bb.StudsOffset = Vector3.new(0, 1.7, 0)
	bb.MaxDistance = 26
	bb.Parent = orb

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.fromRGB(255, 250, 232)
	lbl.TextStrokeTransparency = 0.35
	lbl.Text = giftInfo.emoji .. " " .. giftInfo.name
	lbl.Parent = bb

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "GiftPrompt"
	prompt.ActionText = "Pick Up " .. giftInfo.name
	prompt.ObjectText = "Shelter Treat"
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = orb

	table.insert(animatedGifts, {
		part = orb,
		basePos = spot.pos,
		phase = idx * 0.9,
	})
end

-- Moving Red Laser Dot (Playroom Jungle)
local laserDot = makePart({
	name = "LaserDot",
	size = Vector3.new(1.1, 0.25, 1.1),
	cframe = CFrame.new(-46, 0.2, 2),
	color = Color3.fromRGB(255, 58, 72),
	material = Enum.Material.Neon,
	shape = Enum.PartType.Cylinder,
	canCollide = false,
	parent = promptsFolder,
})
local laserGlow = Instance.new("PointLight")
laserGlow.Color = Color3.fromRGB(255, 72, 86)
laserGlow.Range = 8
laserGlow.Brightness = 1.6
laserGlow.Parent = laserDot
local laserPrompt = Instance.new("ProximityPrompt")
laserPrompt.Name = "Special_laser"
laserPrompt.ActionText = "Pounce Red Laser Dot!"
laserPrompt.ObjectText = "Playroom Laser"
laserPrompt.MaxActivationDistance = 10
laserPrompt.RequiresLineOfSight = false
laserPrompt.Parent = laserDot

-- Moving Golden Butterfly (Catio Garden)
local butterflyBody = makePart({
	name = "CatioButterfly",
	size = Vector3.new(0.45, 0.45, 0.9),
	cframe = CFrame.new(0, 5.2, 46),
	color = Color3.fromRGB(255, 218, 78),
	material = Enum.Material.Neon,
	canCollide = false,
	parent = promptsFolder,
})
local bfWingL = makePart({
	name = "ButterflyWingL",
	size = Vector3.new(0.9, 0.08, 0.75),
	cframe = butterflyBody.CFrame * CFrame.new(-0.55, 0, 0),
	color = Color3.fromRGB(255, 236, 134),
	material = Enum.Material.Neon,
	canCollide = false,
	parent = promptsFolder,
})
local bfWingR = makePart({
	name = "ButterflyWingR",
	size = Vector3.new(0.9, 0.08, 0.75),
	cframe = butterflyBody.CFrame * CFrame.new(0.55, 0, 0),
	color = Color3.fromRGB(255, 236, 134),
	material = Enum.Material.Neon,
	canCollide = false,
	parent = promptsFolder,
})
local bfPrompt = Instance.new("ProximityPrompt")
bfPrompt.Name = "Special_butterfly"
bfPrompt.ActionText = "Leap & Catch Butterfly!"
bfPrompt.ObjectText = "Golden Butterfly"
bfPrompt.MaxActivationDistance = 11
bfPrompt.RequiresLineOfSight = false
bfPrompt.Parent = butterflyBody

-- Gentle idle animation loop for cats, rival, humans, gifts, and moving toys
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	for _, cat in ipairs(animatedCats) do
		local bob = math.sin(t * 2.1 + cat.phase) * 0.08
		local wag = math.sin(t * 3.4 + cat.phase) * math.rad(14)
		local newHeadCf = cat.headBase * CFrame.new(0, bob, 0) * CFrame.Angles(0, math.sin(t * 0.8 + cat.phase) * math.rad(6), 0)
		cat.head.CFrame = newHeadCf
		for _, hp in ipairs(cat.headParts) do
			hp.part.CFrame = newHeadCf * hp.rel
		end
		local blinkCycle = (t + cat.phase) % 4.3
		local eyeH = if blinkCycle < 0.14 then 0.06 else 0.42
		for _, eye in ipairs(cat.eyes) do
			if math.abs(eye.Size.Y - eyeH) > 0.01 then
				eye.Size = Vector3.new(eye.Size.X, eyeH, eye.Size.Z)
			end
		end
		cat.tail.CFrame = cat.tailBase * CFrame.Angles(0, wag, 0)
	end

	-- Update Rival Duchess Cleo if GameManager relocated her via attributes
	if rivalRig then
		local tPos = rivalRig.model:GetAttribute("TargetWingPos")
		local tYaw = rivalRig.model:GetAttribute("TargetWingYaw")
		if typeof(tPos) == "Vector3" and type(tYaw) == "number" then
			if (tPos - rivalRig.lastPos).Magnitude > 0.05 or math.abs(tYaw - rivalRig.lastYaw) > 0.1 then
				rivalRig.lastPos = tPos
				rivalRig.lastYaw = tYaw
				local newRoot = CFrame.new(tPos) * CFrame.Angles(0, math.rad(tYaw), 0)
				for _, bp in ipairs(rivalRig.bodyParts) do
					bp.part.CFrame = newRoot * bp.rel
				end
				rivalRig.headBase = newRoot * rivalRig.headRelToRoot
				rivalRig.tailBase = newRoot * rivalRig.tailRelToRoot
			end
		end
		local bob = math.sin(t * 2.4 + rivalRig.phase) * 0.09
		local wag = math.sin(t * 4.2 + rivalRig.phase) * math.rad(16)
		local newHeadCf = rivalRig.headBase * CFrame.new(0, bob, 0) * CFrame.Angles(0, math.sin(t * 1.1 + rivalRig.phase) * math.rad(10), 0)
		rivalRig.head.CFrame = newHeadCf
		for _, hp in ipairs(rivalRig.headParts) do
			hp.part.CFrame = newHeadCf * hp.rel
		end
		rivalRig.tail.CFrame = rivalRig.tailBase * CFrame.Angles(0, wag, 0)
	end

	for _, h in ipairs(animatedHumans) do
		local turn = math.sin(t * 0.9 + h.phase) * math.rad(10)
		local newHeadCf = h.headBase * CFrame.Angles(0, turn, 0)
		h.head.CFrame = newHeadCf
		for _, hp in ipairs(h.headParts) do
			hp.part.CFrame = newHeadCf * hp.rel
		end
	end

	for _, g in ipairs(animatedGifts) do
		if g.part.Transparency < 0.9 then
			local bob = math.sin(t * 2.6 + g.phase) * 0.25
			g.part.CFrame = CFrame.new(g.basePos + Vector3.new(0, bob, 0)) * CFrame.Angles(0, t * 1.4 + g.phase, math.rad(12))
		end
	end

	-- Laser dot figure-8 in Playroom Jungle
	local lx = -45 + math.sin(t * 1.35) * 8.5
	local lz = math.sin(t * 2.7) * 6.5
	laserDot.CFrame = CFrame.new(lx, 0.16, lz) * CFrame.Angles(0, 0, math.rad(90))

	-- Butterfly figure-8 over Catio Garden
	local bx = math.sin(t * 0.9) * 10.5
	local bz = 46 + math.cos(t * 1.3) * 8.0
	local by = 5.4 + math.sin(t * 2.4) * 1.1
	local bHeading = math.atan2(math.cos(t * 0.9) * 10.5 * 0.9, -math.sin(t * 1.3) * 8.0 * 1.3)
	local bfCf = CFrame.new(bx, by, bz) * CFrame.Angles(0, bHeading, 0)
	butterflyBody.CFrame = bfCf
	local flap = math.sin(t * 18) * math.rad(38)
	bfWingL.CFrame = bfCf * CFrame.new(-0.48, 0, 0) * CFrame.Angles(0, 0, flap)
	bfWingR.CFrame = bfCf * CFrame.new(0.48, 0, 0) * CFrame.Angles(0, 0, -flap)

	-- Reset giant yarn balls if pushed out of bounds
	if yarnBall1.Position.Y < -5 then
		yarnBall1.AssemblyLinearVelocity = Vector3.zero
		yarnBall1.CFrame = CFrame.new(-42, 2.2, 9)
	end
	if yarnBall2.Position.Y < -5 then
		yarnBall2.AssemblyLinearVelocity = Vector3.zero
		yarnBall2.CFrame = CFrame.new(-39, 2.0, 11.5)
	end
end)

workspace:SetAttribute("ShelterReady", true)
