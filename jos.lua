-- MOVEMENT PANEL v36 FINAL (Kick + Smooth Fly)
local CFG = { intro = true }
local CREDIT = "kemalgans12"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local PhysicsService = game:GetService("PhysicsService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "MP36"; gui.ResetOnSpawn = false; gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local okp = pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not okp or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end

local S = {
	fly=false, flySpeed=60, flyBoost=1,
	speed=false, walkSpeed=50, inf=false,
	anti=false, gravFactor=0.15, walkAir=false, walkWater=false,
	noFling=false, noFall=false, fallCap=30, noclip=false,
	godMode=false, antiRagdoll=false, esp=false, brightShader=false,
	fullbright=false, noFog=false, fov=70, hideNames=false, lowGraphics=false,
	camRoll=0, camHeight=0, camDist=0, camShake=false, camDrift=false, camZoomPulse=false, camFP=false,
	autoCam=nil,
	kickPower=3,
	cinemaHD=false, cinemaDoF=false, cinemaBars=false, cinemaClean=false, cinemaBloom=false,
	stick=false, tpLoop=false, autorespawn=false, antiAFK=false
}

local DEFAULT_GRAVITY = workspace.Gravity
local origWalk = 16
local upHeld, downHeld = false, false
local flyObjs = {}
local stickTarget, stickManual, stickOrigWS, stickOrigJP
local selectedPlayer, targetLabel, playerListFrame, currentTab
local hookedHum, tpLoopRow, espObjs = nil, nil, {}
local fullbrightSaved, fogSaved = nil, nil
local noclipTracked, hideNameSaved, lowGFXSaved = {}, {}, {}
local waypoints = {nil, nil, nil}
local ANTI_MAX_VEL, ANTI_VIOLENT = 40, 80
local STICK_RANGE, STICK_OFFSET, STICK_LERP = 60, CFrame.new(0, 0.4, 1.2), 20
local WALK_AIR_LV, WALK_AIR_ATT = "MP_WALK_AIR_LV", "MP_WALK_AIR_ATT"
local FLY_LV, FLY_AO, FLY_ATT = "MP_FLY_LV", "MP_FLY_AO", "MP_FLY_ATT"
local antiAFKThread = nil
local autoCamStart = tick()
local autoCamRows = {}
local CAM_BIND = "MP35_CAM"
local camOrigMinZoom, camOrigMaxZoom, camOrigMode = nil, nil, nil
local infCon, tpAcc, tpIdx, cinemaBarsObjs = nil, 0, 1, {}
local espLabels = {}

-- FLY SMOOTHING (adaptasi gaya SC FLY TUPAK)
local FLY_CFG = {
	accel = 6,        -- lerp menuju target velocity (kecil = makin halus)
	look  = 8,        -- kecepatan orientasi ngikut kamera
	tilt  = 22,       -- derajat miring badan ala BodyGyro TUPAK
	boostStep = 0.35  -- faktor TranslateBy per poin boost
}

local function getHum() local c=lp.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function getRoot() local c=lp.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function isAlive(p)
	if not p or p.Parent~=Players then return false end
	local c=p.Character; local h=c and c:FindFirstChildOfClass("Humanoid")
	local r=c and c:FindFirstChild("HumanoidRootPart")
	return h and h.Health>0 and r~=nil
end
local function findNearest(md)
	local r=getRoot(); if not r then return nil end
	local pos,near,best=r.Position,nil,md
	for _,p in pairs(Players:GetPlayers()) do
		if p~=lp and p.Character then
			local tr=p.Character:FindFirstChild("HumanoidRootPart")
			local th=p.Character:FindFirstChildOfClass("Humanoid")
			if tr and th and th.Health>0 then
				local d=(tr.Position-pos).Magnitude
				if d<best then near,best=p,d end
			end
		end
	end
	return near
end
local function fmtDist(d) if d>=1000 then return string.format("%.1fk",d/1000) end return math.floor(d).."m" end

-- ============ MOVEMENT ============
local function stopFly()
	for _,o in pairs(flyObjs) do if o and o.Parent then o:Destroy() end end
	flyObjs={}
	local h=getHum(); if h then h.PlatformStand=false; h:ChangeState(Enum.HumanoidStateType.GettingUp) end
end
local function startFly()
	stopFly()
	local r,h=getRoot(),getHum(); if not r or not h then return false end
	local att=Instance.new("Attachment"); att.Name=FLY_ATT; att.Parent=r
	local lv=Instance.new("LinearVelocity"); lv.Name=FLY_LV; lv.Attachment0=att
	lv.MaxForce=math.huge; lv.RelativeTo=Enum.ActuatorRelativeTo.World; lv.VectorVelocity=Vector3.zero; lv.Parent=r
	local ao=Instance.new("AlignOrientation"); ao.Name=FLY_AO
	ao.Mode=Enum.OrientationAlignmentMode.OneAttachment; ao.Attachment0=att
	ao.MaxTorque=math.huge; ao.Responsiveness=60; ao.CFrame=r.CFrame; ao.Parent=r
	h.PlatformStand=true; flyObjs={att=att,lv=lv,ao=ao}; return true
end

-- FLY TICK: smooth accel + tilt + boost (bukan snap kayak fly lama)
RunService.RenderStepped:Connect(function(dt)
	if not S.fly then return end
	local lv,ao=flyObjs.lv,flyObjs.ao
	if not (lv and lv.Parent and ao and ao.Parent) then return end
	local h=getHum(); if not h then return end
	local c=lp.Character
	local mv=h.MoveDirection or Vector3.zero
	local lm=cam.CFrame:VectorToObjectSpace(mv)
	local flat=Vector3.new(lm.X,0,lm.Z)
	local dir=cam.CFrame.RightVector*flat.X+cam.CFrame.LookVector*(-flat.Z)
	dir=dir+Vector3.new(0,(upHeld and 1 or 0)-(downHeld and 1 or 0),0)
	local target=Vector3.zero
	if dir.Magnitude>0.05 then target=dir.Unit*S.flySpeed end
	-- SMOOTH ACCEL (ala ramp speed TUPAK)
	local a=math.clamp(1-math.exp(-dt*FLY_CFG.accel),0,1)
	lv.VectorVelocity=lv.VectorVelocity:Lerp(target,a)
	-- TUPAK BOOST: TranslateBy tambahan (slider Fly Boost)
	if S.flyBoost>1 and flat.Magnitude>0.05 and c then
		pcall(function() c:TranslateBy(mv*(S.flyBoost-1)*FLY_CFG.boostStep) end)
	end
	-- TILT ala BodyGyro TUPAK (makin ngebut makin miring)
	local look=cam.CFrame.LookVector; local f=Vector3.new(look.X,0,look.Z)
	if f.Magnitude>0.05 then
		local tgt=f.Unit
		local cur=ao.CFrame.LookVector
		local bl
		if cur:Dot(tgt)>-0.5 then bl=cur:Lerp(tgt,math.clamp(dt*FLY_CFG.look,0,1)).Unit else bl=tgt end
		local spd=math.clamp(lv.VectorVelocity.Magnitude/math.max(S.flySpeed,1),0,1)
		ao.CFrame=CFrame.lookAt(Vector3.zero,bl)*CFrame.Angles(-math.rad(FLY_CFG.tilt)*spd,0,0)
	end
end)

local function stopWalkAir()
	local r=getRoot(); if not r then return end
	local lv=r:FindFirstChild(WALK_AIR_LV); if lv then lv:Destroy() end
	local att=r:FindFirstChild(WALK_AIR_ATT); if att then att:Destroy() end
end
local function walkAirTick()
	if not S.walkAir then stopWalkAir(); return end
	local r,h=getRoot(),getHum(); if not r or not h then return end
	if S.fly or S.stick or S.tpLoop then stopWalkAir(); return end
	local st=h:GetState()
	local air=(st==Enum.HumanoidStateType.Freefall or st==Enum.HumanoidStateType.FallingDown)
	if not air and (st==Enum.HumanoidStateType.Running or st==Enum.HumanoidStateType.Landed) then
		air=(h.FloorMaterial==Enum.Material.Air)
	end
	if not air then stopWalkAir(); return end
	local lv=r:FindFirstChild(WALK_AIR_LV)
	if not lv then
		local att=r:FindFirstChild(WALK_AIR_ATT)
		if not att then att=Instance.new("Attachment"); att.Name=WALK_AIR_ATT; att.Parent=r end
		lv=Instance.new("LinearVelocity"); lv.Name=WALK_AIR_LV; lv.Attachment0=att
		lv.MaxForce=math.huge; lv.RelativeTo=Enum.ActuatorRelativeTo.World; lv.VectorVelocity=Vector3.zero; lv.Parent=r
	end
	local mv=h.MoveDirection or Vector3.zero
	local sp=h.WalkSpeed; if sp<=0 then sp=16 end
	local cur=r.AssemblyLinearVelocity
	lv.VectorVelocity=Vector3.new(cur.X+(mv.X*sp-cur.X)*0.35,0,cur.Z+(mv.Z*sp-cur.Z)*0.35)
	if st==Enum.HumanoidStateType.Freefall or st==Enum.HumanoidStateType.FallingDown then h:ChangeState(Enum.HumanoidStateType.Running) end
end
local function walkWaterTick()
	if not S.walkWater or S.fly or S.stick or S.tpLoop then return end
	local r,h=getRoot(),getHum(); if not r or not h then return end
	if h:GetState()==Enum.HumanoidStateType.Swimming then
		local v=r.AssemblyLinearVelocity
		if v.Y<2 then r.AssemblyLinearVelocity=Vector3.new(v.X,2,v.Z) end
		h:ChangeState(Enum.HumanoidStateType.Running)
	end
end
local function setNoclip(on)
	local c=lp.Character; if not c then return end
	if on then
		for _,p in ipairs(c:GetDescendants()) do
			local cls=p.ClassName
			if (cls=="Part" or cls=="MeshPart" or cls=="Union" or cls=="WedgePart" or cls=="CornerRadiusPart") and p.CanCollide then
				pcall(function() p.CanCollide=false end); noclipTracked[p]=true
			end
		end
	else
		for p in pairs(noclipTracked) do if p and p.Parent then pcall(function() p.CanCollide=true end) end end
		noclipTracked={}
	end
end
local function noclipTick()
	if not S.noclip then return end
	local c=lp.Character; if not c then return end
	for _,p in ipairs(c:GetDescendants()) do
		local cls=p.ClassName
		if (cls=="Part" or cls=="MeshPart" or cls=="Union" or cls=="WedgePart" or cls=="CornerRadiusPart") and p.CanCollide then
			pcall(function() p.CanCollide=false end); noclipTracked[p]=true
		end
	end
	local r=getRoot()
	if r and not S.fly and not S.stick and not S.walkAir then
		local v=r.AssemblyLinearVelocity
		if v.Y<0 then r.AssemblyLinearVelocity=Vector3.new(v.X,0,v.Z) end
	end
end
local function applyNoFall(h,en) if h then pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.FallingDown,not en) end) end end
local function applyGod(on)
	S.godMode=on
	if on then
		local h=getHum()
		if h and h.Health>0 then pcall(function() h.Health=h.MaxHealth end) end
	end
end
local function applySpeed(on)
	local h=getHum(); if not h then return end
	h.WalkSpeed=on and S.walkSpeed or origWalk
	h.JumpPower=on and 70 or 50
end
local function applyInfJump(on)
	if on then
		local h=getHum(); if h then h.JumpPower=math.max(h.JumpPower,70) end
		if not infCon then
			infCon=UIS.JumpRequest:Connect(function()
				local hh=getHum(); local r=getRoot()
				if hh and r and hh.FloorMaterial==Enum.Material.Air then
					r.AssemblyLinearVelocity=Vector3.new(r.AssemblyLinearVelocity.X,hh.JumpPower,r.AssemblyLinearVelocity.Z)
				end
			end)
		end
	else
		if infCon then infCon:Disconnect(); infCon=nil end
	end
end
local function hookHum(h)
	if not h or h==hookedHum then return end
	hookedHum=h
	h.StateChanged:Connect(function(_,ns)
		if S.noFall and (ns==Enum.HumanoidStateType.Landed or ns==Enum.HumanoidStateType.FallingDown or ns==Enum.HumanoidStateType.Ragdoll) then
			task.defer(function() if S.noFall and h.Parent and h.Health<h.MaxHealth then h.Health=h.MaxHealth end end)
		end
		if S.antiRagdoll and (ns==Enum.HumanoidStateType.Ragdoll or ns==Enum.HumanoidStateType.Physics) then
			task.defer(function() if h.Parent and h.Health>0 then h:ChangeState(Enum.HumanoidStateType.GettingUp) end end)
		end
		if S.godMode then task.defer(function() if h.Parent and h.Health<h.MaxHealth then h.Health=h.MaxHealth end end) end
	end)
	h.Died:Connect(function()
		if S.autorespawn then
			task.wait(2)
			pcall(function() lp:LoadCharacter() end)
		end
	end)
	applyNoFall(h,S.noFall)
	applySpeed(S.speed)
end

-- ANTI-FLING
local function antiFlingTick()
	if not S.noFling or S.stick or S.fly then return end
	local c=lp.Character; local r=c and c:FindFirstChild("HumanoidRootPart"); local h=getHum()
	if not r or not h then return end
	for _,p in ipairs(c:GetDescendants()) do
		local cls=p.ClassName
		if cls=="BodyVelocity" or cls=="BodyAngularVelocity" or cls=="BodyGyro" or cls=="BodyPosition" or cls=="BodyForce" or cls=="VectorForce" or cls=="Torque" or cls=="AngularVelocity" or cls=="LinearVelocity" or cls=="AlignPosition" or cls=="AlignOrientation" then
			if p.Name~=WALK_AIR_LV and p.Name~=FLY_LV and p.Name~=FLY_AO then pcall(function() p:Destroy() end) end
		end
	end
	for _,p in ipairs(c:GetDescendants()) do
		if p:IsA("Weld") or p:IsA("WeldConstraint") then
			local a=p.Part0 and p.Part0:IsDescendantOf(c)
			local b=p.Part1 and p.Part1:IsDescendantOf(c)
			if not (a and b) then pcall(function() p:Destroy() end) end
		end
	end
	local av=r.AssemblyAngularVelocity
	if av and av.Magnitude>0.5 then pcall(function() r.AssemblyAngularVelocity=Vector3.zero end) end
	if not (S.speed or S.walkAir) then
		local lv=r.AssemblyLinearVelocity
		if lv then
			local m=lv.Magnitude
			if m>ANTI_VIOLENT then pcall(function() r.AssemblyLinearVelocity=Vector3.zero end)
			elseif m>ANTI_MAX_VEL then pcall(function() r.AssemblyLinearVelocity=lv.Unit*ANTI_MAX_VEL end) end
		end
	end
	if h.PlatformStand and not S.fly then h.PlatformStand=false end
	local st=h:GetState()
	if st==Enum.HumanoidStateType.Ragdoll or st==Enum.HumanoidStateType.FallingDown or st==Enum.HumanoidStateType.Physics then
		h:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

-- ============ VISUAL ============
local function clearESP()
	for _,o in pairs(espObjs) do if o and o.Parent then o:Destroy() end end
	espObjs={}; espLabels={}
end
local function buildESP()
	clearESP()
	if not S.esp then return end
	for _,p in pairs(Players:GetPlayers()) do
		if p~=lp and p.Character then
			local r=p.Character:FindFirstChild("HumanoidRootPart")
			if r then
				local hl=Instance.new("Highlight")
				hl.FillColor=Color3.fromRGB(90,120,255); hl.OutlineColor=Color3.fromRGB(255,255,255)
				hl.FillTransparency=0.65; hl.OutlineTransparency=0; hl.Adornee=p.Character; hl.Parent=p.Character
				local bb=Instance.new("BillboardGui")
				bb.Size=UDim2.new(0,140,0,26); bb.StudsOffset=Vector3.new(0,3,0); bb.AlwaysOnTop=true; bb.Adornee=r; bb.Parent=r
				local tl=Instance.new("TextLabel")
				tl.BackgroundTransparency=1; tl.Size=UDim2.new(1,0,1,0); tl.Font=Enum.Font.GothamBold; tl.TextSize=13
				tl.TextColor3=Color3.fromRGB(140,175,255); tl.Text=p.Name; tl.Parent=bb
				table.insert(espObjs,hl); table.insert(espObjs,bb)
				espLabels[p]=tl
			end
		end
	end
end
local function applyHideNames(on)
	for _,p in pairs(Players:GetPlayers()) do
		if p~=lp and p.Character then
			for _,d in ipairs(p.Character:GetDescendants()) do
				if d:IsA("TextLabel") and (d.Name=="Name" or d.Name=="Nametag" or d.Parent.Name=="Nametag") then
					if hideNameSaved[p]==nil then hideNameSaved[p]=d.TextTransparency end
					d.TextTransparency=on and 1 or (hideNameSaved[p] or 0)
				end
			end
		end
	end
end
local function applyFullbright(on)
	if on then
		if not fullbrightSaved then
			fullbrightSaved={Brightness=Lighting.Brightness,ClockTime=Lighting.ClockTime,Ambient=Lighting.Ambient,OutdoorAmbient=Lighting.OutdoorAmbient,FogEnd=Lighting.FogEnd}
		end
		Lighting.Brightness=2; Lighting.ClockTime=14; Lighting.Ambient=Color3.new(1,1,1); Lighting.OutdoorAmbient=Color3.new(1,1,1)
	else
		if fullbrightSaved then
			Lighting.Brightness=fullbrightSaved.Brightness; Lighting.ClockTime=fullbrightSaved.ClockTime
			Lighting.Ambient=fullbrightSaved.Ambient; Lighting.OutdoorAmbient=fullbrightSaved.OutdoorAmbient
			Lighting.FogEnd=fullbrightSaved.FogEnd
		end
	end
end
local function applyNoFog(on)
	if on then
		if not fogSaved then fogSaved=Lighting.FogEnd end
		Lighting.FogEnd=1e10
	else
		if fogSaved then Lighting.FogEnd=fogSaved end
	end
end
local function applyBrightShader(on)
	local cc=Lighting:FindFirstChild("MP_Bright")
	if on then
		if not cc then
			cc=Instance.new("ColorCorrectionEffect"); cc.Name="MP_Bright"
			cc.Brightness=0.08; cc.Saturation=1.2; cc.Contrast=0.05; cc.Parent=Lighting
		end
	elseif cc then cc:Destroy() end
end
local function applyLowGraphics(on)
	if on then
		if #lowGFXSaved==0 then
			for _,e in ipairs(Lighting:GetChildren()) do
				if e:IsA("PostEffect") then lowGFXSaved[e]=e.Enabled; e.Enabled=false end
			end
		end
	else
		for e,v in pairs(lowGFXSaved) do if e and e.Parent then e.Enabled=v end end
		lowGFXSaved={}
	end
end
local function applyCinema()
	-- bersihkan yg lama
	for _,n in ipairs({"MP_DoF","MP_Bloom","MP_CC"}) do
		local e=Lighting:FindFirstChild(n); if e then e:Destroy() end
	end
	if S.cinemaDoF then
		local d=Instance.new("DepthOfFieldEffect"); d.Name="MP_DoF"
		d.FarIntensity=0.6; d.FocusDistance=45; d.InFocusRadius=35; d.NearIntensity=0.2; d.Parent=Lighting
	end
	if S.cinemaBloom then
		local b=Instance.new("BloomEffect"); b.Name="MP_Bloom"
		b.Intensity=0.6; b.Size=28; b.Threshold=1.2; b.Parent=Lighting
	end
	if S.cinemaHD then
		local cc=Instance.new("ColorCorrectionEffect"); cc.Name="MP_CC"
		cc.Contrast=0.12; cc.Saturation=1.1; cc.TintColor=Color3.fromRGB(255,248,235); cc.Parent=Lighting
	end
	-- bars
	for _,o in pairs(cinemaBarsObjs) do if o and o.Parent then o:Destroy() end end
	cinemaBarsObjs={}
	if S.cinemaBars then
		for i=1,2 do
			local f=Instance.new("Frame")
			f.BackgroundColor3=Color3.new(0,0,0); f.BorderSizePixel=0; f.Parent=gui
			f.Size=UDim2.new(1,0,0,42)
			f.Position=(i==1) and UDim2.new(0,0,0,0) or UDim2.new(0,0,1,-42)
			table.insert(cinemaBarsObjs,f)
		end
	end
end
local function applyCamSettings()
	cam.FieldOfView=S.fov
end

-- ============ CAMERA ============
RunService:BindToRenderStep(CAM_BIND, Enum.RenderPriority.Camera.Value+1, function(dt)
	local t=os.clock()
	local fov=S.fov
	if S.camZoomPulse then fov=fov+math.sin(t*2)*8 end
	cam.FieldOfView=fov
	if S.camFP then
		local r=getRoot()
		if r then
			local p=r.Position+Vector3.new(0,1.6,0)
			cam.CFrame=CFrame.new(p,p+cam.CFrame.LookVector)
		end
		return
	end
	local cf=cam.CFrame
	if S.camDist~=0 then cf=cf*CFrame.new(0,0,S.camDist) end
	if S.camHeight~=0 then cf=cf*CFrame.new(0,S.camHeight,0) end
	if S.camRoll~=0 then cf=cf*CFrame.Angles(0,0,math.rad(S.camRoll)) end
	if S.camDrift then cf=cf*CFrame.Angles(0,math.rad(math.sin(t*0.5)*10),0) end
	if S.camShake then cf=cf*CFrame.new(math.sin(t*13)*0.25,math.cos(t*17)*0.2,math.sin(t*11)*0.25) end
	cam.CFrame=cf
end)
local AUTO_CAM_MODES={"Orbit","Cinematic","LowAngle","TopDown"}
local function autoCamTick()
	if not S.autoCam then return end
	local r=getRoot(); if not r then return end
	local mode=AUTO_CAM_MODES[((tick()-autoCamStart)/6)%#AUTO_CAM_MODES+1]
	local t=(tick()-autoCamStart)
	if mode=="Orbit" then
		cam.CFrame=CFrame.new(r.Position+Vector3.new(math.cos(t*0.4)*12,6,math.sin(t*0.4)*12),r.Position+Vector3.new(0,1.5,0))
	elseif mode=="Cinematic" then
		cam.CFrame=CFrame.new(r.Position+Vector3.new(math.cos(t*0.2)*8,2.5,math.sin(t*0.2)*8),r.Position+Vector3.new(0,2,0))
	elseif mode=="LowAngle" then
		cam.CFrame=CFrame.new(r.Position+Vector3.new(6,0.8,6),r.Position+Vector3.new(0,2.5,0))
	else
		cam.CFrame=CFrame.new(r.Position+Vector3.new(0,18,0.1),r.Position)
	end
end

-- ============ STICK / TP ============
local function stickTick()
	if not S.stick then return end
	if not isAlive(stickTarget) then stickTarget=findNearest(STICK_RANGE) end
	if not stickTarget then return end
	local r,tr=getRoot(),getRoot(stickTarget)
	if not (r and tr) then return end
	local tgt=tr.CFrame*STICK_OFFSET
	r.CFrame=r.CFrame:Lerp(tgt,math.clamp(STICK_LERP*0.01,0,1))
	local h=getHum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end
local function tpLoopTick(dt)
	if not S.tpLoop then return end
	tpAcc=tpAcc+dt
	if tpAcc<2 then return end
	tpAcc=0
	local wp=waypoints[tpIdx]
	if wp then
		local r=getRoot(); if r then r.CFrame=wp end
	end
	tpIdx=(tpIdx%3)+1
end
local function antiAFKTick()
	if not S.antiAFK then return end
	local h=getHum(); if not h then return end
	local mv=Vector3.new(math.sin(tick()*2)*0.2,0,math.cos(tick()*2)*0.2)
	h:Move(mv,true)
end

-- ============ KICK (2 EMOTE) ============
local Kick = {
	Emotes = {
		{ Name = "Dropkick", Id = "133566007754001" },
		{ Name = "MMA Kick", Id = "88347541858075"  },
	},
	Index = 1,
	Power = 3,
	Range = 150,
	Cooldown = 0.5,
	Selected = nil,
}
local lastKick, kickAnim = 0, nil
local function kickTarget()
	local s=Kick.Selected
	if s and s.Parent==Players and getRoot(s) then return s end
	local myRoot=getRoot(); if not myRoot then return nil end
	local best,bestD=nil,Kick.Range
	for _,p in pairs(Players:GetPlayers()) do
		if p~=lp then
			local c=p.Character
			local tr=c and c:FindFirstChild("HumanoidRootPart")
			local th=c and c:FindFirstChildOfClass("Humanoid")
			if tr and th and th.Health>0 then
				local d=(tr.Position-myRoot.Position).Magnitude
				if d<bestD then best,bestD=p,d end
			end
		end
	end
	return best
end
local function playKickAnim(hum,id)
	if not hum then return end
	local anim=Instance.new("Animation")
	anim.AnimationId="rbxassetid://"..id
	local ok,track=pcall(function() return hum:LoadAnimation(anim) end)
	if ok and track then
		if kickAnim then pcall(function() kickAnim:Stop(0.15) end) end
		kickAnim=track
		track.Priority=Enum.AnimationPriority.Action
		track:Play(0.1)
	end
end
local function doKick()
	if tick()-lastKick<Kick.Cooldown then return false,"Cooldown" end
	local target=kickTarget()
	if not target then return false,"No target" end
	local myRoot,tRoot=getRoot(),getRoot(target)
	if not (myRoot and tRoot) then return false,"Respawn" end
	lastKick=tick()
	local dir=tRoot.Position-myRoot.Position
	local flat=Vector3.new(dir.X,0,dir.Z)
	if flat.Magnitude<0.05 then flat=Vector3.new(myRoot.CFrame.LookVector.X,0,myRoot.CFrame.LookVector.Z) end
	flat=flat.Unit
	pcall(function()
		myRoot.CFrame=CFrame.new(myRoot.Position,Vector3.new(tRoot.Position.X,myRoot.Position.Y,tRoot.Position.Z))
	end)
	local e=Kick.Emotes[Kick.Index] or Kick.Emotes[1]
	playKickAnim(getHum(),e.Id)
	local pow=math.clamp(Kick.Power,1,5)*45
	task.spawn(function()
		for i=1,7 do
			local r=getRoot(target)
			if not r then break end
			local v=(flat*pow+Vector3.new(0,pow*0.45,0))*(1-i*0.1)
			pcall(function()
				r.AssemblyLinearVelocity=v
				r.AssemblyAngularVelocity=Vector3.new(math.random(-9,-4),math.random(-6,6),math.random(-9,-4))
			end)
			task.wait(0.05)
		end
	end)
	return true,target.Name,e.Name
end
local function cycleKick()
	Kick.Index=(Kick.Index%#Kick.Emotes)+1
	return Kick.Emotes[Kick.Index]
end

-- ============ UI ============
local main=Instance.new("Frame")
main.Name="Main"; main.Size=UDim2.new(0,540,0,420); main.Position=UDim2.new(0.5,-270,0.5,-210)
main.BackgroundColor3=Color3.fromRGB(18,18,24); main.BorderSizePixel=0; main.Active=true; main.Draggable=true; main.Parent=gui
local mc=Instance.new("UICorner"); mc.CornerRadius=UDim.new(0,10); mc.Parent=main
local ms=Instance.new("UIStroke"); ms.Color=Color3.fromRGB(90,120,255); ms.Thickness=1; ms.Parent=main

local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,34); bar.BackgroundColor3=Color3.fromRGB(26,26,36); bar.BorderSizePixel=0; bar.Parent=main
local bc=Instance.new("UICorner"); bc.CornerRadius=UDim.new(0,10); bc.Parent=bar
local title=Instance.new("TextLabel"); title.BackgroundTransparency=1; title.Size=UDim2.new(1,-90,1,0); title.Position=UDim2.new(0,12,0,0)
title.Font=Enum.Font.GothamBold; title.TextSize=15; title.TextXAlignment=Enum.TextXAlignment.Left
title.TextColor3=Color3.fromRGB(235,235,245); title.Text="MOVEMENT PANEL  v36  •  "..CREDIT; title.Parent=bar
local minBtn=Instance.new("TextButton"); minBtn.Size=UDim2.new(0,26,0,26); minBtn.Position=UDim2.new(1,-62,0,4)
minBtn.BackgroundColor3=Color3.fromRGB(45,45,62); minBtn.TextColor3=Color3.new(1,1,1); minBtn.Font=Enum.Font.GothamBold
minBtn.TextSize=14; minBtn.Text="-"; minBtn.Parent=bar
local mc2=Instance.new("UICorner"); mc2.CornerRadius=UDim.new(0,6); mc2.Parent=minBtn
local closeBtn=Instance.new("TextButton"); closeBtn.Size=UDim2.new(0,26,0,26); closeBtn.Position=UDim2.new(1,-32,0,4)
closeBtn.BackgroundColor3=Color3.fromRGB(150,55,70); closeBtn.TextColor3=Color3.new(1,1,1); closeBtn.Font=Enum.Font.GothamBold
closeBtn.TextSize=14; closeBtn.Text="X"; closeBtn.Parent=bar
local mc3=Instance.new("UICorner"); mc3.CornerRadius=UDim.new(0,6); mc3.Parent=closeBtn

local tabBar=Instance.new("Frame"); tabBar.Size=UDim2.new(0,104,1,-34); tabBar.Position=UDim2.new(0,0,0,34)
tabBar.BackgroundColor3=Color3.fromRGB(22,22,32); tabBar.BorderSizePixel=0; tabBar.Parent=main
local content=Instance.new("Frame"); content.Size=UDim2.new(1,-104,1,-34); content.Position=UDim2.new(0,104,0,34)
content.BackgroundTransparency=1; content.Parent=main
local cl=Instance.new("UIListLayout"); cl.Padding=UDim.new(0,6); cl.SortOrder=Enum.SortOrder.LayoutOrder; cl.Parent=content

local tabs,tabButtons={},{}
local function addTab(name)
	local btn=Instance.new("TextButton"); btn.Size=UDim2.new(1,-12,0,30); btn.Position=UDim2.new(0,6,0,6)
	btn.BackgroundColor3=Color3.fromRGB(28,28,40); btn.TextColor3=Color3.fromRGB(200,200,215)
	btn.Font=Enum.Font.Gotham; btn.TextSize=12; btn.Text=name; btn.Parent=tabBar
	local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,6); c.Parent=btn
	local page=Instance.new("Frame"); page.Name=name; page.Size=UDim2.new(1,-20,1,-20); page.BackgroundTransparency=1
	page.Visible=false; page.Parent=content
	local lay=Instance.new("UIListLayout"); lay.Padding=UDim.new(0,6); lay.SortOrder=Enum.SortOrder.LayoutOrder; lay.Parent=page
	local pad=Instance.new("UIPadding"); pad.PaddingTop=UDim.new(0,4); pad.Parent=page
	local sc=Instance.new("ScrollingFrame"); sc.Size=UDim2.new(1,0,1,0); sc.BackgroundTransparency=1
	sc.BorderSizePixel=0; sc.ScrollBarThickness=4; sc.CanvasSize=UDim2.new(0,0,0,0); sc.AutomaticCanvasSize=Enum.AutomaticSize.Y; sc.Parent=page
	local inner=Instance.new("Frame"); inner.Size=UDim2.new(1,0,0,0); inner.BackgroundTransparency=1; inner.Parent=sc
	local lay2=Instance.new("UIListLayout"); lay2.Padding=UDim.new(0,6); lay2.SortOrder=Enum.SortOrder.LayoutOrder; lay2.Parent=inner
	local function show()
		for _,p in pairs(tabs) do p.Visible=false end
		for _,b in pairs(tabButtons) do b.BackgroundColor3=Color3.fromRGB(28,28,40) end
		page.Visible=true; btn.BackgroundColor3=Color3.fromRGB(60,85,170)
	end
	btn.MouseButton1Click:Connect(show)
	tabs[name]=page; tabButtons[name]=btn
	return inner,show
end
local function addSection(parent,text)
	local f=Instance.new("Frame"); f.Size=UDim2.new(1,0,0,20); f.BackgroundTransparency=1; f.Parent=parent
	local l=Instance.new("TextLabel"); l.Size=UDim2.new(1,0,1,0); l.BackgroundTransparency=1
	l.Font=Enum.Font.GothamBold; l.TextSize=13; l.TextXAlignment=Enum.TextXAlignment.Left
	l.TextColor3=Color3.fromRGB(140,170,255); l.Text=text; l.Parent=f
	return f
end
local function addToggle(parent,text,default,cb)
	local b=Instance.new("TextButton"); b.Size=UDim2.new(1,0,0,28); b.BackgroundColor3=Color3.fromRGB(30,30,42)
	b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.Gotham; b.TextSize=13; b.TextXAlignment=Enum.TextXAlignment.Left; b.Parent=parent
	local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,6); c.Parent=b
	local state=default
	local function upd()
		b.Text=(state and "[ON]  " or "[OFF] ")..text
		b.BackgroundColor3=state and Color3.fromRGB(45,70,140) or Color3.fromRGB(30,30,42)
	end
	b.MouseButton1Click:Connect(function() state=not state; upd(); if cb then cb(state) end end)
	upd()
	return { Set=function(_,v) state=v; upd(); if cb then cb(state) end end, Get=function() return state end }
end
local function addSlider(parent,text,min,max,default,cb)
	local f=Instance.new("Frame"); f.Size=UDim2.new(1,0,0,40); f.BackgroundTransparency=1; f.Parent=parent
	local l=Instance.new("TextLabel"); l.Size=UDim2.new(1,0,0,16); l.BackgroundTransparency=1
	l.Font=Enum.Font.Gotham; l.TextSize=12; l.TextXAlignment=Enum.TextXAlignment.Left
	l.TextColor3=Color3.fromRGB(220,220,230); l.Parent=f
	local track=Instance.new("Frame"); track.Size=UDim2.new(1,0,0,6); track.Position=UDim2.new(0,0,0,24)
	track.BackgroundColor3=Color3.fromRGB(45,45,60); track.BorderSizePixel=0; track.Parent=f
	local tc=Instance.new("UICorner"); tc.CornerRadius=UDim.new(3,1); tc.Parent=track
	local fill=Instance.new("Frame"); fill.Size=UDim2.new(0.5,0,1,0); fill.BackgroundColor3=Color3.fromRGB(90,120,255)
	fill.BorderSizePixel=0; fill.Parent=track
	local fc=Instance.new("UICorner"); fc.CornerRadius=UDim.new(3,1); fc.Parent=fill
	local val=default
	local function upd()
		fill.Size=UDim2.new(math.clamp((val-min)/math.max(max-min,0.001),0,1),0,1,0)
		l.Text=text..": "..((max-min)>=1 and string.format("%.0f",val) or string.format("%.2f",val))
	end
	local dragging=false
	local function setFromX(x)
		local abs=track.AbsolutePosition.X; local w=track.AbsoluteSize.X
		local t=math.clamp((x-abs)/math.max(w,1),0,1)
		val=min+(max-min)*t
		if (max-min)>=1 then val=math.floor(val+0.5) else val=math.floor(val*100+0.5)/100 end
		upd(); if cb then cb(val) end
	end
	track.InputBegan:Connect(function(i)
		if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
			dragging=true; setFromX(i.Position.X)
		end
	end)
	track.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then setFromX(i.Position.X) end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end
	end)
	upd()
	return { Set=function(_,v) val=v; upd(); if cb then cb(v) end end }
end
local function addButton(parent,text,cb)
	local b=Instance.new("TextButton"); b.Size=UDim2.new(1,0,0,30); b.BackgroundColor3=Color3.fromRGB(38,38,54)
	b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.Gotham; b.TextSize=13; b.Text=text; b.Parent=parent
	local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,6); c.Parent=b
	b.MouseButton1Click:Connect(function() if cb then cb(b) end end)
	return b
end

-- TAB: MOVEMENT
local mvPage=select(1,addTab("Movement"))
addSection(mvPage,"FLIGHT")
local tFly=addToggle(mvPage,"Fly (Smooth)",false,function(v) S.fly=v; if v then startFly() else stopFly() end end)
addSlider(mvPage,"Fly Speed",10,250,60,function(v) S.flySpeed=v end)
addSlider(mvPage,"Fly Boost (TUPAK)",1,5,1,function(v) S.flyBoost=v end)
addSection(mvPage,"SPEED")
addToggle(mvPage,"Speed Boost",false,function(v) S.speed=v; applySpeed(v) end)
addSlider(mvPage,"Walk Speed",16,200,50,function(v) S.walkSpeed=v; if S.speed then applySpeed(true) end end)
addToggle(mvPage,"Infinite Jump",false,function(v) S.inf=v; applyInfJump(v) end)
addSection(mvPage,"PHYSICS")
addToggle(mvPage,"Noclip",false,function(v) S.noclip=v; setNoclip(v) end)
addToggle(mvPage,"Walk on Air",false,function(v) S.walkAir=v end)
addToggle(mvPage,"Walk on Water",false,function(v) S.walkWater=v end)
addToggle(mvPage,"No Fall Damage",false,function(v) S.noFall=v; applyNoFall(getHum(),v) end)
addSlider(mvPage,"Gravity %",1,30,15,function(v) S.gravFactor=v; workspace.Gravity=192*v/100 end)
addSection(mvPage,"PROTECTION")
addToggle(mvPage,"Anti Fling",false,function(v) S.noFling=v end)
addToggle(mvPage,"God Mode",false,function(v) applyGod(v) end)
addToggle(mvPage,"Anti Ragdoll",false,function(v) S.antiRagdoll=v end)
addToggle(mvPage,"Auto Respawn",false,function(v) S.autorespawn=v end)
addToggle(mvPage,"Anti AFK",false,function(v) S.antiAFK=v end)

-- TAB: CAMERA
local camPage=select(1,addTab("Camera"))
addSection(camPage,"SETTINGS")
addSlider(camPage,"FOV",30,120,70,function(v) S.fov=v; applyCamSettings() end)
addSlider(camPage,"Camera Height",-10,20,0,function(v) S.camHeight=v end)
addSlider(camPage,"Camera Distance",-10,30,0,function(v) S.camDist=v end)
addSlider(camPage,"Camera Roll",-45,45,0,function(v) S.camRoll=v end)
addToggle(camPage,"Camera Shake",false,function(v) S.camShake=v end)
addToggle(camPage,"Camera Drift",false,function(v) S.camDrift=v end)
addToggle(camPage,"Zoom Pulse",false,function(v) S.camZoomPulse=v end)
addToggle(camPage,"First Person",false,function(v) S.camFP=v end)
addToggle(camPage,"Auto Camera",false,function(v) S.autoCam=v; if v then autoCamStart=tick() end end)
addSection(camPage,"CINEMA")
addToggle(camPage,"HD Color",false,function(v) S.cinemaHD=v; applyCinema() end)
addToggle(camPage,"Depth of Field",false,function(v) S.cinemaDoF=v; applyCinema() end)
addToggle(camPage,"Cinema Bars",false,function(v) S.cinemaBars=v; applyCinema() end)
addToggle(camPage,"Clean Look",false,function(v) S.cinemaClean=v; applyLowGraphics(v) end)
addToggle(camPage,"Bloom",false,function(v) S.cinemaBloom=v; applyCinema() end)
addButton(camPage,"Reset Camera",function()
	S.camHeight=0; S.camDist=0; S.camRoll=0; S.camShake=false; S.camDrift=false; S.camZoomPulse=false; S.camFP=false; S.fov=70
	applyCamSettings()
end)

-- TAB: VISUAL
local visPage=select(1,addTab("Visual"))
addSection(visPage,"ESP")
addToggle(mvPage and visPage or visPage,"Player ESP",false,function(v) S.esp=v; if v then buildESP() else clearESP() end end)
addToggle(visPage,"Hide Other Names",false,function(v) S.hideNames=v; applyHideNames(v) end)
addSection(visPage,"LIGHTING")
addToggle(visPage,"Fullbright",false,function(v) S.fullbright=v; applyFullbright(v) end)
addToggle(visPage,"No Fog",false,function(v) S.noFog=v; applyNoFog(v) end)
addToggle(visPage,"Bright Shader",false,function(v) S.brightShader=v; applyBrightShader(v) end)
addToggle(visPage,"Low Graphics",false,function(v) S.lowGraphics=v; applyLowGraphics(v) end)
addButton(visPage,"Reset Lighting",function()
	applyFullbright(false); applyNoFog(false); applyBrightShader(false); applyLowGraphics(false)
end)

-- TAB: PLAYERS
local plPage=select(1,addTab("Players"))
addSection(plPage,"TARGET")
targetLabel=Instance.new("TextLabel")
targetLabel.Size=UDim2.new(1,0,0,26); targetLabel.BackgroundColor3=Color3.fromRGB(30,30,42)
targetLabel.TextColor3=Color3.fromRGB(200,215,255); targetLabel.Font=Enum.Font.Gotham; targetLabel.TextSize=12
targetLabel.TextXAlignment=Enum.TextXAlignment.Left; targetLabel.Text="Target: (belum dipilih)"; targetLabel.Parent=plPage
local tlc=Instance.new("UICorner"); tlc.CornerRadius=UDim.new(0,6); tlc.Parent=targetLabel
local tlp=Instance.new("UIPadding"); tlp.PaddingLeft=UDim.new(0,8); tlp.Parent=targetLabel

playerListFrame=Instance.new("ScrollingFrame")
playerListFrame.Size=UDim2.new(1,0,0,150); playerListFrame.BackgroundColor3=Color3.fromRGB(24,24,34)
playerListFrame.BorderSizePixel=0; playerListFrame.ScrollBarThickness=4; playerListFrame.CanvasSize=UDim2.new(0,0,0,0)
playerListFrame.AutomaticCanvasSize=Enum.AutomaticSize.Y; playerListFrame.Parent=plPage
local plc=Instance.new("UICorner"); plc.CornerRadius=UDim.new(0,6); plc.Parent=playerListFrame
local pll=Instance.new("UIListLayout"); pll.Padding=UDim.new(0,3); pll.SortOrder=Enum.SortOrder.LayoutOrder; pll.Parent=playerListFrame
local plp=Instance.new("UIPadding"); plp.PaddingTop=UDim.new(0,4); plp.PaddingBottom=UDim.new(0,4); plp.Parent=playerListFrame

local function selectTarget(p)
	selectedPlayer=p
	if targetLabel then
		targetLabel.Text=p and ("Target: "..p.Name) or "Target: (belum dipilih)"
	end
	if p then Kick.Selected=p end
end
local function refreshList()
	if not playerListFrame then return end
	for _,c in ipairs(playerListFrame:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	local i=0
	for _,p in pairs(Players:GetPlayers()) do
		if p~=lp then
			i=i+1
			local b=Instance.new("TextButton")
			b.Size=UDim2.new(1,-12,0,24); b.BackgroundColor3=Color3.fromRGB(34,34,48)
			b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.Gotham; b.TextSize=12
			b.TextXAlignment=Enum.TextXAlignment.Left
			local d=nil
			local r=getRoot()
			local tr=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if r and tr then d=(r.Position-tr.Position).Magnitude end
			b.Text="   "..p.Name..(d and ("   ("..fmtDist(d)..")") or "")
			b.Parent=playerListFrame
			local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,5); c.Parent=b
			local pad=Instance.new("UIPadding"); pad.PaddingLeft=UDim.new(0,4); pad.Parent=b
			b.MouseButton1Click:Connect(function() selectTarget(p) end)
		end
	end
end
addSection(plPage,"ACTIONS")
addButton(plPage,"Pilih Target Terdekat",function()
	local n=findNearest(500)
	if n then selectTarget(n) else targetLabel.Text="Target: (gak ada di dekat)" end
end)
addButton(plPage,"Teleport ke Target",function()
	local t=selectedPlayer or findNearest(500)
	if not t then return end
	local r,tr=getRoot(),getRoot(t)
	if r and tr then r.CFrame=tr.CFrame*CFrame.new(0,0,4) end
end)
addButton(plPage,"Bring Target ke Sini",function()
	local t=selectedPlayer or findNearest(500)
	if not t then return end
	local r,tr=getRoot(),getRoot(t)
	if r and tr then tr.CFrame=r.CFrame*CFrame.new(3,0,0) end
end)
addButton(plPage,"Simpan Waypoint 1",function() local r=getRoot(); if r then waypoints[1]=r.CFrame end end)
addButton(plPage,"Simpan Waypoint 2",function() local r=getRoot(); if r then waypoints[2]=r.CFrame end end)
addButton(plPage,"Simpan Waypoint 3",function() local r=getRoot(); if r then waypoints[3]=r.CFrame end end)
addToggle(plPage,"Stick ke Target",false,function(v)
	S.stick=v
	if v then stickTarget=selectedPlayer or findNearest(STICK_RANGE) else stickTarget=nil end
end)
addToggle(plPage,"TP Loop Waypoint",false,function(v) S.tpLoop=v; tpAcc=0; tpIdx=1 end)
addButton(plPage,"Refresh List",function() refreshList() end)
Players.PlayerAdded:Connect(function() task.wait(1); refreshList() end)
Players.PlayerRemoving:Connect(function() task.wait(0.5); refreshList() end)

-- TAB: KICK
local kickPage=select(1,addTab("Kick"))
addSection(kickPage,"KICK (2 EMOTE)")
local kickBtn=addButton(kickPage,"KICK: Dropkick",function(b)
	local ok,name,em=doKick()
	if ok then b.Text="KICK: "..em.." -> "..name else b.Text="KICK: "..(name or "gagal") end
end)
kickBtn.MouseButton2Click:Connect(function()
	local e=cycleKick()
	kickBtn.Text="KICK: "..e.Name
end)
addSlider(kickPage,"Kick Power",1,5,3,function(v) Kick.Power=v end)
addToggle(kickPage,"Auto Kick (terdekat)",false,function(v)
	S.autoKick=v
end)
addSection(kickPage,"INFO")
local kickInfo=Instance.new("TextLabel")
kickInfo.Size=UDim2.new(1,0,0,44); kickInfo.BackgroundTransparency=1
kickInfo.Font=Enum.Font.Gotham; kickInfo.TextSize=11; kickInfo.TextWrapped=true
kickInfo.TextXAlignment=Enum.TextXAlignment.Left; kickInfo.TextYAlignment=Enum.TextYAlignment.Top
kickInfo.TextColor3=Color3.fromRGB(160,160,180)
kickInfo.Text="Klik = tendang target terpilih (atau terdekat).\nKlik kanan = ganti emot Dropkick <-> MMA Kick."
kickInfo.Parent=kickPage

-- ============ MAIN LOOPS ============
RunService.Heartbeat:Connect(function(dt)
	antiFlingTick()
	noclipTick()
	walkAirTick()
	walkWaterTick()
	stickTick()
	tpLoopTick(dt)
	autoCamTick()
	antiAFKTick()
	if S.autoKick then doKick() end
end)

-- ESP update (jarak + target baru)
task.spawn(function()
	while gui.Parent do
		if S.esp then
			buildESP()
		end
		task.wait(3)
	end
end)
task.spawn(function()
	while gui.Parent do
		if S.esp then
			local r=getRoot()
			for p,tl in pairs(espLabels) do
				if tl and tl.Parent and r then
					local tr=getRoot(p)
					if tr then tl.Text=p.Name.."  ("..fmtDist((r.Position-tr.Position).Magnitude)..")" end
				end
			end
		end
		task.wait(1)
	end
end)
task.spawn(function()
	while gui.Parent do
		if playerListFrame and playerListFrame.Parent then refreshList() end
		task.wait(5)
	end
end)

-- Character hook
lp.CharacterAdded:Connect(function(c)
	hookedHum=nil
	local h=c:WaitForChild("Humanoid")
	local r=c:WaitForChild("HumanoidRootPart")
	hookHum(h)
	applySpeed(S.speed)
	applyInfJump(S.inf)
	applyNoFall(h,S.noFall)
	if S.godMode then task.defer(function() if h.Health<h.MaxHealth then h.Health=h.MaxHealth end end) end
	if S.fly then task.wait(0.4); startFly() end
	if S.noclip then task.wait(0.4); setNoclip(true) end
end)
if lp.Character then
	local h=lp.Character:FindFirstChildOfClass("Humanoid")
	if h then hookHum(h) end
end

-- ============ KEYBOARD ============
UIS.InputBegan:Connect(function(i,gpe)
	if gpe then return end
	if i.KeyCode==Enum.KeyCode.E then
		S.fly=not S.fly
		if S.fly then startFly() else stopFly() end
		if tFly and tFly.Set then tFly.Set(S.fly) end
	elseif i.KeyCode==Enum.KeyCode.X then
		S.noclip=not S.noclip; setNoclip(S.noclip)
	elseif i.KeyCode==Enum.KeyCode.K then
		local ok,name,em=doKick()
		if ok and kickBtn then kickBtn.Text="KICK: "..em.." -> "..name end
	elseif i.KeyCode==Enum.KeyCode.Y then
		S.speed=not S.speed; applySpeed(S.speed)
	end
end)
UIS.InputBegan:Connect(function(i,gpe)
	if gpe then return end
	if i.UserInputType==Enum.UserInputType.Keyboard then
		if i.KeyCode==Enum.KeyCode.W then upHeld=true end
		if i.KeyCode==Enum.KeyCode.S then downHeld=true end
	end
end)
UIS.InputEnded:Connect(function(i,gpe)
	if i.UserInputType==Enum.UserInputType.Keyboard then
		if i.KeyCode==Enum.KeyCode.W then upHeld=false end
		if i.KeyCode==Enum.KeyCode.S then downHeld=false end
	end
end)

-- ============ WINDOW ============
local minimized=false
minBtn.MouseButton1Click:Connect(function()
	minimized=not minimized
	if minimized then
		content.Visible=false; tabBar.Visible=false
		main.Size=UDim2.new(0,540,0,34)
		minBtn.Text="+"
	else
		content.Visible=true; tabBar.Visible=true
		main.Size=UDim2.new(0,540,0,420)
		minBtn.Text="-"
	end
end)
closeBtn.MouseButton1Click:Connect(function()
	stopFly()
	if infCon then infCon:Disconnect(); infCon=nil end
	applyCamSettings()
	gui:Destroy()
end)

-- Intro
if CFG.intro then
	local splash=Instance.new("Frame")
	splash.Size=UDim2.new(1,0,1,0); splash.BackgroundColor3=Color3.fromRGB(12,12,18)
	splash.BorderSizePixel=0; splash.ZIndex=50; splash.Parent=gui
	local st=Instance.new("TextLabel")
	st.Size=UDim2.new(1,0,0,40); st.BackgroundTransparency=1; st.ZIndex=51
	st.Font=Enum.Font.GothamBold; st.TextSize=22; st.TextColor3=Color3.fromRGB(140,175,255)
	st.Text="MOVEMENT PANEL v36"; st.Parent=splash
	local sc2=Instance.new("TextLabel")
	sc2.Size=UDim2.new(1,0,0,24); sc2.Position=UDim2.new(0,0,0,44); sc2.BackgroundTransparency=1; sc2.ZIndex=51
	sc2.Font=Enum.Font.Gotham; sc2.TextSize=14; sc2.TextColor3=Color3.fromRGB(200,200,215)
	sc2.Text="by "..CREDIT; sc2.Parent=splash
	task.delay(1.2,function()
		local tw=TweenService:Create(splash,TweenInfo.new(0.4,Enum.EasingStyle.Quad),{BackgroundTransparency=1})
		tw:Play()
		task.wait(0.4)
		splash:Destroy()
	end)
end

-- default tab
if tabButtons["Movement"] then
	for _,p in pairs(tabs) do p.Visible=false end
	tabs["Movement"].Visible=true
	if tabButtons["Movement"] then tabButtons["Movement"].BackgroundColor3=Color3.fromRGB(60,85,170) end
end
currentTab="Movement"
applyCamSettings()
refreshList()

return gui