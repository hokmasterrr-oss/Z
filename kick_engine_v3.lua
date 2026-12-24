-- =====================================================================
--  KICK ENGINE v3 -- STANDALONE COMPLETE
--  Fix: default mode Both, fling works at range, velocity reapply,
--       debug print ke console
-- =====================================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local MPS = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")

local lp = Players.LocalPlayer

local S = {
	armed = true, loop = false, protect = true,
	mode = 3, power = 4, speed = 60, rate = 0.6,
	custom = "", preset = 1,
}

local PRESETS = {
	{name="Dropkick", id="133566007754001"},
	{name="Trendy",   id="90717656419568"},
	{name="Tenna",    id="118139885865308"},
	{name="MMA",      id="88347541858075"},
	{name="Slap",     id="108225134235478"},
	{name="Push",     id="135890160317037"},
}
local MODES = {"Touch Fling","Target Fling","Both"}

local K = { track=nil, trackId=nil, trackHum=nil, last={}, orig={}, touch={}, selfSave=nil }

-- ============================== HELPERS ==============================
local function getHum() local c=lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function getRoot() local c=lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function isAlive(p)
	if not p or p.Parent ~= Players then return false end
	local c=p.Character
	local h=c and c:FindFirstChildOfClass("Humanoid")
	local r=c and c:FindFirstChild("HumanoidRootPart")
	return h and r and h.Health>0
end
local function resolveTarget(p)
	if not p or p==lp then return nil end
	local c=p.Character if not c then return nil end
	local r=c:FindFirstChild("HumanoidRootPart")
	local h=c:FindFirstChildOfClass("Humanoid")
	if not r or not h then return nil end
	return c,r,h
end
local function findNearest(range)
	local r=getRoot() if not r then return nil end
	local pos=r.Position near,best=nil,range or 200
	for _,p in ipairs(Players:GetPlayers()) do
		if p~=lp and isAlive(p) then
			local tr=p.Character:FindFirstChild("HumanoidRootPart")
			if tr then
				local d=(tr.Position-pos).Magnitude
				if d<best then near,best=p,d end
			end
		end
	end
	return near
end

-- ============================== TOAST ==============================
local toastFrame,toastLabel
local function toast(text,col)
	if not toastFrame then
		toastFrame=Instance.new("Frame")
		toastFrame.AnchorPoint=Vector2.new(0.5,0)
		toastFrame.Position=UDim2.new(0.5,0,0,18)
		toastFrame.Size=UDim2.new(0,260,0,30)
		toastFrame.BackgroundColor3=Color3.fromRGB(16,16,24)
		toastFrame.BorderSizePixel=0
		toastFrame.ZIndex=50
		toastFrame.Parent=gui
		local st=Instance.new("UIStroke")
		st.Color=Color3.fromRGB(255,214,10) st.Thickness=2 st.Parent=toastFrame
		toastLabel=Instance.new("TextLabel")
		toastLabel.Size=UDim2.new(1,-12,1,0)
		toastLabel.Position=UDim2.new(0,6,0,0)
		toastLabel.BackgroundTransparency=1
		toastLabel.Font=Enum.Font.GothamBold
		toastLabel.TextSize=12
		toastLabel.TextColor3=Color3.fromRGB(255,255,255)
		toastLabel.ZIndex=51
		toastLabel.Parent=toastFrame
	end
	toastLabel.Text=text
	toastLabel.TextColor3=col or Color3.fromRGB(255,255,255)
	toastFrame.Visible=true
	task.delay(1.6,function() if toastFrame and toastFrame.Parent then toastFrame.Visible=false end end)
end

-- ============================== ANIM ==============================
local function currentAnimId()
	local raw=tostring(S.custom or ""):gsub("%s","")
	local n=raw:match("^rbxassetid://(%d+)$") or raw:match("^(%d+)$")
	if n then return n end
	return (PRESETS[S.preset] or PRESETS[1]).id
end
local function ensureTrack()
	local h=getHum() if not h then return nil end
	local id=currentAnimId()
	if K.track and K.trackId==id and K.trackHum==h then return K.track end
	local ok,anim=pcall(function()
		local a=Instance.new("Animation")
		a.AnimationId="rbxassetid://"..id
		return h:LoadAnimation(a)
	end)
	if not ok or not anim then return nil end
	K.track,K.trackId,K.trackHum=anim,id,h
	return anim
end
local function playKickAnim()
	local tr=ensureTrack() if not tr then return false end
	pcall(function()
		tr.Priority=Enum.AnimationPriority.Action4
		tr.Looped=false
		tr.Speed=math.clamp((S.speed or 60)/60,0.5,2)
		tr:Stop(0.12) tr:Play(0.1)
	end)
	return true
end

-- ============================== PROTECT ==============================
local function selfGuard(on)
	local h=getHum() if not h then return end
	if on then
		if not K.selfSave then K.selfSave={max=h.MaxHealth} end
		pcall(function()
			h.MaxHealth=math.huge h.Health=h.MaxHealth
			h:SetStateEnabled(Enum.HumanoidStateType.FallingDown,false)
			h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,false)
			h:SetStateEnabled(Enum.HumanoidStateType.Falling,false)
		end)
	else
		if K.selfSave then
			pcall(function()
				h.MaxHealth=K.selfSave.max
				h:SetStateEnabled(Enum.HumanoidStateType.FallingDown,true)
				h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,true)
				h:SetStateEnabled(Enum.HumanoidStateType.Falling,true)
			end)
		end
		K.selfSave=nil
	end
end
local function selfStabilize()
	local r=getRoot() if not r then return end
	local v=r.AssemblyLinearVelocity
	if v.Magnitude>45 then
		pcall(function() r.AssemblyLinearVelocity=Vector3.new(v.X,math.clamp(v.Y,-25,25),v.Z) end)
	end
	local av=r.AssemblyAngularVelocity
	if av and av.Magnitude>3 then
		pcall(function() r.AssemblyAngularVelocity=Vector3.new(0,av.Y,0) end)
	end
end

-- ============================== FLING ==============================
local function flingTarget(p)
	local c,r,h=resolveTarget(p)
	if not c then return false end
	if not K.orig[p] then K.orig[p]={ps=h.PlatformStand} end

	pcall(function() r.Anchored=false end)
	pcall(function() r:SetNetworkOwner(lp) end)
	pcall(function()
		h.PlatformStand=true
		h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,false)
		h:SetStateEnabled(Enum.HumanoidStateType.FallingDown,false)
	end)
	pcall(function() h:ChangeState(Enum.HumanoidStateType.Physics) end)

	local my=getRoot()
	local from=my and my.Position or r.Position
	local away=Vector3.new(r.Position.X-from.X,0,r.Position.Z-from.Z)
	if away.Magnitude<0.5 then
		away=Vector3.new(math.random(-100,100)/100,0,math.random(-100,100)/100)
	end
	away=away.Unit
	local pw=math.clamp(S.power,1,10)
	local vel=away*(26+pw*14)+Vector3.new(0,12+pw*6,0)

	pcall(function()
		r.AssemblyLinearVelocity=vel
		r.AssemblyAngularVelocity=Vector3.new(math.random(-40,40),math.random(-70,70),math.random(-40,40))
	end)

	local att=r:FindFirstChild("KICK_ATT")
	if not att then
		att=Instance.new("Attachment") att.Name="KICK_ATT" att.Parent=r
	end
	local lv=r:FindFirstChild("KICK_LV")
	if not lv then
		lv=Instance.new("LinearVelocity") lv.Name="KICK_LV"
		lv.Attachment0=att lv.MaxForce=math.huge
		lv.RelativeTo=Enum.ActuatorRelativeTo.World lv.Parent=r
	end
	lv.VectorVelocity=vel

	-- reapply 0.6s biar velocity gak ditabrak server
	local t0=tick()
	local conn
	conn=RunService.Heartbeat:Connect(function()
		if tick()-t0>0.6 or not lv.Parent then conn:Disconnect() return end
		pcall(function() r.AssemblyLinearVelocity=vel end)
		lv.VectorVelocity=vel
	end)

	task.delay(1.5,function()
		if lv and lv.Parent then pcall(function() lv:Destroy() end) end
		if att and att.Parent then pcall(function() att:Destroy() end) end
	end)

	K.last[p]=tick()
	print("[KICK] flung "..p.Name)
	return true
end

local function restoreTarget(p)
	local c,r,h=resolveTarget(p) if not c then return end
	if h then
		pcall(function()
			h.PlatformStand=(K.orig[p] and K.orig[p].ps) or false
			h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,true)
			h:SetStateEnabled(Enum.HumanoidStateType.FallingDown,true)
		end)
	end
	for _,n in ipairs({"KICK_ATT","KICK_LV"}) do
		local o=r:FindFirstChild(n)
		if o then pcall(function() o:Destroy() end) end
	end
	K.orig[p]=nil
end

-- ============================== KICK ==============================
local function kickOnce(p)
	if not p or p==lp then return false end
	if not isAlive(p) then return false end
	local did=false
	if playKickAnim() then did=true end
	local m=S.mode
	if m==1 then
		-- Touch Fling: fling ditangani handler Touched
	elseif m==2 then
		if flingTarget(p) then did=true end
	else
		if flingTarget(p) then did=true end
	end
	if did then toast("Kicked "..p.Name) else toast("Kick failed",Color3.fromRGB(255,80,80)) end
	return did
end

local function touchBindTick()
	if not S.armed then return end
	for _,p in ipairs(Players:GetPlayers()) do
		if p~=lp and p.Character then
			local r=p.Character:FindFirstChild("HumanoidRootPart")
			if r and not K.touch[r] then
				K.touch[r]=r.Touched:Connect(function(hit)
					if not S.armed then return end
					local other=hit and hit.Parent if not other then return end
					local plr=Players:GetPlayerFromCharacter(other)
					if not plr or plr==lp then return end
					local last=K.last[plr]
					if last and (tick()-last)<0.4 then return end
					flingTarget(plr) playKickAnim()
				end)
			end
		end
	end
end

Players.PlayerRemoving:Connect(function(p)
	K.last[p]=nil K.orig[p]=nil
	for r,conn in pairs(K.touch) do
		if r and (not r.Parent or r.Parent.Parent==p.Character) then
			pcall(function() conn:Disconnect() end) K.touch[r]=nil
		end
	end
end)

-- ============================== LOOPS ==============================
task.spawn(function()
	while true do
		task.wait(0.05)
		if S.armed then
			touchBindTick()
			if S.protect then selfGuard(true) selfStabilize() end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.05)
		if S.loop and S.armed then
			local t=findNearest(200)
			if t then
				local last=K.last[t]
				if not last or (tick()-last)>=S.rate then kickOnce(t) end
			end
		else
			task.wait(0.2)
		end
	end
end)

-- ============================== GUI ==============================
local gui=Instance.new("ScreenGui")
gui.Name="KICK_ENGINE_V3"
gui.ResetOnSpawn=false
gui.DisplayOrder=999
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local okp=pcall(function() gui.Parent=game:GetService("CoreGui") end)
if not okp or not gui.Parent then gui.Parent=lp:WaitForChild("PlayerGui") end

local function mkFrame(size,pos,bg)
	local f=Instance.new("Frame")
	f.Size=size f.Position=pos
	f.BackgroundColor3=bg or Color3.fromRGB(20,20,28)
	f.BorderSizePixel=0 f.Parent=gui
	local st=Instance.new("UIStroke")
	st.Color=Color3.fromRGB(255,214,10) st.Thickness=2 st.Parent=f
	return f
end
local function mkBtn(parent,text,pos,size,col,tsize)
	local b=Instance.new("TextButton")
	b.Size=size b.Position=pos
	b.BackgroundColor3=col or Color3.fromRGB(38,38,52)
	b.BorderSizePixel=0 b.Text=text
	b.TextColor3=Color3.fromRGB(255,255,255)
	b.Font=Enum.Font.GothamBold b.TextSize=tsize or 11
	b.Parent=parent
	local st=Instance.new("UIStroke")
	st.Color=Color3.fromRGB(72,72,96) st.Thickness=1 st.Parent=b
	return b
end

local panel=mkFrame(UDim2.new(0,170,0,235),UDim2.new(0,24,0,150))

local title=Instance.new("TextLabel")
title.Size=UDim2.new(1,-8,0,18) title.Position=UDim2.new(0,4,0,3)
title.BackgroundTransparency=1
title.Text="KICK ENGINE v3"
title.TextColor3=Color3.fromRGB(255,214,10)
title.Font=Enum.Font.GothamBold title.TextSize=13
title.TextXAlignment=Enum.TextXAlignment.Left
title.Parent=panel

local targetLabel=Instance.new("TextLabel")
targetLabel.Size=UDim2.new(1,-8,0,14) targetLabel.Position=UDim2.new(0,4,0,21)
targetLabel.BackgroundTransparency=1
targetLabel.Text="Target: none"
targetLabel.TextColor3=Color3.fromRGB(180,180,200)
targetLabel.Font=Enum.Font.Gotham targetLabel.TextSize=11
targetLabel.TextXAlignment=Enum.TextXAlignment.Left
targetLabel.Parent=panel

local kickBtn=mkBtn(panel,"KICK [K]",UDim2.new(0,4,0,38),UDim2.new(1,-8,0,30),Color3.fromRGB(200,50,50),14)

local loopBtn=mkBtn(panel,"LOOP: OFF",UDim2.new(0,4,0,72),UDim2.new(0.48,-2,0,22))
local modeBtn=mkBtn(panel,"MODE: Both",UDim2.new(0.52,0,0,72),UDim2.new(0.48,-4,0,22))

local pwrBtn=mkBtn(panel,"PWR 4",UDim2.new(0,4,0,98),UDim2.new(0.32,-2,0,22))
local spdBtn=mkBtn(panel,"SPD 60",UDim2.new(0.34,0,0,98),UDim2.new(0.32,-2,0,22))
local rateBtn=mkBtn(panel,"RATE 0.6",UDim2.new(0.68,0,0,98),UDim2.new(0.32,-4,0,22))

local animBtn=mkBtn(panel,"ANIM: Dropkick",UDim2.new(0,4,0,124),UDim2.new(0.52,-2,0,22))
local customBtn=mkBtn(panel,"CUSTOM ID",UDim2.new(0.52,0,0,124),UDim2.new(0.48,-4,0,22))

local protectBtn=mkBtn(panel,"PROTECT: ON",UDim2.new(0,4,0,150),UDim2.new(0.48,-2,0,22),Color3.fromRGB(40,120,60))
local armedBtn=mkBtn(panel,"ARMED: ON",UDim2.new(0.52,0,0,150),UDim2.new(0.48,-4,0,22),Color3.fromRGB(40,120,60))

local resetBtn=mkBtn(panel,"RESET TARGETS",UDim2.new(0,4,0,176),UDim2.new(1,-8,0,22))

local saveBtn=mkBtn(panel,"SAVE CFG",UDim2.new(0,4,0,202),UDim2.new(0.48,-2,0,22))
local loadBtn=mkBtn(panel,"LOAD CFG",UDim2.new(0.52,0,0,202),UDim2.new(0.48,-4,0,22))

local customBox=Instance.new("TextBox")
customBox.Size=UDim2.new(1,-8,0,18) customBox.Position=UDim2.new(0,4,0,228)
customBox.BackgroundColor3=Color3.fromRGB(12,12,18)
customBox.BorderSizePixel=0
customBox.Text=""
customBox.PlaceholderText="anim ID / rbxassetid://"
customBox.TextColor3=Color3.fromRGB(255,255,255)
customBox.Font=Enum.Font.Gotham customBox.TextSize=10
customBox.Parent=panel

-- drag
local drag,start,startPos=false,nil,nil
panel.InputBegan:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
		drag=true start=i.Position startPos=panel.Position
		i.Changed:Connect(function()
			if i.UserInputState==Enum.UserInputState.End then drag=false end
		end)
	end
end)
panel.InputChanged:Connect(function(i)
	if drag and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
		local d=i.Position-start
		panel.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
	end
end)

-- ============================== BUTTON LOGIC ==============================
local function refreshLabels()
	loopBtn.Text="LOOP: "..(S.loop and "ON" or "OFF")
	loopBtn.BackgroundColor3=S.loop and Color3.fromRGB(40,120,60) or Color3.fromRGB(38,38,52)
	modeBtn.Text="MODE: "..MODES[S.mode]
	pwrBtn.Text="PWR "..S.power
	spdBtn.Text="SPD "..S.speed
	rateBtn.Text="RATE "..S.rate
	animBtn.Text="ANIM: "..PRESETS[S.preset].name
	protectBtn.Text="PROTECT: "..(S.protect and "ON" or "OFF")
	protectBtn.BackgroundColor3=S.protect and Color3.fromRGB(40,120,60) or Color3.fromRGB(38,38,52)
	armedBtn.Text="ARMED: "..(S.armed and "ON" or "OFF")
	armedBtn.BackgroundColor3=S.armed and Color3.fromRGB(40,120,60) or Color3.fromRGB(120,40,40)
end

kickBtn.MouseButton1Click:Connect(function()
	local t=findNearest(200)
	if t then kickOnce(t) else toast("No target in range",Color3.fromRGB(255,80,80)) end
end)

loopBtn.MouseButton1Click:Connect(function()
	S.loop=not S.loop refreshLabels()
end)

modeBtn.MouseButton1Click:Connect(function()
	S.mode=(S.mode%3)+1 refreshLabels()
end)

pwrBtn.MouseButton1Click:Connect(function()
	S.power=(S.power%10)+1 refreshLabels()
end)

spdBtn.MouseButton1Click:Connect(function()
	local opts={30,60,90,120}
	local i=1
	for idx,v in ipairs(opts) do if v==S.speed then i=idx break end end
	S.speed=opts[(i%4)+1] refreshLabels()
end)

rateBtn.MouseButton1Click:Connect(function()
	local opts={0.3,0.6,1.0}
	local i=1
	for idx,v in ipairs(opts) do if v==S.rate then i=idx break end end
	S.rate=opts[(i%3)+1] refreshLabels()
end)

animBtn.MouseButton1Click:Connect(function()
	S.preset=(S.preset%6)+1 refreshLabels()
end)

customBtn.MouseButton1Click:Connect(function()
	customBox:CaptureFocus()
end)

customBox.FocusLost:Connect(function()
	S.custom=customBox.Text
end)

protectBtn.MouseButton1Click:Connect(function()
	S.protect=not S.protect
	selfGuard(S.protect)
	refreshLabels()
end)

armedBtn.MouseButton1Click:Connect(function()
	S.armed=not S.armed refreshLabels()
end)

resetBtn.MouseButton1Click:Connect(function()
	for _,p in ipairs(Players:GetPlayers()) do
		if p~=lp then restoreTarget(p) end
	end
	toast("Targets reset")
end)

saveBtn.MouseButton1Click:Connect(function()
	local ok,err=pcall(function()
		local data=HttpService:JSONEncode(S)
		if writefile then writefile("kick_engine_v3.json",data) else
			if isfolder and not isfolder("kick") then makefolder("kick") end
			writefile("kick/kick_engine_v3.json",data)
		end
	end)
	if ok then toast("Config saved") else toast("Save failed: "..tostring(err),Color3.fromRGB(255,80,80)) end
end)

loadBtn.MouseButton1Click:Connect(function()
	local ok,err=pcall(function()
		local path="kick_engine_v3.json"
		if not isfile or not isfile(path) then path="kick/kick_engine_v3.json" end
		local data=HttpService:JSONDecode(readfile(path))
		for k,v in pairs(data) do S[k]=v end
		refreshLabels()
	end)
	if ok then toast("Config loaded") else toast("Load failed: "..tostring(err),Color3.fromRGB(255,80,80)) end
end)

-- ============================== KEYBIND ==============================
UIS.InputBegan:Connect(function(i,gpe)
	if gpe then return end
	if i.KeyCode==Enum.KeyCode.K then
		local t=findNearest(200)
		if t then kickOnce(t) else toast("No target in range",Color3.fromRGB(255,80,80)) end
	end
end)

-- ============================== TARGET LABEL ==============================
task.spawn(function()
	while true do
		task.wait(0.3)
		local t=findNearest(200)
		if t then
			local r=getRoot()
			local tr=t.Character and t.Character:FindFirstChild("HumanoidRootPart")
			if r and tr then
				targetLabel.Text="Target: "..t.Name.." "..fmtDist((tr.Position-r.Position).Magnitude)
			else
				targetLabel.Text="Target: "..t.Name
			end
		else
			targetLabel.Text="Target: none"
		end
	end
end)

local function fmtDist(d)
	if d>=1000 then return string.format("%.1fk",d/1000) end
	return math.floor(d).."m"
end

refreshLabels()
print("[KICK] Engine v3 loaded. Press K or click KICK.")