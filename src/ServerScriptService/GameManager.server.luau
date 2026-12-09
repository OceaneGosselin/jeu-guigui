--!strict
-- Authoritative server logic for Whisker Haven: Adopt Me Too!

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))

-- Create Remotes immediately so clients can WaitForChild cleanly
local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "Remotes"
	remotesFolder.Parent = ReplicatedStorage
end

local remoteNames = {
	"StateSync",
	"CustomizeCat",
	"OpenDialogue",
	"DialogueChoice",
	"GiveGift",
	"MinigameResult",
	"HumanMinigameResult",
	"PerformEmote",
	"TrackPair",
	"StartAdoptionCeremony",
	"ChooseAdoptionPartner",
	"ShowEnding",
	"RestartGame",
	"Notification",
	"WorldEffect",
}

local Remotes: { [string]: RemoteEvent } = {}
for _, rName in ipairs(remoteNames) do
	local existing = remotesFolder:FindFirstChild(rName)
	if existing and existing:IsA("RemoteEvent") then
		Remotes[rName] = existing
	else
		local re = Instance.new("RemoteEvent")
		re.Name = rName
		re.Parent = remotesFolder
		Remotes[rName] = re
	end
end

-- Optional DataStore persistence (strictly wrapped in pcall for unpublished Studio safety)
local endingStore = nil
pcall(function()
	endingStore = DataStoreService:GetDataStore("WhiskerHaven_Endings_v1")
end)

type PlayerSession = {
	catName: string,
	coatId: string,
	accessoryId: string,
	trackedCat: string,
	customized: boolean,
	inDialogue: boolean,
	ceremonySent: boolean,
	phaseTime: number,
	stats: { charm: number, chaos: number, cozy: number },
	affection: { [string]: number },
	humanMatch: { [string]: number },
	catStage: { [string]: number },
	humanStage: { [string]: number },
	inventory: { [string]: number },
	discoveredGifts: { [string]: { [string]: boolean } },
	unlockedEndings: { [string]: boolean },
	emoteCooldowns: { [string]: number },
	emoteBonusCooldowns: { [string]: number },
	activityCooldowns: { [string]: number },
	specialCooldowns: { [string]: number },
	minigameDone: { [string]: boolean },
	humanMinigameDone: { [string]: boolean },
	milkBuffUntil: number,
	moveModToken: number,
	emoteStateToken: number,
}

local sessions: { [Player]: PlayerSession } = {}
local activeSpotlightId: string? = nil
local activeRivalWing: string? = nil

local function getCoatById(coatId: string)
	for _, coat in ipairs(GameData.PLAYER_COATS) do
		if coat.id == coatId then
			return coat
		end
	end
	return GameData.PLAYER_COATS[1]
end

local function getAccessoryById(accId: string)
	for _, acc in ipairs(GameData.PLAYER_ACCESSORIES) do
		if acc.id == accId then
			return acc
		end
	end
	return GameData.PLAYER_ACCESSORIES[1]
end

local function getDayPhase(phaseTime: number)
	for _, phase in ipairs(GameData.DAY_PHASES) do
		if phaseTime >= phase.minRemaining then
			return phase
		end
	end
	return GameData.DAY_PHASES[#GameData.DAY_PHASES]
end

local function applyBondMultipliers(s: PlayerSession, baseGain: number): number
	local mult = getDayPhase(s.phaseTime).bonusMultiplier
	if os.clock() < s.milkBuffUntil then
		mult = mult * 1.35
	end
	return math.max(1, math.round(baseGain * mult))
end

local function createFreshSession(existingUnlocked: { [string]: boolean }?): PlayerSession
	return {
		catName = "Mochi",
		coatId = "tuxedo",
		accessoryId = "none",
		trackedCat = "barnaby",
		customized = false,
		inDialogue = false,
		ceremonySent = false,
		phaseTime = GameData.CEREMONY_DURATION_SECONDS,
		stats = { charm = 1, chaos = 1, cozy = 1 },
		affection = { barnaby = 10, biscuit = 10, nyx = 10, miso = 10 },
		humanMatch = { evelyn = 10, marco = 10, maya = 10, leo = 10 },
		catStage = { barnaby = 1, biscuit = 1, nyx = 1, miso = 1 },
		humanStage = { evelyn = 1, marco = 1, maya = 1, leo = 1 },
		inventory = { sardine = 1, feather = 1, yarn = 0, box = 0, silvervine = 0, catnip = 0 },
		discoveredGifts = { barnaby = {}, biscuit = {}, nyx = {}, miso = {} },
		unlockedEndings = existingUnlocked or {},
		emoteCooldowns = {},
		emoteBonusCooldowns = {},
		activityCooldowns = {},
		specialCooldowns = {},
		minigameDone = {},
		humanMinigameDone = {},
		milkBuffUntil = 0,
		moveModToken = 0,
		emoteStateToken = 0,
	}
end

local function addStat(s: PlayerSession, statKey: string, delta: number)
	if statKey == "charm" then
		s.stats.charm += delta
	elseif statKey == "chaos" then
		s.stats.chaos += delta
	elseif statKey == "cozy" then
		s.stats.cozy += delta
	end
end

local function isAnyPairBonded(s: PlayerSession): boolean
	for _, catId in ipairs(GameData.CAT_ORDER) do
		local cat = GameData.CATS[catId]
		if (s.affection[catId] or 0) >= GameData.BONDED_THRESHOLD
			and (s.humanMatch[cat.pairedHuman] or 0) >= GameData.BONDED_THRESHOLD then
			return true
		end
	end
	return false
end

local function syncState(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	local now = os.clock()
	local phase = getDayPhase(s.phaseTime)
	Remotes.StateSync:FireClient(player, {
		catName = s.catName,
		coatId = s.coatId,
		accessoryId = s.accessoryId,
		trackedCat = s.trackedCat,
		customized = s.customized,
		phaseTime = math.max(0, math.floor(s.phaseTime)),
		dayPhase = phase.id,
		milkBuffLeft = math.max(0, math.ceil(s.milkBuffUntil - now)),
		activeSpotlight = activeSpotlightId,
		rivalWing = activeRivalWing,
		ceremonyReady = isAnyPairBonded(s),
		stats = s.stats,
		affection = s.affection,
		humanMatch = s.humanMatch,
		catStage = s.catStage,
		humanStage = s.humanStage,
		inventory = s.inventory,
		discoveredGifts = s.discoveredGifts,
		unlockedEndings = s.unlockedEndings,
		minigameDone = s.minigameDone,
		humanMinigameDone = s.humanMinigameDone,
	})
end

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notification:FireClient(player, {
		text = text,
		kind = kind or "info",
	})
end

local function broadcastWorldEffect(position: Vector3, effectType: string, text: string?)
	Remotes.WorldEffect:FireAllClients({
		position = position,
		effectType = effectType,
		text = text or "",
	})
end

local function interpolateText(rawText: string, s: PlayerSession): string
	return string.gsub(rawText, "{player}", s.catName)
end

-- ============================================================================
-- PLAYER-AS-CAT CHARACTER MORPH
-- ============================================================================
local function applyCatAvatar(player: Player, character: Model)
	local s = sessions[player]
	if not s then
		return
	end

	local hrp = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	local humanoid = character:WaitForChild("Humanoid", 5) :: Humanoid?
	if not hrp or not humanoid then
		return
	end

	humanoid.UseJumpPower = true
	humanoid.WalkSpeed = 20
	humanoid.JumpPower = 54
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

	-- Remove any previous cat morph model or overhead nametag
	local oldMorph = character:FindFirstChild("PlayerCatMorph")
	if oldMorph then
		oldMorph:Destroy()
	end
	local oldTag = hrp:FindFirstChild("CatNameTag")
	if oldTag then
		oldTag:Destroy()
	end

	-- Hide default R6/R15 avatar meshes & accessories while preserving physics
	local function hideAvatarDescendant(desc: Instance)
		if desc:IsDescendantOf(character) and not (desc.Name == "PlayerCatMorph" or (desc.Parent and desc.Parent.Name == "PlayerCatMorph")) then
			if desc:IsA("BasePart") and desc ~= hrp then
				desc.Transparency = 1
				desc.CanCollide = false
			elseif desc:IsA("Decal") then
				desc.Transparency = 1
			elseif desc:IsA("Accessory") then
				local handle = desc:FindFirstChild("Handle")
				if handle and handle:IsA("BasePart") then
					handle.Transparency = 1
					handle.CanCollide = false
				end
			end
		end
	end

	for _, desc in ipairs(character:GetDescendants()) do
		hideAvatarDescendant(desc)
	end

	if not character:GetAttribute("HideHooked") then
		character:SetAttribute("HideHooked", true)
		character.DescendantAdded:Connect(function(desc: Instance)
			task.defer(function()
				local morphCheck = character:FindFirstChild("PlayerCatMorph")
				if morphCheck and desc:IsDescendantOf(morphCheck) then
					return
				end
				hideAvatarDescendant(desc)
			end)
		end)
	end

	local coat = getCoatById(s.coatId)
	local accessory = getAccessoryById(s.accessoryId)
	local morph = Instance.new("Model")
	morph.Name = "PlayerCatMorph"
	morph.Parent = character

	local function attachWeldPart(
		name: string,
		size: Vector3,
		parentPart: BasePart,
		offset: CFrame,
		color: Color3,
		material: Enum.Material?,
		shapeOrWedge: string?
	): BasePart
		local p: BasePart
		if shapeOrWedge == "Wedge" then
			p = Instance.new("WedgePart")
		else
			local part = Instance.new("Part")
			if shapeOrWedge == "Ball" then
				part.Shape = Enum.PartType.Ball
			end
			p = part
		end
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.Massless = true
		p.CFrame = parentPart.CFrame * offset
		p.Parent = morph

		local weld = Instance.new("Weld")
		weld.Name = name .. "Weld"
		weld.Part0 = parentPart
		weld.Part1 = p
		weld.C0 = offset
		weld.Parent = p
		return p
	end

	-- Body parts positioned relative to HumanoidRootPart (HRPs sit ~3 studs above ground)
	local torso = attachWeldPart("Torso", Vector3.new(2.0, 1.4, 2.8), hrp, CFrame.new(0, -1.35, 0.15), coat.bodyColor)
	attachWeldPart("Belly", Vector3.new(1.5, 0.45, 2.2), hrp, CFrame.new(0, -1.9, 0.1), coat.bellyColor)
	local head = attachWeldPart("Head", Vector3.new(1.95, 1.8, 1.9), hrp, CFrame.new(0, -0.25, -1.0), coat.bodyColor)
	attachWeldPart("Collar", Vector3.new(1.92, 0.3, 1.8), hrp, CFrame.new(0, -0.82, -0.9), coat.collarColor)
	attachWeldPart("Tail", Vector3.new(0.42, 0.42, 1.9), hrp, CFrame.new(0, -0.85, 2.15) * CFrame.Angles(math.rad(30), 0, 0), coat.bodyColor)

	-- Coat-specific markings
	if coat.id == "ginger" then
		attachWeldPart("Stripe1", Vector3.new(2.04, 0.32, 0.35), hrp, CFrame.new(0, -0.78, -0.1), Color3.fromRGB(198, 102, 34))
		attachWeldPart("Stripe2", Vector3.new(2.04, 0.32, 0.35), hrp, CFrame.new(0, -0.78, 0.65), Color3.fromRGB(198, 102, 34))
	elseif coat.id == "calico" then
		attachWeldPart("PatchA", Vector3.new(1.0, 0.85, 1.1), hrp, CFrame.new(0.58, -1.02, 0.3), Color3.fromRGB(224, 134, 68))
		attachWeldPart("PatchB", Vector3.new(0.95, 0.8, 1.0), hrp, CFrame.new(-0.56, -1.02, -0.2), Color3.fromRGB(78, 74, 86))
	elseif coat.id == "void" then
		attachWeldPart("VoidStar", Vector3.new(0.65, 0.65, 0.2), hrp, CFrame.new(0, -1.25, -1.28), Color3.fromRGB(246, 246, 250))
	elseif coat.id == "tuxedo" then
		attachWeldPart("TuxBib", Vector3.new(1.05, 0.85, 0.2), hrp, CFrame.new(0, -1.25, -1.26), coat.bellyColor)
	end

	-- Head child parts (welded to Head so head tilts & blinks animate cleanly!)
	attachWeldPart("LeftEar", Vector3.new(0.55, 0.78, 0.65), head, CFrame.new(-0.6, 1.2, 0.1), coat.bodyColor, nil, "Wedge")
	attachWeldPart("RightEar", Vector3.new(0.55, 0.78, 0.65), head, CFrame.new(0.6, 1.2, 0.1), coat.bodyColor, nil, "Wedge")
	attachWeldPart("EyeL", Vector3.new(0.32, 0.36, 0.16), head, CFrame.new(-0.42, 0.15, -0.96), coat.eyeColor, Enum.Material.Neon)
	attachWeldPart("EyeR", Vector3.new(0.32, 0.36, 0.16), head, CFrame.new(0.42, 0.15, -0.96), coat.eyeColor, Enum.Material.Neon)
	attachWeldPart("Nose", Vector3.new(0.3, 0.2, 0.16), head, CFrame.new(0, -0.17, -0.98), Color3.fromRGB(244, 144, 162))

	-- Wearable Accessory
	if accessory.id == "bowtie" then
		attachWeldPart("AccBowtie", Vector3.new(0.85, 0.4, 0.28), hrp, CFrame.new(0, -0.98, -1.84), accessory.color)
	elseif accessory.id == "crown" then
		attachWeldPart("AccCrown", Vector3.new(0.75, 0.4, 0.6), head, CFrame.new(0, 1.05, -0.12), accessory.color, Enum.Material.Neon)
	elseif accessory.id == "scarf" then
		attachWeldPart("AccScarf", Vector3.new(2.08, 0.42, 1.98), hrp, CFrame.new(0, -0.92, -0.88), accessory.color, Enum.Material.Fabric)
		attachWeldPart("AccScarfTail", Vector3.new(0.45, 0.9, 0.26), hrp, CFrame.new(0.45, -1.35, -1.85), accessory.color, Enum.Material.Fabric)
	elseif accessory.id == "bandana" then
		attachWeldPart("AccBandana", Vector3.new(1.5, 0.55, 0.3), hrp, CFrame.new(0, -1.06, -1.78) * CFrame.Angles(math.rad(15), 0, 0), accessory.color, Enum.Material.Fabric)
	elseif accessory.id == "bell" then
		attachWeldPart("AccBell", Vector3.new(0.42, 0.42, 0.42), hrp, CFrame.new(0, -1.06, -1.88), accessory.color, Enum.Material.Neon, "Ball")
	end

	-- 4 Named Paws for walk & loaf animations
	local pawDefs = {
		{ name = "PawFL", offset = CFrame.new(-0.66, -2.25, -0.78) },
		{ name = "PawFR", offset = CFrame.new(0.66, -2.25, -0.78) },
		{ name = "PawBL", offset = CFrame.new(-0.66, -2.25, 1.05) },
		{ name = "PawBR", offset = CFrame.new(0.66, -2.25, 1.05) },
	}
	for _, pd in ipairs(pawDefs) do
		attachWeldPart(pd.name, Vector3.new(0.58, 0.75, 0.58), hrp, pd.offset, coat.bellyColor)
	end

	-- Zoomies neon speed trail (enabled client-side during Zoomies)
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailA0"
	a0.Position = Vector3.new(-0.65, 0, 0.9)
	a0.Parent = torso
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailA1"
	a1.Position = Vector3.new(0.65, 0, 0.9)
	a1.Parent = torso
	local trail = Instance.new("Trail")
	trail.Name = "ZoomiesTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.45
	trail.MinLength = 0.1
	trail.LightEmission = 0.8
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 224, 112), Color3.fromRGB(255, 146, 178))
	trail.Enabled = false
	trail.Parent = torso

	-- Cute overhead name tag
	local bb = Instance.new("BillboardGui")
	bb.Name = "CatNameTag"
	bb.Size = UDim2.fromOffset(150, 38)
	bb.StudsOffset = Vector3.new(0, 2.3, 0)
	bb.MaxDistance = 40
	bb.Parent = hrp

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.fromRGB(255, 248, 232)
	lbl.TextStrokeTransparency = 0.3
	lbl.Text = "🐾 " .. s.catName
	lbl.Parent = bb
end

-- ============================================================================
-- DIALOGUE BUILDER HELPERS
-- ============================================================================
local function sendCatDialogue(player: Player, catId: string)
	local s = sessions[player]
	local cat = GameData.CATS[catId]
	if not s or not cat then
		return
	end

	s.inDialogue = true
	local stageNum = s.catStage[catId] or 1
	local stageData = cat.stages[stageNum]

	if stageData then
		local choicesPayload = {}
		for idx, ch in ipairs(stageData.choices) do
			table.insert(choicesPayload, {
				index = idx,
				text = interpolateText(ch.text, s),
				tag = ch.tag,
				locked = false,
			})
		end
		Remotes.OpenDialogue:FireClient(player, {
			targetType = "cat",
			targetId = catId,
			name = cat.fullName,
			shortName = cat.name,
			title = cat.title .. " • Wants: " .. cat.pairedHumanName,
			mood = stageData.mood,
			accentHex = cat.accentHex,
			meterLabel = "Cat Affection",
			meterValue = s.affection[catId] or 0,
			stage = stageNum,
			maxStage = #cat.stages,
			prompt = interpolateText(stageData.prompt, s),
			choices = choicesPayload,
			canGift = true,
			triggersMinigame = stageData.triggersMinigame == true,
		})
	else
		local lines = cat.repeatLines
		local line = lines[(math.floor(os.clock() * 10) % #lines) + 1] or lines[1]
		Remotes.OpenDialogue:FireClient(player, {
			targetType = "cat",
			targetId = catId,
			name = cat.fullName,
			shortName = cat.name,
			title = cat.title .. " • Paired with " .. cat.pairedHumanName,
			mood = "💕",
			accentHex = cat.accentHex,
			meterLabel = "Cat Affection",
			meterValue = s.affection[catId] or 0,
			stage = #cat.stages,
			maxStage = #cat.stages,
			prompt = interpolateText(line, s),
			choices = {
				{ index = 1, text = "Purr happily and blow a sweet slow-blink 💕", tag = "+3 Affection", locked = false },
			},
			canGift = true,
			isRepeat = true,
		})
	end
end

local function checkHumanRequirement(s: PlayerSession, choice: any): boolean
	if choice.reqStat then
		local val = (s.stats :: any)[choice.reqStat.stat] or 0
		return val >= choice.reqStat.min
	end
	if choice.reqAnyStat then
		for _, statKey in ipairs(choice.reqAnyStat.stats) do
			if ((s.stats :: any)[statKey] or 0) >= choice.reqAnyStat.min then
				return true
			end
		end
		return false
	end
	if choice.reqAffection then
		local aff = s.affection[choice.reqAffection.catId] or 0
		return aff >= choice.reqAffection.min
	end
	return true
end

local function sendHumanDialogue(player: Player, humanId: string)
	local s = sessions[player]
	local human = GameData.HUMANS[humanId]
	if not s or not human then
		return
	end

	s.inDialogue = true
	local stageNum = s.humanStage[humanId] or 1
	local stageData = human.stages[stageNum]

	if stageData then
		local choicesPayload = {}
		for idx, ch in ipairs(stageData.choices) do
			local met = checkHumanRequirement(s, ch)
			table.insert(choicesPayload, {
				index = idx,
				text = interpolateText(ch.text, s),
				tag = if met then ch.tag else (ch.tag .. " (Partial)"),
				locked = false,
				reqMet = met,
			})
		end
		Remotes.OpenDialogue:FireClient(player, {
			targetType = "human",
			targetId = humanId,
			name = human.name,
			shortName = human.name,
			title = human.title .. " • Wants to adopt: " .. human.wantedCatName,
			mood = "⭐",
			accentHex = human.accentHex,
			meterLabel = "Human Match",
			meterValue = s.humanMatch[humanId] or 0,
			stage = stageNum,
			maxStage = #human.stages,
			prompt = interpolateText(stageData.prompt, s),
			choices = choicesPayload,
			canGift = false,
			tip = human.tip,
		})
	else
		Remotes.OpenDialogue:FireClient(player, {
			targetType = "human",
			targetId = humanId,
			name = human.name,
			shortName = human.name,
			title = human.title .. " • Wants to adopt: " .. human.wantedCatName,
			mood = "🌟",
			accentHex = human.accentHex,
			meterLabel = "Human Match",
			meterValue = s.humanMatch[humanId] or 0,
			stage = #human.stages,
			maxStage = #human.stages,
			prompt = interpolateText(human.repeatLine, s),
			choices = {
				{ index = 1, text = "Strike an adorable pose beside " .. human.wantedCatName .. "!", tag = "+3 Match", locked = false },
			},
			canGift = false,
			isRepeat = true,
			tip = human.tip,
		})
	end
end

-- ============================================================================
-- REMOTE HANDLERS
-- ============================================================================
Remotes.CustomizeCat.OnServerEvent:Connect(function(player: Player, payload: any)
	local s = sessions[player]
	if not s or type(payload) ~= "table" then
		return
	end

	local rawName = tostring(payload.name or "Mochi")
	rawName = string.gsub(rawName, "^%s*(.-)%s*$", "%1")
	if #rawName < 1 then
		rawName = "Mochi"
	elseif #rawName > 18 then
		rawName = string.sub(rawName, 1, 18)
	end
	s.catName = rawName

	local coat = getCoatById(tostring(payload.coatId or "tuxedo"))
	s.coatId = coat.id
	local acc = getAccessoryById(tostring(payload.accessoryId or "none"))
	s.accessoryId = acc.id

	if not s.customized then
		s.customized = true
		if coat.bonusStat == "all" then
			s.stats.charm += 1
			s.stats.chaos += 1
			s.stats.cozy += 1
		elseif coat.bonusStat == "charm_cozy" then
			s.stats.charm += 1
			s.stats.cozy += 1
		elseif coat.bonusStat == "charm" then
			s.stats.charm += coat.bonusAmount
		elseif coat.bonusStat == "chaos" then
			s.stats.chaos += coat.bonusAmount
		elseif coat.bonusStat == "cozy" then
			s.stats.cozy += coat.bonusAmount
		end
	end

	if player.Character then
		applyCatAvatar(player, player.Character)
	end
	syncState(player)
	notify(player, "Welcome to Whisker Haven, " .. s.catName .. "! 🐾", "success")
end)

Remotes.DialogueChoice.OnServerEvent:Connect(function(player: Player, payload: any)
	local s = sessions[player]
	if not s or type(payload) ~= "table" then
		return
	end

	local targetType = tostring(payload.targetType or "")
	local targetId = tostring(payload.targetId or "")
	local choiceIdx = tonumber(payload.choiceIndex) or 1

	-- Closing dialogue signal
	if payload.closeOnly then
		s.inDialogue = false
		syncState(player)
		return
	end

	if targetType == "cat" then
		local cat = GameData.CATS[targetId]
		if not cat then
			s.inDialogue = false
			return
		end
		local stageNum = s.catStage[targetId] or 1
		local stageData = cat.stages[stageNum]

		if stageData then
			local ch = stageData.choices[choiceIdx] or stageData.choices[1]
			local gain = applyBondMultipliers(s, ch.affection or 10)
			s.affection[targetId] = math.min(100, (s.affection[targetId] or 0) + gain)
			if ch.stats then
				for k, v in pairs(ch.stats) do
					addStat(s, tostring(k), v)
				end
			end
			s.catStage[targetId] = stageNum + 1

			local npcModel = workspace:FindFirstChild("ShelterWorld")
				and workspace.ShelterWorld:FindFirstChild("NPCs")
				and workspace.ShelterWorld.NPCs:FindFirstChild("Cat_" .. targetId)
			if npcModel and npcModel:IsA("Model") and npcModel.PrimaryPart then
				broadcastWorldEffect(npcModel.PrimaryPart.Position + Vector3.new(0, 3, 0), "hearts", "♥ +" .. tostring(gain))
			end

			notify(player, "+" .. tostring(gain) .. " " .. cat.name .. " Affection ♥", "heart")
			syncState(player)

			Remotes.OpenDialogue:FireClient(player, {
				targetType = "cat",
				targetId = targetId,
				name = cat.fullName,
				shortName = cat.name,
				title = cat.title,
				mood = "💖",
				accentHex = cat.accentHex,
				meterLabel = "Cat Affection",
				meterValue = s.affection[targetId],
				prompt = interpolateText(ch.reply, s),
				isResult = true,
				triggersMinigame = stageData.triggersMinigame == true and not s.minigameDone[targetId],
				choices = {},
			})
		else
			-- Repeat affection micro-boost
			local gain = applyBondMultipliers(s, 3)
			s.affection[targetId] = math.min(100, (s.affection[targetId] or 0) + gain)
			notify(player, "+" .. tostring(gain) .. " " .. cat.name .. " Affection ♥", "heart")
			s.inDialogue = false
			syncState(player)
		end

	elseif targetType == "human" then
		local human = GameData.HUMANS[targetId]
		if not human then
			s.inDialogue = false
			return
		end
		local stageNum = s.humanStage[targetId] or 1
		local stageData = human.stages[stageNum]

		if stageData then
			local ch = stageData.choices[choiceIdx] or stageData.choices[1]
			local met = checkHumanRequirement(s, ch)
			local rawGain = if met then (ch.match or 18) else (ch.fallbackMatch or 10)
			local gain = applyBondMultipliers(s, rawGain)
			s.humanMatch[targetId] = math.min(100, (s.humanMatch[targetId] or 0) + gain)
			s.humanStage[targetId] = stageNum + 1

			local replyText = if met
				then interpolateText(ch.reply, s)
				else (human.name .. " smiles politely: 'Cute effort, " .. s.catName .. "! Build a bit more connection or stats to really sweep me off my feet!'")

			local npcModel = workspace:FindFirstChild("ShelterWorld")
				and workspace.ShelterWorld:FindFirstChild("NPCs")
				and workspace.ShelterWorld.NPCs:FindFirstChild("Human_" .. targetId)
			if npcModel and npcModel:IsA("Model") and npcModel.PrimaryPart then
				broadcastWorldEffect(npcModel.PrimaryPart.Position + Vector3.new(0, 4, 0), "sparkles", "★ +" .. tostring(gain))
			end

			notify(player, "+" .. tostring(gain) .. " " .. human.name .. " Match ★", "star")
			syncState(player)

			Remotes.OpenDialogue:FireClient(player, {
				targetType = "human",
				targetId = targetId,
				name = human.name,
				shortName = human.name,
				title = human.title,
				mood = "⭐",
				accentHex = human.accentHex,
				meterLabel = "Human Match",
				meterValue = s.humanMatch[targetId],
				prompt = replyText,
				isResult = true,
				triggersHumanMinigame = (stageNum == #human.stages) and not s.humanMinigameDone[targetId],
				choices = {},
				tip = human.tip,
			})
		else
			local gain = applyBondMultipliers(s, 3)
			s.humanMatch[targetId] = math.min(100, (s.humanMatch[targetId] or 0) + gain)
			notify(player, "+" .. tostring(gain) .. " " .. human.name .. " Match ★", "star")
			s.inDialogue = false
			syncState(player)
		end
	end
end)

Remotes.GiveGift.OnServerEvent:Connect(function(player: Player, payload: any)
	local s = sessions[player]
	if not s or type(payload) ~= "table" then
		return
	end

	local catId = tostring(payload.catId or "")
	local giftId = tostring(payload.giftId or "")
	local cat = GameData.CATS[catId]
	local gift = GameData.GIFTS[giftId]
	if not cat or not gift then
		return
	end

	local count = s.inventory[giftId] or 0
	if count <= 0 then
		notify(player, "You don't have any " .. gift.name .. " right now!", "warn")
		return
	end

	s.inventory[giftId] = count - 1
	s.discoveredGifts[catId][giftId] = true

	local baseAff = gift.affinity[catId] or 6
	local gain = applyBondMultipliers(s, baseAff)
	local humGain = applyBondMultipliers(s, 4)
	s.affection[catId] = math.min(100, (s.affection[catId] or 0) + gain)
	s.humanMatch[cat.pairedHuman] = math.min(100, (s.humanMatch[cat.pairedHuman] or 0) + humGain)

	local npcModel = workspace:FindFirstChild("ShelterWorld")
		and workspace.ShelterWorld:FindFirstChild("NPCs")
		and workspace.ShelterWorld.NPCs:FindFirstChild("Cat_" .. catId)
	if npcModel and npcModel:IsA("Model") and npcModel.PrimaryPart then
		broadcastWorldEffect(npcModel.PrimaryPart.Position + Vector3.new(0, 3, 0), "hearts", gift.emoji .. " +" .. tostring(gain))
	end

	local reactionVerb = if baseAff >= 14 then "LOVED" elseif baseAff >= 8 then "liked" else "politely accepted"
	notify(player, cat.name .. " " .. reactionVerb .. " the " .. gift.name .. "! (+" .. tostring(gain) .. " ♥, +" .. tostring(humGain) .. " Human ★)", "heart")
	syncState(player)

	local reaction = cat.giftReactions[giftId] or "Thank you for the lovely gift!"
	Remotes.OpenDialogue:FireClient(player, {
		targetType = "cat",
		targetId = catId,
		name = cat.fullName,
		shortName = cat.name,
		title = cat.title,
		mood = gift.emoji,
		accentHex = cat.accentHex,
		meterLabel = "Cat Affection",
		meterValue = s.affection[catId],
		prompt = interpolateText(reaction, s),
		isResult = true,
		choices = {},
	})
end)

Remotes.MinigameResult.OnServerEvent:Connect(function(player: Player, payload: any)
	local s = sessions[player]
	if not s or type(payload) ~= "table" then
		return
	end
	local catId = tostring(payload.catId or "")
	local cat = GameData.CATS[catId]
	if not cat or s.minigameDone[catId] then
		s.inDialogue = false
		return
	end

	s.minigameDone[catId] = true
	local score = math.clamp(math.floor(tonumber(payload.score) or 0), 0, 12)
	local affGain = applyBondMultipliers(s, 6 + score)
	local humanGain = applyBondMultipliers(s, 4 + math.floor(score * 0.6))

	s.affection[catId] = math.min(100, (s.affection[catId] or 0) + affGain)
	s.humanMatch[cat.pairedHuman] = math.min(100, (s.humanMatch[cat.pairedHuman] or 0) + humanGain)
	s.inDialogue = false

	notify(player, "Slow-Blink Duet! +" .. tostring(affGain) .. " " .. cat.name .. " ♥ & +" .. tostring(humanGain) .. " " .. cat.pairedHumanName .. " ★", "heart")
	syncState(player)
end)

Remotes.HumanMinigameResult.OnServerEvent:Connect(function(player: Player, payload: any)
	local s = sessions[player]
	if not s or type(payload) ~= "table" then
		return
	end
	local humanId = tostring(payload.humanId or "")
	local human = GameData.HUMANS[humanId]
	if not human or s.humanMinigameDone[humanId] then
		s.inDialogue = false
		return
	end

	s.humanMinigameDone[humanId] = true
	local score = math.clamp(math.floor(tonumber(payload.score) or 0), 0, 12)
	local humanGain = applyBondMultipliers(s, 6 + score)
	local catGain = applyBondMultipliers(s, 3 + math.floor(score * 0.4))

	s.humanMatch[humanId] = math.min(100, (s.humanMatch[humanId] or 0) + humanGain)
	s.affection[human.wantedCat] = math.min(100, (s.affection[human.wantedCat] or 0) + catGain)
	s.inDialogue = false

	local npcModel = workspace:FindFirstChild("ShelterWorld")
		and workspace.ShelterWorld:FindFirstChild("NPCs")
		and workspace.ShelterWorld.NPCs:FindFirstChild("Human_" .. humanId)
	if npcModel and npcModel:IsA("Model") and npcModel.PrimaryPart then
		broadcastWorldEffect(npcModel.PrimaryPart.Position + Vector3.new(0, 4.2, 0), "fireworks", "⭐ Showcase +" .. tostring(humanGain))
	end

	notify(player, "Paws & Pose Showcase! +" .. tostring(humanGain) .. " " .. human.name .. " ★ & +" .. tostring(catGain) .. " " .. human.wantedCatName .. " ♥", "star")
	syncState(player)
end)

Remotes.TrackPair.OnServerEvent:Connect(function(player: Player, payload: any)
	local s = sessions[player]
	if not s or type(payload) ~= "table" then
		return
	end
	local catId = tostring(payload.catId or "")
	if GameData.CATS[catId] then
		s.trackedCat = catId
		notify(player, "Now guiding you toward " .. GameData.CATS[catId].name .. " & " .. GameData.CATS[catId].pairedHumanName .. " 📍", "info")
		syncState(player)
	end
end)

Remotes.PerformEmote.OnServerEvent:Connect(function(player: Player, payload: any)
	local s = sessions[player]
	if not s or type(payload) ~= "table" then
		return
	end
	local emoteId = tostring(payload.emoteId or "")
	if emoteId ~= "meow" and emoteId ~= "slowblink" and emoteId ~= "zoomies" and emoteId ~= "loaf" then
		return
	end
	local now = os.clock()
	if (s.emoteCooldowns[emoteId] or 0) > now then
		return
	end
	s.emoteCooldowns[emoteId] = now + 2.5

	local char = player.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	local humanoid = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if not hrp or not humanoid then
		return
	end

	s.emoteStateToken += 1
	local myEmoteToken = s.emoteStateToken
	player:SetAttribute("EmoteState", emoteId)

	local emoteDuration = 1.4
	if emoteId == "meow" then
		broadcastWorldEffect(hrp.Position + Vector3.new(0, 2.5, 0), "sparkles", "Meow! ♪")
		emoteDuration = 1.2
	elseif emoteId == "slowblink" then
		broadcastWorldEffect(hrp.Position + Vector3.new(0, 2.5, 0), "hearts", "Slow-Blink ♥")
		emoteDuration = 1.5
	elseif emoteId == "zoomies" then
		broadcastWorldEffect(hrp.Position + Vector3.new(0, 2.5, 0), "sparkles", "ZOOMIES! ⚡")
		s.moveModToken += 1
		local myMoveToken = s.moveModToken
		humanoid.WalkSpeed = 32
		emoteDuration = 3.8
		task.delay(3.8, function()
			if sessions[player] == s and s.moveModToken == myMoveToken and humanoid and humanoid.Parent then
				humanoid.WalkSpeed = 20
			end
		end)
	elseif emoteId == "loaf" then
		broadcastWorldEffect(hrp.Position + Vector3.new(0, 2.5, 0), "hearts", "Cozy Loaf 🍞")
		s.moveModToken += 1
		local myMoveToken = s.moveModToken
		humanoid.WalkSpeed = 0
		emoteDuration = 2.0
		task.delay(2.0, function()
			if sessions[player] == s and s.moveModToken == myMoveToken and humanoid and humanoid.Parent then
				humanoid.WalkSpeed = 20
			end
		end)
	end

	task.delay(emoteDuration, function()
		if sessions[player] == s and s.emoteStateToken == myEmoteToken then
			player:SetAttribute("EmoteState", "")
		end
	end)

	-- Check active Spotlight Event for 2x bonus
	local spotInfo: any = nil
	if activeSpotlightId then
		for _, sp in ipairs(GameData.SPOTLIGHT_EVENTS) do
			if sp.id == activeSpotlightId then
				spotInfo = sp
				break
			end
		end
	end

	-- Check nearby Cat Bachelors & Human Adopters within 18 studs for bonus points!
	local npcRoot = workspace:FindFirstChild("ShelterWorld") and workspace.ShelterWorld:FindFirstChild("NPCs")
	if not npcRoot then
		return
	end

	for _, catId in ipairs(GameData.CAT_ORDER) do
		local catModel = npcRoot:FindFirstChild("Cat_" .. catId)
		local catPart = if catModel and catModel:IsA("Model") then catModel.PrimaryPart else nil
		if catPart and (catPart.Position - hrp.Position).Magnitude <= 18 then
			local cdKey = "cat_" .. catId
			if (s.emoteBonusCooldowns[cdKey] or 0) <= now then
				s.emoteBonusCooldowns[cdKey] = now + 10
				local cat = GameData.CATS[catId]
				local baseBonus = if cat.favoriteEmote == emoteId then 6 else 2
				local isSpotlightHit = spotInfo ~= nil and spotInfo.catId == catId and spotInfo.emoteId == emoteId
				if isSpotlightHit then
					baseBonus = baseBonus * 2
				end
				local bonus = applyBondMultipliers(s, baseBonus)
				s.affection[catId] = math.min(100, (s.affection[catId] or 0) + bonus)
				broadcastWorldEffect(catPart.Position + Vector3.new(0, 3.2, 0), "hearts", "♥ +" .. tostring(bonus))
				notify(player, cat.name .. " loved your emote! +" .. tostring(bonus) .. " ♥", "heart")
			end
		end
	end

	for _, humanId in ipairs(GameData.HUMAN_ORDER) do
		local hModel = npcRoot:FindFirstChild("Human_" .. humanId)
		local hPart = if hModel and hModel:IsA("Model") then hModel.PrimaryPart else nil
		if hPart and (hPart.Position - hrp.Position).Magnitude <= 18 then
			local cdKey = "human_" .. humanId
			if (s.emoteBonusCooldowns[cdKey] or 0) <= now then
				s.emoteBonusCooldowns[cdKey] = now + 10
				local human = GameData.HUMANS[humanId]
				local baseBonus = if human.likedEmote == emoteId then 7 else 2
				local isSpotlightHit = spotInfo ~= nil and spotInfo.humanId == humanId and spotInfo.emoteId == emoteId
				if isSpotlightHit then
					baseBonus = baseBonus * 2
					notify(player, "✨ Spotlight Bonus! 2x Match with " .. human.name .. "!", "star")
				end
				local bonus = applyBondMultipliers(s, baseBonus)
				s.humanMatch[humanId] = math.min(100, (s.humanMatch[humanId] or 0) + bonus)
				broadcastWorldEffect(hPart.Position + Vector3.new(0, 4.0, 0), "sparkles", "★ +" .. tostring(bonus))
				notify(player, human.name .. " noticed! +" .. tostring(bonus) .. " Match ★", "star")
			end
		end
	end

	syncState(player)
end)

Remotes.StartAdoptionCeremony.OnServerEvent:Connect(function(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	s.inDialogue = true
	Remotes.StartAdoptionCeremony:FireClient(player, {
		affection = s.affection,
		humanMatch = s.humanMatch,
	})
end)

Remotes.ChooseAdoptionPartner.OnServerEvent:Connect(function(player: Player, payload: any)
	local s = sessions[player]
	if not s or type(payload) ~= "table" then
		return
	end
	local chosenCat = tostring(payload.catId or "solo")
	local endingKey = "solo_legend"
	local customNote = ""
	local isSoulmate = false

	local bondedCount = 0
	for _, cid in ipairs(GameData.CAT_ORDER) do
		local cInfo = GameData.CATS[cid]
		if (s.affection[cid] or 0) >= GameData.BONDED_THRESHOLD
			and (s.humanMatch[cInfo.pairedHuman] or 0) >= GameData.BONDED_THRESHOLD then
			bondedCount += 1
		end
	end

	if chosenCat == "heartbreaker" and bondedCount >= 2 then
		endingKey = "heartbreaker_legend"
		customNote = tostring(bondedCount) .. " Bonded Pairs wanted you together! A Whisker Haven legend!"
		isSoulmate = true
	elseif chosenCat ~= "solo" and GameData.CATS[chosenCat] then
		local cat = GameData.CATS[chosenCat]
		local catAff = s.affection[chosenCat] or 0
		local humMatch = s.humanMatch[cat.pairedHuman] or 0

		if catAff >= GameData.BONDED_THRESHOLD and humMatch >= GameData.BONDED_THRESHOLD then
			endingKey = "bonded_" .. chosenCat
			isSoulmate = catAff >= GameData.SOULMATE_THRESHOLD and humMatch >= GameData.SOULMATE_THRESHOLD
			customNote = cat.name .. " & " .. s.catName .. " adopted together by " .. cat.pairedHumanName .. "!"
		elseif catAff >= GameData.BONDED_THRESHOLD then
			endingKey = "almost_bonded"
			customNote = "Tip: " .. cat.pairedHumanName .. " had " .. tostring(humMatch) .. "/75 Match. " .. GameData.HUMANS[cat.pairedHuman].tip
		elseif humMatch >= GameData.BONDED_THRESHOLD then
			endingKey = "wrong_cat"
			customNote = cat.pairedHumanName .. " loved you, but " .. cat.name .. " needed " .. tostring(GameData.BONDED_THRESHOLD) .. "+ Affection!"
		else
			endingKey = "solo_legend"
			customNote = "Both " .. cat.name .. " (" .. tostring(catAff) .. ") and " .. cat.pairedHumanName .. " (" .. tostring(humMatch) .. ") needed " .. tostring(GameData.BONDED_THRESHOLD) .. "+ for a Bonded Pair!"
		end
	end

	s.unlockedEndings[endingKey] = true
	if endingStore then
		pcall(function()
			endingStore:SetAsync("player_" .. tostring(player.UserId), s.unlockedEndings)
		end)
	end

	local endingInfo = GameData.ENDINGS[endingKey]
	if player.Character and player.Character.PrimaryPart then
		broadcastWorldEffect(player.Character.PrimaryPart.Position + Vector3.new(0, 4, 0), "fireworks", "🎉 " .. endingInfo.title)
	end

	syncState(player)
	Remotes.ShowEnding:FireClient(player, {
		ending = endingInfo,
		customNote = customNote,
		chosenCat = chosenCat,
		isSoulmate = isSoulmate,
		catName = s.catName,
		stats = s.stats,
		unlockedEndings = s.unlockedEndings,
	})
end)

Remotes.RestartGame.OnServerEvent:Connect(function(player: Player)
	local prev = sessions[player]
	local unlocked = if prev then prev.unlockedEndings else {}
	local fresh = createFreshSession(unlocked)
	sessions[player] = fresh
	player:SetAttribute("EmoteState", "")

	if player.Character then
		local hrp = player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			hrp.CFrame = CFrame.new(0, 4, 9)
		end
		applyCatAvatar(player, player.Character)
	end
	syncState(player)
end)

-- ============================================================================
-- WIRE WORLD PROMPTS ONCE SHELTER IS BUILT
-- ============================================================================
local function giveRandomGift(s: PlayerSession): string
	local idx = math.random(1, #GameData.GIFT_ORDER)
	local giftId = GameData.GIFT_ORDER[idx]
	s.inventory[giftId] = (s.inventory[giftId] or 0) + 1
	return giftId
end

local function moveRivalToHall(world: Instance)
	local npcRoot = world:FindFirstChild("NPCs")
	local cleo = if npcRoot then npcRoot:FindFirstChild("Cat_rival_cleo") else nil
	if cleo and cleo:IsA("Model") then
		cleo:SetAttribute("TargetWingPos", Vector3.new(13, 0, 12))
		cleo:SetAttribute("TargetWingYaw", -145)
		local torso = cleo.PrimaryPart
		local p = if torso then torso:FindFirstChild("RivalPrompt") else nil
		if p and p:IsA("ProximityPrompt") then
			p.Enabled = false
		end
	end
end

task.spawn(function()
	while not workspace:GetAttribute("ShelterReady") do
		task.wait(0.1)
	end

	local world = workspace:WaitForChild("ShelterWorld")

	for _, desc in ipairs(world:GetDescendants()) do
		if desc:IsA("ProximityPrompt") then
			if string.sub(desc.Name, 1, 10) == "CatPrompt_" then
				local catId = string.sub(desc.Name, 11)
				desc.Triggered:Connect(function(player: Player)
					sendCatDialogue(player, catId)
				end)
			elseif string.sub(desc.Name, 1, 12) == "HumanPrompt_" then
				local humanId = string.sub(desc.Name, 13)
				desc.Triggered:Connect(function(player: Player)
					sendHumanDialogue(player, humanId)
				end)
			elseif desc.Name == "AdoptionDeskPrompt" then
				desc.Triggered:Connect(function(player: Player)
					local s = sessions[player]
					if s then
						s.inDialogue = true
						Remotes.StartAdoptionCeremony:FireClient(player, {
							affection = s.affection,
							humanMatch = s.humanMatch,
						})
					end
				end)
			elseif desc.Name == "RivalPrompt" then
				desc.Triggered:Connect(function(player: Player)
					local s = sessions[player]
					if not s or not activeRivalWing then
						return
					end
					local now = os.clock()
					if (s.specialCooldowns["rival"] or 0) > now then
						return
					end
					s.specialCooldowns["rival"] = now + 15

					local targetWing = activeRivalWing
					local wingInfo = GameData.RIVAL.wingTargets[targetWing]
					if not wingInfo then
						return
					end

					local catGain = applyBondMultipliers(s, 6)
					local humGain = applyBondMultipliers(s, 10)
					s.affection[wingInfo.catId] = math.min(100, (s.affection[wingInfo.catId] or 0) + catGain)
					s.humanMatch[wingInfo.humanId] = math.min(100, (s.humanMatch[wingInfo.humanId] or 0) + humGain)
					local giftId = giveRandomGift(s)
					local gift = GameData.GIFTS[giftId]

					local cleoPos = wingInfo.pos
					broadcastWorldEffect(cleoPos + Vector3.new(0, 3.2, 0), "hearts", "👑 Out-Charmed Cleo!")
					notify(
						player,
						"Duchess Cleo: '" .. wingInfo.defeatLine .. "' (+" .. tostring(humGain) .. " ★, +" .. tostring(catGain) .. " ♥, +" .. gift.emoji .. ")",
						"star"
					)

					activeRivalWing = nil
					moveRivalToHall(world)
					for p, _ in pairs(sessions) do
						if p.Parent then
							syncState(p)
						end
					end
				end)
			elseif desc.Name == "GiftPrompt" then
				desc.Triggered:Connect(function(player: Player)
					local s = sessions[player]
					local orb = desc.Parent
					if not s or not orb or not orb:IsA("BasePart") then
						return
					end
					if orb.Transparency > 0.8 then
						return
					end
					local giftId = tostring(orb:GetAttribute("GiftId") or "sardine")
					local gift = GameData.GIFTS[giftId]
					if not gift then
						return
					end

					s.inventory[giftId] = (s.inventory[giftId] or 0) + 1
					orb.Transparency = 1
					desc.Enabled = false
					local light = orb:FindFirstChildOfClass("PointLight")
					if light then
						light.Enabled = false
					end
					local bb = orb:FindFirstChildOfClass("BillboardGui")
					if bb then
						bb.Enabled = false
					end

					broadcastWorldEffect(orb.Position, "sparkles", "Found " .. gift.emoji)
					notify(player, "Picked up " .. gift.emoji .. " " .. gift.name .. "!", "gift")
					syncState(player)

					task.delay(35, function()
						if orb and orb.Parent then
							orb.Transparency = 0
							desc.Enabled = true
							if light then
								light.Enabled = true
							end
							if bb then
								bb.Enabled = true
							end
						end
					end)
				end)
			elseif desc.Name == "Special_laser" then
				desc.Triggered:Connect(function(player: Player)
					local s = sessions[player]
					if not s then
						return
					end
					local now = os.clock()
					if (s.specialCooldowns["laser"] or 0) > now then
						notify(player, "Catch your breath before chasing the laser again!", "warn")
						return
					end
					s.specialCooldowns["laser"] = now + 18
					addStat(s, "chaos", 1)
					local gId = giveRandomGift(s)
					local gift = GameData.GIFTS[gId]
					local catGain = applyBondMultipliers(s, 4)
					local humGain = applyBondMultipliers(s, 4)
					s.affection["miso"] = math.min(100, (s.affection["miso"] or 0) + catGain)
					s.humanMatch["leo"] = math.min(100, (s.humanMatch["leo"] or 0) + humGain)

					local parentPart = desc.Parent
					if parentPart and parentPart:IsA("BasePart") then
						broadcastWorldEffect(parentPart.Position + Vector3.new(0, 2, 0), "sparkles", "⚡ Pounced Red Dot!")
					end
					notify(player, "Caught the Red Dot! +1 Chaos, +" .. gift.emoji .. ", +" .. tostring(catGain) .. " Miso ♥ / Leo ★", "success")
					syncState(player)
				end)
			elseif desc.Name == "Special_butterfly" then
				desc.Triggered:Connect(function(player: Player)
					local s = sessions[player]
					if not s then
						return
					end
					local now = os.clock()
					if (s.specialCooldowns["butterfly"] or 0) > now then
						notify(player, "Wait for another butterfly to flutter nearby!", "warn")
						return
					end
					s.specialCooldowns["butterfly"] = now + 18
					addStat(s, "charm", 1)
					local gId = giveRandomGift(s)
					local gift = GameData.GIFTS[gId]
					local catGain = applyBondMultipliers(s, 4)
					local humGain = applyBondMultipliers(s, 4)
					s.affection["nyx"] = math.min(100, (s.affection["nyx"] or 0) + catGain)
					s.humanMatch["maya"] = math.min(100, (s.humanMatch["maya"] or 0) + humGain)

					local parentPart = desc.Parent
					if parentPart and parentPart:IsA("BasePart") then
						broadcastWorldEffect(parentPart.Position + Vector3.new(0, 1.5, 0), "sparkles", "🦋 Graceful Leap!")
					end
					notify(player, "Booped the Golden Butterfly! +1 Charm, +" .. gift.emoji .. ", +" .. tostring(catGain) .. " Nyx ♥ / Maya ★", "success")
					syncState(player)
				end)
			elseif desc.Name == "Activity_milk" then
				desc.Triggered:Connect(function(player: Player)
					local s = sessions[player]
					if not s then
						return
					end
					local now = os.clock()
					if (s.activityCooldowns["milk"] or 0) > now then
						notify(player, "Milk Bar is warming up a fresh bowl!", "warn")
						return
					end
					s.activityCooldowns["milk"] = now + 40
					s.milkBuffUntil = now + 45
					local parentPart = desc.Parent
					if parentPart and parentPart:IsA("BasePart") then
						broadcastWorldEffect(parentPart.Position + Vector3.new(0, 2.5, 0), "sparkles", "🥛 +35% Bond Buff!")
					end
					notify(player, "Sipped Warm Milk! +35% Bond Gains for 45 seconds!", "success")
					syncState(player)
				end)
			elseif string.sub(desc.Name, 1, 9) == "Activity_" then
				local rawKey = string.sub(desc.Name, 10)
				local statName = if rawKey == "charm_sun" then "charm" else rawKey
				desc.Triggered:Connect(function(player: Player)
					local s = sessions[player]
					if not s then
						return
					end
					local now = os.clock()
					local last = s.activityCooldowns[rawKey] or 0
					if now < last then
						notify(player, "Take a quick breather before doing that again!", "warn")
						return
					end
					s.activityCooldowns[rawKey] = now + 12
					addStat(s, statName, 1)
					local parentPart = desc.Parent
					if parentPart and parentPart:IsA("BasePart") then
						broadcastWorldEffect(parentPart.Position + Vector3.new(0, 3, 0), "sparkles", "+1 " .. string.upper(statName))
					end
					notify(player, "+1 " .. statName:gsub("^%l", string.upper) .. "!", "success")
					syncState(player)
				end)
			end
		end
	end

	-- Dynamic Shelter Events Scheduler (alternates Spotlight Moments & Rival Duchess Cleo)
	task.spawn(function()
		local cycleIdx = 0
		while true do
			task.wait(18)
			cycleIdx += 1
			if cycleIdx % 2 == 1 then
				local spot = GameData.SPOTLIGHT_EVENTS[math.random(1, #GameData.SPOTLIGHT_EVENTS)]
				activeSpotlightId = spot.id
				activeRivalWing = nil
				moveRivalToHall(world)
				for p, sess in pairs(sessions) do
					if p.Parent and sess.customized then
						notify(p, spot.bannerText, "star")
						syncState(p)
					end
				end
				task.wait(36)
				activeSpotlightId = nil
				for p, _ in pairs(sessions) do
					if p.Parent then
						syncState(p)
					end
				end
			else
				local wingKey = GameData.CAT_ORDER[math.random(1, #GameData.CAT_ORDER)]
				local wingInfo = GameData.RIVAL.wingTargets[wingKey]
				activeSpotlightId = nil
				activeRivalWing = wingKey
				local npcRoot = world:FindFirstChild("NPCs")
				local cleo = if npcRoot then npcRoot:FindFirstChild("Cat_rival_cleo") else nil
				if cleo and cleo:IsA("Model") and wingInfo then
					cleo:SetAttribute("TargetWingPos", wingInfo.pos)
					cleo:SetAttribute("TargetWingYaw", wingInfo.yaw)
					local torso = cleo.PrimaryPart
					local rp = if torso then torso:FindFirstChild("RivalPrompt") else nil
					if rp and rp:IsA("ProximityPrompt") then
						rp.Enabled = true
					end
				end
				if wingInfo then
					for p, sess in pairs(sessions) do
						if p.Parent and sess.customized then
							notify(p, "👑 " .. wingInfo.taunt, "warn")
							syncState(p)
						end
					end
				end
				task.wait(38)
				if activeRivalWing == wingKey then
					activeRivalWing = nil
					moveRivalToHall(world)
					for p, _ in pairs(sessions) do
						if p.Parent then
							syncState(p)
						end
					end
				end
			end
		end
	end)
end)

-- ============================================================================
-- PLAYER LIFECYCLE & GENTLE ADOPTION DAY COUNTDOWN
-- ============================================================================
local function onPlayerAdded(player: Player)
	local unlocked: { [string]: boolean } = {}
	if endingStore then
		pcall(function()
			local saved = endingStore:GetAsync("player_" .. tostring(player.UserId))
			if type(saved) == "table" then
				unlocked = saved
			end
		end)
	end

	sessions[player] = createFreshSession(unlocked)

	player.CharacterAdded:Connect(function(character: Model)
		task.wait(0.15)
		applyCatAvatar(player, character)
		syncState(player)
	end)

	if player.Character then
		task.spawn(function()
			task.wait(0.15)
			applyCatAvatar(player, player.Character)
			syncState(player)
		end)
	end

	task.delay(0.5, function()
		if player.Parent then
			syncState(player)
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, existingPlayer in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, existingPlayer)
end

Players.PlayerRemoving:Connect(function(player: Player)
	sessions[player] = nil
end)

-- Gentle 1-second timer tick for Adoption Day countdown & smooth HUD updates
task.spawn(function()
	while true do
		task.wait(1)
		for player, s in pairs(sessions) do
			if player.Parent and s.customized and not s.inDialogue and s.phaseTime > 0 then
				local prevPhase = getDayPhase(s.phaseTime).id
				s.phaseTime -= 1
				local nextPhase = getDayPhase(s.phaseTime)
				if prevPhase ~= nextPhase.id then
					notify(player, nextPhase.label .. "!", "star")
				end
				if s.phaseTime <= 0 and not s.ceremonySent then
					s.ceremonySent = true
					s.inDialogue = true
					notify(player, "Adoption Ceremony Time! Pick your Bonded Partner! 🏠", "success")
					Remotes.StartAdoptionCeremony:FireClient(player, {
						affection = s.affection,
						humanMatch = s.humanMatch,
					})
				else
					syncState(player)
				end
			end
		end
	end
end)
