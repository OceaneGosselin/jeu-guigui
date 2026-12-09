--!strict
-- 3D floating text bubbles, particle bursts, procedural cat animations,
-- live NPC affinity meters, and 3D guiding beam for Whisker Haven!

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local WorldEffect = Remotes:WaitForChild("WorldEffect") :: RemoteEvent
local StateSync = Remotes:WaitForChild("StateSync") :: RemoteEvent

local function spawnFloatingText(pos: Vector3, text: string, color: Color3)
	if text == "" then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "FloatingEffectAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.5, 0.5, 0.5)
	anchor.CFrame = CFrame.new(pos)
	anchor.Parent = workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(180, 44)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.25
	lbl.Text = text
	lbl.Parent = bb

	local rise = TweenService:Create(anchor, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.new(pos + Vector3.new(0, 3.6, 0)),
	})
	rise:Play()

	task.delay(0.85, function()
		if lbl and lbl.Parent then
			TweenService:Create(lbl, TweenInfo.new(0.45), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)

	Debris:AddItem(anchor, 1.4)
end

local function spawnParticleBurst(pos: Vector3, effectType: string)
	local count = if effectType == "fireworks" then 26 else 10
	local palette = if effectType == "hearts"
		then { Color3.fromRGB(244, 112, 148), Color3.fromRGB(255, 182, 206), Color3.fromRGB(238, 86, 118) }
		elseif effectType == "fireworks"
		then { Color3.fromRGB(255, 214, 92), Color3.fromRGB(244, 112, 148), Color3.fromRGB(116, 206, 238), Color3.fromRGB(142, 224, 152) }
		else { Color3.fromRGB(255, 218, 102), Color3.fromRGB(255, 244, 178), Color3.fromRGB(168, 228, 255) }

	for i = 1, count do
		local spark = Instance.new("Part")
		spark.Name = "SparkEffect"
		spark.Anchored = true
		spark.CanCollide = false
		spark.Material = Enum.Material.Neon
		spark.Shape = Enum.PartType.Ball
		spark.Size = Vector3.new(0.35, 0.35, 0.35)
		spark.Color = palette[((i - 1) % #palette) + 1]
		spark.CFrame = CFrame.new(pos)
		spark.Parent = workspace

		local angle = (i / count) * math.pi * 2 + math.random() * 0.4
		local radius = if effectType == "fireworks" then (5 + math.random() * 5) else (2 + math.random() * 2.5)
		local targetPos = pos + Vector3.new(math.cos(angle) * radius, 1.8 + math.random() * 3.2, math.sin(angle) * radius)

		local tw = TweenService:Create(spark, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(targetPos),
			Size = Vector3.new(0.05, 0.05, 0.05),
			Transparency = 1,
		})
		tw:Play()
		Debris:AddItem(spark, 0.95)
	end
end

WorldEffect.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" or typeof(payload.position) ~= "Vector3" then
		return
	end
	local effectType = tostring(payload.effectType or "sparkles")
	local textColor = if effectType == "hearts"
		then Color3.fromRGB(255, 174, 202)
		elseif effectType == "fireworks"
		then Color3.fromRGB(255, 228, 128)
		else Color3.fromRGB(255, 246, 200)

	spawnFloatingText(payload.position, tostring(payload.text or ""), textColor)
	spawnParticleBurst(payload.position, effectType)
end)

-- ============================================================================
-- LIVE OVERHEAD NPC METERS + AMBIENT PARTICLES
-- ============================================================================
local clientState: any = nil
local catioFireflyEmitter: ParticleEmitter? = nil

local function updateNpcOverheadMeters()
	if not clientState then
		return
	end
	local world = workspace:FindFirstChild("ShelterWorld")
	local npcRoot = if world then world:FindFirstChild("NPCs") else nil
	if not npcRoot then
		return
	end

	for _, catId in ipairs(GameData.CAT_ORDER) do
		local cat = GameData.CATS[catId]
		local model = npcRoot:FindFirstChild("Cat_" .. catId)
		local torso = if model and model:IsA("Model") then model.PrimaryPart else nil
		local bb = if torso then torso:FindFirstChildOfClass("BillboardGui") else nil
		local pill = if bb then bb:FindFirstChild("StatusPill") else nil
		local meterLbl = if pill then pill:FindFirstChild("LiveMeterLabel") else nil
		if meterLbl and meterLbl:IsA("TextLabel") then
			local cAff = (clientState.affection and clientState.affection[catId]) or 10
			local hMatch = (clientState.humanMatch and clientState.humanMatch[cat.pairedHuman]) or 10
			if cAff >= GameData.BONDED_THRESHOLD and hMatch >= GameData.BONDED_THRESHOLD then
				meterLbl.Text = "💕 BONDED READY!"
				meterLbl.TextColor3 = Color3.fromRGB(224, 62, 108)
			else
				meterLbl.Text = "♥ " .. tostring(cAff) .. "/75"
				meterLbl.TextColor3 = Color3.fromRGB(204, 72, 108)
			end
		end
	end

	for _, humanId in ipairs(GameData.HUMAN_ORDER) do
		local human = GameData.HUMANS[humanId]
		local model = npcRoot:FindFirstChild("Human_" .. humanId)
		local torso = if model and model:IsA("Model") then model.PrimaryPart else nil
		local bb = if torso then torso:FindFirstChildOfClass("BillboardGui") else nil
		local pill = if bb then bb:FindFirstChild("StatusPill") else nil
		local meterLbl = if pill then pill:FindFirstChild("LiveMeterLabel") else nil
		if meterLbl and meterLbl:IsA("TextLabel") then
			local hMatch = (clientState.humanMatch and clientState.humanMatch[humanId]) or 10
			local cAff = (clientState.affection and clientState.affection[human.wantedCat]) or 10
			if cAff >= GameData.BONDED_THRESHOLD and hMatch >= GameData.BONDED_THRESHOLD then
				meterLbl.Text = "🌟 READY TO ADOPT BOTH!"
				meterLbl.TextColor3 = Color3.fromRGB(72, 158, 98)
			else
				meterLbl.Text = "★ " .. tostring(hMatch) .. "/75"
				meterLbl.TextColor3 = Color3.fromRGB(122, 88, 138)
			end
		end
	end

	if catioFireflyEmitter then
		local phase = clientState.dayPhase or "morning"
		catioFireflyEmitter.Rate = if phase == "twilight" then 16 elseif phase == "golden" then 9 else 3
	end
end

StateSync.OnClientEvent:Connect(function(newState: any)
	clientState = newState
	updateNpcOverheadMeters()
end)

task.spawn(function()
	while not workspace:GetAttribute("ShelterReady") do
		task.wait(0.2)
	end
	local world = workspace:FindFirstChild("ShelterWorld")
	if not world then
		return
	end

	local sunFloor = world:FindFirstChild("SunroomFloor")
	if sunFloor and sunFloor:IsA("BasePart") then
		local sunHost = Instance.new("Part")
		sunHost.Name = "SunMotesEmitter"
		sunHost.Anchored = true
		sunHost.CanCollide = false
		sunHost.Transparency = 1
		sunHost.Size = Vector3.new(24, 1, 24)
		sunHost.CFrame = CFrame.new(0, 6, -50)
		sunHost.Parent = world

		local pe = Instance.new("ParticleEmitter")
		pe.Rate = 8
		pe.Lifetime = NumberRange.new(3.5, 5.5)
		pe.Speed = NumberRange.new(0.3, 0.9)
		pe.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.4, 0.22),
			NumberSequenceKeypoint.new(1, 0),
		})
		pe.Color = ColorSequence.new(Color3.fromRGB(255, 242, 168))
		pe.LightEmission = 0.7
		pe.Parent = sunHost
	end

	local catioFloor = world:FindFirstChild("CatioFloor")
	if catioFloor and catioFloor:IsA("BasePart") then
		local fireflyHost = Instance.new("Part")
		fireflyHost.Name = "CatioFireflyEmitter"
		fireflyHost.Anchored = true
		fireflyHost.CanCollide = false
		fireflyHost.Transparency = 1
		fireflyHost.Size = Vector3.new(28, 3, 28)
		fireflyHost.CFrame = CFrame.new(0, 4.5, 46)
		fireflyHost.Parent = world

		local fe = Instance.new("ParticleEmitter")
		fe.Rate = 3
		fe.Lifetime = NumberRange.new(2.5, 4.5)
		fe.Speed = NumberRange.new(0.6, 1.4)
		fe.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(1, 0),
		})
		fe.Color = ColorSequence.new(Color3.fromRGB(218, 255, 168))
		fe.LightEmission = 0.9
		fe.Parent = fireflyHost
		catioFireflyEmitter = fe
	end
	updateNpcOverheadMeters()
end)

-- ============================================================================
-- PROCEDURAL PLAYER CAT ANIMATOR + 3D GUIDING BEAM
-- ============================================================================
local morphCache: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any

local function getMorphRig(morph: Model)
	local cached = morphCache[morph]
	if cached then
		return cached
	end

	local welds: { [string]: Weld } = {}
	local baseC0: { [string]: CFrame } = {}
	for _, desc in ipairs(morph:GetDescendants()) do
		if desc:IsA("Weld") then
			welds[desc.Name] = desc
			baseC0[desc.Name] = desc.C0
		end
	end

	local eyeL = morph:FindFirstChild("EyeL")
	local eyeR = morph:FindFirstChild("EyeR")
	local torso = morph:FindFirstChild("Torso")
	local trail = if torso then torso:FindFirstChild("ZoomiesTrail") else nil

	local rig = {
		welds = welds,
		baseC0 = baseC0,
		eyeL = if eyeL and eyeL:IsA("BasePart") then eyeL else nil,
		eyeR = if eyeR and eyeR:IsA("BasePart") then eyeR else nil,
		trail = if trail and trail:IsA("Trail") then trail else nil,
	}
	morphCache[morph] = rig
	return rig
end

local guideTargetPart = Instance.new("Part")
guideTargetPart.Name = "WhiskerGuideTarget"
guideTargetPart.Anchored = true
guideTargetPart.CanCollide = false
guideTargetPart.Transparency = 1
guideTargetPart.Size = Vector3.new(0.5, 0.5, 0.5)
guideTargetPart.CFrame = CFrame.new(0, 5, 0)
guideTargetPart.Parent = workspace

local guideDestAtt = Instance.new("Attachment")
guideDestAtt.Name = "GuideDestAtt"
guideDestAtt.Parent = guideTargetPart

local guideBeam = Instance.new("Beam")
guideBeam.Name = "WhiskerGuideBeam"
guideBeam.Attachment1 = guideDestAtt
guideBeam.Width0 = 0.35
guideBeam.Width1 = 0.18
guideBeam.FaceCamera = true
guideBeam.LightEmission = 0.8
guideBeam.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.25),
	NumberSequenceKeypoint.new(1, 0.65),
})
guideBeam.Enabled = false
guideBeam.Parent = guideTargetPart

local function getGuideTargetInfo(): (Vector3?, Color3)
	if not clientState or not clientState.customized then
		return nil, Color3.fromRGB(255, 160, 190)
	end
	local world = workspace:FindFirstChild("ShelterWorld")
	if not world then
		return nil, Color3.fromRGB(255, 160, 190)
	end
	local npcRoot = world:FindFirstChild("NPCs")
	local catId = clientState.trackedCat or "barnaby"
	local cat = GameData.CATS[catId]
	if not cat or not npcRoot then
		return nil, Color3.fromRGB(255, 160, 190)
	end

	local cAff = (clientState.affection and clientState.affection[catId]) or 10
	local hMatch = (clientState.humanMatch and clientState.humanMatch[cat.pairedHuman]) or 10

	if cAff < GameData.BONDED_THRESHOLD then
		local model = npcRoot:FindFirstChild("Cat_" .. catId)
		local p = if model and model:IsA("Model") then model.PrimaryPart else nil
		if p then
			return p.Position + Vector3.new(0, 2.2, 0), Color3.fromRGB(244, 118, 158)
		end
	elseif hMatch < GameData.BONDED_THRESHOLD then
		local model = npcRoot:FindFirstChild("Human_" .. cat.pairedHuman)
		local p = if model and model:IsA("Model") then model.PrimaryPart else nil
		if p then
			return p.Position + Vector3.new(0, 2.8, 0), Color3.fromRGB(244, 192, 82)
		end
	else
		local desk = world:FindFirstChild("AdoptionDesk")
		if desk and desk:IsA("BasePart") then
			return desk.Position + Vector3.new(0, 3.2, 0), Color3.fromRGB(255, 152, 214)
		end
	end

	return nil, Color3.fromRGB(255, 160, 190)
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()

	-- Animate every player's cat morph
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		local morph = if char then char:FindFirstChild("PlayerCatMorph") else nil
		if hrp and hrp:IsA("BasePart") and morph and morph:IsA("Model") then
			local rig = getMorphRig(morph)
			local w = rig.welds
			local b = rig.baseC0
			local emoteState = tostring(p:GetAttribute("EmoteState") or "")
			local horizVel = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude
			local moveFactor = math.clamp(horizVel / 16, 0, 1)

			local isLoaf = emoteState == "loaf"
			local isSlowBlink = emoteState == "slowblink"
			local isMeow = emoteState == "meow"
			local isZoomies = emoteState == "zoomies"

			if rig.trail then
				rig.trail.Enabled = isZoomies
			end

			-- Torso bob / loaf crouch / zoomies lean
			if w.TorsoWeld and b.TorsoWeld then
				local bobY = if isLoaf then -0.45 else math.abs(math.sin(t * 14)) * 0.14 * moveFactor
				local leanPitch = if isZoomies and moveFactor > 0.2 then math.rad(-8) else 0
				w.TorsoWeld.C0 = b.TorsoWeld * CFrame.new(0, bobY, 0) * CFrame.Angles(leanPitch, 0, 0)
			end
			if w.BellyWeld and b.BellyWeld then
				local bobY = if isLoaf then -0.35 else math.abs(math.sin(t * 14)) * 0.14 * moveFactor
				w.BellyWeld.C0 = b.BellyWeld * CFrame.new(0, bobY, 0)
			end

			-- Head tilt for emotes & gentle idle sway
			if w.HeadWeld and b.HeadWeld then
				local headOffset = if isLoaf then Vector3.new(0, -0.42, 0.1) else Vector3.new(0, math.abs(math.sin(t * 14)) * 0.1 * moveFactor, 0)
				local pitch = if isMeow then math.rad(16) elseif isSlowBlink then math.rad(-8) else 0
				local roll = if isSlowBlink then math.rad(10) else math.sin(t * 2.0) * math.rad(3)
				w.HeadWeld.C0 = b.HeadWeld * CFrame.new(headOffset) * CFrame.Angles(pitch, 0, roll)
			end

			-- Eyes squash during Slow-Blink emote
			local eyeH = if isSlowBlink then 0.08 else 0.36
			if rig.eyeL and math.abs(rig.eyeL.Size.Y - eyeH) > 0.01 then
				rig.eyeL.Size = Vector3.new(0.32, eyeH, 0.16)
			end
			if rig.eyeR and math.abs(rig.eyeR.Size.Y - eyeH) > 0.01 then
				rig.eyeR.Size = Vector3.new(0.32, eyeH, 0.16)
			end

			-- Tail wag (faster during Zoomies!)
			if w.TailWeld and b.TailWeld then
				local tailSpeed = if isZoomies then 15 else 4.2
				local tailAmp = if isZoomies then math.rad(28) else math.rad(14)
				local tailY = if isLoaf then -0.45 else 0
				w.TailWeld.C0 = CFrame.new(0, tailY, 0) * b.TailWeld * CFrame.Angles(0, math.sin(t * tailSpeed) * tailAmp, 0)
			end

			-- 4-Paw Trot or Loaf Tuck
			local stride = math.sin(t * 14) * math.rad(28) * moveFactor
			if w.PawFLWeld and b.PawFLWeld then
				w.PawFLWeld.C0 = if isLoaf then b.PawFLWeld * CFrame.new(0.12, 0.45, 0.25) else b.PawFLWeld * CFrame.Angles(stride, 0, 0)
			end
			if w.PawBRWeld and b.PawBRWeld then
				w.PawBRWeld.C0 = if isLoaf then b.PawBRWeld * CFrame.new(-0.12, 0.45, -0.25) else b.PawBRWeld * CFrame.Angles(stride, 0, 0)
			end
			if w.PawFRWeld and b.PawFRWeld then
				w.PawFRWeld.C0 = if isLoaf then b.PawFRWeld * CFrame.new(-0.12, 0.45, 0.25) else b.PawFRWeld * CFrame.Angles(-stride, 0, 0)
			end
			if w.PawBLWeld and b.PawBLWeld then
				w.PawBLWeld.C0 = if isLoaf then b.PawBLWeld * CFrame.new(0.12, 0.45, -0.25) else b.PawBLWeld * CFrame.Angles(-stride, 0, 0)
			end
		end
	end

	-- Update 3D Guiding Beam for local player
	local localChar = localPlayer.Character
	local localHrp = if localChar then localChar:FindFirstChild("HumanoidRootPart") else nil
	local targetPos, beamColor = getGuideTargetInfo()
	if localHrp and localHrp:IsA("BasePart") and targetPos then
		local dist = (targetPos - localHrp.Position).Magnitude
		if dist > 12 then
			local srcAtt = localHrp:FindFirstChild("WhiskerGuideSrcAtt")
			if not srcAtt or not srcAtt:IsA("Attachment") then
				srcAtt = Instance.new("Attachment")
				srcAtt.Name = "WhiskerGuideSrcAtt"
				srcAtt.Position = Vector3.new(0, -0.8, 0)
				srcAtt.Parent = localHrp
			end
			guideTargetPart.CFrame = CFrame.new(targetPos)
			guideBeam.Attachment0 = srcAtt :: Attachment
			guideBeam.Color = ColorSequence.new(beamColor)
			guideBeam.Enabled = true
		else
			guideBeam.Enabled = false
		end
	else
		guideBeam.Enabled = false
	end
end)
