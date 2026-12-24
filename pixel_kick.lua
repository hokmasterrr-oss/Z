-- ============================================================================
-- PIXEL KICK PANEL  v3  (lengkap, siap execute)
-- ============================================================================
if _G.PixelKick_GlobalCleanup then
	pcall(function() _G.PixelKick_GlobalCleanup() end)
end

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService      = game:GetService("HttpService")
local RunService       = game:GetService("RunService")

local LP = Players.LocalPlayer

-- ---------------------------------------------------------------- CONFIG
local C = {
	Armed = true,
	AnimId = "133566007754001",
	Speed = 16,
	ToggleKey = Enum.KeyCode.X,
	NotificationsEnabled = true,
	FloatingButtonsEnabled = true,
	antiFall = true,
	god = true,
	antiFling = true,
	noclip = true,
	PanelVisible = true,
}

local Presets = {
	{"Dropkick", "133566007754001"},
	{"Dropkicking [TRENDY]", "90717656419568"},
	{"Tenna Kick", "118139885865308"},
	{"MMA Kick", "88347541858075"},
	{"Slap", "108225134235478"},
	{"Slap2", "78221709455150"},
	{"Push", "135890160317037"},
	{"Push2", "82070755455634"},
}

local CONFIG_FILE = "pixel_kick_panel.json"

-- ---------------------------------------------------------------- STYLE
local FONT = Enum.Font.GothamBold
local PAL = {
	bg     = Color3.fromRGB(14, 14, 26),
	panel  = Color3.fromRGB(22, 22, 40),
	card   = Color3.fromRGB(34, 34, 58),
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

local function stroke(parent, col)
	px("UIStroke", {
		Color = col or PAL.border,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

local function mkLabel(parent, text, size, col, ts)
	return px("TextLabel", {
		BackgroundTransparency = 1,
		Size = size,
		Font = FONT,
		TextSize = ts or 15,
		TextColor3 = col or PAL.text,
		Text = text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
end

local function mkButton(parent, text, size, bg, col)
	local b = px("TextButton", {
		Size = size,
		BackgroundColor3 = bg or PAL.card,
		Text = text,
		Font = FONT,
		TextSize = 15,
		TextColor3 = col or PAL.text,
		BorderSizePixel = 0,
		Parent = parent,
	})
	stroke(b)
	return b
end

local function mkToggle(parent, text, default, onChange)
	local row = px("TextButton", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = PAL.card,
		BorderSizePixel = 0,
		Text = "",
		Parent = parent,
	})
	stroke(row)

	local lbl = mkLabel(row, text, UDim2.new(1, -70, 1, 0), PAL.text, 15)
	lbl.Position = UDim2.new(0, 12, 0, 0)

	local box = px("Frame", {
		Size = UDim2.new(0, 24, 0, 24),
		Position = UDim2.new(1, -36, 0.5, -12),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Parent = row,
	})
	stroke(box)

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

	row.Activated:Connect(function()
		set(not state)
	end)

	return row, set
end

local function mkSlider(parent, label, min, max, default, onChange)
	local wrap = px("Frame", {
		Size = UDim2.new(1, 0, 0, 58),
		BackgroundColor3 = PAL.card,
		BorderSizePixel = 0,
		Parent = parent,
	})
	stroke(wrap)

	local lbl = mkLabel(wrap, label, UDim2.new(1, -100, 0, 20), PAL.text, 15)
	lbl.Position = UDim2.new(0, 12, 0, 6)

	local val = mkLabel(wrap, tostring(default), UDim2.new(0, 70, 0, 20), PAL.accent, 15)
	val.Position = UDim2.new(1, -82, 0, 6)
	val.TextXAlignment = Enum.TextXAlignment.Right

	local track = px("Frame", {
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.new(0, 12, 0, 38),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Active = true,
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

	local t0 = math.clamp((default - min) / (max - min), 0, 1)
	fill.Size = UDim2.new(t0, 0, 1, 0)
	knob.Position = UDim2.new(t0, -7, 0.5, -7)

	return wrap, lbl
end

-- ---------------------------------------------------------------- GUI ROOT
local gui = px("ScreenGui", {
	Name = "PixelKickPanel",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 50,
})

do
	local ok = pcall(function() gui.Parent = game:GetService("CoreGui") end)
	if not ok or not gui.Parent then
		gui.Parent = LP:WaitForChild("PlayerGui")
	end
end

-- ---------------------------------------------------------------- NOTIFY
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
		stroke(toastFrame, PAL.accent)

		toastTitle = mkLabel(toastFrame, "", UDim2.new(1, -20, 0, 18), PAL.accent, 14)
		toastTitle.Position = UDim2.new(0, 10, 0, 6)

		toastBody = mkLabel(toastFrame, "", UDim2.new(1, -20, 0, 30), PAL.text, 14)
		toastBody.Position = UDim2.new(0, 10, 0, 26)
		toastBody.TextYAlignment = Enum.TextYAlignment.Top
		toastBody.TextWrapped = true
	end

	toastTitle.Text = string.upper(tostring(data.Title or "PIXEL KICK"))
	toastBody.Text = tostring(data.Content or "")
	toastFrame.Visible = true

	task.delay(data.Duration or 2.5, function()
		if toastFrame and toastFrame.Parent then
			toastFrame.Visible = false
		end
	end)
end

-- ---------------------------------------------------------------- SAVE / LOAD
local function SaveConfig()
	local ok, json = pcall(function()
		return HttpService:JSONEncode({
			Armed = C.Armed,
			AnimId = C.AnimId,
			Speed = C.Speed,
			ToggleKey = C.ToggleKey.Name,
			NotificationsEnabled = C.NotificationsEnabled,
			FloatingButtonsEnabled = C.FloatingButtonsEnabled,
			antiFall = C.antiFall,
			god = C.god,
			antiFling = C.antiFling,
			noclip = C.noclip,
		})
	end)
	if ok then
		pcall(function() writefile(CONFIG_FILE, json) end)
	end
end

local function LoadConfig()
	local exists = false
	if type(isfile) == "function" then
		pcall(function() exists = isfile(CONFIG_FILE) end)
	end
	if not exists then return false end

	local ok, content = pcall(function() return readfile(CONFIG_FILE) end)
	if not ok or not content or content == "" then return false end

	local decOk, cfg = pcall(function() return HttpService:JSONDecode(content) end)
	if not decOk or type(cfg) ~= "table" then return false end

	C.Armed = cfg.Armed ~= false
	C.AnimId = cfg.AnimId or C.AnimId
	C.Speed = tonumber(cfg.Speed) or C.Speed
	C.NotificationsEnabled = cfg.NotificationsEnabled ~= false
	C.FloatingButtonsEnabled = cfg.FloatingButtonsEnabled ~= false
	C.antiFall = cfg.antiFall ~= false
	C.god = cfg.god ~= false
	C.antiFling = cfg.antiFling ~= false
	C.noclip = cfg.noclip ~= false
	if cfg.ToggleKey then
		pcall(function() C.ToggleKey = Enum.KeyCode[cfg.ToggleKey] end)
	end
	return true
end

LoadConfig()

-- ---------------------------------------------------------------- LOGIC
local function getChar()
	local c = LP.Character
	if not c then return end
	local hum = c:FindFirstChildOfClass("Humanoid")
	local root = c:FindFirstChild("HumanoidRootPart")
	if hum and root then return c, hum, root end
end

local function presetName()
	for _, p in ipairs(Presets) do
		if p[2] == C.AnimId then return p[1] end
	end
	return "Custom"
end

local function playAnim(id)
	local _, hum = getChar()
	if not hum then return end
	local anim = hum.Parent:FindFirstChildOfClass("Animation")
	if not anim then
		anim = Instance.new("Animation")
		anim.Parent = hum.Parent
	end
	anim.AnimationId = "rbxassetid://" .. tostring(id)
	local track
	pcall(function() track = hum:LoadAnimation(anim) end)
	if track then
		track.Priority = Enum.AnimationPriority.Action4
		track:Play(0.12)
	end
end

local function nearestTarget()
	local _, _, root = getChar()
	if not root then return end
	local best, bestP
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and p.Character then
			local pr = p.Character:FindFirstChild("HumanoidRootPart")
			if pr then
				local d = (pr.Position - root.Position).Magnitude
				if not best or d < best then
					best, bestP = d, p
				end
			end
		end
	end
	return bestP
end

local function doKick()
	local char, _, root = getChar()
	if not char then return end
	playAnim(C.AnimId)

	local t = nearestTarget()
	if t and t.Character then
		local tr = t.Character:FindFirstChild("HumanoidRootPart")
		if tr then
			local dir = tr.Position - root.Position
			if dir.Magnitude > 0 then
				root.AssemblyLinearVelocity = dir.Unit * (C.Speed * 10)
			end
		end
	end

	Notify({ Title = "KICK", Content = presetName() .. "  |  Speed " .. C.Speed })
end

-- ---------------------------------------------------------------- PANEL
local panel = px("Frame", {
	Name = "Panel",
	Position = UDim2.new(0, 40, 0.5, -190),
	Size = UDim2.new(0, 300, 0, 380),
	BackgroundColor3 = PAL.panel,
	BorderSizePixel = 0,
	Parent = gui,
})
stroke(panel)

local header = px("Frame", {
	Size = UDim2.new(1, 0, 0, 40),
	BackgroundColor3 = PAL.bg,
	BorderSizePixel = 0,
	Parent = panel,
})
stroke(header)

local title = mkLabel(header, "PIXEL KICK", UDim2.new(1, -90, 1, 0), PAL.accent, 17)
title.Position = UDim2.new(0, 12, 0, 0)

local hideBtn = mkButton(header, "X", UDim2.new(0, 30, 0, 30), PAL.card, PAL.bad)
hideBtn.Position = UDim2.new(1, -40, 0, 5)
hideBtn.TextSize = 16

local scroll = px("ScrollingFrame", {
	Position = UDim2.new(0, 4, 0, 46),
	Size = UDim2.new(1, -8, 1, -54),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = PAL.accent,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = panel,
})

px("UIListLayout", {
	Padding = UDim2.new(0, 8, 0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = scroll,
})

local order = 0
local function nextOrder()
	order = order + 1
	return order
end

local function section(text)
	local l = mkLabel(scroll, string.upper(text), UDim2.new(1, 0, 0, 18), PAL.accent, 13)
	l.LayoutOrder = nextOrder()
	return l
end

-- KICK section
section("Kick")

local presetIdx = 1
for i, p in ipairs(Presets) do
	if p[2] == C.AnimId then
		presetIdx = i
		break
	end
end

local presetBtn = mkButton(scroll, "PRESET: " .. Presets[presetIdx][1], UDim2.new(1, 0, 0, 40), PAL.card, PAL.accent)
presetBtn.LayoutOrder = nextOrder()
presetBtn.Activated:Connect(function()
	presetIdx = (presetIdx % #Presets) + 1
	C.AnimId = Presets[presetIdx][2]
	presetBtn.Text = "PRESET: " .. Presets[presetIdx][1]
	SaveConfig()
end)

local speedLbl
mkSlider(scroll, "SPEED: " .. C.Speed, 1, 100, C.Speed, function(v)
	C.Speed = v
	if speedLbl then speedLbl.Text = "SPEED: " .. v end
	SaveConfig()
end):GetChildren()
scroll:FindFirstChildOfClass("Frame")
speedLbl = nil

-- re-grab label for speed slider (last frame added)
do
	local lastFrame = scroll:FindFirstChildOfClass("Frame")
	if lastFrame then
		speedLbl = lastFrame:FindFirstChildOfClass("TextLabel")
	end
end

local kickBtn = mkButton(scroll, "KICK NOW", UDim2.new(1, 0, 0, 44), PAL.accent, PAL.bg)
kickBtn.LayoutOrder = nextOrder()
kickBtn.Activated:Connect(doKick)

local _, setArmed = mkToggle(scroll, "AUTO KICK", C.Armed, function(v)
	C.Armed = v
	SaveConfig()
end)
scroll:GetChildren()[#scroll:GetChildren()].LayoutOrder = nextOrder()

-- MODS section
section("Mods")

local _, setAntiFall = mkToggle(scroll, "ANTI FALL", C.antiFall, function(v)
	C.antiFall = v
	SaveConfig()
end)

local _, setGod = mkToggle(scroll, "GOD MODE", C.god, function(v)
	C.god = v
	SaveConfig()
end)

local _, setAntiFling = mkToggle(scroll, "ANTI FLING", C.antiFling, function(v)
	C.antiFling = v
	SaveConfig()
end)

local _, setNoclip = mkToggle(scroll, "NOCLIP", C.noclip, function(v)
	C.noclip = v
	SaveConfig()
end)

-- UI section
section("UI")

local _, setNotif = mkToggle(scroll, "NOTIFICATIONS", C.NotificationsEnabled, function(v)
	C.NotificationsEnabled = v
	SaveConfig()
end)

local _, setFloat = mkToggle(scroll, "FLOATING BUTTON", C.FloatingButtonsEnabled, function(v)
	C.FloatingButtonsEnabled = v
	floatBtn.Visible = v and C.PanelVisible
	SaveConfig()
end)

-- fix layout order for all children
for _, child in ipairs(scroll:GetChildren()) do
	if child:IsA("Frame") or child:IsA("TextButton") or child:IsA("TextLabel") then
		if child.LayoutOrder == 0 then
			child.LayoutOrder = nextOrder()
		end
	end
end

-- ---------------------------------------------------------------- FLOAT BTN + HIDE/SHOW
local floatBtn = mkButton(gui, "KICK", UDim2.new(0, 90, 0, 42), PAL.accent, PAL.bg)
floatBtn.Position = UDim2.new(0, 30, 1, -90)
floatBtn.Activated:Connect(doKick)

local showBtn = mkButton(gui, "PK", UDim2.new(0, 46, 0, 32), PAL.card, PAL.accent)
showBtn.Position = UDim2.new(1, -58, 0, 20)
showBtn.Visible = false

local function setPanelVisible(v)
	C.PanelVisible = v
	panel.Visible = v
	floatBtn.Visible = v and C.FloatingButtonsEnabled
	showBtn.Visible = not v
end

hideBtn.Activated:Connect(function() setPanelVisible(false) end)
showBtn.Activated:Connect(function() setPanelVisible(true) end)

-- drag panel by header
do
	local dragging, dragStart, startPos
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = panel.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then
			local d = input.Position - dragStart
			panel.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + d.X,
				startPos.Y.Scale, startPos.Y.Offset + d.Y
			)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

-- ---------------------------------------------------------------- MOD LOOPS
local modConn = RunService.Heartbeat:Connect(function()
	local char, hum, root = getChar()
	if not char then return end

	if C.antiFall and hum.FloorMaterial == Enum.Material.Air then
		local v = root.AssemblyLinearVelocity
		if v.Y < -60 then
			root.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
		end
	end

	if C.god and hum.Health < hum.MaxHealth then
		hum.Health = hum.MaxHealth
	end

	if C.antiFling then
		local v = root.AssemblyLinearVelocity
		if v.Magnitude > 250 then
			root.AssemblyLinearVelocity = v.Unit * 250
		end
	end

	if C.noclip then
		for _, part in ipairs(char:GetChildren()) do
			if part:IsA("BasePart") then
				part.CanCollide = false
			end
		end
	end
end)

-- auto kick loop
task.spawn(function()
	while true do
		if C.Armed then
			local _, _, root = getChar()
			if root then
				local t = nearestTarget()
				if t and t.Character then
					local pr = t.Character:FindFirstChild("HumanoidRootPart")
					if pr and (pr.Position - root.Position).Magnitude < 30 then
						doKick()
					end
				end
			end
		end
		task.wait(0.8)
	end
end)

-- ---------------------------------------------------------------- KEY TOGGLE
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == C.ToggleKey then
		setPanelVisible(not C.PanelVisible)
	end
end)

-- ---------------------------------------------------------------- INIT
setPanelVisible(true)
Notify({ Title = "LOADED", Content = "Tekan X buat hide/show panel" })

-- ---------------------------------------------------------------- CLEANUP
_G.PixelKick_GlobalCleanup = function()
	pcall(function() modConn:Disconnect() end)
	pcall(function() gui:Destroy() end)
end