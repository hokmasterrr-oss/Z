-- ============================================================================
-- EMOTE KICK CLEAN v4 (FLING TARGET + UI RAPI + BISA DIHIDE + NO BLACK BOX)
-- ============================================================================
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

-- Bersihkan GUI lama biar tidak numpuk / kotak hitam
local CoreGui = game:GetService("CoreGui")
local PlayerGui = LP:WaitForChild("PlayerGui")
for _, name in ipairs({"MP35", "PixelKickPanel", "PK_Notif", "VaporLens", "EmoteFlingUI"}) do
	local g1 = CoreGui:FindFirstChild(name)
	if g1 then g1:Destroy() end
	local g2 = PlayerGui:FindFirstChild(name)
	if g2 then g2:Destroy() end
end
if _G.PixelKick_GlobalCleanup then pcall(_G.PixelKick_GlobalCleanup) end
if _G.EmoteFling_GlobalCleanup then pcall(_G.EmoteFling_GlobalCleanup) end

local C = {
	Armed = false,
	AnimId = "133566007754001", -- Dropkick
	Speed = 16,
	AutoKick = false,
	God = true,
	AntiFling = true,
	NoClip = false,
	ShowKickBtn = true,
	PanelOpen = true,
}

local FONT = Enum.Font.GothamBold
local PAL = {
	bg = Color3.fromRGB(16, 18, 30),
	panel = Color3.fromRGB(24, 27, 44),
	card = Color3.fromRGB(36, 40, 64),
	border = Color3.fromRGB(90, 100, 140),
	accent = Color3.fromRGB(255, 210, 40),
	good = Color3.fromRGB(0, 220, 120),
	bad = Color3.fromRGB(255, 65, 85),
	text = Color3.fromRGB(240, 242, 255),
	dim = Color3.fromRGB(160, 166, 195),
}

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local gui = mk("ScreenGui", {
	Name = "PixelKickPanel",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
})
local okp = pcall(function() gui.Parent = CoreGui end)
if not okp or not gui.Parent then gui.Parent = PlayerGui end

-- PANEL UTAMA
local panel = mk("Frame", {
	Size = UDim2.new(0, 270, 0, 370),
	Position = UDim2.new(0, 16, 0, 70),
	BackgroundColor3 = PAL.panel,
	BorderSizePixel = 0,
	Visible = true,
}, gui)
mk("UIStroke", {Color = PAL.accent, Thickness = 1.5}, panel)
mk("UICorner", {CornerRadius = UDim.new(0, 8)}, panel)

-- HEADER
local header = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundColor3 = PAL.accent,
	BorderSizePixel = 0,
}, panel)
mk("UICorner", {CornerRadius = UDim.new(0, 8)}, header)

local title = mk("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 12, 0, 0),
	Size = UDim2.new(1, -90, 1, 0),
	Font = FONT,
	TextSize = 14,
	TextColor3 = PAL.bg,
	Text = "EMOTE KICK",
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local hideBtn = mk("TextButton", {
	Size = UDim2.new(0, 34, 0, 26),
	Position = UDim2.new(1, -42, 0, 6),
	BackgroundColor3 = PAL.bg,
	Text = "—",
	Font = FONT,
	TextSize = 16,
	TextColor3 = PAL.accent,
	BorderSizePixel = 0,
}, header)
mk("UICorner", {CornerRadius = UDim.new(0, 4)}, hideBtn)

-- SCROLL LIST (RAPI)
local scroll = mk("ScrollingFrame", {
	Position = UDim2.new(0, 8, 0, 44),
	Size = UDim2.new(1, -16, 1, -52),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = PAL.accent,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
}, panel)

local layout = mk("UIListLayout", {
	Padding = UDim.new(0, 6), -- WAJIB UDim, bukan UDim2
	SortOrder = Enum.SortOrder.LayoutOrder,
}, scroll)

-- FUNGSI BUAT BARIS TOGGLE RAPI
local function addToggle(text, default, callback)
	local btn = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = PAL.card,
		Text = "",
		AutoButtonColor = true,
		BorderSizePixel = 0,
	}, scroll)
	mk("UICorner", {CornerRadius = UDim.new(0, 6)}, btn)

	local lbl = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -54, 1, 0),
		Font = FONT,
		TextSize = 13,
		TextColor3 = PAL.text,
		Text = text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = false,
	}, btn)

	local box = mk("Frame", {
		Size = UDim2.new(0, 22, 0, 22),
		Position = UDim2.new(1, -32, 0.5, -11),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
	}, btn)
	mk("UIStroke", {Color = PAL.border, Thickness = 1.5}, box)
	mk("UICorner", {CornerRadius = UDim.new(0, 4)}, box)

	local fill = mk("Frame", {
		Size = UDim2.new(1, -6, 1, -6),
		Position = UDim2.new(0, 3, 0, 3),
		BackgroundColor3 = PAL.good,
		BorderSizePixel = 0,
		Visible = default,
	}, box)
	mk("UICorner", {CornerRadius = UDim.new(0, 3)}, fill)

	local state = default
	btn.Activated:Connect(function()
		state = not state
		fill.Visible = state
		callback(state)
	end)
	return btn
end

-- FUNGSI TOMBOL BIASA
local function addButton(text, bgColor, textColor, callback)
	local btn = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = bgColor,
		Text = text,
		Font = FONT,
		TextSize = 14,
		TextColor3 = textColor,
		BorderSizePixel = 0,
		TextScaled = false,
	}, scroll)
	mk("UICorner", {CornerRadius = UDim.new(0, 6)}, btn)
	btn.Activated:Connect(callback)
	return btn
end

-- FUNGSI KICK (LOGIKA YANG UDAH BISA FLING ORANG)
local function getChar()
	local c = LP.Character
	if not c then return end
	local hum = c:FindFirstChildOfClass("Humanoid")
	local root = c:FindFirstChild("HumanoidRootPart")
	if hum and root then return c, hum, root end
end

local lastSafeCF = nil

local function getNearest(maxDist)
	local _, _, root = getChar()
	if not root then return end
	local best, bestP = maxDist or 30, nil
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and p.Character then
			local pr = p.Character:FindFirstChild("HumanoidRootPart")
			if pr then
				local d = (pr.Position - root.Position).Magnitude
				if d < best then best, bestP = d, p end
			end
		end
	end
	return bestP
end

local function playEmote(id)
	local _, hum = getChar()
	if not hum then return end
	local anim = hum.Parent:FindFirstChild("PK_Anim") or Instance.new("Animation", hum.Parent)
	anim.Name = "PK_Anim"
	anim.AnimationId = "rbxassetid://" .. tostring(id)
	local track
	pcall(function() track = hum:LoadAnimation(anim) end)
	if track then
		track.Priority = Enum.AnimationPriority.Action4
		track:Play(0.1)
	end
end

local lastKick = 0
local function doKick()
	if tick() - lastKick < 0.8 then return end
	local char, hum, root = getChar()
	if not char or not root then return end
	lastKick = tick()
	lastSafeCF = root.CFrame

	playEmote(C.AnimId)

	local target = getNearest(30)
	if target and target.Character then
		local tr = target.Character:FindFirstChild("HumanoidRootPart")
		if tr then
			local dir = tr.Position - root.Position
			if dir.Magnitude > 0 then
				root.AssemblyLinearVelocity = dir.Unit * (C.Speed * 12)
				task.delay(0.15, function()
					local _, _, r2 = getChar()
					if r2 then
						r2.AssemblyLinearVelocity = Vector3.new(dir.X * 16, -2, dir.Z * 16)
						if lastSafeCF then r2.CFrame = lastSafeCF end
					end
				end)
			end
		end
	end
end

-- ISI MENU
addButton("KICK NOW (FLING TARGET)", PAL.accent, PAL.bg, doKick)

addToggle("AUTO KICK (RADIUS 25)", C.AutoKick, function(v) C.AutoKick = v end)
addToggle("GOD MODE (ANTI MATI)", C.God, function(v) C.God = v end)
addToggle("ANTI-FLING (AMAN DIRI)", C.AntiFling, function(v) C.AntiFling = v end)
addToggle("NOCLIP", C.NoClip, function(v) C.NoClip = v end)
addToggle("FLOATING KICK BUTTON", C.ShowKickBtn, function(v)
	C.ShowKickBtn = v
	kickFloat.Visible = v
end)

addButton("HIDE PANEL (SIMPAN KE TOMBOL K)", PAL.card, PAL.text, function()
	panel.Visible = false
	kBtn.Visible = true
end)

-- TOMBOL FLOATING KICK (DI LAYAR)
local kickFloat = mk("TextButton", {
	Size = UDim2.new(0, 68, 0, 52),
	Position = UDim2.new(1, -86, 0.55, 0),
	BackgroundColor3 = PAL.bad,
	Text = "KICK",
	Font = FONT,
	TextSize = 13,
	TextColor3 = PAL.text,
	BorderSizePixel = 0,
	Visible = true,
}, gui)
mk("UIStroke", {Color = PAL.accent, Thickness = 2}, kickFloat)
mk("UICorner", {CornerRadius = UDim.new(0, 10)}, kickFloat)
kickFloat.Activated:Connect(doKick)

-- TOMBOL KECIL "K" BUAT BUKA PANEL LAGI
local kBtn = mk("TextButton", {
	Size = UDim2.new(0, 38, 0, 38),
	Position = UDim2.new(0, 16, 0, 70),
	BackgroundColor3 = PAL.accent,
	Text = "K",
	Font = FONT,
	TextSize = 16,
	TextColor3 = PAL.bg,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
mk("UICorner", {CornerRadius = UDim.new(0, 8)}, kBtn)
kBtn.Activated:Connect(function()
	panel.Visible = true
	kBtn.Visible = false
end)

-- DRAG PANEL & TOMBOL KICK
local function makeDrag(handle, target)
	local drag, start, pos
	handle.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			drag = true
			start = inp.Position
			pos = target.Position
		end
	end)
	UIS.InputChanged:Connect(function(inp)
		if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			local d = inp.Position - start
			target.Position = UDim2.new(pos.X.Scale, pos.X.Offset + d.X, pos.Y.Scale, pos.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			drag = false
		end
	end)
end
makeDrag(header, panel)
makeDrag(kickFloat, kickFloat)
makeDrag(kBtn, kBtn)

-- LOOP MOD (GOD / ANTI FLING / NOCLIP)
RunService.Heartbeat:Connect(function()
	local char, hum, root = getChar()
	if not char or not hum or not root then return end

	if C.God and hum.Health < hum.MaxHealth then
		hum.Health = hum.MaxHealth
	end

	if C.AntiFling then
		local v = root.AssemblyLinearVelocity
		if v.Magnitude > 400 or root.AssemblyAngularVelocity.Magnitude > 150 then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			if lastSafeCF then root.CFrame = lastSafeCF end
		end
	end

	if C.NoClip then
		for _, p in ipairs(char:GetDescendants()) do
			if p:IsA("BasePart") then p.CanCollide = false end
		end
	end

	if C.AutoKick then
		local t = getNearest(25)
		if t then doKick() end
	end
end)

-- CLEANUP
_G.PixelKick_GlobalCleanup = function()
	pcall(function() gui:Destroy() end)
end