--!strict
-- Client UI & interaction controller for Whisker Haven: Adopt Me Too!

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateSync = Remotes:WaitForChild("StateSync") :: RemoteEvent
local CustomizeCat = Remotes:WaitForChild("CustomizeCat") :: RemoteEvent
local OpenDialogue = Remotes:WaitForChild("OpenDialogue") :: RemoteEvent
local DialogueChoice = Remotes:WaitForChild("DialogueChoice") :: RemoteEvent
local GiveGift = Remotes:WaitForChild("GiveGift") :: RemoteEvent
local MinigameResult = Remotes:WaitForChild("MinigameResult") :: RemoteEvent
local HumanMinigameResult = Remotes:WaitForChild("HumanMinigameResult") :: RemoteEvent
local PerformEmote = Remotes:WaitForChild("PerformEmote") :: RemoteEvent
local TrackPair = Remotes:WaitForChild("TrackPair") :: RemoteEvent
local StartAdoptionCeremony = Remotes:WaitForChild("StartAdoptionCeremony") :: RemoteEvent
local ChooseAdoptionPartner = Remotes:WaitForChild("ChooseAdoptionPartner") :: RemoteEvent
local ShowEnding = Remotes:WaitForChild("ShowEnding") :: RemoteEvent
local RestartGame = Remotes:WaitForChild("RestartGame") :: RemoteEvent
local Notification = Remotes:WaitForChild("Notification") :: RemoteEvent

-- Warm storybook color palette
local C_CREAM = Color3.fromRGB(255, 248, 238)
local C_PARCHMENT = Color3.fromRGB(247, 234, 217)
local C_INK = Color3.fromRGB(58, 38, 32)
local C_MUTED = Color3.fromRGB(122, 86, 76)
local C_ROSE = Color3.fromRGB(224, 96, 128)
local C_GOLD = Color3.fromRGB(234, 174, 72)
local C_SAGE = Color3.fromRGB(102, 164, 122)
local C_PLUM = Color3.fromRGB(122, 88, 138)
local C_WHITE = Color3.fromRGB(255, 255, 255)

local state: any = {
	catName = "Mochi",
	coatId = "tuxedo",
	accessoryId = "none",
	trackedCat = "barnaby",
	customized = false,
	phaseTime = 360,
	dayPhase = "morning",
	milkBuffLeft = 0,
	activeSpotlight = nil,
	rivalWing = nil,
	ceremonyReady = false,
	stats = { charm = 1, chaos = 1, cozy = 1 },
	affection = { barnaby = 10, biscuit = 10, nyx = 10, miso = 10 },
	humanMatch = { evelyn = 10, marco = 10, maya = 10, leo = 10 },
	catStage = { barnaby = 1, biscuit = 1, nyx = 1, miso = 1 },
	humanStage = { evelyn = 1, marco = 1, maya = 1, leo = 1 },
	inventory = {},
	discoveredGifts = {},
	unlockedEndings = {},
	minigameDone = {},
	humanMinigameDone = {},
}

local function hexToColor3(hex: string?): Color3
	if not hex or #hex < 7 then
		return C_ROSE
	end
	local r = tonumber(string.sub(hex, 2, 3), 16) or 224
	local g = tonumber(string.sub(hex, 4, 5), 16) or 96
	local b = tonumber(string.sub(hex, 6, 7), 16) or 128
	return Color3.fromRGB(r, g, b)
end

-- Create ScreenGui
local oldGui = playerGui:FindFirstChild("WhiskerHavenUI")
if oldGui then
	oldGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "WhiskerHavenUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function addCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Parent = parent
end

local function makeLabel(parent: Instance, props: {
	size: UDim2,
	pos: UDim2?,
	text: string?,
	font: Enum.Font?,
	textSize: number?,
	scaled: boolean?,
	color: Color3?,
	align: Enum.TextXAlignment?,
	wrap: boolean?,
}): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Size = props.size
	lbl.Position = props.pos or UDim2.new(0, 0, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = props.text or ""
	lbl.Font = props.font or Enum.Font.GothamMedium
	lbl.TextSize = props.textSize or 16
	lbl.TextScaled = props.scaled == true
	lbl.TextColor3 = props.color or C_INK
	lbl.TextXAlignment = props.align or Enum.TextXAlignment.Center
	lbl.TextWrapped = if props.wrap ~= nil then props.wrap else true
	lbl.Parent = parent
	return lbl
end

local function makeButton(parent: Instance, props: {
	size: UDim2,
	pos: UDim2?,
	text: string,
	bg: Color3?,
	textColor: Color3?,
	textSize: number?,
	radius: number?,
	strokeColor: Color3?,
}): TextButton
	local btn = Instance.new("TextButton")
	btn.Size = props.size
	btn.Position = props.pos or UDim2.new(0, 0, 0, 0)
	btn.BackgroundColor3 = props.bg or C_ROSE
	btn.TextColor3 = props.textColor or C_WHITE
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = props.textSize or 16
	btn.TextWrapped = true
	btn.AutoButtonColor = true
	btn.Text = props.text
	btn.Parent = parent
	addCorner(btn, props.radius or 10)
	if props.strokeColor then
		addStroke(btn, props.strokeColor, 2)
	end
	btn.MouseEnter:Connect(function()
		if btn.Active then
			TweenService:Create(btn, TweenInfo.new(0.12), {
				BackgroundTransparency = 0.14,
			}):Play()
		end
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), {
			BackgroundTransparency = 0,
		}):Play()
	end)
	return btn
end

local function popOpen(frame: Frame)
	frame.Visible = true
	local scale = frame:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = frame
	end
	if scale then
		scale.Scale = 0.92
		TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- ============================================================================
-- CINEMATIC DIALOGUE CAMERA CONTROLLER
-- ============================================================================
local cameraActive = false
local activeCamTween: Tween? = nil

local function restoreCamera()
	if activeCamTween then
		activeCamTween:Cancel()
		activeCamTween = nil
	end
	if cameraActive then
		cameraActive = false
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			local char = player.Character
			local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
			if hum then
				cam.CameraSubject = hum
			end
		end
	end
end

local function focusCameraOnNPC(targetType: string, targetId: string)
	local cam = workspace.CurrentCamera
	local world = workspace:FindFirstChild("ShelterWorld")
	local npcFolder = if world then world:FindFirstChild("NPCs") else nil
	if not cam or not npcFolder then
		return
	end
	local modelName = if targetType == "cat" then ("Cat_" .. targetId) else ("Human_" .. targetId)
	local model = npcFolder:FindFirstChild(modelName)
	if not model or not model:IsA("Model") then
		return
	end
	local headPart = model:FindFirstChild("Head")
	local focusPart = if headPart and headPart:IsA("BasePart") then headPart else model.PrimaryPart
	if not focusPart then
		return
	end

	local lookTarget = focusPart.Position + Vector3.new(0, 0.35, 0)
	local camPos = focusPart.CFrame:PointToWorldSpace(Vector3.new(2.2, 1.35, -7.2))
	local goalCf = CFrame.lookAt(camPos, lookTarget)

	cameraActive = true
	cam.CameraType = Enum.CameraType.Scriptable
	if activeCamTween then
		activeCamTween:Cancel()
	end
	activeCamTween = TweenService:Create(cam, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = goalCf,
	})
	if activeCamTween then
		activeCamTween:Play()
	end
end

player.CharacterAdded:Connect(function()
	restoreCamera()
end)

-- ============================================================================
-- 1. TOP HUD BAR
-- ============================================================================
local topHud = Instance.new("Frame")
topHud.Name = "TopHUD"
topHud.Size = UDim2.new(0.94, 0, 0, 56)
topHud.Position = UDim2.new(0.03, 0, 0, 12)
topHud.BackgroundColor3 = C_CREAM
topHud.Visible = false
topHud.Parent = gui
addCorner(topHud, 16)
addStroke(topHud, C_GOLD, 2)

local hudCatLabel = makeLabel(topHud, {
	size = UDim2.new(0.22, 0, 1, 0),
	pos = UDim2.new(0.015, 0, 0, 0),
	text = "🐾 Mochi",
	font = Enum.Font.GothamBold,
	textSize = 18,
	align = Enum.TextXAlignment.Left,
})

local hudStatsLabel = makeLabel(topHud, {
	size = UDim2.new(0.28, 0, 1, 0),
	pos = UDim2.new(0.23, 0, 0, 0),
	text = "✨ 1   ⚡ 1   🧶 1   🎁 2",
	font = Enum.Font.GothamBold,
	textSize = 15,
	color = C_MUTED,
})

local hudTimerLabel = makeLabel(topHud, {
	size = UDim2.new(0.14, 0, 1, 0),
	pos = UDim2.new(0.51, 0, 0, 0),
	text = "⏰ 06:00",
	font = Enum.Font.GothamBold,
	textSize = 16,
	color = C_PLUM,
})

local btnPawfolio = makeButton(topHud, {
	size = UDim2.new(0.15, 0, 0, 38),
	pos = UDim2.new(0.66, 0, 0.5, -19),
	text = "📖 Paw-folio",
	bg = C_PARCHMENT,
	textColor = C_INK,
	textSize = 14,
	strokeColor = C_MUTED,
})

local btnCeremony = makeButton(topHud, {
	size = UDim2.new(0.165, 0, 0, 38),
	pos = UDim2.new(0.822, 0, 0.5, -19),
	text = "🏠 Adoption Day",
	bg = C_SAGE,
	textColor = C_WHITE,
	textSize = 14,
})

-- ============================================================================
-- 1B. TRACKED CRUSH PILL & LIVE EVENT BANNER (Under Top HUD)
-- ============================================================================
local trackerPill = Instance.new("Frame")
trackerPill.Name = "TrackerPill"
trackerPill.Size = UDim2.new(0, 440, 0, 34)
trackerPill.Position = UDim2.new(0.03, 0, 0, 74)
trackerPill.BackgroundColor3 = C_CREAM
trackerPill.BackgroundTransparency = 0.05
trackerPill.Visible = false
trackerPill.Parent = gui
addCorner(trackerPill, 12)
addStroke(trackerPill, C_ROSE, 1.8)

local trackerLabel = makeLabel(trackerPill, {
	size = UDim2.new(1, -18, 1, 0),
	pos = UDim2.new(0, 9, 0, 0),
	text = "📍 Tracking: Sir Barnaby ♥ 10/75 • Evelyn ★ 10/75",
	font = Enum.Font.GothamBold,
	textSize = 12,
	color = C_INK,
	align = Enum.TextXAlignment.Left,
})

local eventBanner = Instance.new("Frame")
eventBanner.Name = "EventBanner"
eventBanner.Size = UDim2.new(0, 560, 0, 34)
eventBanner.Position = UDim2.new(0.5, -280, 0, 114)
eventBanner.BackgroundColor3 = Color3.fromRGB(255, 240, 212)
eventBanner.Visible = false
eventBanner.Parent = gui
addCorner(eventBanner, 12)
local eventStroke = Instance.new("UIStroke")
eventStroke.Color = C_GOLD
eventStroke.Thickness = 2
eventStroke.Parent = eventBanner

local eventBannerLabel = makeLabel(eventBanner, {
	size = UDim2.new(1, -20, 1, 0),
	pos = UDim2.new(0, 10, 0, 0),
	text = "",
	font = Enum.Font.GothamBold,
	textSize = 12,
	color = C_INK,
})

-- ============================================================================
-- 2. BOTTOM EMOTE ACTION BAR
-- ============================================================================
local emoteBar = Instance.new("Frame")
emoteBar.Name = "EmoteBar"
emoteBar.Size = UDim2.new(0, 520, 0, 56)
emoteBar.Position = UDim2.new(0.5, -260, 1, -72)
emoteBar.BackgroundColor3 = C_CREAM
emoteBar.Visible = false
emoteBar.Parent = gui
addCorner(emoteBar, 16)
addStroke(emoteBar, C_ROSE, 2)

local emoteDefs = {
	{ id = "meow", label = "[Q] Meow ♪", key = Enum.KeyCode.Q, color = C_ROSE },
	{ id = "slowblink", label = "[F] Slow-Blink", key = Enum.KeyCode.F, color = C_PLUM },
	{ id = "zoomies", label = "[R] Zoomies ⚡", key = Enum.KeyCode.R, color = C_GOLD },
	{ id = "loaf", label = "[G] Loaf 🍞", key = Enum.KeyCode.G, color = C_SAGE },
}

for idx, em in ipairs(emoteDefs) do
	local btn = makeButton(emoteBar, {
		size = UDim2.new(0.23, 0, 0, 40),
		pos = UDim2.new(0.02 + (idx - 1) * 0.245, 0, 0.5, -20),
		text = em.label,
		bg = em.color,
		textColor = C_WHITE,
		textSize = 13,
	})
	btn.MouseButton1Click:Connect(function()
		PerformEmote:FireServer({ emoteId = em.id })
	end)
end

-- ============================================================================
-- 3. TOAST NOTIFICATION STACK (Top Right)
-- ============================================================================
local toastContainer = Instance.new("Frame")
toastContainer.Name = "ToastContainer"
toastContainer.Size = UDim2.new(0, 310, 0, 260)
toastContainer.Position = UDim2.new(1, -326, 0, 78)
toastContainer.BackgroundTransparency = 1
toastContainer.Parent = gui

local toastLayout = Instance.new("UIListLayout")
toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
toastLayout.Padding = UDim.new(0, 8)
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
toastLayout.Parent = toastContainer

local function showToast(text: string, kind: string?)
	local accent = C_GOLD
	if kind == "heart" then
		accent = C_ROSE
	elseif kind == "star" then
		accent = C_PLUM
	elseif kind == "success" then
		accent = C_SAGE
	elseif kind == "warn" then
		accent = Color3.fromRGB(214, 114, 72)
	end

	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, 42)
	card.BackgroundColor3 = C_CREAM
	card.Parent = toastContainer
	addCorner(card, 12)
	addStroke(card, accent, 2)

	makeLabel(card, {
		size = UDim2.new(1, -16, 1, 0),
		pos = UDim2.new(0, 8, 0, 0),
		text = text,
		font = Enum.Font.GothamBold,
		textSize = 14,
		color = C_INK,
	})

	task.delay(3.2, function()
		if card and card.Parent then
			local tw = TweenService:Create(card, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
			tw:Play()
			task.wait(0.32)
			if card and card.Parent then
				card:Destroy()
			end
		end
	end)
end

-- ============================================================================
-- 4. WELCOME & CAT CUSTOMIZER MODAL (660 x 540)
-- ============================================================================
local customizerFrame = Instance.new("Frame")
customizerFrame.Name = "CatCustomizer"
customizerFrame.Size = UDim2.new(0, 660, 0, 540)
customizerFrame.Position = UDim2.new(0.5, -330, 0.5, -270)
customizerFrame.BackgroundColor3 = C_CREAM
customizerFrame.Visible = true
customizerFrame.Parent = gui
addCorner(customizerFrame, 22)
addStroke(customizerFrame, C_GOLD, 3)

makeLabel(customizerFrame, {
	size = UDim2.new(1, -40, 0, 36),
	pos = UDim2.new(0, 20, 0, 12),
	text = "🐾 Whisker Haven: Adopt Me Too!",
	font = Enum.Font.GothamBold,
	textSize = 25,
	color = C_ROSE,
})

makeLabel(customizerFrame, {
	size = UDim2.new(1, -40, 0, 36),
	pos = UDim2.new(0, 20, 0, 48),
	text = "Goal: Fall in love with a Cat Bachelor (75+ ♥) AND impress their Human Adopter (75+ ★) so you get adopted TOGETHER as a Bonded Pair!",
	font = Enum.Font.GothamMedium,
	textSize = 13,
	color = C_MUTED,
})

makeLabel(customizerFrame, {
	size = UDim2.new(0, 140, 0, 26),
	pos = UDim2.new(0, 28, 0, 96),
	text = "Your Cat Name:",
	font = Enum.Font.GothamBold,
	textSize = 14,
	align = Enum.TextXAlignment.Left,
})

local nameBox = Instance.new("TextBox")
nameBox.Size = UDim2.new(0, 320, 0, 36)
nameBox.Position = UDim2.new(0, 168, 0, 90)
nameBox.BackgroundColor3 = C_WHITE
nameBox.Font = Enum.Font.GothamBold
nameBox.TextSize = 16
nameBox.TextColor3 = C_INK
nameBox.Text = "Mochi"
nameBox.PlaceholderText = "Enter cat name..."
nameBox.ClearTextOnFocus = false
nameBox.Parent = customizerFrame
addCorner(nameBox, 10)
addStroke(nameBox, C_MUTED, 2)

local btnRandomName = makeButton(customizerFrame, {
	size = UDim2.new(0, 130, 0, 36),
	pos = UDim2.new(0, 502, 0, 90),
	text = "🎲 Random",
	bg = C_PARCHMENT,
	textColor = C_INK,
	textSize = 14,
	strokeColor = C_MUTED,
})

btnRandomName.MouseButton1Click:Connect(function()
	local idx = math.random(1, #GameData.RANDOM_NAMES)
	nameBox.Text = GameData.RANDOM_NAMES[idx]
end)

makeLabel(customizerFrame, {
	size = UDim2.new(1, -56, 0, 22),
	pos = UDim2.new(0, 28, 0, 134),
	text = "Choose Your Coat & Starting Personality:",
	font = Enum.Font.GothamBold,
	textSize = 14,
	align = Enum.TextXAlignment.Left,
})

local selectedCoatId = "tuxedo"
local selectedAccessoryId = "none"
local coatButtons: { [string]: TextButton } = {}
local accButtons: { [string]: TextButton } = {}
local coatDescLabel = makeLabel(customizerFrame, {
	size = UDim2.new(1, -56, 0, 30),
	pos = UDim2.new(0, 28, 0, 336),
	text = GameData.PLAYER_COATS[1].description,
	font = Enum.Font.GothamMedium,
	textSize = 13,
	color = C_MUTED,
})

local function refreshCoatSelection()
	for _, coat in ipairs(GameData.PLAYER_COATS) do
		local btn = coatButtons[coat.id]
		if btn then
			if coat.id == selectedCoatId then
				btn.BackgroundColor3 = Color3.fromRGB(255, 234, 240)
				local st = btn:FindFirstChildOfClass("UIStroke")
				if st then
					st.Color = C_ROSE
					st.Thickness = 3
				end
				coatDescLabel.Text = coat.description .. " (" .. coat.bonusText .. ")"
			else
				btn.BackgroundColor3 = C_PARCHMENT
				local st = btn:FindFirstChildOfClass("UIStroke")
				if st then
					st.Color = C_MUTED
					st.Thickness = 1.5
				end
			end
		end
	end
end

for idx, coat in ipairs(GameData.PLAYER_COATS) do
	local row = math.floor((idx - 1) / 2)
	local col = (idx - 1) % 2
	local btn = makeButton(customizerFrame, {
		size = UDim2.new(0, 292, 0, 48),
		pos = UDim2.new(0, 28 + col * 312, 0, 162 + row * 54),
		text = "   " .. coat.name .. " (" .. coat.bonusText .. ")",
		bg = C_PARCHMENT,
		textColor = C_INK,
		textSize = 13,
		strokeColor = C_MUTED,
	})
	btn.TextXAlignment = Enum.TextXAlignment.Left

	local swatch = Instance.new("Frame")
	swatch.Size = UDim2.new(0, 20, 0, 20)
	swatch.Position = UDim2.new(1, -28, 0.5, -10)
	swatch.BackgroundColor3 = coat.bodyColor
	swatch.Parent = btn
	addCorner(swatch, 6)
	addStroke(swatch, C_INK, 1.5)

	coatButtons[coat.id] = btn
	btn.MouseButton1Click:Connect(function()
		selectedCoatId = coat.id
		refreshCoatSelection()
	end)
end
refreshCoatSelection()

makeLabel(customizerFrame, {
	size = UDim2.new(1, -56, 0, 22),
	pos = UDim2.new(0, 28, 0, 372),
	text = "Choose Wearable Accessory:",
	font = Enum.Font.GothamBold,
	textSize = 14,
	align = Enum.TextXAlignment.Left,
})

local function refreshAccSelection()
	for _, acc in ipairs(GameData.PLAYER_ACCESSORIES) do
		local btn = accButtons[acc.id]
		if btn then
			local st = btn:FindFirstChildOfClass("UIStroke")
			if acc.id == selectedAccessoryId then
				btn.BackgroundColor3 = Color3.fromRGB(255, 242, 212)
				if st then
					st.Color = C_GOLD
					st.Thickness = 2.5
				end
			else
				btn.BackgroundColor3 = C_PARCHMENT
				if st then
					st.Color = C_MUTED
					st.Thickness = 1.5
				end
			end
		end
	end
end

for idx, acc in ipairs(GameData.PLAYER_ACCESSORIES) do
	local row = math.floor((idx - 1) / 3)
	local col = (idx - 1) % 3
	local btn = makeButton(customizerFrame, {
		size = UDim2.new(0, 194, 0, 34),
		pos = UDim2.new(0, 28 + col * 204, 0, 398 + row * 40),
		text = acc.name,
		bg = C_PARCHMENT,
		textColor = C_INK,
		textSize = 12,
		strokeColor = C_MUTED,
	})
	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 14, 0, 14)
	dot.Position = UDim2.new(0, 8, 0.5, -7)
	dot.BackgroundColor3 = acc.color
	dot.Parent = btn
	addCorner(dot, 7)
	accButtons[acc.id] = btn
	btn.MouseButton1Click:Connect(function()
		selectedAccessoryId = acc.id
		refreshAccSelection()
	end)
end
refreshAccSelection()

local btnEnterShelter = makeButton(customizerFrame, {
	size = UDim2.new(0, 270, 0, 44),
	pos = UDim2.new(0.5, -135, 1, -56),
	text = "Enter Whisker Haven 🐾",
	bg = C_ROSE,
	textColor = C_WHITE,
	textSize = 17,
})

btnEnterShelter.MouseButton1Click:Connect(function()
	customizerFrame.Visible = false
	topHud.Visible = true
	trackerPill.Visible = true
	emoteBar.Visible = true
	CustomizeCat:FireServer({
		name = nameBox.Text,
		coatId = selectedCoatId,
		accessoryId = selectedAccessoryId,
	})
end)

-- ============================================================================
-- 5. DIALOGUE & GIFT MODAL (Cats & Humans)
-- ============================================================================
local dialogueModal = Instance.new("Frame")
dialogueModal.Name = "DialogueModal"
dialogueModal.Size = UDim2.new(0, 680, 0, 410)
dialogueModal.Position = UDim2.new(0.5, -340, 0.5, -205)
dialogueModal.BackgroundColor3 = C_CREAM
dialogueModal.Visible = false
dialogueModal.Parent = gui
addCorner(dialogueModal, 20)
local dlgStroke = Instance.new("UIStroke")
dlgStroke.Color = C_ROSE
dlgStroke.Thickness = 3
dlgStroke.Parent = dialogueModal

local dlgMoodLabel = makeLabel(dialogueModal, {
	size = UDim2.new(0, 56, 0, 56),
	pos = UDim2.new(0, 18, 0, 14),
	text = "💖",
	textSize = 36,
})

local dlgNameLabel = makeLabel(dialogueModal, {
	size = UDim2.new(0, 390, 0, 30),
	pos = UDim2.new(0, 82, 0, 14),
	text = "Sir Barnaby",
	font = Enum.Font.GothamBold,
	textSize = 21,
	align = Enum.TextXAlignment.Left,
})

local dlgTitleLabel = makeLabel(dialogueModal, {
	size = UDim2.new(0, 390, 0, 22),
	pos = UDim2.new(0, 82, 0, 44),
	text = "Sunroom Aristocat",
	font = Enum.Font.GothamMedium,
	textSize = 13,
	color = C_MUTED,
	align = Enum.TextXAlignment.Left,
})

-- Meter pill
local dlgMeterBg = Instance.new("Frame")
dlgMeterBg.Size = UDim2.new(0, 170, 0, 22)
dlgMeterBg.Position = UDim2.new(1, -190, 0, 36)
dlgMeterBg.BackgroundColor3 = C_PARCHMENT
dlgMeterBg.Parent = dialogueModal
addCorner(dlgMeterBg, 10)
addStroke(dlgMeterBg, C_MUTED, 1.5)

local dlgMeterFill = Instance.new("Frame")
dlgMeterFill.Size = UDim2.new(0.2, 0, 1, 0)
dlgMeterFill.BackgroundColor3 = C_ROSE
dlgMeterFill.Parent = dlgMeterBg
addCorner(dlgMeterFill, 10)

local dlgMeterText = makeLabel(dialogueModal, {
	size = UDim2.new(0, 170, 0, 20),
	pos = UDim2.new(1, -190, 0, 14),
	text = "Affection: 10/100",
	font = Enum.Font.GothamBold,
	textSize = 13,
	color = C_INK,
})

local dlgTipLabel = makeLabel(dialogueModal, {
	size = UDim2.new(1, -44, 0, 22),
	pos = UDim2.new(0, 22, 0, 72),
	text = "",
	font = Enum.Font.GothamMedium,
	textSize = 12,
	color = C_PLUM,
	align = Enum.TextXAlignment.Left,
})

local dlgTextBox = Instance.new("TextButton")
dlgTextBox.Size = UDim2.new(1, -44, 0, 128)
dlgTextBox.Position = UDim2.new(0, 22, 0, 98)
dlgTextBox.BackgroundColor3 = C_PARCHMENT
dlgTextBox.Text = ""
dlgTextBox.AutoButtonColor = false
dlgTextBox.Parent = dialogueModal
addCorner(dlgTextBox, 14)
addStroke(dlgTextBox, C_GOLD, 1.5)

local dlgBodyLabel = makeLabel(dlgTextBox, {
	size = UDim2.new(1, -24, 1, -16),
	pos = UDim2.new(0, 12, 0, 8),
	text = "",
	font = Enum.Font.GothamMedium,
	textSize = 16,
	align = Enum.TextXAlignment.Left,
})
dlgBodyLabel.TextYAlignment = Enum.TextYAlignment.Top

local dlgChoicesHolder = Instance.new("Frame")
dlgChoicesHolder.Size = UDim2.new(1, -44, 0, 134)
dlgChoicesHolder.Position = UDim2.new(0, 22, 0, 234)
dlgChoicesHolder.BackgroundTransparency = 1
dlgChoicesHolder.Parent = dialogueModal

local choicesLayout = Instance.new("UIListLayout")
choicesLayout.Padding = UDim.new(0, 7)
choicesLayout.SortOrder = Enum.SortOrder.LayoutOrder
choicesLayout.Parent = dlgChoicesHolder

-- Footer actions (Gift Tray toggle + Close)
local btnToggleGift = makeButton(dialogueModal, {
	size = UDim2.new(0, 150, 0, 32),
	pos = UDim2.new(0, 22, 1, -40),
	text = "🎁 Give Gift",
	bg = C_GOLD,
	textColor = C_WHITE,
	textSize = 14,
})

local btnCloseDlg = makeButton(dialogueModal, {
	size = UDim2.new(0, 110, 0, 32),
	pos = UDim2.new(1, -132, 1, -40),
	text = "Leave",
	bg = C_PARCHMENT,
	textColor = C_INK,
	textSize = 14,
	strokeColor = C_MUTED,
})

-- Gift Picker Subpanel inside Dialogue Modal
local giftTray = Instance.new("Frame")
giftTray.Size = UDim2.new(1, -44, 0, 134)
giftTray.Position = UDim2.new(0, 22, 0, 234)
giftTray.BackgroundColor3 = C_PARCHMENT
giftTray.Visible = false
giftTray.ZIndex = 5
giftTray.Parent = dialogueModal
addCorner(giftTray, 12)
addStroke(giftTray, C_GOLD, 2)

local activeDialogue: any = nil
local typingVersion = 0
local fullTypingText = ""

dlgTextBox.MouseButton1Click:Connect(function()
	typingVersion += 1
	dlgBodyLabel.Text = fullTypingText
end)

local function runTypewriter(text: string)
	typingVersion += 1
	local myVer = typingVersion
	fullTypingText = text
	dlgBodyLabel.Text = ""
	task.spawn(function()
		local len = #text
		for i = 1, len, 2 do
			if typingVersion ~= myVer then
				return
			end
			dlgBodyLabel.Text = string.sub(text, 1, math.min(i + 1, len))
			task.wait(0.015)
		end
		if typingVersion == myVer then
			dlgBodyLabel.Text = text
		end
	end)
end

local function closeDialogueModal()
	dialogueModal.Visible = false
	giftTray.Visible = false
	restoreCamera()
	DialogueChoice:FireServer({ closeOnly = true })
end

btnCloseDlg.MouseButton1Click:Connect(closeDialogueModal)

local function rebuildGiftTray(catId: string)
	for _, c in ipairs(giftTray:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end

	local totalOwned = 0
	local catDiscovered = (state.discoveredGifts and state.discoveredGifts[catId]) or {}
	for idx, giftId in ipairs(GameData.GIFT_ORDER) do
		local qty = state.inventory[giftId] or 0
		totalOwned += qty
		local gift = GameData.GIFTS[giftId]
		local row = math.floor((idx - 1) / 3)
		local col = (idx - 1) % 3

		local hintTag = ""
		if catDiscovered[giftId] then
			local aff = gift.affinity[catId] or 6
			if aff >= 14 then
				hintTag = " • 💖 LOVES"
			elseif aff >= 8 then
				hintTag = " • 💛 Likes"
			else
				hintTag = " • 😅 Meh"
			end
		end

		local btn = makeButton(giftTray, {
			size = UDim2.new(0.31, 0, 0, 48),
			pos = UDim2.new(0.02 + col * 0.325, 0, 0, 8 + row * 52),
			text = gift.emoji .. " " .. gift.name .. " (x" .. tostring(qty) .. ")" .. hintTag,
			bg = if qty > 0 then C_CREAM else Color3.fromRGB(228, 220, 212),
			textColor = if qty > 0 then C_INK else C_MUTED,
			textSize = 11,
			strokeColor = if qty > 0 then C_GOLD else C_MUTED,
		})
		btn.ZIndex = 6
		btn.Active = qty > 0
		btn.MouseButton1Click:Connect(function()
			if qty > 0 then
				giftTray.Visible = false
				GiveGift:FireServer({ catId = catId, giftId = giftId })
			end
		end)
	end

	if totalOwned == 0 then
		local emptyTip = makeLabel(giftTray, {
			size = UDim2.new(1, -16, 0, 18),
			pos = UDim2.new(0, 8, 1, -20),
			text = "Tip: Explore the 4 wings, Cat Tree & Catio shelves for glowing treats!",
			font = Enum.Font.GothamBold,
			textSize = 11,
			color = C_ROSE,
		})
		emptyTip.ZIndex = 6
	end
end

btnToggleGift.MouseButton1Click:Connect(function()
	if not activeDialogue or activeDialogue.targetType ~= "cat" then
		return
	end
	if giftTray.Visible then
		giftTray.Visible = false
	else
		rebuildGiftTray(activeDialogue.targetId)
		giftTray.Visible = true
	end
end)

-- ============================================================================
-- 6. SLOW-BLINK RHYTHM MINI-GAME & HUMAN PAWS & POSE SHOWCASE MINI-GAME
-- ============================================================================
local minigameModal = Instance.new("Frame")
minigameModal.Name = "SlowBlinkMinigame"
minigameModal.Size = UDim2.new(0, 560, 0, 300)
minigameModal.Position = UDim2.new(0.5, -280, 0.5, -150)
minigameModal.BackgroundColor3 = C_CREAM
minigameModal.Visible = false
minigameModal.Parent = gui
addCorner(minigameModal, 20)
addStroke(minigameModal, C_ROSE, 3)

local mgTitle = makeLabel(minigameModal, {
	size = UDim2.new(1, -32, 0, 36),
	pos = UDim2.new(0, 16, 0, 16),
	text = "💖 Slow-Blink Duet!",
	font = Enum.Font.GothamBold,
	textSize = 24,
	color = C_ROSE,
})

local mgStatus = makeLabel(minigameModal, {
	size = UDim2.new(1, -32, 0, 30),
	pos = UDim2.new(0, 16, 0, 56),
	text = "Round 1 / 3 — Hit SPACE or click when the heart enters the golden zone!",
	font = Enum.Font.GothamMedium,
	textSize = 14,
	color = C_MUTED,
})

local mgTrack = Instance.new("Frame")
mgTrack.Size = UDim2.new(1, -64, 0, 34)
mgTrack.Position = UDim2.new(0, 32, 0, 110)
mgTrack.BackgroundColor3 = C_PARCHMENT
mgTrack.Parent = minigameModal
addCorner(mgTrack, 16)
local mgTrackStroke = Instance.new("UIStroke")
mgTrackStroke.Color = C_MUTED
mgTrackStroke.Thickness = 2
mgTrackStroke.Parent = mgTrack

local mgSweetSpot = Instance.new("Frame")
mgSweetSpot.Size = UDim2.new(0.24, 0, 1, 0)
mgSweetSpot.Position = UDim2.new(0.38, 0, 0, 0)
mgSweetSpot.BackgroundColor3 = Color3.fromRGB(255, 224, 130)
mgSweetSpot.Parent = mgTrack
addCorner(mgSweetSpot, 14)

local mgCursor = Instance.new("TextLabel")
mgCursor.Size = UDim2.new(0, 34, 0, 34)
mgCursor.Position = UDim2.new(0, 0, 0, 0)
mgCursor.BackgroundTransparency = 1
mgCursor.Text = "💖"
mgCursor.TextSize = 26
mgCursor.Parent = mgTrack

local mgResultLabel = makeLabel(minigameModal, {
	size = UDim2.new(1, -32, 0, 32),
	pos = UDim2.new(0, 16, 0, 162),
	text = "Get ready...",
	font = Enum.Font.GothamBold,
	textSize = 18,
	color = C_PLUM,
})

local btnMgBlink = makeButton(minigameModal, {
	size = UDim2.new(0, 240, 0, 48),
	pos = UDim2.new(0.5, -120, 1, -66),
	text = "💖 SLOW-BLINK! [Space]",
	bg = C_ROSE,
	textColor = C_WHITE,
	textSize = 17,
})

local mgRoundConfigs = {
	{ width = 0.24, center = 0.50 },
	{ width = 0.20, center = 0.42 },
	{ width = 0.17, center = 0.58 },
}

local mgActive = false
local mgCatId = ""
local mgRound = 1
local mgScore = 0
local mgCursorNorm = 0.0
local mgDir = 1
local mgConn: RBXScriptConnection? = nil

local function applySlowBlinkRoundZone(roundIdx: number)
	local cfg = mgRoundConfigs[roundIdx] or mgRoundConfigs[1]
	mgSweetSpot.Size = UDim2.new(cfg.width, 0, 1, 0)
	mgSweetSpot.Position = UDim2.new(cfg.center - cfg.width * 0.5, 0, 0, 0)
end

local function stopMinigame()
	mgActive = false
	if mgConn then
		mgConn:Disconnect()
		mgConn = nil
	end
	minigameModal.Visible = false
	restoreCamera()
end

local function triggerSlowBlinkHit()
	if not mgActive then
		return
	end
	local cfg = mgRoundConfigs[mgRound] or mgRoundConfigs[1]
	local halfW = cfg.width * 0.5
	local dist = math.abs(mgCursorNorm - cfg.center)
	if dist <= halfW then
		mgScore += 4
		mgResultLabel.Text = "✨ PURR-FECT BLINK! (+4)"
		mgResultLabel.TextColor3 = C_ROSE
		mgTrackStroke.Color = C_ROSE
		task.delay(0.25, function()
			mgTrackStroke.Color = C_MUTED
		end)
	elseif dist <= halfW + 0.12 then
		mgScore += 2
		mgResultLabel.Text = "💕 Sweet Blink! (+2)"
		mgResultLabel.TextColor3 = C_GOLD
	else
		mgScore += 1
		mgResultLabel.Text = "😺 Adorable Sneeze! (+1)"
		mgResultLabel.TextColor3 = C_SAGE
	end

	mgRound += 1
	if mgRound > 3 then
		local finishedCat = mgCatId
		local finalScore = mgScore
		mgActive = false
		task.delay(0.7, function()
			stopMinigame()
			MinigameResult:FireServer({ catId = finishedCat, score = finalScore })
		end)
	else
		applySlowBlinkRoundZone(mgRound)
		mgStatus.Text = "Round " .. tostring(mgRound) .. " / 3 — Hit SPACE or click in the golden zone!"
	end
end

btnMgBlink.MouseButton1Click:Connect(triggerSlowBlinkHit)

local function startSlowBlinkMinigame(catId: string, catName: string)
	dialogueModal.Visible = false
	mgCatId = catId
	mgRound = 1
	mgScore = 0
	mgCursorNorm = 0.05
	mgDir = 1
	mgActive = true
	applySlowBlinkRoundZone(1)
	mgTrackStroke.Color = C_MUTED
	mgTitle.Text = "💖 Slow-Blink Duet with " .. catName .. "!"
	mgStatus.Text = "Round 1 / 3 — Hit SPACE or click when the heart enters the golden zone!"
	mgResultLabel.Text = "Sync your slow-blinks!"
	mgResultLabel.TextColor3 = C_PLUM
	popOpen(minigameModal)

	if mgConn then
		mgConn:Disconnect()
	end
	mgConn = RunService.RenderStepped:Connect(function(dt: number)
		if not mgActive then
			return
		end
		local speed = 1.05 + (mgRound - 1) * 0.25
		mgCursorNorm += mgDir * speed * dt
		if mgCursorNorm >= 0.96 then
			mgCursorNorm = 0.96
			mgDir = -1
		elseif mgCursorNorm <= 0.04 then
			mgCursorNorm = 0.04
			mgDir = 1
		end
		mgCursor.Position = UDim2.new(mgCursorNorm, -17, 0, 0)
	end)
end

-- Human "Paws & Pose Showcase" Mini-Game Modal (560 x 340)
local poseModal = Instance.new("Frame")
poseModal.Name = "HumanPoseMinigame"
poseModal.Size = UDim2.new(0, 560, 0, 340)
poseModal.Position = UDim2.new(0.5, -280, 0.5, -170)
poseModal.BackgroundColor3 = C_CREAM
poseModal.Visible = false
poseModal.Parent = gui
addCorner(poseModal, 20)
addStroke(poseModal, C_PLUM, 3)

local poseTitle = makeLabel(poseModal, {
	size = UDim2.new(1, -32, 0, 34),
	pos = UDim2.new(0, 16, 0, 14),
	text = "⭐ Paws & Pose Showcase!",
	font = Enum.Font.GothamBold,
	textSize = 22,
	color = C_PLUM,
})

local poseRoundLabel = makeLabel(poseModal, {
	size = UDim2.new(1, -32, 0, 24),
	pos = UDim2.new(0, 16, 0, 48),
	text = "Round 1 / 4 — Strike the requested emote before time runs out!",
	font = Enum.Font.GothamMedium,
	textSize = 13,
	color = C_MUTED,
})

local poseCalloutBox = Instance.new("Frame")
poseCalloutBox.Size = UDim2.new(1, -48, 0, 74)
poseCalloutBox.Position = UDim2.new(0, 24, 0, 80)
poseCalloutBox.BackgroundColor3 = C_PARCHMENT
poseCalloutBox.Parent = poseModal
addCorner(poseCalloutBox, 14)
addStroke(poseCalloutBox, C_GOLD, 1.8)

local poseCalloutLabel = makeLabel(poseCalloutBox, {
	size = UDim2.new(1, -20, 1, -10),
	pos = UDim2.new(0, 10, 0, 5),
	text = "",
	font = Enum.Font.GothamBold,
	textSize = 16,
	color = C_INK,
})

local poseTimerBg = Instance.new("Frame")
poseTimerBg.Size = UDim2.new(1, -48, 0, 14)
poseTimerBg.Position = UDim2.new(0, 24, 0, 166)
poseTimerBg.BackgroundColor3 = C_PARCHMENT
poseTimerBg.Parent = poseModal
addCorner(poseTimerBg, 7)

local poseTimerFill = Instance.new("Frame")
poseTimerFill.Size = UDim2.new(1, 0, 1, 0)
poseTimerFill.BackgroundColor3 = C_GOLD
poseTimerFill.Parent = poseTimerBg
addCorner(poseTimerFill, 7)

local poseStatusLabel = makeLabel(poseModal, {
	size = UDim2.new(1, -32, 0, 28),
	pos = UDim2.new(0, 16, 0, 188),
	text = "Get ready!",
	font = Enum.Font.GothamBold,
	textSize = 15,
	color = C_ROSE,
})

local poseMgActive = false
local poseHumanId = ""
local posePrompts: { any } = {}
local poseRound = 1
local poseScore = 0
local poseTimeLeft = 3.2
local poseLocked = false
local poseConn: RBXScriptConnection? = nil

local function stopPoseMinigame()
	poseMgActive = false
	if poseConn then
		poseConn:Disconnect()
		poseConn = nil
	end
	poseModal.Visible = false
	restoreCamera()
end

local function advancePoseRound()
	poseRound += 1
	if poseRound > #posePrompts then
		local finishedHuman = poseHumanId
		local finalScore = poseScore
		poseMgActive = false
		task.delay(0.65, function()
			stopPoseMinigame()
			HumanMinigameResult:FireServer({ humanId = finishedHuman, score = finalScore })
		end)
	else
		poseTimeLeft = 3.2
		poseLocked = false
		local cur = posePrompts[poseRound]
		poseRoundLabel.Text = "Round " .. tostring(poseRound) .. " / " .. tostring(#posePrompts) .. " — Score: " .. tostring(poseScore)
		poseCalloutLabel.Text = '"' .. cur.callout .. '"'
	end
end

local function submitPoseEmote(emoteId: string)
	if not poseMgActive or poseLocked then
		return
	end
	poseLocked = true
	local cur = posePrompts[poseRound]
	if cur and cur.emoteId == emoteId then
		poseScore += 3
		poseStatusLabel.Text = "✨ SPOT-ON POSE! (+3)"
		poseStatusLabel.TextColor3 = C_SAGE
	else
		poseStatusLabel.Text = "😅 Oops, wrong pose! (+0)"
		poseStatusLabel.TextColor3 = C_ROSE
	end
	task.delay(0.45, function()
		if poseMgActive then
			advancePoseRound()
		end
	end)
end

for idx, em in ipairs(emoteDefs) do
	local row = math.floor((idx - 1) / 2)
	local col = (idx - 1) % 2
	local pBtn = makeButton(poseModal, {
		size = UDim2.new(0, 248, 0, 44),
		pos = UDim2.new(0, 24 + col * 264, 0, 226 + row * 52),
		text = em.label,
		bg = em.color,
		textColor = C_WHITE,
		textSize = 14,
	})
	pBtn.MouseButton1Click:Connect(function()
		submitPoseEmote(em.id)
	end)
end

local function startHumanPoseMinigame(humanId: string, humanName: string)
	dialogueModal.Visible = false
	poseHumanId = humanId
	local rawList = GameData.HUMAN_POSE_PROMPTS[humanId] or GameData.HUMAN_POSE_PROMPTS.evelyn
	posePrompts = {}
	for _, item in ipairs(rawList) do
		table.insert(posePrompts, item)
	end
	poseRound = 1
	poseScore = 0
	poseTimeLeft = 3.2
	poseLocked = false
	poseMgActive = true
	poseTitle.Text = "⭐ Paws & Pose for " .. humanName .. "!"
	poseRoundLabel.Text = "Round 1 / " .. tostring(#posePrompts) .. " — Press [Q/F/R/G] or click!"
	poseCalloutLabel.Text = '"' .. posePrompts[1].callout .. '"'
	poseStatusLabel.Text = "Show off your best moves!"
	poseStatusLabel.TextColor3 = C_PLUM
	popOpen(poseModal)

	if poseConn then
		poseConn:Disconnect()
	end
	poseConn = RunService.RenderStepped:Connect(function(dt: number)
		if not poseMgActive or poseLocked then
			return
		end
		poseTimeLeft = math.max(0, poseTimeLeft - dt)
		poseTimerFill.Size = UDim2.new(math.clamp(poseTimeLeft / 3.2, 0, 1), 0, 1, 0)
		if poseTimeLeft <= 0 then
			poseLocked = true
			poseStatusLabel.Text = "⏰ Too slow! (+0)"
			poseStatusLabel.TextColor3 = C_MUTED
			task.delay(0.45, function()
				if poseMgActive then
					advancePoseRound()
				end
			end)
		end
	end)
end

local function renderDialoguePayload(payload: any)
	activeDialogue = payload
	giftTray.Visible = false
	if not payload.isResult and payload.targetType and payload.targetId then
		focusCameraOnNPC(payload.targetType, payload.targetId)
	end
	popOpen(dialogueModal)

	local accent = hexToColor3(payload.accentHex)
	dlgStroke.Color = accent
	dlgMoodLabel.Text = payload.mood or "💬"
	dlgNameLabel.Text = payload.name or ""
	dlgTitleLabel.Text = payload.title or ""

	local val = math.clamp(tonumber(payload.meterValue) or 0, 0, 100)
	dlgMeterFill.Size = UDim2.new(math.max(0.04, val / 100), 0, 1, 0)
	dlgMeterFill.BackgroundColor3 = accent
	dlgMeterText.Text = (payload.meterLabel or "Meter") .. ": " .. tostring(val) .. "/100"

	dlgTipLabel.Text = if payload.tip and payload.tip ~= "" then ("💡 " .. payload.tip) else ""

	runTypewriter(payload.prompt or "")

	for _, c in ipairs(dlgChoicesHolder:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end

	btnToggleGift.Visible = payload.canGift == true

	if payload.isResult then
		if payload.triggersMinigame then
			local btnMini = makeButton(dlgChoicesHolder, {
				size = UDim2.new(1, 0, 0, 44),
				text = "💖 Start Slow-Blink Romance Mini-Game!",
				bg = C_ROSE,
				textColor = C_WHITE,
				textSize = 16,
			})
			btnMini.MouseButton1Click:Connect(function()
				startSlowBlinkMinigame(payload.targetId, payload.shortName or payload.name)
			end)
		elseif payload.triggersHumanMinigame then
			local btnPoseMini = makeButton(dlgChoicesHolder, {
				size = UDim2.new(1, 0, 0, 44),
				text = "⭐ Start Paws & Pose Showcase!",
				bg = C_PLUM,
				textColor = C_WHITE,
				textSize = 16,
			})
			btnPoseMini.MouseButton1Click:Connect(function()
				startHumanPoseMinigame(payload.targetId, payload.shortName or payload.name)
			end)
		else
			local btnCont = makeButton(dlgChoicesHolder, {
				size = UDim2.new(1, 0, 0, 42),
				text = "Awesome! Back to the Shelter 🐾",
				bg = C_SAGE,
				textColor = C_WHITE,
				textSize = 15,
			})
			btnCont.MouseButton1Click:Connect(closeDialogueModal)
		end
	else
		for _, ch in ipairs(payload.choices or {}) do
			local btn = makeButton(dlgChoicesHolder, {
				size = UDim2.new(1, 0, 0, 40),
				text = ch.text .. "  [" .. (ch.tag or "") .. "]",
				bg = C_PARCHMENT,
				textColor = C_INK,
				textSize = 14,
				strokeColor = accent,
			})
			btn.TextXAlignment = Enum.TextXAlignment.Left
			btn.MouseButton1Click:Connect(function()
				DialogueChoice:FireServer({
					targetType = payload.targetType,
					targetId = payload.targetId,
					choiceIndex = ch.index,
				})
			end)
		end
	end
end

-- ============================================================================
-- 7. PAW-FOLIO MODAL (2 Tabs: Bonded Pairs | Endings Gallery)
-- ============================================================================
local pawfolioModal = Instance.new("Frame")
pawfolioModal.Name = "PawfolioModal"
pawfolioModal.Size = UDim2.new(0, 720, 0, 490)
pawfolioModal.Position = UDim2.new(0.5, -360, 0.5, -245)
pawfolioModal.BackgroundColor3 = C_CREAM
pawfolioModal.Visible = false
pawfolioModal.Parent = gui
addCorner(pawfolioModal, 20)
addStroke(pawfolioModal, C_GOLD, 3)

makeLabel(pawfolioModal, {
	size = UDim2.new(0, 340, 0, 36),
	pos = UDim2.new(0, 22, 0, 12),
	text = "📖 Whisker Haven Paw-folio",
	font = Enum.Font.GothamBold,
	textSize = 20,
	color = C_ROSE,
	align = Enum.TextXAlignment.Left,
})

local activePawTab = "pairs"

local btnTabPairs = makeButton(pawfolioModal, {
	size = UDim2.new(0, 110, 0, 32),
	pos = UDim2.new(0, 370, 0, 14),
	text = "💕 Pairs",
	bg = C_ROSE,
	textColor = C_WHITE,
	textSize = 13,
})

local btnTabEndings = makeButton(pawfolioModal, {
	size = UDim2.new(0, 122, 0, 32),
	pos = UDim2.new(0, 488, 0, 14),
	text = "🏆 Endings",
	bg = C_PARCHMENT,
	textColor = C_INK,
	textSize = 13,
	strokeColor = C_MUTED,
})

local btnClosePawfolio = makeButton(pawfolioModal, {
	size = UDim2.new(0, 82, 0, 32),
	pos = UDim2.new(1, -102, 0, 14),
	text = "Close",
	bg = C_PARCHMENT,
	textColor = C_INK,
	textSize = 13,
	strokeColor = C_MUTED,
})
btnClosePawfolio.MouseButton1Click:Connect(function()
	pawfolioModal.Visible = false
end)

local pawCardsHolder = Instance.new("Frame")
pawCardsHolder.Size = UDim2.new(1, -40, 0, 354)
pawCardsHolder.Position = UDim2.new(0, 20, 0, 56)
pawCardsHolder.BackgroundTransparency = 1
pawCardsHolder.Parent = pawfolioModal

local pawFooterLabel = makeLabel(pawfolioModal, {
	size = UDim2.new(1, -40, 0, 58),
	pos = UDim2.new(0, 20, 1, -68),
	text = "",
	font = Enum.Font.GothamMedium,
	textSize = 12,
	color = C_MUTED,
	align = Enum.TextXAlignment.Left,
})

local function makeProgressBar(parent: Frame, pos: UDim2, val: number, barColor: Color3)
	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(0, 134, 0, 10)
	bg.Position = pos
	bg.BackgroundColor3 = C_CREAM
	bg.Parent = parent
	addCorner(bg, 5)
	addStroke(bg, C_MUTED, 1)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(math.clamp(val / 100, 0.03, 1), 0, 1, 0)
	fill.BackgroundColor3 = barColor
	fill.Parent = bg
	addCorner(fill, 5)

	local tick75 = Instance.new("Frame")
	tick75.Size = UDim2.new(0, 2, 1, 2)
	tick75.Position = UDim2.new(0.75, -1, 0, -1)
	tick75.BackgroundColor3 = C_INK
	tick75.BorderSizePixel = 0
	tick75.Parent = bg
end

local function refreshPawfolio()
	for _, c in ipairs(pawCardsHolder:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end

	if activePawTab == "pairs" then
		btnTabPairs.BackgroundColor3 = C_ROSE
		btnTabPairs.TextColor3 = C_WHITE
		btnTabEndings.BackgroundColor3 = C_PARCHMENT
		btnTabEndings.TextColor3 = C_INK
	else
		btnTabPairs.BackgroundColor3 = C_PARCHMENT
		btnTabPairs.TextColor3 = C_INK
		btnTabEndings.BackgroundColor3 = C_PLUM
		btnTabEndings.TextColor = C_WHITE
	end

	if activePawTab == "pairs" then
		for idx, catId in ipairs(GameData.CAT_ORDER) do
			local cat = GameData.CATS[catId]
			local human = GameData.HUMANS[cat.pairedHuman]
			local catAff = state.affection[catId] or 0
			local humMatch = state.humanMatch[cat.pairedHuman] or 0
			local bondedReady = catAff >= GameData.BONDED_THRESHOLD and humMatch >= GameData.BONDED_THRESHOLD
			local isTracked = (state.trackedCat or "barnaby") == catId

			local row = math.floor((idx - 1) / 2)
			local col = (idx - 1) % 2
			local card = Instance.new("Frame")
			card.Size = UDim2.new(0, 330, 0, 168)
			card.Position = UDim2.new(0, col * 348, 0, row * 176)
			card.BackgroundColor3 = C_PARCHMENT
			card.Parent = pawCardsHolder
			addCorner(card, 14)
			addStroke(card, if bondedReady then C_ROSE else hexToColor3(cat.accentHex), if bondedReady then 3 else 1.5)

			makeLabel(card, {
				size = UDim2.new(1, -104, 0, 22),
				pos = UDim2.new(0, 10, 0, 6),
				text = cat.name .. " ↔ " .. human.name .. (if bondedReady then " 💕" else ""),
				font = Enum.Font.GothamBold,
				textSize = 13,
				color = if bondedReady then C_ROSE else C_INK,
				align = Enum.TextXAlignment.Left,
			})

			local trackBtn = makeButton(card, {
				size = UDim2.new(0, 84, 0, 22),
				pos = UDim2.new(1, -92, 0, 6),
				text = if isTracked then "📍 Tracking" else "📍 Track",
				bg = if isTracked then C_ROSE else C_CREAM,
				textColor = if isTracked then C_WHITE else C_INK,
				textSize = 11,
				strokeColor = C_ROSE,
			})
			trackBtn.MouseButton1Click:Connect(function()
				TrackPair:FireServer({ catId = catId })
			end)

			makeLabel(card, {
				size = UDim2.new(0, 150, 0, 16),
				pos = UDim2.new(0, 10, 0, 30),
				text = "Cat ♥ " .. tostring(catAff) .. "/100",
				font = Enum.Font.GothamBold,
				textSize = 11,
				color = C_ROSE,
				align = Enum.TextXAlignment.Left,
			})
			makeLabel(card, {
				size = UDim2.new(0, 150, 0, 16),
				pos = UDim2.new(0, 174, 0, 30),
				text = "Human ★ " .. tostring(humMatch) .. "/100",
				font = Enum.Font.GothamBold,
				textSize = 11,
				color = C_PLUM,
				align = Enum.TextXAlignment.Left,
			})

			makeProgressBar(card, UDim2.new(0, 10, 0, 48), catAff, C_ROSE)
			makeProgressBar(card, UDim2.new(0, 174, 0, 48), humMatch, C_PLUM)

			makeLabel(card, {
				size = UDim2.new(1, -18, 0, 38),
				pos = UDim2.new(0, 10, 0, 64),
				text = "[" .. cat.roomName .. "] " .. cat.likesHint,
				font = Enum.Font.GothamMedium,
				textSize = 11,
				color = C_INK,
				align = Enum.TextXAlignment.Left,
			})

			makeLabel(card, {
				size = UDim2.new(1, -18, 0, 52),
				pos = UDim2.new(0, 10, 0, 106),
				text = "Human Tip: " .. human.tip,
				font = Enum.Font.GothamMedium,
				textSize = 11,
				color = C_PLUM,
				align = Enum.TextXAlignment.Left,
			})
		end
	else
		-- 8-Ending Gallery Grid (2 columns x 4 rows)
		for idx, endId in ipairs(GameData.ENDING_ORDER) do
			local endInfo = GameData.ENDINGS[endId]
			local unlocked = state.unlockedEndings and state.unlockedEndings[endId] == true
			local row = math.floor((idx - 1) / 2)
			local col = (idx - 1) % 2
			local card = Instance.new("Frame")
			card.Size = UDim2.new(0, 330, 0, 82)
			card.Position = UDim2.new(0, col * 348, 0, row * 88)
			card.BackgroundColor3 = if unlocked then Color3.fromRGB(255, 244, 232) else Color3.fromRGB(236, 226, 214)
			card.Parent = pawCardsHolder
			addCorner(card, 12)
			addStroke(card, if unlocked then (endInfo.color or C_GOLD) else C_MUTED, if unlocked then 2 else 1.2)

			makeLabel(card, {
				size = UDim2.new(1, -16, 0, 22),
				pos = UDim2.new(0, 8, 0, 5),
				text = if unlocked then (endInfo.badge .. " — " .. endInfo.title) else ("🔒 " .. endInfo.badge .. " (Locked)"),
				font = Enum.Font.GothamBold,
				textSize = 12,
				color = if unlocked then C_INK else C_MUTED,
				align = Enum.TextXAlignment.Left,
			})

			makeLabel(card, {
				size = UDim2.new(1, -16, 0, 48),
				pos = UDim2.new(0, 8, 0, 28),
				text = if unlocked then endInfo.epilogue else ("Hint: " .. (endInfo.hint or "Keep exploring!")),
				font = Enum.Font.GothamMedium,
				textSize = 10,
				color = if unlocked then C_MUTED else C_PLUM,
				align = Enum.TextXAlignment.Left,
			})
		end
	end

	local bagParts = {}
	for _, giftId in ipairs(GameData.GIFT_ORDER) do
		local q = state.inventory[giftId] or 0
		if q > 0 then
			local g = GameData.GIFTS[giftId]
			table.insert(bagParts, g.emoji .. " " .. g.name .. " x" .. tostring(q))
		end
	end
	local unlockedCount = 0
	for _, endId in ipairs(GameData.ENDING_ORDER) do
		if state.unlockedEndings[endId] then
			unlockedCount += 1
		end
	end
	pawFooterLabel.Text = "Your Bag: " .. (if #bagParts > 0 then table.concat(bagParts, "  •  ") else "Empty (find glowing treats, laser dot, or butterfly!)")
		.. "\nEndings Unlocked: " .. tostring(unlockedCount) .. " / " .. tostring(#GameData.ENDING_ORDER) .. "  •  Need 75+ Cat ♥ AND 75+ Human ★ for Bonded Pair (95+ for Soulmate!)"
end

btnTabPairs.MouseButton1Click:Connect(function()
	activePawTab = "pairs"
	refreshPawfolio()
end)

btnTabEndings.MouseButton1Click:Connect(function()
	activePawTab = "endings"
	refreshPawfolio()
end)

btnPawfolio.MouseButton1Click:Connect(function()
	if pawfolioModal.Visible then
		pawfolioModal.Visible = false
	else
		refreshPawfolio()
		popOpen(pawfolioModal)
	end
end)

-- ============================================================================
-- 8. ADOPTION CEREMONY CHOOSER & ENDING KEEPSAKE MODAL
-- ============================================================================
local ceremonyModal = Instance.new("Frame")
ceremonyModal.Name = "CeremonyModal"
ceremonyModal.Size = UDim2.new(0, 640, 0, 475)
ceremonyModal.Position = UDim2.new(0.5, -320, 0.5, -237)
ceremonyModal.BackgroundColor3 = C_CREAM
ceremonyModal.Visible = false
ceremonyModal.Parent = gui
addCorner(ceremonyModal, 22)
addStroke(ceremonyModal, C_GOLD, 3)

makeLabel(ceremonyModal, {
	size = UDim2.new(1, -40, 0, 36),
	pos = UDim2.new(0, 20, 0, 12),
	text = "🏠 Adoption Ceremony — Choose Your Partner!",
	font = Enum.Font.GothamBold,
	textSize = 22,
	color = C_ROSE,
})

makeLabel(ceremonyModal, {
	size = UDim2.new(1, -40, 0, 28),
	pos = UDim2.new(0, 20, 0, 48),
	text = "Stand beside your favorite Cat Bachelor so their Human Adopter adopts BOTH of you!",
	font = Enum.Font.GothamMedium,
	textSize = 13,
	color = C_MUTED,
})

local ceremonyChoicesHolder = Instance.new("Frame")
ceremonyChoicesHolder.Size = UDim2.new(1, -40, 0, 340)
ceremonyChoicesHolder.Position = UDim2.new(0, 20, 0, 82)
ceremonyChoicesHolder.BackgroundTransparency = 1
ceremonyChoicesHolder.Parent = ceremonyModal

local btnCeremonyBack = makeButton(ceremonyModal, {
	size = UDim2.new(0, 160, 0, 34),
	pos = UDim2.new(1, -180, 1, -42),
	text = "Keep Exploring",
	bg = C_PARCHMENT,
	textColor = C_INK,
	textSize = 13,
	strokeColor = C_MUTED,
})
btnCeremonyBack.MouseButton1Click:Connect(function()
	ceremonyModal.Visible = false
	restoreCamera()
	DialogueChoice:FireServer({ closeOnly = true })
end)

local function openCeremonyChooser(payload: any)
	dialogueModal.Visible = false
	pawfolioModal.Visible = false
	restoreCamera()
	popOpen(ceremonyModal)

	for _, c in ipairs(ceremonyChoicesHolder:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end

	local affMap = payload.affection or state.affection
	local matchMap = payload.humanMatch or state.humanMatch
	local bondedReadyCount = 0

	for idx, catId in ipairs(GameData.CAT_ORDER) do
		local cat = GameData.CATS[catId]
		local cVal = affMap[catId] or 0
		local hVal = matchMap[cat.pairedHuman] or 0
		local ready = cVal >= GameData.BONDED_THRESHOLD and hVal >= GameData.BONDED_THRESHOLD
		if ready then
			bondedReadyCount += 1
		end
		local soulmate = cVal >= GameData.SOULMATE_THRESHOLD and hVal >= GameData.SOULMATE_THRESHOLD

		local tagSuffix = if soulmate
			then "   [✨ SOULMATE!]"
			elseif ready
			then "   [💕 BONDED READY!]"
			else ""

		local btn = makeButton(ceremonyChoicesHolder, {
			size = UDim2.new(1, 0, 0, 48),
			pos = UDim2.new(0, 0, 0, (idx - 1) * 54),
			text = cat.name .. " & " .. cat.pairedHumanName
				.. "   |   Cat ♥ " .. tostring(cVal) .. "/75   •   Human ★ " .. tostring(hVal) .. "/75"
				.. tagSuffix,
			bg = if ready then Color3.fromRGB(255, 232, 238) else C_PARCHMENT,
			textColor = C_INK,
			textSize = 13,
			strokeColor = if ready then C_ROSE else C_MUTED,
		})
		btn.MouseButton1Click:Connect(function()
			ceremonyModal.Visible = false
			ChooseAdoptionPartner:FireServer({ catId = catId })
		end)
	end

	local nextRowY = 4 * 54
	if bondedReadyCount >= 2 then
		local btnSecret = makeButton(ceremonyChoicesHolder, {
			size = UDim2.new(1, 0, 0, 48),
			pos = UDim2.new(0, 0, 0, nextRowY),
			text = "🌟 Claim Secret Heartbreaker Ending! (" .. tostring(bondedReadyCount) .. " Bonded Pairs Ready!)",
			bg = Color3.fromRGB(255, 224, 240),
			textColor = C_ROSE,
			textSize = 14,
			strokeColor = C_GOLD,
		})
		btnSecret.MouseButton1Click:Connect(function()
			ceremonyModal.Visible = false
			ChooseAdoptionPartner:FireServer({ catId = "heartbreaker" })
		end)
		nextRowY += 54
	end

	local btnSolo = makeButton(ceremonyChoicesHolder, {
		size = UDim2.new(1, 0, 0, 44),
		pos = UDim2.new(0, 0, 0, nextRowY),
		text = "👑 Stay My Own Independent Cat (Solo Ending)",
		bg = C_PARCHMENT,
		textColor = C_MUTED,
		textSize = 14,
		strokeColor = C_GOLD,
	})
	btnSolo.MouseButton1Click:Connect(function()
		ceremonyModal.Visible = false
		ChooseAdoptionPartner:FireServer({ catId = "solo" })
	end)
end

btnCeremony.MouseButton1Click:Connect(function()
	StartAdoptionCeremony:FireServer()
end)

-- Ending Keepsake Modal
local endingModal = Instance.new("Frame")
endingModal.Name = "EndingModal"
endingModal.Size = UDim2.new(0, 620, 0, 425)
endingModal.Position = UDim2.new(0.5, -310, 0.5, -212)
endingModal.BackgroundColor3 = C_CREAM
endingModal.Visible = false
endingModal.Parent = gui
addCorner(endingModal, 22)
local endStroke = Instance.new("UIStroke")
endStroke.Color = C_GOLD
endStroke.Thickness = 3
endStroke.Parent = endingModal

local endBadge = makeLabel(endingModal, {
	size = UDim2.new(1, -40, 0, 26),
	pos = UDim2.new(0, 20, 0, 18),
	text = "💖 Bonded Pair Ending",
	font = Enum.Font.GothamBold,
	textSize = 15,
	color = C_ROSE,
})

local endTitle = makeLabel(endingModal, {
	size = UDim2.new(1, -40, 0, 40),
	pos = UDim2.new(0, 20, 0, 44),
	text = "Velvet Sunbeams",
	font = Enum.Font.GothamBold,
	textSize = 28,
	color = C_INK,
})

local endSoulmateBadge = makeLabel(endingModal, {
	size = UDim2.new(1, -40, 0, 20),
	pos = UDim2.new(0, 20, 0, 84),
	text = "",
	font = Enum.Font.GothamBold,
	textSize = 13,
	color = C_GOLD,
})

local endEpilogueBox = Instance.new("Frame")
endEpilogueBox.Size = UDim2.new(1, -48, 0, 174)
endEpilogueBox.Position = UDim2.new(0, 24, 0, 108)
endEpilogueBox.BackgroundColor3 = C_PARCHMENT
endEpilogueBox.Parent = endingModal
addCorner(endEpilogueBox, 14)
addStroke(endEpilogueBox, C_GOLD, 1.5)

local endEpilogueText = makeLabel(endEpilogueBox, {
	size = UDim2.new(1, -24, 1, -20),
	pos = UDim2.new(0, 12, 0, 10),
	text = "",
	font = Enum.Font.GothamMedium,
	textSize = 15,
	align = Enum.TextXAlignment.Left,
})
endEpilogueText.TextYAlignment = Enum.TextYAlignment.Top

local endNoteLabel = makeLabel(endingModal, {
	size = UDim2.new(1, -48, 0, 48),
	pos = UDim2.new(0, 24, 0, 294),
	text = "",
	font = Enum.Font.GothamBold,
	textSize = 13,
	color = C_PLUM,
})

local btnPlayAgain = makeButton(endingModal, {
	size = UDim2.new(0, 240, 0, 44),
	pos = UDim2.new(0.5, -120, 1, -56),
	text = "Play Again & Collect Endings 🐾",
	bg = C_ROSE,
	textColor = C_WHITE,
	textSize = 15,
})

btnPlayAgain.MouseButton1Click:Connect(function()
	endingModal.Visible = false
	topHud.Visible = false
	trackerPill.Visible = false
	eventBanner.Visible = false
	emoteBar.Visible = false
	restoreCamera()
	popOpen(customizerFrame)
	RestartGame:FireServer()
end)

-- ============================================================================
-- STATE SYNC, LIGHTING PHASES, INPUT SHORTCUTS & REMOTE LISTENERS
-- ============================================================================
local lastLightingPhase = ""

local function updateDayLighting(phaseId: string)
	if phaseId == lastLightingPhase then
		return
	end
	lastLightingPhase = phaseId
	for _, phase in ipairs(GameData.DAY_PHASES) do
		if phase.id == phaseId then
			TweenService:Create(Lighting, TweenInfo.new(2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				ClockTime = phase.clockTime,
				Ambient = phase.ambient,
				OutdoorAmbient = phase.outdoorAmbient,
			}):Play()
			break
		end
	end
end

local function refreshHud()
	hudCatLabel.Text = "🐾 " .. (state.catName or "Mochi")
	local totalGifts = 0
	for _, gId in ipairs(GameData.GIFT_ORDER) do
		totalGifts += (state.inventory[gId] or 0)
	end
	local st = state.stats or { charm = 1, chaos = 1, cozy = 1 }
	hudStatsLabel.Text = string.format("✨ %d   ⚡ %d   🧶 %d   🎁 %d", st.charm or 1, st.chaos or 1, st.cozy or 1, totalGifts)

	local secs = math.max(0, tonumber(state.phaseTime) or 0)
	local mins = math.floor(secs / 60)
	local rem = secs % 60
	hudTimerLabel.Text = string.format("⏰ %02d:%02d", mins, rem)

	if state.ceremonyReady then
		btnCeremony.BackgroundColor3 = C_GOLD
		btnCeremony.Text = "💕 Bonded Ready!"
	else
		btnCeremony.BackgroundColor3 = C_SAGE
		btnCeremony.Text = "🏠 Adoption Day"
	end

	-- Update Tracked Crush Pill + Day Phase + Milk Buff
	local tCatId = state.trackedCat or "barnaby"
	local tCat = GameData.CATS[tCatId] or GameData.CATS.barnaby
	local cAff = (state.affection and state.affection[tCat.id]) or 10
	local hMatch = (state.humanMatch and state.humanMatch[tCat.pairedHuman]) or 10
	local phaseShort = "☀️ Morning"
	for _, ph in ipairs(GameData.DAY_PHASES) do
		if ph.id == state.dayPhase then
			phaseShort = ph.shortLabel
			break
		end
	end
	local buffStr = ""
	if (state.milkBuffLeft or 0) > 0 then
		buffStr = "  •  🥛 +35% (" .. tostring(state.milkBuffLeft) .. "s)"
	end
	trackerLabel.Text = string.format(
		"📍 %s ♥ %d/75  •  %s ★ %d/75  |  %s%s",
		tCat.name,
		cAff,
		tCat.pairedHumanName,
		hMatch,
		phaseShort,
		buffStr
	)

	-- Update Live Event Banner (Spotlight or Rival)
	if state.customized and state.rivalWing and GameData.RIVAL.wingTargets[state.rivalWing] then
		local rw = GameData.RIVAL.wingTargets[state.rivalWing]
		eventBanner.Visible = true
		eventBanner.BackgroundColor3 = Color3.fromRGB(248, 232, 255)
		eventStroke.Color = C_PLUM
		eventBannerLabel.Text = "👑 Rival Alert: Duchess Cleo is in " .. rw.wingName .. "! Out-charm her!"
	elseif state.customized and state.activeSpotlight then
		local spotText = ""
		for _, sp in ipairs(GameData.SPOTLIGHT_EVENTS) do
			if sp.id == state.activeSpotlight then
				spotText = sp.bannerText
				break
			end
		end
		if spotText ~= "" then
			eventBanner.Visible = true
			eventBanner.BackgroundColor3 = Color3.fromRGB(255, 240, 212)
			eventStroke.Color = C_GOLD
			eventBannerLabel.Text = spotText
		else
			eventBanner.Visible = false
		end
	else
		eventBanner.Visible = false
	end

	updateDayLighting(state.dayPhase or "morning")

	if pawfolioModal.Visible then
		refreshPawfolio()
	end
end

StateSync.OnClientEvent:Connect(function(newState: any)
	state = newState
	refreshHud()
end)

OpenDialogue.OnClientEvent:Connect(renderDialoguePayload)
StartAdoptionCeremony.OnClientEvent:Connect(openCeremonyChooser)

ShowEnding.OnClientEvent:Connect(function(payload: any)
	local e = payload.ending
	if not e then
		return
	end
	restoreCamera()
	popOpen(endingModal)
	endBadge.Text = e.badge or "Ending"
	endTitle.Text = e.title or "Whisker Haven"
	endSoulmateBadge.Text = if payload.isSoulmate then "✨ SOULMATE PAIR (95+ ♥ & ★) ✨" else ""
	endEpilogueText.Text = e.epilogue or ""
	endStroke.Color = e.color or C_GOLD

	local count = 0
	for _, endId in ipairs(GameData.ENDING_ORDER) do
		if payload.unlockedEndings and payload.unlockedEndings[endId] then
			count += 1
		end
	end
	local note = if payload.customNote and payload.customNote ~= "" then (payload.customNote .. "\n") else ""
	endNoteLabel.Text = note .. "Unlocked Endings: " .. tostring(count) .. " / " .. tostring(#GameData.ENDING_ORDER)
end)

Notification.OnClientEvent:Connect(function(payload: any)
	if type(payload) == "table" and payload.text then
		showToast(tostring(payload.text), payload.kind)
	end
end)

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if mgActive and input.KeyCode == Enum.KeyCode.Space then
		triggerSlowBlinkHit()
		return
	end
	if poseMgActive then
		for _, em in ipairs(emoteDefs) do
			if input.KeyCode == em.key then
				submitPoseEmote(em.id)
				return
			end
		end
	end
	if gameProcessed then
		return
	end
	if customizerFrame.Visible or dialogueModal.Visible or ceremonyModal.Visible or endingModal.Visible or poseModal.Visible or minigameModal.Visible then
		return
	end
	for _, em in ipairs(emoteDefs) do
		if input.KeyCode == em.key then
			PerformEmote:FireServer({ emoteId = em.id })
			break
		end
	end
end)
