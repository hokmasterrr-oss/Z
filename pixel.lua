if _G.PixelKick_GlobalCleanup then
	pcall(function() _G.PixelKick_GlobalCleanup() end)
end

-- ============================================================================
-- SERVICES
-- ============================================================================
local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local HttpService        = game:GetService("HttpService")
local UserInputService   = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer

local ModuleState = _G.ModuleState or { EmoteFlingActive = false, TurboFlingActive = false }
_G.ModuleState = ModuleState

-- ============================================================================
-- CONFIG
-- ============================================================================
local C = {
	Armed                  = true,
	AnimId                 = "133566007754001",
	Speed                  = 16,
	Active                 = false,
	Resolving              = false,
	UseCustomId            = false,
	CustomId               = "",
	ToggleKey              = Enum.KeyCode.X,
	QuickFireKey           = Enum.KeyCode.T,
	NotificationsEnabled   = true,
	FloatingButtonsEnabled = true,
	FloatingButtonScale    = 0.75,
	antiFallEnabled        = true,
	godEnabled             = true,
	antiFlingEnabled       = true,
	noclipEnabled          = true,
	PanelVisible           = true,
}

local PresetAnimations = {
	["Dropkick"]             = "133566007754001",
	["Dropkicking [TRENDY]"] = "90717656419568",
	["Tenna Kick"]           = "118139885865308",
	["MMA Kick"]             = "88347541858075",
	["Slap"]                 = "108225134235478",
	["Slap2"]                = "78221709455150",
	["Push"]                 = "135890160317037",
	["Push2"]                = "82070755455634",
}

local PresetNames = {
	"Dropkick", "Dropkicking [TRENDY]", "Tenna Kick", "MMA Kick",
	"Slap", "Slap2", "Push", "Push2",
}

local CONFIG_FILE = "pixel_kick_panel.json"

-- ============================================================================
-- CONNECTION REGISTRY
-- ============================================================================
local EventConnections = {}

local function RegisterConnection(name, conn)
	if EventConnections[name] then
		pcall(function() EventConnections[name]:Disconnect() end)
	end
	EventConnections[name] = conn
end

local function DisconnectConnection(name)
	if EventConnections[name] then
		pcall(function() EventConnections[name]:Disconnect() end)
		EventConnections[name] = nil
	end
end

-- ============================================================================
-- PIXEL STYLE PRIMITIVES
-- ============================================================================
local FONT = Enum.Font.GothamBold

local PAL = {
	bg     = Color3.fromRGB(14, 14, 26),
	panel  = Color3.fromRGB(22, 22, 40),
	panel2 = Color3.fromRGB(34, 34, 58),
	border = Color3.fromRGB(235, 235, 255),
	accent = Color3.fromRGB(255, 214, 10),
	good   = Color3.fromRGB(0, 255, 159),
	bad    = Color3.fromRGB(255, 70, 85),
	text   = Color3.fromRGB(240, 240, 255),
	dim    = Color3.fromRGB(150, 150, 185),
}

local function px(class, props)
	local i = Instance.new(class)
	for k, v in pairs(props or {}) do
		i[k] = v
	end
	return i
end

local function pxLabel(parent, text, size, col, tsize)
	return px("TextLabel", {
		BackgroundTransparency = 1,
		Size = size,
		Font = FONT,
		TextSize = tsize or 14,
		TextColor3 = col or PAL.text,
		Text = text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
end

local function pxButton(parent, text, size, bg, col)
	local b = px("TextButton", {
		Size = size,
		BackgroundColor3 = bg or PAL.panel2,
		Text = text,
		Font = FONT,
		TextSize = 14,
		TextColor3 = col or PAL.text,
		BorderSizePixel = 0,
		Parent = parent,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, Parent = b })
	return b
end

local function pxToggle(parent, text, default, onChange)
	local row = px("Frame", {
		Size = UDim2.new(1, -8, 0, 42),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Parent = parent,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, Parent = row })

	local lbl = pxLabel(row, text, UDim2.new(1, -70, 1, 0), PAL.text, 14)
	lbl.Position = UDim2.new(0, 10, 0, 0)

	local box = px("TextButton", {
		Size = UDim2.new(0, 26, 0, 26),
		Position = UDim2.new(1, -36, 0, 8),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Text = "",
		Parent = row,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, Parent = box })

	local fill = px("Frame", {
		Size = UDim2.new(0, 14, 0, 14),
		Position = UDim2.new(0.5, -7, 0.5, -7),
		BackgroundColor3 = PAL.good,
		BorderSizePixel = 0,
		Visible = default,
		Parent = box,
	})

	local state = default
	box.MouseButton1Click:Connect(function()
		state = not state
		fill.Visible = state
		onChange(state)
	end)

	return row, function(v)
		state = v
		fill.Visible = v
	end
end

local function makeSlider(parent, label, min, max, default, onChange)
	local wrap = px("Frame", {
		Size = UDim2.new(1, -8, 0, 56),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Parent = parent,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, Parent = wrap })

	local lbl = pxLabel(wrap, label, UDim2.new(1, -70, 0, 20), PAL.text, 14)
	lbl.Position = UDim2.new(0, 10, 0, 4)

	local val = pxLabel(wrap, tostring(default), UDim2.new(0, 50, 0, 20), PAL.accent, 14)
	val.Position = UDim2.new(1, -60, 0, 4)
	val.TextXAlignment = Enum.TextXAlignment.Right

	local track = px("Frame", {
		Size = UDim2.new(1, -20, 0, 8),
		Position = UDim2.new(0, 10, 0, 34),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Parent = wrap,
	})

	local knob = px("Frame", {
		Size = UDim2.new(0, 16, 0, 16),
		Position = UDim2.new(0, -8, 0, -4),
		BackgroundColor3 = PAL.accent,
		BorderSizePixel = 0,
		Parent = track,
	})

	local dragging = false

	local function setFromX(x)
		local t = math.clamp(x / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor(min + (max - min) * t)
		val.Text = tostring(v)
		knob.Position = UDim2.new(t, -8, 0, -4)
		onChange(v)
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X - track.AbsolutePosition.X)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then
			setFromX(input.Position.X - track.AbsolutePosition.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	knob.Position = UDim2.new((default - min) / (max - min), -8, 0, -4)
	return wrap
end

-- ============================================================================
-- GUI ROOT
-- ============================================================================
local gui = px("ScreenGui", {
	Name = "PixelKickPanel",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 50,
})

do
	local ok = pcall(function() gui.Parent = game:GetService("CoreGui") end)
	if not ok or not gui.Parent then
		gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
end

-- ============================================================================
-- NOTIFICATION (pixel toast)
-- ============================================================================
local toastFrame, toastTitle, toastBody

local function Notify(data)
	if not C.NotificationsEnabled then return end
	data = data or {}

	if not toastFrame then
		toastFrame = px("Frame", {
			Name = "PK_Notif",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 16),
			Size = UDim2.new(0, 320, 0, 58),
			BackgroundColor3 = PAL.bg,
			BorderSizePixel = 0,
			ZIndex = 200,
			Visible = false,
			Parent = gui,
		})
		px("UIStroke", { Color = PAL.accent, Thickness = 2, Parent = toastFrame })

		toastTitle = pxLabel(toastFrame, "", UDim2.new(1, -20, 0, 18), PAL.accent, 14)
		toastTitle.Position = UDim2.new(0, 10, 0, 6)

		toastBody = pxLabel(toastFrame, "", UDim2.new(1, -20, 0, 28), PAL.text, 13)
		toastBody.Position = UDim2.new(0, 10, 0, 26)
		toastBody.TextYAlignment = Enum.TextYAlignment.Top
		toastBody.TextWrapped = true
	end

	toastTitle.Text = string.upper(tostring(data.Title or "PIXEL KICK"))
	toastBody.Text  = tostring(data.Content or "")
	toastFrame.Visible = true

	task.delay(data.Duration or 2.5, function()
		if toastFrame and toastFrame.Parent then
			toastFrame.Visible = false
		end
	end)
end

-- ============================================================================
-- SAVE / LOAD
-- ============================================================================
local function SaveConfig()
	local config = {
		Armed = C.Armed,
		AnimId = C.AnimId,
		Speed = C.Speed,
		UseCustomId = C.UseCustomId,
		CustomId = C.CustomId,
		NotificationsEnabled = C.NotificationsEnabled,
		FloatingButtonsEnabled = C.FloatingButtonsEnabled,
		FloatingButtonScale = C.FloatingButtonScale,
		antiFallEnabled = C.antiFallEnabled,
		godEnabled = C.godEnabled,
		antiFlingEnabled = C.antiFlingEnabled,
		noclipEnabled = C.noclipEnabled,
		ToggleKey = (C.ToggleKey and typeof(C.ToggleKey) == "EnumItem") and C.ToggleKey.Name or "X",
		QuickFireKey = (C.QuickFireKey and typeof(C.QuickFireKey) == "EnumItem") and C.QuickFireKey.Name or nil,
	}
	local jsonStr = HttpService:JSONEncode(config)
	pcall(function() writefile(CONFIG_FILE, jsonStr) end)
end

local function LoadConfig()
	local fileExists = false
	if type(isfile) == "function" then
		pcall(function() fileExists = isfile(CONFIG_FILE) end)
	else
		local ok, _ = pcall(function() return readfile(CONFIG_FILE) end)
		fileExists = ok
	end

	if not fileExists then
		SaveConfig()
		return false
	end

	local ok, content = pcall(function() return readfile(CONFIG_FILE) end)
	if ok and content and content ~= "" then
		local decodeOk, config = pcall(function() return HttpService:JSONDecode(content) end)
		if decodeOk and type(config) == "table" then
			C.Armed                = config.Armed ~= false
			C.AnimId               = config.AnimId or "133566007754001"
			C.Speed                = tonumber(config.Speed) or 16
			C.UseCustomId          = config.UseCustomId or false
			C.CustomId             = config.CustomId or ""
			C.NotificationsEnabled = config.NotificationsEnabled ~= false
			C.FloatingButtonsEnabled = config.FloatingButtonsEnabled ~= false
			C.antiFallEnabled      = config.antiFallEnabled ~= false
			C.godEnabled           = config.godEnabled ~= false
			C.antiFlingEnabled     = config.antiFlingEnabled ~= false
			C.noclipEnabled        = config.noclipEnabled ~= false
			C.FloatingButtonScale  = math.clamp(tonumber(config.FloatingButtonScale) or 0.75, 0.5, 3.0)

			if config.ToggleKey then
				pcall(function() C.ToggleKey = Enum.KeyCode[config.ToggleKey] end)
			end
			if config.QuickFireKey then
				pcall(function() C.QuickFireKey = Enum.KeyCode[config.QuickFireKey] end)
			end
			return true
		end
	end

	SaveConfig()
	return false
end

local ConfigLoaded = LoadConfig()

local function GetPresetNameFromId(id)
	for name, presetId in pairs(PresetAnimations) do
		if presetId == id then return name end
	end
	return "Dropkick"
end

-- ============================================================================
-- ANIMATION ID RESOLUTION (verbatim dari file lu)
-- ============================================================================
local function ResolveAnimationId(rawId)
	if not rawId or type(rawId) ~= "string" or rawId == "" or rawId:match("^%s*$") then return nil end
	local numStr = rawId:match("%d+")
	if not numStr then return nil end

	local numId = tonumber(numStr)

	local ok, info = pcall(function() return MarketplaceService:GetProductInfo(numId) end)
	if ok and info then
		if info.AssetTypeId ~= 24 and info.AssetTypeId ~= 61 then
			return nil
		end
	end

	local getOk, objects = pcall(function() return game:GetObjects("rbxassetid://" .. numStr) end)
	if getOk and type(objects) == "table" then
		for _, obj in pairs(objects) do
			if typeof(obj) == "Instance" then
				if obj:IsA("Animation") then return obj.AnimationId end
				local childAnim = obj:FindFirstChildWhichIsA("Animation", true)
				if childAnim then return childAnim.AnimationId end
			end
		end
	end

	return "rbxassetid://" .. numStr
end

-- ============================================================================
-- GUI: TOGGLE BUTTON (selalu keliatan)
-- ============================================================================
local toggleBtn = pxButton(gui, "PK", UDim2.new(0, 46, 0, 46), PAL.accent, PAL.bg)
toggleBtn.Position = UDim2.new(0, 40, 0, 40)
toggleBtn.TextSize = 18

-- ============================================================================
-- GUI: MAIN PANEL
-- ============================================================================
local mainFrame = px("Frame", {
	Size = UDim2.new(0, 380, 0, 480),
	Position = UDim2.new(0, 40, 0, 96),
	BackgroundColor3 = PAL.bg,
	BorderSizePixel = 0,
	Parent = gui,
})
px("UIStroke", { Color = PAL.border, Thickness = 3, Parent = mainFrame })

-- Header
local header = px("Frame", {
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = PAL.accent,
	BorderSizePixel = 0,
	Parent = mainFrame,
})

local title = pxLabel(header, "PIXEL KICK", UDim2.new(0, 140, 1, 0), PAL.bg, 18)
title.Position = UDim2.new(0, 12, 0, 0)

local status = pxLabel(header, "IDLE", UDim2.new(0, 70, 1, 0), PAL.bg, 14)
status.Position = UDim2.new(1, -110, 0, 0)
status.TextXAlignment = Enum.TextXAlignment.Right

local hideBtn = pxButton(header, "-", UDim2.new(0, 30, 0, 30), PAL.bg, PAL.accent)
hideBtn.Position = UDim2.new(1, -38, 0, 7)
hideBtn.TextSize = 18

-- Tab bar
local tabBar = px("Frame", {
	Size = UDim2.new(1, 0, 0, 36),
	BackgroundColor3 = PAL.panel,
	BorderSizePixel = 0,
	Parent = mainFrame,
})
tabBar.Position = UDim2.new(0, 0, 0, 44)

local tabButtons = {}
local tabNames = { "FLING", "PROTECT", "CONFIG" }
for i, name in ipairs(tabNames) do
	local b = pxButton(tabBar, name, UDim2.new(0, 120, 0, 30), PAL.panel2, PAL.text)
	b.Position = UDim2.new(0, (i - 1) * 124 + 4, 0, 3)
	tabButtons[name] = b
end

-- Content
local content = px("Frame", {
	Size = UDim2.new(1, -16, 1, -96),
	Position = UDim2.new(0, 8, 0, 88),
	BackgroundColor3 = PAL.panel,
	BorderSizePixel = 0,
	Parent = mainFrame,
})

local function makePage()
	local p = px("Frame", {
		Size = UDim2.new(1, -16, 1, -16),
		Position = UDim2.new(0, 8, 0, 8),
		BackgroundTransparency = 1,
		Parent = content,
	})
	px("UIListLayout", { Padding = UDim2.new(0, 0, 0, 8), Parent = p })
	return p
end

local flingPage   = makePage()
local protectPage = makePage()
local configPage  = makePage()

local pages = { FLING = flingPage, PROTECT = protectPage, CONFIG = configPage }

local function setTab(name)
	for n, p in pairs(pages) do
		p.Visible = (n == name)
	end
	for n, b in pairs(tabButtons) do
		if n == name then
			b.BackgroundColor3 = PAL.accent
			b.TextColor3 = PAL.bg
		else
			b.BackgroundColor3 = PAL.panel2
			b.TextColor3 = PAL.text
		end
	end
end

-- ============================================================================
-- FLING PAGE
-- ============================================================================
pxToggle(flingPage, "Enable Emote Fling", C.Armed, function(v)
	C.Armed = v
	SaveConfig()
end)

local presetBtn = pxButton(flingPage, "Preset: " .. GetPresetNameFromId(C.AnimId), UDim2.new(1, -8, 0, 38), PAL.panel2, PAL.accent)

local presetList = px("Frame", {
	Size = UDim2.new(1, -8, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = PAL.bg,
	BorderSizePixel = 0,
	Visible = false,
	Parent = flingPage,
})
px("UIListLayout", { Padding = UDim2.new(0, 0, 0, 4), Parent = presetList })
px("UIStroke", { Color = PAL.border, Thickness = 2, Parent = presetList })

for _, name in ipairs(PresetNames) do
	local pb = pxButton(presetList, name, UDim2.new(1, -8, 0, 32), PAL.panel2, PAL.text)
	pb.MouseButton1Click:Connect(function()
		C.AnimId = PresetAnimations[name]
		presetBtn.Text = "Preset: " .. name
		presetList.Visible = false
		SaveConfig()
	end)
end

presetBtn.MouseButton1Click:Connect(function()
	presetList.Visible = not presetList.Visible
end)

pxToggle(flingPage, "Use Custom Animation ID", C.UseCustomId, function(v)
	C.UseCustomId = v
	idBox.Visible = v
	SaveConfig()
end)

local idBox = px("TextBox", {
	Size = UDim2.new(1, -8, 0, 38),
	BackgroundColor3 = PAL.bg,
	BorderSizePixel = 0,
	Text = C.CustomId,
	PlaceholderText = "Enter Asset ID...",
	Font = FONT,
	TextSize = 14,
	TextColor3 = PAL.text,
	Visible = C.UseCustomId,
	Parent = flingPage,
})
px("UIStroke", { Color = PAL.border, Thickness = 2, Parent = idBox })
idBox.FocusLost:Connect(function()
	C.CustomId = idBox.Text
	SaveConfig()
end)

makeSlider(flingPage, "Walk Speed", 0, 100, C.Speed, function(v)
	C.Speed = v
	SaveConfig()
end)

pxToggle(flingPage, "Turbo Fling", ModuleState.TurboFlingActive, function(v)
	ModuleState.TurboFlingActive = v
end)

local execBtn = pxButton(flingPage, "EXECUTE / STOP FLING", UDim2.new(1, -8, 0, 46), PAL.accent, PAL.bg)
execBtn.TextSize = 16

-- ============================================================================
-- PROTECT PAGE
-- ============================================================================
pxToggle(protectPage, "Anti Fall", C.antiFallEnabled, function(v)
	C.antiFallEnabled = v
	SaveConfig()
end)

pxToggle(protectPage, "God Mode", C.godEnabled, function(v)
	C.godEnabled = v
	SaveConfig()
end)

pxToggle(protectPage, "Anti Fling", C.antiFlingEnabled, function(v)
	C.antiFlingEnabled = v
	SaveConfig()
end)

pxToggle(protectPage, "Noclip", C.noclipEnabled, function(v)
	C.noclipEnabled = v
	SaveConfig()
end)

-- ============================================================================
-- CONFIG PAGE
-- ============================================================================
pxToggle(configPage, "Notifications", C.NotificationsEnabled, function(v)
	C.NotificationsEnabled = v
	SaveConfig()
end)

pxToggle(configPage, "Floating Buttons", C.FloatingButtonsEnabled, function(v)
	C.FloatingButtonsEnabled = v
	refreshVisibility()
	SaveConfig()
end)

local keyInfo = pxLabel(configPage, "Toggle Key: " .. C.ToggleKey.Name .. "   |   Quick Fire: " .. (C.QuickFireKey and C.QuickFireKey.Name or "-"), UDim2.new(1, -8, 0, 38), PAL.dim, 13)

-- ============================================================================
-- FLOATING BUTTONS (preset quick fire)
-- ============================================================================
local floatContainer = px("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 120),
	Size = UDim2.new(0, 180, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	Parent = gui,
})
px("UIListLayout", { Padding = UDim2.new(0, 0, 0, 6), Parent = floatContainer })

for _, name in ipairs(PresetNames) do
	local b = pxButton(floatContainer, name, UDim2.new(1, 0, 0, 36), PAL.panel2, PAL.text)
	b.MouseButton1Click:Connect(function()
		C.AnimId = PresetAnimations[name]
		presetBtn.Text = "Preset: " .. name
		FireEmoteFling()
	end)
end

-- ============================================================================
-- VISIBILITY (hide / tampil)
-- ============================================================================
function refreshVisibility()
	mainFrame.Visible = C.PanelVisible
	floatContainer.Visible = C.PanelVisible and C.FloatingButtonsEnabled
end

toggleBtn.MouseButton1Click:Connect(function()
	C.PanelVisible = not C.PanelVisible
	refreshVisibility()
end)

hideBtn.MouseButton1Click:Connect(function()
	C.PanelVisible = false
	refreshVisibility()
end)

-- ============================================================================
-- ENGINE (verbatim dari file lu)
-- ============================================================================
local EmoteFlingTrack = nil
local lastFireTime = 0
local FIRE_COOLDOWN = 1

local function setStatus(active)
	if active then
		status.Text = "ACTIVE"
		status.TextColor3 = PAL.good
	else
		status.Text = "IDLE"
		status.TextColor3 = PAL.bg
	end
end

local function EmoteFlingCleanup()
	C.Active = false
	ModuleState.EmoteFlingActive = false
	setStatus(false)

	if EmoteFlingTrack then
		pcall(function() EmoteFlingTrack:Stop() end)
		EmoteFlingTrack = nil
	end

	local char = LocalPlayer.Character
	if char then
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.Velocity = Vector3.zero
			hrp.RotVelocity = Vector3.zero
		end
	end
end

local function FireEmoteFling()
	local now = tick()
	if now - lastFireTime < FIRE_COOLDOWN then return end
	lastFireTime = now

	if C.Resolving then
		Notify({ Title = "Emote Fling", Content = "Please wait, resolving animation...", Duration = 2 })
		return
	end

	if C.Active then
		C.Active = false
		ModuleState.EmoteFlingActive = false
		setStatus(false)
		if EmoteFlingTrack then
			pcall(function() EmoteFlingTrack:Stop() end)
		end
		Notify({ Title = "Emote Fling", Content = "Fling stopped.", Duration = 2 })
		return
	end

	if not C.Armed then
		Notify({ Title = "Emote Fling", Content = "Fling is not armed. Enable it first.", Duration = 2 })
		return
	end

	local targetId = C.UseCustomId and C.CustomId or C.AnimId
	if type(targetId) ~= "string" or targetId == "" or targetId:match("^%s*$") then
		Notify({ Title = "Emote Fling", Content = "No valid Animation ID set.", Duration = 2 })
		return
	end

	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildWhichIsA("Humanoid")

	if not (hrp and hum) then
		Notify({ Title = "Emote Fling", Content = "Character not found.", Duration = 2 })
		return
	end

	C.Resolving = true
	Notify({ Title = "Emote Fling", Content = "Resolving animation...", Duration = 1.5 })

	task.spawn(function()
		local finalAnimId = ResolveAnimationId(targetId)
		C.Resolving = false

		if not finalAnimId then
			Notify({ Title = "Emote Fling", Content = "Invalid ID! Ensure it's an Animation or Emote.", Duration = 3 })
			return
		end

		char = LocalPlayer.Character
		hrp = char and char:FindFirstChild("HumanoidRootPart")
		hum = char and char:FindFirstChildWhichIsA("Humanoid")
		if not (hrp and hum) then return end

		local anim = Instance.new("Animation")
		anim.AnimationId = finalAnimId

		local trackOk, track = pcall(function() return hum:LoadAnimation(anim) end)
		if not trackOk or not track then
			Notify({ Title = "Emote Fling", Content = "Failed to load animation track.", Duration = 2 })
			return
		end

		C.Active = true
		ModuleState.EmoteFlingActive = true
		EmoteFlingTrack = track
		setStatus(true)

		local animStopped = false
		local trackStoppedConn
		trackStoppedConn = track.Stopped:Once(function()
			animStopped = true
			if trackStoppedConn then pcall(function() trackStoppedConn:Disconnect() end) end
		end)

		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
		track:Play()

		Notify({ Title = "Emote Fling", Content = "Active! Press keybind or execute again to STOP.", Duration = 2 })

		local timeout = tick() + 300

		RegisterConnection("flingLoop", RunService.Heartbeat:Connect(function()
			if not C.Active or animStopped or tick() > timeout then
				C.Active = false
				ModuleState.EmoteFlingActive = false
				setStatus(false)
				return
			end

			local ch = LocalPlayer.Character
			local h = ch and ch:FindFirstChild("HumanoidRootPart")
			if not h then return end

			local mult = ModuleState.TurboFlingActive and 2 or 1
			h.AssemblyLinearVelocity = h.CFrame.LookVector * (C.Speed * 8 * mult) + Vector3.new(0, 20, 0)
		end))

		track.Stopped:Once(function()
			C.Active = false
			ModuleState.EmoteFlingActive = false
			setStatus(false)
		end)
	end)
end

execBtn.MouseButton1Click:Connect(FireEmoteFling)

-- ============================================================================
-- PROTECT LOOP
-- ============================================================================
RegisterConnection("protect", RunService.Heartbeat:Connect(function()
	local char = LocalPlayer.Character
	if not char then return end

	local hum = char:FindFirstChildWhichIsA("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")

	if C.antiFallEnabled and hrp then
		local v = hrp.AssemblyLinearVelocity
		if v.Y < -80 then
			hrp.AssemblyLinearVelocity = Vector3.new(v.X, -80, v.Z)
		end
	end

	if C.godEnabled and hum then
		if hum.Health < hum.MaxHealth then
			hum.Health = hum.MaxHealth
		end
	end

	if C.antiFlingEnabled and hrp then
		local v = hrp.AssemblyLinearVelocity
		if v.Magnitude > 200 then
			hrp.AssemblyLinearVelocity = v.Unit * 200
		end
	end

	if C.noclipEnabled then
		for _, part in pairs(char:GetChildren()) do
			if part:IsA("BasePart") then
				part.CanCollide = false
			end
		end
	end
end))

-- ============================================================================
-- KEYBINDS
-- ============================================================================
RegisterConnection("keys", UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == C.ToggleKey then
		FireEmoteFling()
	elseif input.KeyCode == C.QuickFireKey then
		C.Armed = true
		FireEmoteFling()
	end
end))

-- ============================================================================
-- INIT
-- ============================================================================
setTab("FLING")
refreshVisibility()
setStatus(false)

_G.PixelKick_GlobalCleanup = function()
	for name in pairs(EventConnections) do
		DisconnectConnection(name)
	end
	EmoteFlingCleanup()
	if gui then
		gui:Destroy()
	end
	end
end

Notify({ Title = "Pixel Kick", Content = "Panel loaded. Press " .. C.ToggleKey.Name .. " to fire the fling.", Duration = 3 })