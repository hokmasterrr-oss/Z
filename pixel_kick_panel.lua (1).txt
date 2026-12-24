-- ============================================================================
--  PIXEL KICK PANEL
--  Engine: sama persis kayak EmoteFling lu. UI: pixel style, no external lib.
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
}

local PresetAnimations = {
	["Dropkick"]              = "133566007754001",
	["Dropkicking [TRENDY]"]  = "90717656419568",
	["Tenna Kick"]            = "118139885865308",
	["MMA Kick"]              = "88347541858075",
	["Slap"]                  = "108225134235478",
	["Slap2"]                 = "78221709455150",
	["Push"]                  = "135890160317037",
	["Push2"]                 = "82070755455634",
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
local PIXEL_FONT
do
	local ok, f = pcall(function() return Enum.Font.Pixel end)
	PIXEL_FONT = ok and f or Enum.Font.Arcade
end

-- Palette terang: tanpa hitam pekat, kontras jelas buat pixel style.
local PAL = {
	bg     = Color3.fromRGB(238, 242, 252),
	panel  = Color3.fromRGB(214, 222, 240),
	panel2 = Color3.fromRGB(196, 206, 230),
	border = Color3.fromRGB(70, 74, 110),
	accent = Color3.fromRGB(255, 204, 46),
	good   = Color3.fromRGB(0, 196, 128),
	bad    = Color3.fromRGB(226, 64, 84),
	text   = Color3.fromRGB(28, 32, 60),
	dim    = Color3.fromRGB(96, 102, 134),
}

local function px(class, props)
	local i = Instance.new(class)
	for k, v in pairs(props or {}) do
		i[k] = v
	end
	return i
end

local function pxLabel(parent, text, size, col, tsize, align)
	return px("TextLabel", {
		BackgroundTransparency = 1,
		Size = size,
		Font = PIXEL_FONT,
		TextSize = tsize or 13,
		TextColor3 = col or PAL.text,
		Text = text,
		TextXAlignment = align or Enum.TextXAlignment.Left,
		Parent = parent,
	})
end

local function makeDraggable(frame, handle)
	local dragging, start, startPos = false, nil, nil
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			start = input.Position
			startPos = frame.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then
			local d = input.Position - start
			frame.Position = UDim2.new(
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
local toastFrame, toastTitle, toastBody, toastDot

local function Notify(data)
	if not C.NotificationsEnabled then return end
	data = data or {}

	if not toastFrame then
		toastFrame = px("Frame", {
			Name = "PK_Notif",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 16),
			Size = UDim2.new(0, 300, 0, 54),
			BackgroundColor3 = PAL.panel,
			BorderSizePixel = 0,
			ZIndex = 200,
			Visible = false,
			Parent = gui,
		})
		px("UIStroke", { Color = PAL.accent, Thickness = 2, Parent = toastFrame })

		toastDot = px("Frame", {
			Size = UDim2.new(0, 8, 0, 8),
			Position = UDim2.new(0, 8, 0, 8),
			BackgroundColor3 = PAL.accent,
			BorderSizePixel = 0,
			Parent = toastFrame,
		})
		toastTitle = pxLabel(toastFrame, "", UDim2.new(1, -28, 0, 16), PAL.text, 13)
		toastTitle.Position = UDim2.new(0, 22, 0, 5)

		toastBody = pxLabel(toastFrame, "", UDim2.new(1, -20, 0, 26), PAL.text, 12)
		toastBody.Position = UDim2.new(0, 10, 0, 24)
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

local function GetPresetNameFromId(id)
	for name, presetId in pairs(PresetAnimations) do
		if presetId == id then return name end
	end
	return "Dropkick"
end

local ConfigLoaded = LoadConfig()

-- ============================================================================
-- ANIMATION ID RESOLUTION (verbatim)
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
-- CLEANUP
-- ============================================================================
local EmoteFlingTrack = nil

local function EmoteFlingCleanup()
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
			hrp.Velocity = Vector3.zero
			hrp.RotVelocity = Vector3.zero
		end
	end
end

-- ============================================================================
-- FIRE EMOTE FLING (engine verbatim dari file lu)
-- ============================================================================
local lastFireTime = 0
local FIRE_COOLDOWN = 1

local function FireEmoteFling()
	local now = tick()
	if now - lastFireTime < FIRE_COOLDOWN then return end
	lastFireTime = now

	if C.Resolving then
		Notify({ Title = "Pixel Kick", Content = "Please wait, resolving animation...", Duration = 2 })
		return
	end

	if C.Active then
		C.Active = false
		return
	end

	if not C.Armed then
		Notify({ Title = "Pixel Kick", Content = "Fling is not armed. Enable it first.", Duration = 2 })
		return
	end

	local targetId = C.AnimId
	if type(targetId) ~= "string" or targetId == "" or targetId:match("^%s*$") then
		Notify({ Title = "Pixel Kick", Content = "No valid Animation ID set.", Duration = 2 })
		return
	end

	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildWhichIsA("Humanoid")

	if not (hrp and hum) then
		Notify({ Title = "Pixel Kick", Content = "Character not found.", Duration = 2 })
		return
	end

	C.Resolving = true
	Notify({ Title = "Pixel Kick", Content = "Resolving animation...", Duration = 1.5 })

	task.spawn(function()
		local finalAnimId = ResolveAnimationId(targetId)
		C.Resolving = false

		if not finalAnimId then
			Notify({ Title = "Pixel Kick", Content = "Invalid ID! Ensure it's an Animation or Emote.", Duration = 3 })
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
			Notify({ Title = "Pixel Kick", Content = "Failed to load animation track.", Duration = 2 })
			return
		end

		C.Active = true
		ModuleState.EmoteFlingActive = true
		EmoteFlingTrack = track

		local animStopped = false
		local trackStoppedConn
		trackStoppedConn = track.Stopped:Once(function()
			animStopped = true
			if trackStoppedConn then pcall(function() trackStoppedConn:Disconnect() end) end
		end)

		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
		track:Play()

		Notify({ Title = "Pixel Kick", Content = "ACTIVE! Press keybind or execute again to STOP.", Duration = 2 })

		local flip = 1
		local timeout = tick() + 300

		while C.Active and not animStopped do
			if tick() > timeout then break end

			RunService.Heartbeat:Wait()

			local c = LocalPlayer.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildWhichIsA("Humanoid")

			if r and h then
				local dir = h.MoveDirection
				flip = flip * -1
				r.AssemblyLinearVelocity = Vector3.new(100000 * flip, 0, 100000 * flip)
				r.AssemblyAngularVelocity = Vector3.new(100000 * flip, 100000 * flip, 100000 * flip)

				RunService.RenderStepped:Wait()

				if not C.Active then break end

				if dir.Magnitude > 0 then
					local spd = C.Speed
					r.AssemblyLinearVelocity = Vector3.new(dir.X * spd, -2, dir.Z * spd)
					r.Velocity = Vector3.new(dir.X * spd, -2, dir.Z * spd)
				else
					r.AssemblyLinearVelocity = Vector3.new(0, -2, 0)
					r.Velocity = Vector3.new(0, -2, 0)
				end
				r.AssemblyAngularVelocity = Vector3.zero
				r.RotVelocity = Vector3.zero
			else
				break
			end
		end

		EmoteFlingCleanup()
		Notify({ Title = "Pixel Kick", Content = "Physics restored to normal.", Duration = 2 })
	end)
end

-- ============================================================================
-- PIXEL UI COMPONENTS
-- ============================================================================
local openDropdowns = {}

local function makeSection(page, text)
	local row = px("Frame", {
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = PAL.panel,
		BorderSizePixel = 0,
		Parent = page,
	})
	px("Frame", {
		Size = UDim2.new(0, 4, 0, 14),
		Position = UDim2.new(0, 6, 0, 4),
		BackgroundColor3 = PAL.accent,
		BorderSizePixel = 0,
		Parent = row,
	})
	pxLabel(row, string.upper(text), UDim2.new(1, -22, 1, 0), PAL.text, 12)
		.Position = UDim2.new(0, 16, 0, 0)
	return row
end

local function makeToggle(page, name, value, cb)
	local row = px("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Parent = page,
	})
	pxLabel(row, name, UDim2.new(1, -52, 1, 0), PAL.text, 13)
		.Position = UDim2.new(0, 10, 0, 0)

	local box = px("Frame", {
		Size = UDim2.new(0, 18, 0, 18),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Parent = row,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, Parent = box })

	local fill = px("Frame", {
		Size = UDim2.new(0, 10, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		BackgroundColor3 = PAL.good,
		BorderSizePixel = 0,
		Visible = value,
		Parent = box,
	})

	local state = value
	local btn = px("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		Parent = row,
	})
	btn.MouseButton1Click:Connect(function()
		state = not state
		fill.Visible = state
		if cb then cb(state) end
	end)

	return {
		Set = function(v)
			state = v
			fill.Visible = v
		end,
		Raw = row,
	}
end

local function makeDropdown(page, name, options, current, cb)
	local row = px("Frame", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Parent = page,
	})
	pxLabel(row, name, UDim2.new(1, -140, 1, 0), PAL.dim, 13)
		.Position = UDim2.new(0, 10, 0, 0)

	local cur = current
	local btn = px("TextButton", {
		Size = UDim2.new(0, 128, 0, 22),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Font = PIXEL_FONT,
		TextSize = 12,
		TextColor3 = PAL.text,
		Text = cur,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 1, Parent = btn })

	local list = nil

	local function close()
		if list then
			pcall(function() list:Destroy() end)
			list = nil
			row.ZIndex = 1
		end
	end

	local function open()
		if list then close() return end
		row.ZIndex = 150

		local h = math.min(#options, 8) * 24 + 12
		list = px("Frame", {
			Size = UDim2.new(1, 0, 0, h),
			Position = UDim2.new(0, 0, 0, 34),
			BackgroundColor3 = PAL.bg,
			BorderSizePixel = 0,
			ZIndex = 151,
			Parent = row,
		})
		px("UIStroke", { Color = PAL.accent, Thickness = 2, Parent = list })
		px("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), Parent = list })
		px("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

		for i, opt in ipairs(options) do
			local isSel = (opt == cur)
			local o = px("TextButton", {
				Size = UDim2.new(1, 0, 0, 22),
				BackgroundColor3 = isSel and PAL.accent or PAL.panel,
				BorderSizePixel = 0,
				Font = PIXEL_FONT,
				TextSize = 12,
				TextColor3 = isSel and PAL.text or PAL.text,
				Text = opt,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = i,
				ZIndex = 152,
				Parent = list,
			})
			px("UIPadding", { PaddingLeft = UDim.new(0, 6), Parent = o })
			o.MouseButton1Click:Connect(function()
				cur = opt
				btn.Text = opt
				close()
				if cb then cb(opt) end
			end)
		end
	end

	btn.MouseButton1Click:Connect(open)
	table.insert(openDropdowns, close)

	return {
		Set = function(v)
			cur = v
			btn.Text = v
		end,
		Raw = row,
	}
end

local function makeSlider(page, name, min, max, inc, value, cb)
	local row = px("Frame", {
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Parent = page,
	})
	pxLabel(row, name, UDim2.new(1, -80, 0, 16), PAL.dim, 13)
		.Position = UDim2.new(0, 10, 0, 5)

	local valLbl = pxLabel(row, tostring(value), UDim2.new(0, 66, 0, 16), PAL.text, 13, Enum.TextXAlignment.Right)
		valLbl.Position = UDim2.new(1, -76, 0, 5)

	local track = px("Frame", {
		Size = UDim2.new(1, -24, 0, 8),
		Position = UDim2.new(0, 12, 0, 28),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Active = true,
		Parent = row,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 1, Parent = track })

	local fill = px("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = PAL.accent,
		BorderSizePixel = 0,
		Parent = track,
	})
	local knob = px("Frame", {
		Size = UDim2.new(0, 12, 0, 14),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		BackgroundColor3 = PAL.text,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = track,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 1, Parent = knob })

	local cur = value
	local function update(v)
		local t = (v - min) / (max - min)
		fill.Size = UDim2.new(t, 0, 1, 0)
		knob.Position = UDim2.new(t, 0, 0.5, 0)
		valLbl.Text = tostring(math.floor(v * 10) / 10)
	end
	update(cur)

	local dragging = false
	local function setFromX(x)
		local abs = track.AbsolutePosition.X
		local w = track.AbsoluteSize.X
		if w <= 0 then return end
		local t = math.clamp((x - abs) / w, 0, 1)
		local raw = min + (max - min) * t
		if inc then raw = math.floor(raw / inc + 0.5) * inc end
		raw = math.clamp(raw, min, max)
		if raw ~= cur then
			cur = raw
			update(cur)
			if cb then cb(cur) end
		end
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	return {
		Set = function(v)
			cur = v
			update(v)
		end,
		Raw = row,
	}
end

local function makeInput(page, name, placeholder, value, cb)
	local row = px("Frame", {
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Parent = page,
	})
	pxLabel(row, name, UDim2.new(1, -20, 0, 14), PAL.dim, 12)
		.Position = UDim2.new(0, 10, 0, 4)

	local tb = px("TextBox", {
		Size = UDim2.new(1, -24, 0, 22),
		Position = UDim2.new(0, 12, 0, 21),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Font = PIXEL_FONT,
		TextSize = 13,
		TextColor3 = PAL.text,
		PlaceholderColor3 = PAL.dim,
		Text = value or "",
		PlaceholderText = placeholder or "",
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	px("UIPadding", { PaddingLeft = UDim.new(0, 6), Parent = tb })
	px("UIStroke", { Color = PAL.border, Thickness = 1, Parent = tb })

	tb.FocusLost:Connect(function()
		if cb then cb(tb.Text) end
	end)

	return {
		Set = function(v) tb.Text = v end,
		Raw = row,
	}
end

local function makeButton(page, name, accent, cb)
	local row = px("TextButton", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = accent and PAL.accent or PAL.panel2,
		BorderSizePixel = 0,
		Font = PIXEL_FONT,
		TextSize = 14,
		TextColor3 = PAL.text,
		Text = name,
		Parent = page,
	})
	px("UIStroke", { Color = accent and PAL.accent or PAL.border, Thickness = 2, Parent = row })
	row.MouseButton1Click:Connect(function()
		if cb then cb() end
	end)
	return row
end

local function makeKeybind(page, name, key, cb)
	local row = px("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Parent = page,
	})
	pxLabel(row, name, UDim2.new(1, -100, 1, 0), PAL.text, 13)
		.Position = UDim2.new(0, 10, 0, 0)

	local btn = px("TextButton", {
		Size = UDim2.new(0, 80, 0, 22),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Font = PIXEL_FONT,
		TextSize = 12,
		TextColor3 = PAL.text,
		Text = key and key.Name or "NONE",
		Parent = row,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 1, Parent = btn })

	local capturing = false
	btn.MouseButton1Click:Connect(function()
		capturing = true
		btn.Text = "..."
	end)

	local conn = UserInputService.InputBegan:Connect(function(input, gp)
		if not capturing then return end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		capturing = false
		btn.Text = input.KeyCode.Name
		if cb then cb(input.KeyCode) end
	end)
	RegisterConnection("kb_" .. name, conn)

	return {
		Set = function(v) btn.Text = v and v.Name or "NONE" end,
		Raw = row,
	}
end

-- Close dropdowns when clicking anywhere else
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
	and input.UserInputType ~= Enum.UserInputType.Touch then return end
	for _, close in ipairs(openDropdowns) do
		pcall(close)
	end
end)

-- ============================================================================
-- WINDOW
-- ============================================================================
local WIN_W, WIN_H = 380, 540
local WIN_X, WIN_Y = 40, 90

-- Tanpa shadow frame hitam pekat; cukup border pixel biar bersih.
local win = px("Frame", {
	Size = UDim2.new(0, WIN_W, 0, WIN_H),
	Position = UDim2.new(0, WIN_X, 0, WIN_Y),
	BackgroundColor3 = PAL.bg,
	BorderSizePixel = 0,
	ZIndex = 1,
	Parent = gui,
})
px("UIStroke", { Color = PAL.border, Thickness = 2, Parent = win })

local titleBar = px("Frame", {
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundColor3 = PAL.accent,
	BorderSizePixel = 0,
	Parent = win,
})
pxLabel(titleBar, "PIXEL KICK", UDim2.new(1, -110, 1, 0), PAL.text, 16)
	.Position = UDim2.new(0, 10, 0, 0)

local statusLbl = pxLabel(titleBar, "IDLE", UDim2.new(0, 60, 1, 0), PAL.text, 12, Enum.TextXAlignment.Right)
	statusLbl.Position = UDim2.new(1, -100, 0, 0)

local minBtn = px("TextButton", {
	Size = UDim2.new(0, 22, 0, 22),
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.5, 0),
	BackgroundColor3 = PAL.panel2,
	BorderSizePixel = 0,
	Font = PIXEL_FONT,
	TextSize = 14,
	TextColor3 = PAL.text,
	Text = "-",
	Parent = titleBar,
})

makeDraggable(win, titleBar)

local tabBar = px("Frame", {
	Size = UDim2.new(1, 0, 0, 30),
	Position = UDim2.new(0, 0, 0, 34),
	BackgroundColor3 = PAL.panel,
	BorderSizePixel = 0,
	Parent = win,
})
px("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 2),
	Parent = tabBar,
})

local content = px("ScrollingFrame", {
	Size = UDim2.new(1, -4, 1, -68),
	Position = UDim2.new(0, 2, 0, 66),
	BackgroundColor3 = PAL.bg,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = PAL.accent,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = win,
})

local function makePage()
	local p = px("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Visible = false,
		Parent = content,
	})
	px("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = p })
	px("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		Parent = p,
	})
	return p
end

local pages, tabButtons = {}, {}
local activeTab = 1

local function selectTab(i)
	activeTab = i
	for idx, p in ipairs(pages) do
		p.Visible = (idx == i)
		if tabButtons[idx] then
			tabButtons[idx].BackgroundColor3 = (idx == i) and PAL.accent or PAL.panel2
			tabButtons[idx].TextColor3 = (idx == i) and PAL.text or PAL.dim
		end
	end
end

local function makeTab(name, idx)
	local b = px("TextButton", {
		Size = UDim2.new(1 / 3, -2, 1, 0),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Font = PIXEL_FONT,
		TextSize = 12,
		TextColor3 = PAL.dim,
		Text = string.upper(name),
		LayoutOrder = idx,
		Parent = tabBar,
	})
	b.MouseButton1Click:Connect(function() selectTab(idx) end)
	table.insert(tabButtons, b)
	return b
end

makeTab("FLING", 1)
makeTab("PROTECT", 2)
makeTab("CONFIG", 3)

pages[1] = makePage()
pages[2] = makePage()
pages[3] = makePage()

minBtn.MouseButton1Click:Connect(function()
	local hidden = content.Visible == false
	content.Visible = hidden
	tabBar.Visible = hidden
	minBtn.Text = hidden and "-" or "+"
	win.Size = hidden and UDim2.new(0, WIN_W, 0, WIN_H) or UDim2.new(0, WIN_W, 0, 34)
end)

-- ============================================================================
-- TAB 1 : FLING
-- ============================================================================
local flingPage = pages[1]

makeSection(flingPage, "Fling Settings")

local armedToggle
armedToggle = makeToggle(flingPage, "Enable Emote Fling", C.Armed, function(state)
	C.Armed = state
	if not state and C.Active then
		C.Active = false
	end
	SaveConfig()
end)

local presetDropdown
presetDropdown = makeDropdown(flingPage, "Preset Animation", PresetNames, GetPresetNameFromId(C.AnimId), function(selected)
	if C.UseCustomId then return end
	C.AnimId = PresetAnimations[selected] or "133566007754001"
	SaveConfig()
end)

local customToggle
customToggle = makeToggle(flingPage, "Use Custom Animation ID", C.UseCustomId, function(state)
	C.UseCustomId = state
	if state then
		C.AnimId = C.CustomId or ""
	else
		C.AnimId = PresetAnimations["Dropkick"] or "133566007754001"
	end
	SaveConfig()
end)

local idInput
idInput = makeInput(flingPage, "Animation ID", "Enter Asset ID...", C.CustomId, function(text)
	C.CustomId = text
	if C.UseCustomId then
		C.AnimId = text
	end
	SaveConfig()
end)

local speedSlider
speedSlider = makeSlider(flingPage, "Walk Speed", 16, 200, 1, C.Speed, function(val)
	C.Speed = val
	SaveConfig()
end)

makeButton(flingPage, "EXECUTE / STOP FLING", true, function()
	FireEmoteFling()
end)

makeKeybind(flingPage, "Fling Keybind", C.QuickFireKey, function(key)
	C.QuickFireKey = key
	SaveConfig()
end)

-- ============================================================================
-- TAB 2 : PROTECT
-- ============================================================================
local protectPage = pages[2]

makeSection(protectPage, "Self Protection")

-- ---------- ANTI-FALL ----------
local function HookAntiFall(char)
	task.spawn(function()
		local r = char:WaitForChild("HumanoidRootPart", 10)
		if r and C.antiFallEnabled then
			local hb = RunService.Heartbeat
			local rsd = RunService.RenderStepped
			local z = Vector3.zero

			DisconnectConnection("antiFallLoopConn")
			local conn = hb:Connect(function()
				if not C.antiFallEnabled or not r.Parent then
					DisconnectConnection("antiFallLoopConn")
					return
				end
				local v = r.AssemblyLinearVelocity
				r.AssemblyLinearVelocity = z
				rsd:Wait()
				r.AssemblyLinearVelocity = v
			end)
			RegisterConnection("antiFallLoopConn", conn)
		end
	end)
end

local antiFallToggle
local function OnAntiFallToggle(Value, isInitialization)
	C.antiFallEnabled = Value

	if C.antiFallEnabled then
		if game.PlaceId ~= 189707 then
			if not isInitialization then
				Notify({ Title = "Error", Content = "You are not in Natural Disasters!", Duration = 5 })
			end
			C.antiFallEnabled = false
			if antiFallToggle then pcall(function() antiFallToggle:Set(false) end) end
			SaveConfig()
			return
		end

		if LocalPlayer.Character then HookAntiFall(LocalPlayer.Character) end

		DisconnectConnection("antiFallRespawnConn")
		local connRespawn = LocalPlayer.CharacterAdded:Connect(function(char)
			if C.antiFallEnabled then HookAntiFall(char) end
		end)
		RegisterConnection("antiFallRespawnConn", connRespawn)

		if not isInitialization then
			Notify({ Title = "Anti-Fall", Content = "Enabled (NDS) - Persistent Protection", Duration = 3 })
		end
	else
		DisconnectConnection("antiFallLoopConn")
		DisconnectConnection("antiFallRespawnConn")
		if not isInitialization then
			Notify({ Title = "Anti-Fall", Content = "Disabled and Physics Normalized.", Duration = 3 })
		end
	end
	SaveConfig()
end

antiFallToggle = makeToggle(protectPage, "Anti-Fall Damage", C.antiFallEnabled, function(Value)
	OnAntiFallToggle(Value, false)
end)

-- ---------- GODMODE ----------
local function RestoreGodProperties(char)
	local hum = char and char:FindFirstChildWhichIsA("Humanoid")
	if hum then
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
			hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
			hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
			hum:SetStateEnabled(Enum.HumanoidStateType.Physics, true)
		end)
	end
end

local function ApplyGodProperties(char)
	task.spawn(function()
		local hum = char:WaitForChild("Humanoid", 10)
		if hum and C.godEnabled then
			pcall(function()
				hum.MaxHealth = 100
				hum.Health = 100
				hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
				hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
				hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
			end)
		end
	end)
end

local function OnGodToggle(Value, isInitialization)
	C.godEnabled = Value

	if C.godEnabled then
		DisconnectConnection("godLoopConn")
		local connLoop = RunService.Heartbeat:Connect(function()
			local char = LocalPlayer.Character
			if char and C.godEnabled then
				local hum = char:FindFirstChildWhichIsA("Humanoid")
				if hum then hum.Health = 100 end
			end
		end)
		RegisterConnection("godLoopConn", connLoop)

		if LocalPlayer.Character then ApplyGodProperties(LocalPlayer.Character) end

		DisconnectConnection("godRespawnConn")
		local connRespawn = LocalPlayer.CharacterAdded:Connect(function(char)
			if C.godEnabled then ApplyGodProperties(char) end
		end)
		RegisterConnection("godRespawnConn", connRespawn)

		if not isInitialization then
			Notify({ Title = "Godmode", Content = "Immortality enabled and persistent!", Duration = 3 })
		end
	else
		DisconnectConnection("godLoopConn")
		DisconnectConnection("godRespawnConn")
		if LocalPlayer.Character then RestoreGodProperties(LocalPlayer.Character) end
		if not isInitialization then
			Notify({ Title = "Godmode", Content = "Physics and Mortality restored.", Duration = 3 })
		end
	end
	SaveConfig()
end

makeToggle(protectPage, "Godmode (Anti-Instakill)", C.godEnabled, function(Value)
	OnGodToggle(Value, false)
end)

-- ---------- ANTI-FLING ----------
makeSection(protectPage, "Anti-Fling")

local lastSafeCFrameFling = nil
local lastNotifyTimeFling = 0
local isRecoveringFling = false

local function OnAntiFlingToggle(Value, isInitialization)
	C.antiFlingEnabled = Value

	if C.antiFlingEnabled then
		local char = LocalPlayer.Character
		if char and char:FindFirstChild("HumanoidRootPart") then
			lastSafeCFrameFling = char.HumanoidRootPart.CFrame
		end

		DisconnectConnection("antiFlingLoopConn")

		local conn = RunService.Stepped:Connect(function(_, dt)
			if not C.antiFlingEnabled then return end

			char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local humanoid = char and char:FindFirstChild("Humanoid")

			if hrp and humanoid and humanoid.Health > 0 then
				local velocity = hrp.AssemblyLinearVelocity
				local rotVelocity = hrp.AssemblyAngularVelocity
				local mag = velocity.Magnitude
				local rotMag = rotVelocity.Magnitude

				if not lastSafeCFrameFling then lastSafeCFrameFling = hrp.CFrame end

				local isControlledMotion = rotMag < 60
				local currentState = humanoid:GetState()
				local isFalling = velocity.Y < -50 and (currentState == Enum.HumanoidStateType.Freefall or currentState == Enum.HumanoidStateType.FallingDown)

				local maxLinear = C.Active and 250 or 150
				local maxVerticalUp = 250
				local maxVerticalDown = -350

				if isControlledMotion then
					maxLinear = 1000
					maxVerticalUp = 800
					if isFalling then
						maxVerticalDown = -5000
					else
						maxVerticalDown = -800
					end
				end

				local isFlinged = rotMag > 120
					or velocity.Y > maxVerticalUp
					or velocity.Y < maxVerticalDown
					or mag > maxLinear

				if isFlinged then
					isRecoveringFling = true
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero

					if lastSafeCFrameFling then
						hrp.CFrame = lastSafeCFrameFling
					end

					if currentState == Enum.HumanoidStateType.Physics
					or currentState == Enum.HumanoidStateType.Ragdoll
					or currentState == Enum.HumanoidStateType.FallingDown then
						humanoid:ChangeState(Enum.HumanoidStateType.Running)
						humanoid.PlatformStand = false
						humanoid.Sit = false
					end

					if tick() - lastNotifyTimeFling > 2.0 then
						Notify({ Title = "Anti-Fling", Content = "Anomalia cinetica suprimida.", Duration = 1.5 })
						lastNotifyTimeFling = tick()
					end
				else
				local distance = (hrp.Position - lastSafeCFrameFling.Position).Magnitude

					if distance > 50 and mag < 100 and not isRecoveringFling then
						lastSafeCFrameFling = hrp.CFrame
					end

					if isControlledMotion and mag < 900 then
						lastSafeCFrameFling = hrp.CFrame
						isRecoveringFling = false
					end
				end
			end
		end)
		RegisterConnection("antiFlingLoopConn", conn)

		if not isInitialization then
			Notify({ Title = "Anti-Fling", Content = "Proteksi aktif dan fly bypass sinkron.", Duration = 2.5 })
		end
	else
		DisconnectConnection("antiFlingLoopConn")
		lastSafeCFrameFling = nil
		isRecoveringFling = false
		if not isInitialization then
			Notify({ Title = "Anti-Fling", Content = "Disabled.", Duration = 2.5 })
		end
	end
	SaveConfig()
end

makeToggle(protectPage, "Anti-Fling Protection", C.antiFlingEnabled, function(Value)
	OnAntiFlingToggle(Value, false)
end)

-- ---------- NOCLIP ----------
makeSection(protectPage, "Movement")

local NoClipStates = setmetatable({}, { __mode = "k" })

local function RestoreNoClip(char)
	if not char then return end
	for part, state in pairs(NoClipStates) do
		if part and part.Parent then part.CanCollide = state end
	end
	for k in pairs(NoClipStates) do NoClipStates[k] = nil end
end

local function HookNoClip(char)
	DisconnectConnection("noclipLoopConn")
	DisconnectConnection("noclipAddedConn")
	if not C.noclipEnabled then return end

	local parts = {}
	for k in pairs(NoClipStates) do NoClipStates[k] = nil end

	local function registerPart(part)
		if part:IsA("BasePart") then
			table.insert(parts, part)
			if NoClipStates[part] == nil then
				NoClipStates[part] = part.CanCollide
			end
		end
	end

	for _, part in ipairs(char:GetDescendants()) do
		registerPart(part)
	end

	local addedConn = char.DescendantAdded:Connect(registerPart)
	RegisterConnection("noclipAddedConn", addedConn)

	local conn = RunService.Stepped:Connect(function()
		if not C.noclipEnabled or not char.Parent then
			DisconnectConnection("noclipLoopConn")
			DisconnectConnection("noclipAddedConn")
			return
		end
		for i = 1, #parts do
			local part = parts[i]
			if part.Parent and part.CanCollide then
				part.CanCollide = false
			end
		end
	end)
	RegisterConnection("noclipLoopConn", conn)
end

local function OnNoClipToggle(Value, isInitialization)
	C.noclipEnabled = Value

	if C.noclipEnabled then
		if LocalPlayer.Character then HookNoClip(LocalPlayer.Character) end

		DisconnectConnection("noclipRespawnConn")
		local connRespawn = LocalPlayer.CharacterAdded:Connect(function(char)
			if C.noclipEnabled then HookNoClip(char) end
		end)
		RegisterConnection("noclipRespawnConn", connRespawn)

		if not isInitialization then
			Notify({ Title = "NoClip", Content = "Enabled.", Duration = 3 })
		end
	else
		DisconnectConnection("noclipLoopConn")
		DisconnectConnection("noclipRespawnConn")
		DisconnectConnection("noclipAddedConn")

		if LocalPlayer.Character then RestoreNoClip(LocalPlayer.Character) end

		if not isInitialization then
			Notify({ Title = "NoClip", Content = "Disabled - Collisions restored.", Duration = 3 })
		end
	end
	SaveConfig()
end

makeToggle(protectPage, "NoClip", C.noclipEnabled, function(Value)
	OnNoClipToggle(Value, false)
end)

-- ============================================================================
-- TAB 3 : CONFIG
-- ============================================================================
local configPage = pages[3]

makeSection(configPage, "Interface")

makeToggle(configPage, "Enable Notifications", C.NotificationsEnabled, function(state)
	C.NotificationsEnabled = state
	SaveConfig()
end)

makeToggle(configPage, "Show Floating Buttons", C.FloatingButtonsEnabled, function(state)
	C.FloatingButtonsEnabled = state
	if state then
		createFloatingButtons()
	else
		destroyFloatingButtons()
	end
	SaveConfig()
end)

makeSlider(configPage, "Floating Button Scale", 0.5, 3.0, 0.1, C.FloatingButtonScale, function(value)
	C.FloatingButtonScale = math.clamp(value, 0.5, 3.0)
	SaveConfig()
	if C.FloatingButtonsEnabled then
		destroyFloatingButtons()
		createFloatingButtons()
	end
end)

makeKeybind(configPage, "Toggle UI Visibility", C.ToggleKey, function(key)
	C.ToggleKey = key
	SaveConfig()
end)

makeSection(configPage, "Config File")

pxLabel(configPage,
	"File: " .. CONFIG_FILE,
	UDim2.new(1, -20, 0, 16),
	PAL.dim, 12)
	.Position = UDim2.new(0, 10, 0, 0)

makeButton(configPage, "SAVE CONFIG NOW", false, function()
	SaveConfig()
	Notify({ Title = "Config", Content = "Saved.", Duration = 2 })
end)

makeButton(configPage, "RESET TO DEFAULTS", false, function()
	C.Armed = true
	C.AnimId = "133566007754001"
	C.Speed = 16
	C.UseCustomId = false
	C.CustomId = ""
	C.NotificationsEnabled = true
	C.FloatingButtonsEnabled = true
	C.FloatingButtonScale = 0.75
	C.antiFallEnabled = true
	C.godEnabled = true
	C.antiFlingEnabled = true
	C.noclipEnabled = true

	if armedToggle then armedToggle:Set(true) end
	if customToggle then customToggle:Set(false) end
	if presetDropdown then presetDropdown:Set("Dropkick") end
	if idInput then idInput:Set("") end
	if speedSlider then speedSlider:Set(16) end

	SaveConfig()
	Notify({ Title = "Config", Content = "Reset to defaults.", Duration = 2 })
end)

-- ============================================================================
-- FLOATING BUTTONS (pixel style, bisa hide emotes)
-- ============================================================================
local floatingButtons = {}

local fabContainer = px("Frame", {
	Name = "PK_FloatingButtons",
	Size = UDim2.new(0, 180, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(1, -200, 0, 110),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 100,
	Parent = gui,
})
px("UIListLayout", {
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = fabContainer,
})

local fabToggleBtn = nil
local emotesHidden = false

local function fireWithSpecificId(animId)
	if type(animId) ~= "string" or animId == "" or animId:match("^%s*$") then return end
	local savedId = C.AnimId
	C.AnimId = animId
	FireEmoteFling()
	C.AnimId = savedId
end

local function destroyFloatingButtons()
	for _, fab in ipairs(floatingButtons) do
		if fab and fab.Parent then
			pcall(function() fab:Destroy() end)
		end
	end
	floatingButtons = {}
	if fabToggleBtn and fabToggleBtn.Parent then
		pcall(function() fabToggleBtn:Destroy() end)
	end
	fabToggleBtn = nil
end

local function makePixelFab(text, order, cb)
	local h = math.max(30, math.floor(34 * C.FloatingButtonScale))

	local b = px("TextButton", {
		Size = UDim2.new(1, 0, 0, h),
		BackgroundColor3 = PAL.panel,
		BorderSizePixel = 0,
		Font = PIXEL_FONT,
		TextSize = math.max(10, math.floor(12 * C.FloatingButtonScale)),
		TextColor3 = PAL.text,
		Text = string.upper(text),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = order,
		ZIndex = 101,
		Parent = fabContainer,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, Parent = b })
	px("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = b })

	b.MouseEnter:Connect(function() b.BackgroundColor3 = PAL.panel2 end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = PAL.panel end)

	b.MouseButton1Click:Connect(function()
		b.BackgroundColor3 = PAL.accent
		task.delay(0.12, function()
			if b and b.Parent then b.BackgroundColor3 = PAL.panel end
		end)
		if cb then cb() end
	end)

	-- drag pakai tombol kanan
	local dragging, start, startPos = false, nil, nil
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			start = input.Position
			startPos = fabContainer.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then
			local d = input.Position - start
			fabContainer.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + d.X,
				startPos.Y.Scale, startPos.Y.Offset + d.Y
			)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	return b
end

local function createFloatingButtons()
	if #floatingButtons > 0 then return end

	-- Header toggle: hide/show semua tombol emote.
	fabToggleBtn = px("TextButton", {
		Size = UDim2.new(1, 0, 0, math.max(26, math.floor(30 * C.FloatingButtonScale))),
		BackgroundColor3 = PAL.panel2,
		BorderSizePixel = 0,
		Font = PIXEL_FONT,
		TextSize = math.max(10, math.floor(12 * C.FloatingButtonScale)),
		TextColor3 = PAL.text,
		Text = emotesHidden and "EMOTES: OFF" or "EMOTES: ON",
		LayoutOrder = 0,
		ZIndex = 102,
		Parent = fabContainer,
	})
	px("UIStroke", { Color = PAL.border, Thickness = 2, Parent = fabToggleBtn })
	fabToggleBtn.MouseButton1Click:Connect(function()
		emotesHidden = not emotesHidden
		for _, fab in ipairs(floatingButtons) do
			if fab and fab.Parent then fab.Visible = not emotesHidden end
		end
		fabToggleBtn.Text = emotesHidden and "EMOTES: OFF" or "EMOTES: ON"
	end)

	for i, presetName in ipairs(PresetNames) do
		local id = PresetAnimations[presetName]
		local b = makePixelFab(presetName, i, function()
			fireWithSpecificId(id)
		end)
		b.Visible = not emotesHidden
		table.insert(floatingButtons, b)
	end

	local b = makePixelFab("Custom animID", #PresetNames + 1, function()
		local customId = C.CustomId
		if not customId or customId == "" or customId:match("^%s*$") then
			Notify({ Title = "Floating Fling", Content = "Custom Animation ID is not set.", Duration = 3 })
			return
		end
		fireWithSpecificId(customId)
	end)
	b.Visible = not emotesHidden
	table.insert(floatingButtons, b)
end

-- ============================================================================
-- QUICK FIRE KEYBIND
-- ============================================================================
local flingInputConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.Unknown then return end

	if C.QuickFireKey and input.KeyCode == C.QuickFireKey then
		FireEmoteFling()
	end
end)
RegisterConnection("FlingInputConn", flingInputConn)

-- Toggle UI Visibility keybind
local uiToggleConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.Unknown then return end

	if C.ToggleKey and input.KeyCode == C.ToggleKey then
		gui.Enabled = not gui.Enabled
	end
end)
RegisterConnection("UIToggleConn", uiToggleConn)

-- ============================================================================
-- STATUS INDICATOR
-- ============================================================================
task.spawn(function()
	while true do
		task.wait(0.25)
		if statusLbl and statusLbl.Parent then
			if C.Active then
				statusLbl.Text = "ACTIVE"
				statusLbl.TextColor3 = PAL.text
				titleBar.BackgroundColor3 = PAL.good
			elseif C.Resolving then
				statusLbl.Text = "LOAD"
				titleBar.BackgroundColor3 = PAL.accent
			else
				statusLbl.Text = "IDLE"
				titleBar.BackgroundColor3 = PAL.accent
			end
		end
	end
end)

-- ============================================================================
-- CHARACTER RESPAWN SAFETY & GLOBAL CLEANUP
-- ============================================================================
DisconnectConnection("charAddedConn")
local connCharAdded = LocalPlayer.CharacterAdded:Connect(function(newChar)
	if C.Active then
		C.Active = false
		Notify({ Title = "Pixel Kick", Content = "Interrupted (respawn).", Duration = 2 })
	end
end)
RegisterConnection("charAddedConn", connCharAdded)

local isCleaningUp = false
_G.PixelKick_GlobalCleanup = function()
	if isCleaningUp then return end
	isCleaningUp = true

	for name, _ in pairs(EventConnections) do
		DisconnectConnection(name)
	end

	pcall(function() destroyFloatingButtons() end)

	if C.Active then
		C.Active = false
	end

	if win and win.Parent then
		pcall(function() gui:Destroy() end)
	end
end

-- ============================================================================
-- INIT
-- ============================================================================
selectTab(1)

if C.antiFallEnabled and not EventConnections["antiFallRespawnConn"] then
	OnAntiFallToggle(true, true)
end

if C.godEnabled and not EventConnections["godRespawnConn"] then
	OnGodToggle(true, true)
end

if C.antiFlingEnabled and not EventConnections["antiFlingLoopConn"] then
	OnAntiFlingToggle(true, true)
end

if C.noclipEnabled and not EventConnections["noclipLoopConn"] then
	OnNoClipToggle(true, true)
end

if C.FloatingButtonsEnabled and #floatingButtons == 0 then
	createFloatingButtons()
end

if ConfigLoaded then
	Notify({ Title = "Pixel Kick", Content = "Config loaded and synced.", Duration = 2 })
else
	Notify({ Title = "Pixel Kick", Content = "Panel loaded (defaults).", Duration = 3 })
end