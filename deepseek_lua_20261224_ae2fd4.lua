-- ============================================================================
-- PIXEL KICK CLEAN UI (SISTEM ASLI PIXEL_KICK.LUA 100%, UI DIRAPIKAN)
-- ============================================================================
if _G.PixelKick_GlobalCleanup then
	pcall(function() _G.PixelKick_GlobalCleanup() end)
end

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService      = game:GetService("HttpService")
local RunService       = game:GetService("RunService")

local LP = Players.LocalPlayer

-- ---------------------------------------------------------------- CONFIG ASLI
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

-- ---------------------------------------------------------------- STYLE (DIRAPIKAN)
local FONT = Enum.Font.SourceSansBold
local PAL = {
	bg     = Color3.fromRGB(16, 18, 28),
	panel  = Color3.fromRGB(28, 32, 52),
	card   = Color3.fromRGB(44, 50, 80),
	border = Color3.fromRGB(120, 130, 170),
	accent = Color3.fromRGB(255, 214, 10),
	good   = Color3.fromRGB(0, 225, 130),
	bad    = Color3.fromRGB(255, 65, 85),
	text   = Color3.fromRGB(245, 245, 255),
	dim    = Color3.fromRGB(170, 175, 205),
}

local function px(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props or {}) do
		i[k] = v
	end
	if parent then i.Parent = parent end
	return i
end

local function mkLabel(parent, text, pos, size, col, ts, align)
	return px("TextLabel", {
		BackgroundTransparency = 1,
		Position = pos,
		Size = size,
		Font = FONT,
		TextSize = ts or 14,
		TextColor3 = col or PAL.text,
		Text = text,
		TextXAlignment = align or Enum.TextXAlignment.Left,
		TextScaled = false,
		Parent = parent,
	})
end

local function mkButton(parent, text, pos, size, bg, col)
	local b = px("TextButton", {
		Position = pos,
		Size = size,
		BackgroundColor3 = bg or PAL.card,
		Text = text,
		Font = FONT,
		TextSize = 14,
		TextColor3 = col or PAL.text,
		TextScaled = false,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Parent = parent,
	})
	return b
end

-- ---------------------------------------------------------------- GUI ROOT
local gui = px("ScreenGui", {
	Name = "PixelKickPanel",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
})

do
	local ok = pcall(function() gui.Parent = game:GetService("CoreGui") end)
	if not ok or not gui.Parent then
		gui.Parent = LP:WaitForChild("PlayerGui")
	end
end

-- ---------------------------------------------------------------- NOTIFY
local function Notify(data)
	if not C.NotificationsEnabled then return end
	data = data or {}
	-- Notifikasi simpel via print/konsol biar gak numpuk UI
	pcall(function()
		print("[PIXEL KICK] " .. tostring(data.Title or "") .. " - " .. tostring(data.Content or ""))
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

-- ---------------------------------------------------------------- LOGIC ASLI PIXEL_KICK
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

-- SISTEM KICK ASLI (TIDAK DIUBAH SAMA SEKALI)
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

	Notify({ Title = "KICK", Content = presetName() .. " | Speed " .. C.Speed })
end

-- ---------------------------------------------------------------- PANEL UI RAPI
local panel = px("Frame", {
	Name = "Panel",
	Position = UDim2.new(0, 12, 0, 70),
	Size = UDim2.new(0, 220, 0, 280),
	BackgroundColor3 = PAL.panel,
	BorderSizePixel = 0,
	Parent = gui,
})
px("UIStroke", { Color = PAL.accent, Thickness = 1.5 }, panel)
px("UICorner", { CornerRadius = UDim.new(0, 6) }, panel)

local header = px("Frame", {
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundColor3 = PAL.accent,
	BorderSizePixel = 0,
	Parent = panel,
})
px("UICorner", { CornerRadius = UDim.new(0, 6) }, header)

mkLabel(header, "PIXEL KICK", UDim2.new(0, 10, 0, 0), UDim2.new(1, -50, 1, 0), PAL.bg, 14)

local hideBtn = mkButton(header, "-", UDim2.new(1, -34, 0, 5), UDim2.new(0, 28, 0, 22), PAL.bg, PAL.accent)

-- Konten panel (pakai posisi Y manual biar gak berantakan)
local y = 38
local function nextY(h)
	local cy = y
	y = y + (h or 30) + 6
	return cy
end

-- Tombol KICK NOW
local kickBtn = mkButton(panel, "KICK NOW", UDim2.new(0, 8, 0, nextY(36)), UDim2.new(1, -16, 0, 36), PAL.bad, PAL.text)
kickBtn.Activated:Connect(doKick)

-- Preset Animation
local presetIdx = 1
for i, p in ipairs(Presets) do
	if p[2] == C.AnimId then presetIdx = i break end
end
local presetBtn = mkButton(panel, "ANIM: " .. Presets[presetIdx][1], UDim2.new(0, 8, 0, nextY(30)), UDim2.new(1, -16, 0, 30), PAL.card, PAL.accent)
presetBtn.Activated:Connect(function()
	presetIdx = (presetIdx % #Presets) + 1
	C.AnimId = Presets[presetIdx][2]
	presetBtn.Text = "ANIM: " .. Presets[presetIdx][1]
	SaveConfig()
end)

-- Speed - / +
local speedRowY = nextY(30)
local minusBtn = mkButton(panel, "-", UDim2.new(0, 8, 0, speedRowY), UDim2.new(0, 34, 0, 30), PAL.card, PAL.text)
local speedLbl = mkLabel(panel, "SPEED: " .. C.Speed, UDim2.new(0, 46, 0, speedRowY), UDim2.new(0, 100, 0, 30), PAL.text, 14, Enum.TextXAlignment.Center)
local plusBtn = mkButton(panel, "+", UDim2.new(0, 150, 0, speedRowY), UDim2.new(0, 34, 0, 30), PAL.card, PAL.text)

local function setSpeed(v)
	C.Speed = math.clamp(v, 1, 100)
	speedLbl.Text = "SPEED: " .. C.Speed
	SaveConfig()
end
minusBtn.Activated:Connect(function() setSpeed(C.Speed - 4) end)
plusBtn.Activated:Connect(function() setSpeed(C.Speed + 4) end)

-- Toggle Toggles
local function addToggle(text, default, cb)
	local rowY = nextY(28)
	local btn = mkButton(panel, "", UDim2.new(0, 8, 0, rowY), UDim2.new(1, -16, 0, 28), PAL.card, PAL.text)
	local lbl = mkLabel(btn, text, UDim2.new(0, 8, 0, 0), UDim2.new(1, -56, 1, 0), PAL.text, 13)
	local valLbl = mkLabel(btn, default and "ON" or "OFF", UDim2.new(1, -42, 0, 0), UDim2.new(0, 36, 1, 0), default and PAL.good or PAL.bad, 13, Enum.TextXAlignment.Right)
	local state = default
	btn.Activated:Connect(function()
		state = not state
		valLbl.Text = state and "ON" or "OFF"
		valLbl.TextColor3 = state and PAL.good or PAL.bad
		if cb then cb(state) end
	end)
	return btn
end

addToggle("AUTO KICK", C.Armed, function(v) C.Armed = v; SaveConfig() end)
addToggle("ANTI FALL", C.antiFall, function(v) C.antiFall = v; SaveConfig() end)
addToggle("GOD MODE", C.god, function(v) C.god = v; SaveConfig() end)
addToggle("ANTI FLING", C.antiFling, function(v) C.antiFling = v; SaveConfig() end)
addToggle("NOCLIP", C.noclip, function(v) C.noclip = v; SaveConfig() end)

-- Tombol HIDE ALL UI
local hideAllBtn = mkButton(panel, "HIDE ALL UI", UDim2.new(0, 8, 0, nextY(30)), UDim2.new(1, -16, 0, 30), PAL.bg, PAL.accent)

-- Update tinggi panel otomatis biar pas
panel.Size = UDim2.new(0, 220, 0, y + 4)

-- ---------------------------------------------------------------- FLOAT BTN + HIDE/SHOW
local floatBtn = mkButton(gui, "KICK", UDim2.new(1, -78, 0.45, 0), UDim2.new(0, 64, 0, 46), PAL.bad, PAL.text)
px("UIStroke", { Color = PAL.accent, Thickness = 2 }, floatBtn)
px("UICorner", { CornerRadius = UDim.new(0, 8) }, floatBtn)
floatBtn.Activated:Connect(doKick)

local showBtn = mkButton(gui, "K", UDim2.new(0, 12, 0, 70), UDim2.new(0, 34, 0, 34), PAL.accent, PAL.bg)
px("UICorner", { CornerRadius = UDim.new(0, 6) }, showBtn)
showBtn.Visible = false

local function setHiddenAll(hide)
	if hide then
		panel.Visible = false
		floatBtn.Visible = false
		showBtn.Visible = true
	else
		panel.Visible = true
		floatBtn.Visible = C.FloatingButtonsEnabled
		showBtn.Visible = false
	end
end

hideBtn.Activated:Connect(function() setHiddenAll(true) end)
hideAllBtn.Activated:Connect(function() setHiddenAll(true) end)
showBtn.Activated:Connect(function() setHiddenAll(false) end)

-- Drag panel
do
	local dragging, dragStart, startPos
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = panel.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local d = input.Position - dragStart
			panel.Position = UDim2.new(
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

-- ---------------------------------------------------------------- MOD LOOPS ASLI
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

-- AUTO KICK LOOP ASLI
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
		setHiddenAll(panel.Visible)
	end
end)

-- ---------------------------------------------------------------- INIT
setHiddenAll(false)
Notify({ Title = "LOADED", Content = "Tekan X buat hide/show UI" })

-- ---------------------------------------------------------------- CLEANUP
_G.PixelKick_GlobalCleanup = function()
	pcall(function() modConn:Disconnect() end)
	pcall(function() gui:Destroy() end)
end