-- =====================================================================
--  KICK ENGINE v2  --  STANDALONE TEST BUILD
--  by kemalgans12
--  Jalankan script ini sendiri buat ngetes. Kalau udah bener, baru digabung.
-- =====================================================================

local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local UIS                = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService        = game:GetService("HttpService")
local TweenService       = game:GetService("TweenService")

local lp  = Players.LocalPlayer
local cam = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "KICK_ENGINE_V2"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local okp = pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not okp or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end

-- ============================== STATE ==============================
local S = {
	kickArmed  = true,
	kickLoop   = false,
	kickProtect= true,
	kickMode   = 3,      -- 1=Touch  2=Target  3=Both
	kickPower  = 3,      -- 1..10
	kickSpeed  = 60,     -- 8..120
	kickRate   = 0.6,    -- detik antar kick (loop)
	kickCustom = "",
	kickPreset = 1,
}

local KICK_PRESETS = {
	{name="Dropkick", id="133566007754001"},
	{name="Trendy",   id="90717656419568"},
	{name="Tenna",    id="118139885865308"},
	{name="MMA",      id="88347541858075"},
	{name="Slap",     id="108225134235478"},
	{name="Push",     id="135890160317037"},
}
local KICK_MODES = {"Touch Fling","Target Fling","Both"}

local CONFIG_FILE = "kick_engine_v2.json"

-- ============================== HELPERS ==============================
local function getHum()
	local c = lp.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
	local c = lp.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local function isAlive(p)
	if not p or p.Parent ~= Players then return false end
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return h ~= nil and r ~= nil and h.Health > 0
end

-- FIX #1: jangan pernah resolve ke diri sendiri
local function resolveTarget(p)
	if not p or p == lp then return nil end
	local c = p.Character
	if not c then return nil end
	local r = c:FindFirstChild("HumanoidRootPart")
	local h = c:FindFirstChildOfClass("Humanoid")
	if not r or not h then return nil end
	return c, r, h
end

local function findNearest(range)
	local r = getRoot()
	if not r then return nil end
	local pos, near, best = r.Position, nil, range or 150
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= lp and isAlive(p) then
			local tr = p.Character:FindFirstChild("HumanoidRootPart")
			local d = (tr.Position - pos).Magnitude
			if d < best then near, best = p, d end
		end
	end
	return near
end

local function fmtDist(d)
	if d >= 1000 then return string.format("%.1fk", d/1000) end
	return math.floor(d) .. "m"
end

-- ============================== TOAST ==============================
local toastFrame, toastLabel
local function toast(text, col)
	if not toastFrame then
		toastFrame = Instance.new("Frame")
		toastFrame.AnchorPoint = Vector2.new(0.5, 0)
		toastFrame.Position = UDim2.new(0.5, 0, 0, 18)
		toastFrame.Size = UDim2.new(0, 260, 0, 30)
		toastFrame.BackgroundColor3 = Color3.fromRGB(16,16,24)
		toastFrame.BorderSizePixel = 0
		toastFrame.ZIndex = 50
		toastFrame.Parent = gui
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(255,214,10); st.Thickness = 2; st.Parent = toastFrame

		toastLabel = Instance.new("TextLabel")
		toastLabel.Size = UDim2.new(1,-12,1,0)
		toastLabel.Position = UDim2.new(0,6,0,0)
		toastLabel.BackgroundTransparency = 1
		toastLabel.Font = Enum.Font.GothamBold
		toastLabel.TextSize = 12
		toastLabel.TextColor3 = Color3.fromRGB(255,255,255)
		toastLabel.TextZIndex = 51
		toastLabel.ZIndex = 51
		toastLabel.Parent = toastFrame
	end
	toastLabel.Text = text
	toastLabel.TextColor3 = col or Color3.fromRGB(255,255,255)
	toastFrame.Visible = true
	task.delay(1.6, function()
		if toastFrame and toastFrame.Parent then toastFrame.Visible = false end
	end)
end

-- ============================== ANIM ==============================
local KICK = {
	track = nil, trackId = nil, trackHum = nil,
	last = {}, orig = {}, touch = {}, selfSave = nil,
}

local function currentAnimId()
	local raw = tostring(S.kickCustom or ""):gsub("%s","")
	local n = raw:match("^rbxassetid://(%d+)$") or raw:match("^(%d+)$")
	if n then return n end
	local preset = KICK_PRESETS[S.kickPreset] or KICK_PRESETS[1]
	return preset.id
end

local function validateAnim(id)
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(tonumber(id), Enum.InfoType.Asset)
	end)
	if ok and info and info.Name and info.Name ~= "" then return id, true end
	local preset = KICK_PRESETS[S.kickPreset] or KICK_PRESETS[1]
	return preset.id, false
end

local function ensureTrack()
	local h = getHum()
	if not h then return nil end
	local id = currentAnimId()
	if KICK.track and KICK.trackId == id and KICK.trackHum == h then
		return KICK.track
	end
	id = validateAnim(id)
	local ok, anim = pcall(function()
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. id
		return h:LoadAnimation(a)
	end)
	if not ok or not anim then return nil end
	KICK.track, KICK.trackId, KICK.trackHum = anim, id, h
	return anim
end

local function playKickAnim()
	local tr = ensureTrack()
	if not tr then return false end
	pcall(function()
		tr.Priority = Enum.AnimationPriority.Action4
		tr.Looped   = false
		tr.Speed    = math.clamp((S.kickSpeed or 60) / 60, 0.5, 2)
		tr:Stop(0.12)
		tr:Play(0.1)
	end)
	return true
end

-- ============================== PROTEKSI DIRI ==============================
-- FIX #2: kita gak boleh mati / kefling gara-gara kick
local function selfGuard(on)
	local h = getHum()
	if not h then return end
	if on then
		if not KICK.selfSave then KICK.selfSave = { max = h.MaxHealth } end
		pcall(function()
			h.MaxHealth = math.huge
			h.Health    = h.MaxHealth
			h:SetStateEnabled(Enum.HumanoidStateType.FallingDown,  false)
			h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,      false)
			h:SetStateEnabled(Enum.HumanoidStateType.Falling,      false)
		end)
	else
		if KICK.selfSave then
			pcall(function()
				h.MaxHealth = KICK.selfSave.max
				h:SetStateEnabled(Enum.HumanoidStateType.FallingDown,  true)
				h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,      true)
				h:SetStateEnabled(Enum.HumanoidStateType.Falling,      true)
			end)
		end
		KICK.selfSave = nil
	end
end

local function selfStabilize()
	local r = getRoot()
	if not r then return end
	local v = r.AssemblyLinearVelocity
	if v.Magnitude > 45 then
		pcall(function()
			r.AssemblyLinearVelocity = Vector3.new(v.X, math.clamp(v.Y, -25, 25), v.Z)
		end)
	end
	local av = r.AssemblyAngularVelocity
	if av and av.Magnitude > 3 then
		pcall(function() r.AssemblyAngularVelocity = Vector3.new(0, av.Y, 0) end)
	end
end

-- ============================== FLING ==============================
-- FIX #3: network owner + velocity beneran, bukan cuma anim
local function flingTarget(p)
	local c, r, h = resolveTarget(p)
	if not c then return false end
	if h.Health <= 0 then return false end

	if not KICK.orig[p] then KICK.orig[p] = { ps = h.PlatformStand } end

	pcall(function() r.Anchored = false end)
	pcall(function() r:SetNetworkOwner(lp) end)

	pcall(function()
		h.PlatformStand = true
		h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,     false)
		h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	end)
	pcall(function() h:ChangeState(Enum.HumanoidStateType.Physics) end)

	local myRoot = getRoot()
	local from   = myRoot and myRoot.Position or r.Position
	local away   = r.Position - from
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude < 0.5 then
		away = Vector3.new(math.random(-100,100)/100, 0, math.random(-100,100)/100)
	end
	away = away.Unit

	local pw  = math.clamp(S.kickPower, 1, 10)
	local vel = away * (26 + pw * 14) + Vector3.new(0, 12 + pw * 6, 0)

	pcall(function()
		r.AssemblyLinearVelocity  = vel
		r.AssemblyAngularVelocity = Vector3.new(math.random(-40,40), math.random(-70,70), math.random(-40,40))
	end)

	local att = r:FindFirstChild("KICK_ATT")
	if not att then
		att = Instance.new("Attachment"); att.Name = "KICK_ATT"; att.Parent = r
	end
	local lv = r:FindFirstChild("KICK_LV")
	if not lv then
		lv = Instance.new("LinearVelocity"); lv.Name = "KICK_LV"
		lv.Attachment0 = att
		lv.MaxForce    = math.huge
		lv.RelativeTo  = Enum.ActuatorRelativeTo.World
		lv.Parent      = r
	end
	lv.VectorVelocity = vel

	task.delay(0.35, function()
		if lv and lv.Parent then pcall(function() lv.VectorVelocity = Vector3.zero end) end
	end)
	task.delay(1.4, function()
		if lv and lv.Parent then pcall(function() lv:Destroy() end) end
		if att and att.Parent then pcall(function() att:Destroy() end) end
	end)

	KICK.last[p] = tick()
	return true
end

local function restoreTarget(p)
	local c, r, h = resolveTarget(p)
	if not c then return end
	if h then
		pcall(function()
			h.PlatformStand = (KICK.orig[p] and KICK.orig[p].ps) or false
			h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,     true)
			h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
		end)
	end
	for _, n in ipairs({"KICK_ATT","KICK_LV"}) do
		local o = r:FindFirstChild(n)
		if o then pcall(function() o:Destroy() end) end
	end
	KICK.orig[p] = nil
end

-- ============================== TOUCH FLING ==============================
-- FIX #4: fling dipisah dari anim, fire tiap sentuhan + debounce
local function touchBindTick()
	if not S.kickArmed then return end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= lp and p.Character then
			local r = p.Character:FindFirstChild("HumanoidRootPart")
			if r and not KICK.touch[r] then
				KICK.touch[r] = r.Touched:Connect(function(hit)
					if not S.kickArmed then return end
					local other = hit and hit.Parent
					if not other then return end
					local plr = Players:GetPlayerFromCharacter(other)
					if not plr or plr == lp then return end
					local last = KICK.last[plr]
					if last and (tick() - last) < 0.4 then return end
					flingTarget(plr)
					playKickAnim()
				end)
			end
		end
	end
end

Players.PlayerRemoving:Connect(function(p)
	KICK.last[p] = nil
	KICK.orig[p] = nil
	for r, conn in pairs(KICK.touch) do
		if r and (not r.Parent or r.Parent.Parent == p.Character) then
			pcall(function() conn:Disconnect() end)
			KICK.touch[r] = nil
		end
	end
end)

-- ============================== EKSEKUSI ==============================
local function kickOnce(p)
	if not p or p == lp then return false end
	if not isAlive(p) then return false end

	local did = false
	if playKickAnim() then did = true end

	local m = S.kickMode or 3
	if m == 1 then
		-- Touch Fling: anim di sini, fling ntar ditangani handler Touched
	elseif m == 2 then
		if flingTarget(p) then did = true end
	else
		if flingTarget(p) then did = true end
	end
	return did
end

local function kickNearest(range)
	local t = selectedPlayer
	if not isAlive(t) then t = findNearest(range or 150) end
	if t then return kickOnce(t), t end
	return false, nil
end

-- ============================== LOOP ==============================
task.spawn(function()
	while true do
		task.wait(0.05)
		if S.kickArmed then
			touchBindTick()
			if S.kickProtect then selfGuard(true); selfStabilize() end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.05)
		if S.kickLoop and S.kickArmed then
			local t = selectedPlayer
			if not isAlive(t) then t = findNearest(150) end
			if t then
				local last = KICK.last[t]
				if not last or (tick() - last) >= (S.kickRate or 0.6) then
					kickOnce(t)
				end
			end
		else
			task.wait(0.2)
		end
	end
end)

-- ============================== UI ==============================
local function pxFrame(size, pos, bg, strokeCol)
	local f = Instance.new("Frame")
	f.Size = size; f.Position = pos
	f.BackgroundColor3 = bg or Color3.fromRGB(20,20,28)
	f.BorderSizePixel = 0
	f.Parent = gui
	local st = Instance.new("UIStroke")
	st.Color = strokeCol or Color3.fromRGB(255,214,10)
	st.Thickness = 2; st.Parent = f
	return f
end

local function pxButton(parent, text, pos, size, col, tsize)
	local b = Instance.new("TextButton")
	b.Size = size; b.Position = pos
	b.BackgroundColor3 = col or Color3.fromRGB(38,38,52)
	b.BorderSizePixel = 0
	b.Text = text
	b.TextColor3 = Color3.fromRGB(255,255,255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = tsize or 11
	b.Parent = parent
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(72,72,96); st.Thickness = 1; st.Parent = b
	return b
end

local function makeDraggable(frame)
	local drag, start, startPos = false, nil, nil
	frame.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1
		or i.UserInputType == Enum.UserInputType.Touch then
			drag = true; start = i.Position; startPos = frame.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then drag = false end
			end)
		end
	end)
	frame.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement
		or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - start
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
			                          startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

local panel = pxFrame(UDim2.new(0,196,0,268), UDim2.new(0,24,0,140))
panel.Name = "KICK_PANEL"
makeDraggable(panel)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1,-10,0,20); title.Position = UDim2.new(0,5,0,4)
title.BackgroundTransparency = 1
title.Text = "KICK ENGINE v2"
title.TextColor3 = Color3.fromRGB(255,214,10)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local targetLabel = Instance.new("TextLabel")
targetLabel.Size = UDim2.new(1,-10,0,16); targetLabel.Position = UDim2.new(0,5,0,26)
targetLabel.BackgroundTransparency = 1
targetLabel.Text = "Target: -"
targetLabel.TextColor3 = Color3.fromRGB(150,220,150)
targetLabel.Font = Enum.Font.Gotham
targetLabel.TextSize = 11
targetLabel.TextXAlignment = Enum.TextXAlignment.Left
targetLabel.Parent = panel

local kickBtn = pxButton(panel, "KICK  [K]", UDim2.new(0,5,0,46), UDim2.new(1,-10,0,30),
                         Color3.fromRGB(200,60,60), 14)

local loopBtn = pxButton(panel, "LOOP: OFF", UDim2.new(0,5,0,82), UDim2.new(0,92,0,24))
local modeBtn = pxButton(panel, "MODE: Both", UDim2.new(0,101,0,82), UDim2.new(0,90,0,24))

local powBtn = pxButton(panel, "PWR 3", UDim2.new(0,5,0,110), UDim2.new(0,60,0,24))
local spdBtn = pxButton(panel, "SPD 60", UDim2.new(0,69,0,110), UDim2.new(0,60,0,24))
local rateBtn= pxButton(panel, "RATE .6", UDim2.new(0,133,0,110), UDim2.new(0,58,0,24))

local animBtn = pxButton(panel, "ANIM: Dropkick", UDim2.new(0,5,0,138), UDim2.new(0,92,0,24))
local custBtn = pxButton(panel, "CUSTOM ID", UDim2.new(0,101,0,138), UDim2.new(0,90,0,24))

local protBtn = pxButton(panel, "PROTECT: ON", UDim2.new(0,5,0,166), UDim2.new(0,92,0,24))
local armBtn  = pxButton(panel, "ARMED: ON", UDim2.new(0,101,0,166), UDim2.new(0,90,0,24))

local resetBtn = pxButton(panel, "RESET TARGETS", UDim2.new(0,5,0,194), UDim2.new(1,-10,0,24),
                          Color3.fromRGB(60,60,90))

local saveBtn = pxButton(panel, "SAVE CFG", UDim2.new(0,5,0,222), UDim2.new(0,92,0,24))
local loadBtn = pxButton(panel, "LOAD CFG", UDim2.new(0,101,0,222), UDim2.new(0,90,0,24))

-- custom anim ID input
local custBox = Instance.new("TextBox")
custBox.Size = UDim2.new(1,-10,0,22); custBox.Position = UDim2.new(0,5,0,240)
custBox.BackgroundColor3 = Color3.fromRGB(12,12,18)
custBox.BorderSizePixel = 0
custBox.Text = ""
custBox.PlaceholderText = "anim ID / rbxassetid://"
custBox.TextColor3 = Color3.fromRGB(255,255,255)
custBox.Font = Enum.Font.Gotham
custBox.TextSize = 11
custBox.Parent = panel
local cst = Instance.new("UIStroke")
cst.Color = Color3.fromRGB(72,72,96); cst.Thickness = 1; cst.Parent = custBox

-- ============================== UI LOGIC ==============================
local selectedPlayer = nil

local function refreshLabels()
	loopBtn.Text = "LOOP: " .. (S.kickLoop and "ON" or "OFF")
	loopBtn.BackgroundColor3 = S.kickLoop and Color3.fromRGB(60,140,80) or Color3.fromRGB(38,38,52)

	modeBtn.Text = "MODE: " .. (KICK_MODES[S.kickMode] or "Both")
	powBtn.Text  = "PWR " .. S.kickPower
	spdBtn.Text  = "SPD " .. S.kickSpeed
	rateBtn.Text = "RATE " .. string.format("%.1f", S.kickRate)

	local preset = KICK_PRESETS[S.kickPreset] or KICK_PRESETS[1]
	if S.kickCustom ~= "" then
		animBtn.Text = "ANIM: Custom"
	else
		animBtn.Text = "ANIM: " .. preset.name
	end

	protBtn.Text = "PROTECT: " .. (S.kickProtect and "ON" or "OFF")
	protBtn.BackgroundColor3 = S.kickProtect and Color3.fromRGB(60,140,80) or Color3.fromRGB(38,38,52)

	armBtn.Text = "ARMED: " .. (S.kickArmed and "ON" or "OFF")
	armBtn.BackgroundColor3 = S.kickArmed and Color3.fromRGB(60,140,80) or Color3.fromRGB(140,60,60)

	kickBtn.BackgroundColor3 = S.kickArmed and Color3.fromRGB(200,60,60) or Color3.fromRGB(70,40,40)
end

kickBtn.MouseButton1Click:Connect(function()
	local did, t = kickNearest(150)
	if did and t then
		toast("Kicked " .. t.Name, Color3.fromRGB(255,120,120))
	else
		toast("No target in range", Color3.fromRGB(255,200,100))
	end
end)

loopBtn.MouseButton1Click:Connect(function()
	S.kickLoop = not S.kickLoop
	refreshLabels()
	toast("Loop " .. (S.kickLoop and "ON" or "OFF"))
end)

modeBtn.MouseButton1Click:Connect(function()
	S.kickMode = (S.kickMode % #KICK_MODES) + 1
	refreshLabels()
	toast("Mode: " .. KICK_MODES[S.kickMode])
end)

powBtn.MouseButton1Click:Connect(function()
	S.kickPower = (S.kickPower % 10) + 1
	refreshLabels()
end)

spdBtn.MouseButton1Click:Connect(function()
	S.kickSpeed = ((S.kickSpeed - 8) % 112) + 8
	refreshLabels()
end)

rateBtn.MouseButton1Click:Connect(function()
	local steps = {0.3, 0.6, 1.0, 1.5, 2.5}
	local cur = 1
	for i, v in ipairs(steps) do if math.abs(v - S.kickRate) < 0.01 then cur = i end end
	S.kickRate = steps[(cur % #steps) + 1]
	refreshLabels()
end)

animBtn.MouseButton1Click:Connect(function()
	S.kickCustom = ""
	S.kickPreset = (S.kickPreset % #KICK_PRESETS) + 1
	KICK.track = nil
	custBox.Text = ""
	refreshLabels()
	toast("Anim: " .. KICK_PRESETS[S.kickPreset].name)
end)

custBtn.MouseButton1Click:Connect(function()
	custBox:CaptureFocus()
	toast("Ketik anim ID di box bawah")
end)

custBox.FocusLost:Connect(function()
	local t = custBox.Text:gsub("%s","")
	if t ~= "" then
		S.kickCustom = t
		KICK.track = nil
		local id = currentAnimId()
		local _, valid = validateAnim(id)
		toast(valid and ("Anim ID " .. id .. " OK") or ("ID invalid, fallback preset"),
		      valid and Color3.fromRGB(150,255,150) or Color3.fromRGB(255,200,100))
	else
		S.kickCustom = ""
		KICK.track = nil
	end
	refreshLabels()
end)

protBtn.MouseButton1Click:Connect(function()
	S.kickProtect = not S.kickProtect
	selfGuard(S.kickProtect)
	refreshLabels()
	toast("Protect " .. (S.kickProtect and "ON" or "OFF"))
end)

armBtn.MouseButton1Click:Connect(function()
	S.kickArmed = not S.kickArmed
	if not S.kickArmed then
		S.kickLoop = false
		selfGuard(false)
	end
	refreshLabels()
	toast("Armed " .. (S.kickArmed and "ON" or "OFF"))
end)

resetBtn.MouseButton1Click:Connect(function()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= lp then restoreTarget(p) end
	end
	selectedPlayer = nil
	toast("All targets restored", Color3.fromRGB(150,255,150))
end)

saveBtn.MouseButton1Click:Connect(function()
	local ok = saveConfig()
	toast(ok and "Config saved" or "Save failed",
	      ok and Color3.fromRGB(150,255,150) or Color3.fromRGB(255,150,150))
end)

loadBtn.MouseButton1Click:Connect(function()
	local ok = loadConfig()
	KICK.track = nil
	refreshLabels()
	toast(ok and "Config loaded" or "No config found",
	      ok and Color3.fromRGB(150,255,150) or Color3.fromRGB(255,200,100))
end)

-- target tracker
task.spawn(function()
	while true do
		task.wait(0.4)
		if selectedPlayer and not isAlive(selectedPlayer) then selectedPlayer = nil end
		if not selectedPlayer then
			local t = findNearest(150)
			if t then selectedPlayer = t end
		end
		if targetLabel and targetLabel.Parent then
			if selectedPlayer then
				local r = getRoot()
				local tr = selectedPlayer.Character and selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
				local d = (r and tr) and (tr.Position - r.Position).Magnitude or 0
				targetLabel.Text = "Target: " .. selectedPlayer.Name .. "  " .. fmtDist(d)
			else
				targetLabel.Text = "Target: -"
			end
		end
	end
end)

-- keyboard
UIS.InputBegan:Connect(function(i, gpe)
	if gpe then return end
	if i.KeyCode == Enum.KeyCode.K then
		local did, t = kickNearest(150)
		if did and t then toast("Kicked " .. t.Name, Color3.fromRGB(255,120,120)) end
	elseif i.KeyCode == Enum.KeyCode.L then
		S.kickLoop = not S.kickLoop
		refreshLabels()
	end
end)

-- ============================== CONFIG ==============================
function saveConfig()
	local data = {
		Armed=S.kickArmed, Loop=S.kickLoop, Protect=S.kickProtect,
		Mode=S.kickMode, Power=S.kickPower, Speed=S.kickSpeed,
		Rate=S.kickRate, Custom=S.kickCustom, Preset=S.kickPreset,
	}
	local ok, json = pcall(function() return HttpService:JSONEncode(data) end)
	if not ok or not json then return false end
	local wok = pcall(function()
		if type(writefile) == "function" then writefile(CONFIG_FILE, json) end
	end)
	return wok
end

function loadConfig()
	local rok, content = pcall(function()
		if type(readfile) == "function" then return readfile(CONFIG_FILE) end
		return nil
	end)
	if not rok or type(content) ~= "string" or content == "" then return false end
	local dok, data = pcall(function() return HttpService:JSONDecode(content) end)
	if not dok or type(data) ~= "table" then return false end

	S.kickArmed   = (data.Armed   ~= false)
	S.kickLoop    = (data.Loop    == true)
	S.kickProtect = (data.Protect ~= false)
	S.kickMode    = math.clamp(math.floor(tonumber(data.Mode)  or 3), 1, #KICK_MODES)
	S.kickPower   = math.clamp(math.floor(tonumber(data.Power) or 3), 1, 10)
	S.kickSpeed   = math.clamp(math.floor(tonumber(data.Speed) or 60), 8, 120)
	S.kickRate    = tonumber(data.Rate) or 0.6
	S.kickCustom  = (type(data.Custom) == "string") and data.Custom or ""
	S.kickPreset  = math.clamp(math.floor(tonumber(data.Preset) or 1), 1, #KICK_PRESETS)
	return true
end

loadConfig()
selfGuard(S.kickProtect)
refreshLabels()
toast("Kick Engine v2 ready  |  K = kick, L = loop", Color3.fromRGB(255,214,10))