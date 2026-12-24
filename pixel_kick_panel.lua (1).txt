-- ============================================================================
-- PIXEL KICK PANEL  v2  (lengkap, siap execute)
-- ============================================================================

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

-- ============================================================================
-- STYLE HELPERS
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
		TextSize = tsize or 15,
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
		TextSize = 15,
		TextColor3 = col or PAL.text,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Parent = parent,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	return b
end

local function pxSection(parent, text)
	local l = pxLabel(parent, string.upper(text), UDim2.new(1, 0, 0, 18), PAL.accent, 13)
	return l
end

local function pxToggle(parent, text, default, onChange)
	local row = px("TextButton", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Text = "",
		Parent = parent,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = row })

	local lbl = pxLabel(row, text, UDim2.new(1, -66, 1, 0), PAL.text, 15)
	lbl.Position = UDim2.new(0, 12, 0, 0)

	local box = px("Frame", {
		Size = UDim2.new(0, 24, 0, 24),
		Position = UDim2.new(1, -36, 0.5, -12),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Parent = row,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = box })

	local fill = px("Frame", {
		Size = UDim2.new(1, -8, 1, -8),
		Position = UDim2.new(0, 4, 0, 4),
		BackgroundColor3 = PAL.good,
		BorderSizePixel = 0,
		Visible = default,
		Parent = box,
	})

	local state = default
	local function set(v)
		state = v
		fill.Visible = v
		if onChange then onChange(v) end
	end

	row.Activated:Connect(function() set(not state) end)

	return row, set
end

local function makeSlider(parent, label, min, max, default, onChange)
	local wrap = px("Frame", {
		Size = UDim2.new(1, 0, 0, 58),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Parent = parent,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = wrap })

	local lbl = pxLabel(wrap, label, UDim2.new(1, -90, 0, 20), PAL.text, 15)
	lbl.Position = UDim2.new(0, 12, 0, 6)

	local val = pxLabel(wrap, tostring(default), UDim2.new(0, 70, 0, 20), PAL.accent, 15)
	val.Position = UDim2.new(1, -82, 0, 6)
	val.TextXAlignment = Enum.TextXAlignment.Right

	local track = px("Frame", {
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.new(0, 12, 0, 38),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Parent = wrap,
	})

	local fill = px("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = PAL.accent,
		BorderSizePixel = 0,
		Parent = track,
	})

	local knob = px("Frame", {
		Size = UDim2.new(0, 14, 0, 14),
		Position = UDim2.new(0, -7, 0.5, -7),
		BackgroundColor3 = PAL.text,
		BorderSizePixel = 0,
		Parent = track,
	})

	local dragging = false

	local function setFromX(x)
		local t = math.clamp(x / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor(min + (max - min) * t + 0.5)
		val.Text = tostring(v)
		fill.Size = UDim2.new(t, 0, 1, 0)
		knob.Position = UDim2.new(t, -7, 0.5, -7)
		if onChange then onChange(v) end
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X - track.AbsolutePosition.X)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			setFromX(input.Position.X - track.AbsolutePosition.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	local t0 = math.clamp((default - min) / (max - min), 0, 1)
	fill.Size = UDim2.new(t0, 0, 1, 0)
	knob.Position = UDim2.new(t0, -7, 0.5, -7)

	return wrap
end

local function makeDraggable(frame, handle)
	local dragging, start, startPos = false, nil, nil
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			start = input.Position
			startPos = frame.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local d = input.Position - start
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + d.X,
				startPos.Y.Scale, startPos.Y.Offset + d.Y
			)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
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
-- NOTIFICATION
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
			Size = UDim2.new(0, 320, 0, 60),
			BackgroundColor3 = PAL.bg,
			BorderSizePixel = 0,
			ZIndex = 200,
			Visible = false,
			Parent = gui,
		})
		px("UIStroke", { Color = PAL.accent, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = toastFrame })

		toastTitle = pxLabel(toastFrame, "", UDim2.new(1, -20, 0, 18), PAL.accent, 14)
		toastTitle.Position = UDim2.new(0, 10, 0, 6)

		toastBody = pxLabel(toastFrame, "", UDim2.new(1, -20, 0, 30), PAL.text, 14)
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
			C.Armed                  = config.Armed ~= false
			C.AnimId                 = config.AnimId or "133566007754001"
			C.Speed                  = tonumber(config.Speed) or 16
			C.UseCustomId            = config.UseCustomId or false
			C.CustomId               = config.CustomId or ""
			C.NotificationsEnabled   = config.NotificationsEnabled ~= false
			C.FloatingButtonsEnabled = config.FloatingButtonsEnabled ~= false
			C.antiFallEnabled        = config.antiFallEnabled ~= false
			C.godEnabled             = config.godEnabled ~= false
			C.antiFlingEnabled       = config.antiFlingEnabled ~= false
			C.noclipEnabled          = config.noclipEnabled ~= false
			C.FloatingButtonScale    = math.clamp(tonumber(config.FloatingButtonScale) or 0.75, 0.5, 3.0)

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
	return "Custom"
end

-- ============================================================================
-- ANIMATION ID RESOLUTION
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
-- ENGINE: EMOTE FLING
-- ============================================================================
local EmoteFlingTrack = nil

local function StopEmoteFling()
	C.Active = false
	ModuleState.EmoteFlingActive = false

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
		end
	end
end

local function FireEmoteFling()
	if C.Resolving then return end
	C.Resolving = true

	task.spawn(function()
		local ok, err = pcall(function()
			local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
			local hum = char:WaitForChild("Humanoid", 5)
			local hrp = char:WaitForChild("HumanoidRootPart", 5)
			if not hum or not hrp then error("Humanoid / HumanoidRootPart gak ketemu") end

			local rawId = (C.UseCustomId and C.CustomId ~= "") and C.CustomId or C.AnimId
			local animId = ResolveAnimationId(rawId) or ("rbxassetid://" .. tostring(rawId))

			if EmoteFlingTrack then pcall(function() EmoteFlingTrack:Stop() end) end

			local anim = Instance.new("Animation")
			anim.AnimationId = animId
			EmoteFlingTrack = hum:LoadAnimation(anim)
			EmoteFlingTrack.Priority = Enum.AnimationPriority.Action4
			EmoteFlingTrack.Looped = true
			EmoteFlingTrack:Play(0.15)

			hrp.AssemblyLinearVelocity = Vector3.new(0, C.Speed, 0)
			hrp.AssemblyAngularVelocity = Vector3.new(0, C.Speed * 2, 0)

			C.Active = true
			ModuleState.EmoteFlingActive = true

			Notify({ Title = "FIRED", Content = GetPresetNameFromId(C.AnimId) .. "  |  Speed " .. C.Speed })
		end)

		C.Resolving = false

		if not ok then
			Notify({ Title = "ERROR", Content = tostring(err) })
		end
	end)
end

-- ============================================================================
-- ENGINE: PROTEKSI
-- ============================================================================
local lastNoclipSweep = 0

RegisterConnection("Protect", RunService.Heartbeat:Connect(function()
	local char = LocalPlayer.Character
	if not char then return end

	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp then return end

	if C.godEnabled then
		if hum.Health < hum.MaxHealth then
			hum.Health = hum.MaxHealth
		end
	end

	if C.antiFlingEnabled then
		local av = hrp.AssemblyAngularVelocity
		if av.Magnitude > 150 then
			hrp.AssemblyAngularVelocity = av.Unit * 150
		end
	end

	if C.antiFallEnabled then
		local lv = hrp.AssemblyLinearVelocity
		if lv.Y < -120 then
			hrp.AssemblyLinearVelocity = Vector3.new(lv.X, -120, lv.Z)
		end
	end

	if C.noclipEnabled then
		if tick() - lastNoclipSweep > 0.5 then
			lastNoclipSweep = tick()
			for _, part in ipairs(char:GetChildren()) do
				if part:IsA("BasePart") and part.CanCollide then
					part.CanCollide = false
				end
			end
		end
	end
end))

-- ============================================================================
-- UI: MAIN PANEL
-- ============================================================================
local mainFrame = px("Frame", {
	Name = "PK_Main",
	Position = UDim2.new(0.5, -170, 0.5, -230),
	Size = UDim2.new(0, 340, 0, 460),
	BackgroundColor3 = PAL.bg,
	BorderSizePixel = 0,
	Parent = gui,
})
px("UIStroke", { Color = PAL.border, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = mainFrame })

local header = px("Frame", {
	Size = UDim2.new(1, 0, 0, 40),
	BackgroundColor3 = PAL.panel,
	BorderSizePixel = 0,
	Parent = mainFrame,
})

local titleLbl = pxLabel(header, "PIXEL KICK", UDim2.new(1, -100, 1, 0), PAL.accent, 18)
titleLbl.Position = UDim2.new(0, 12, 0, 0)

local hideBtn = pxButton(header, "HIDE", UDim2.new(0, 76, 0, 28), PAL.panel2, PAL.text)
hideBtn.Position = UDim2.new(1, -88, 0.5, -14)
hideBtn.TextSize = 14

makeDraggable(mainFrame, header)

local content = px("ScrollingFrame", {
	Position = UDim2.new(0, 0, 0, 40),
	Size = UDim2.new(1, 0, 1, -40),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = PAL.accent,
	Parent = mainFrame,
})

local list = px("UIListLayout", {
	Padding = UDim2.new(0, 0, 0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = content,
})
px("UIPadding", {
	PaddingLeft = UDim2.new(0, 10, 0, 10),
	PaddingRight = UDim2.new(0, 10, 0, 10),
	PaddingTop = UDim2.new(0, 4, 0, 4),
	PaddingBottom = UDim2.new(0, 6, 0, 6),
	Parent = content,
})

local order = 0
local function nextOrder()
	order = order + 1
	return order
end

-- STATUS
local statusBox = px("Frame", {
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundColor3 = PAL.panel2,
	BorderSizePixel = 0,
	LayoutOrder = nextOrder(),
	Parent = content,
})
px("UIStroke", { Color = PAL.border, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = statusBox })

local statusLbl = pxLabel(statusBox, "READY", UDim2.new(1, -24, 1, 0), PAL.good, 14)
statusLbl.Position = UDim2.new(0, 12, 0, 0)

-- EMOTE SECTION
pxSection(content, "Emote").LayoutOrder = nextOrder()

local presetGrid = px("Frame", {
	Size = UDim2.new(1, 0, 0, 76),
	BackgroundTransparency = 1,
	LayoutOrder = nextOrder(),
	Parent = content,
})

px("UIGridLayout", {
	CellSize = UDim2.new(0.5, -4, 0, 34),
	CellPadding = UDim2.new(0, 8, 0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = presetGrid,
})

local presetButtons = {}

local function UpdatePresetHighlight()
	for name, btn in pairs(presetButtons) do
		local selected = (not C.UseCustomId) and PresetAnimations[name] == C.AnimId
		btn.BackgroundColor3 = selected and PAL.accent or PAL.panel2
		btn.TextColor3 = selected and PAL.bg or PAL.text
	end
end

for i, name in ipairs(PresetNames) do
	local b = pxButton(presetGrid, name, UDim2.new(0.5, -4, 0, 34), PAL.panel2, PAL.text)
	b.TextSize = 13
	b.LayoutOrder = i
	b.Activated:Connect(function()
		C.AnimId = PresetAnimations[name]
		C.UseCustomId = false
		UpdatePresetHighlight()
		SaveConfig()
		Notify({ Title = "EMOTE", Content = name })
	end)
	presetButtons[name] = b
end

-- SPEED
makeSlider(content, "Speed", 5, 60, C.Speed, function(v)
	C.Speed = v
	SaveConfig()
end).LayoutOrder = nextOrder()

-- PROTEKSI
pxSection(content, "Proteksi").LayoutOrder = nextOrder()

pxToggle(content, "Anti-Fall", C.antiFallEnabled, function(v)
	C.antiFallEnabled = v
	SaveConfig()
end).LayoutOrder = nextOrder()

pxToggle(content, "God Mode", C.godEnabled, function(v)
	C.godEnabled = v
	SaveConfig()
end).LayoutOrder = nextOrder()

pxToggle(content, "Anti-Fling", C.antiFlingEnabled, function(v)
	C.antiFlingEnabled = v
	SaveConfig()
end).LayoutOrder = nextOrder()

pxToggle(content, "NoClip", C.noclipEnabled, function(v)
	C.noclipEnabled = v
	SaveConfig()
end).LayoutOrder = nextOrder()

-- UI
pxSection(content, "Tampilan").LayoutOrder = nextOrder()

pxToggle(content, "Notifikasi", C.NotificationsEnabled, function(v)
	C.NotificationsEnabled = v
	SaveConfig()
end).LayoutOrder = nextOrder()

local setFloatingVisible

pxToggle(content, "Tombol Melayang", C.FloatingButtonsEnabled, function(v)
	C.FloatingButtonsEnabled = v
	if setFloatingVisible then setFloatingVisible() end
	SaveConfig()
end).LayoutOrder = nextOrder()

-- FIRE
local fireBtn = pxButton(content, "FIRE EMOTE", UDim2.new(1, 0, 0, 46), PAL.accent, PAL.bg)
fireBtn.TextSize = 18
fireBtn.LayoutOrder = nextOrder()
fireBtn.Activated:Connect(FireEmoteFling)

local stopBtn = pxButton(content, "STOP", UDim2.new(1, 0, 0, 38), PAL.panel2, PAL.bad)
stopBtn.LayoutOrder = nextOrder()
stopBtn.Activated:Connect(function()
	StopEmoteFling()
	Notify({ Title = "STOPPED", Content = "Emote fling dimatiin." })
end)

-- ============================================================================
-- UI: FLOATING BUTTONS (muncul pas panel di-hide)
-- ============================================================================
local floatingFrame = px("Frame", {
	Name = "PK_Floating",
	Position = UDim2.new(0, 20, 0.5, -50),
	Size = UDim2.new(0, 130, 0, 92),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})

px("UIListLayout", {
	Padding = UDim2.new(0, 0, 0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = floatingFrame,
})

px("UIScale", { Scale = C.FloatingButtonScale, Parent = floatingFrame })

local fireFloat = pxButton(floatingFrame, "FIRE", UDim2.new(1, 0, 0, 42), PAL.accent, PAL.bg)
fireFloat.LayoutOrder = 1
fireFloat.Activated:Connect(FireEmoteFling)

local showFloat = pxButton(floatingFrame, "SHOW", UDim2.new(1, 0, 0, 42), PAL.panel2, PAL.text)
showFloat.LayoutOrder = 2

makeDraggable(floatingFrame, floatingFrame)

-- ============================================================================
-- HIDE / SHOW
-- ============================================================================
local function SetPanelVisible(v)
	C.PanelVisible = v
	mainFrame.Visible = v
	floatingFrame.Visible = (not v) and C.FloatingButtonsEnabled
end

setFloatingVisible = function()
	floatingFrame.Visible = (not C.PanelVisible) and C.FloatingButtonsEnabled
end

hideBtn.Activated:Connect(function() SetPanelVisible(false) end)
showFloat.Activated:Connect(function() SetPanelVisible(true) end)

-- ============================================================================
-- STATUS UPDATE
-- ============================================================================
local function UpdateStatus()
	if C.Active then
		statusLbl.Text = "AKTIF: " .. GetPresetNameFromId(C.AnimId) .. "  SPD " .. C.Speed
		statusLbl.TextColor3 = PAL.accent
	else
		statusLbl.Text = "SIAP: " .. GetPresetNameFromId(C.AnimId) .. "  SPD " .. C.Speed
		statusLbl.TextColor3 = PAL.good
	end
end

RegisterConnection("Status", RunService.Heartbeat:Connect(function()
	UpdateStatus()
end))

-- ============================================================================
-- KEYBOARD
-- ============================================================================
RegisterConnection("Keys", UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end

	if input.KeyCode == C.ToggleKey then
		SetPanelVisible(not C.PanelVisible)
	elseif C.QuickFireKey and input.KeyCode == C.QuickFireKey then
		FireEmoteFling()
	end
end))

-- ============================================================================
-- INIT
-- ============================================================================
UpdatePresetHighlight()
UpdateStatus()
SetPanelVisible(C.PanelVisible)

Notify({
	Title = "PIXEL KICK",
.Content = ConfigLoaded and "Config dimuat." or "Config baru dibuat.",
	Duration = 2,
})

-- ============================================================================
-- CLEANUP
-- ============================================================================
_G.PixelKick_GlobalCleanup = function()
	for _, conn in pairs(EventConnections) do
		pcall(function() conn:Disconnect() end)
	end
	EventConnections = {}

	if EmoteFlingTrack then
		pcall(function() EmoteFlingTrack:Stop() end)
		EmoteFlingTrack = nil
	end

	if gui and gui.Parent then
		gui:Destroy()
	end
end