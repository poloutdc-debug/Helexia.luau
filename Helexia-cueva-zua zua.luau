local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LocalPlayer = Players.LocalPlayer
end

local function getSafeGuiParent()
	local okGH, gh = pcall(function()
		if type(gethui) == "function" then
			return gethui()
		end
		return nil
	end)
	if okGH and typeof(gh) == "Instance" then
		return gh
	end

	local okCG, cg = pcall(function()
		local CoreGuiService = game:GetService("CoreGui")
		local f = Instance.new("Folder")
		f.Name = "HelexiaGuiCheck"
		f.Parent = CoreGuiService
		f:Destroy()
		return CoreGuiService
	end)
	if okCG and typeof(cg) == "Instance" then
		return cg
	end

	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		pcall(function()
			pg = LocalPlayer:WaitForChild("PlayerGui", 5)
		end)
	end
	return pg
end

local guiParent = getSafeGuiParent()
if not guiParent then
	return
end

local MIN_REACH = 1
local MAX_REACH = 100
local PLAYER_RECOMMENDED_REACH = 4
local GK_RECOMMENDED_REACH = 13
local DEFAULT_NORMAL_SPEED = 20
local DEFAULT_FOV = 70

local currentReach = PLAYER_RECOMMENDED_REACH
local showReachRing = false
local invisibleActive = false
local hideOtherPlayersLagActive = false

local autoBackShotEnabled = false
local autoDefensaEnabled = false
local autoPassEnabled = false
local autoTimingEnabled = false
local sombreritoBtnEnabled = false
local fakeShotBtnEnabled = false
local sombreritoLocked = false
local autoPassLocked = false
local autoTimingLocked = false
local fakeShotLocked = false
local followBallCamEnabled = false
local fovVal = DEFAULT_FOV

local visualPlayersEnabled = false
local visualBallsEnabled = false

local walkSpeedVal = DEFAULT_NORMAL_SPEED
local jumpPowerVal = 50

local savedCharacterStates = {}
local savedHumanoidState = nil
local hiddenPlayersCache = {}

local C_BACKDROP = Color3.fromRGB(24, 27, 29)
local C_SIDEBAR = Color3.fromRGB(30, 34, 37)
local C_MAIN = Color3.fromRGB(35, 39, 43)
local C_CARD = Color3.fromRGB(45, 50, 55)
local C_CARD_ACTIVE = Color3.fromRGB(54, 61, 67)
local C_MINT = Color3.fromRGB(62, 196, 134)
local C_MINT_DARK = Color3.fromRGB(38, 108, 76)
local C_CELESTE = Color3.fromRGB(116, 178, 206)
local C_AMBER = Color3.fromRGB(214, 168, 79)
local C_TEXT = Color3.fromRGB(242, 246, 248)
local C_SUB = Color3.fromRGB(162, 172, 180)
local C_BORDER = Color3.fromRGB(66, 73, 80)

local F_TITLE = Enum.Font.GothamBold
local F_LABEL = Enum.Font.GothamMedium
local F_DESC = Enum.Font.Gotham

local existingGui = guiParent:FindFirstChild("PolotMenuGui")
if existingGui then
	pcall(function() existingGui:Destroy() end)
end

local currentGameName = "Juego"
task.spawn(function()
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	if ok and info and type(info.Name) == "string" and #info.Name > 0 then
		currentGameName = info.Name
	end
end)

local realFps = 60
local fpsFrameCount = 0
local fpsElapsed = 0

local cachedTM = nil
local cachedTW = nil
local lastModuleLookup = 0

local function getGameModules()
	local now = os.clock()
	if cachedTM and cachedTW and (now - lastModuleLookup < 4.0) then
		return cachedTM, cachedTW
	end
	lastModuleLookup = now

	local tool = nil
	local char = LocalPlayer and LocalPlayer.Character
	local backpack = LocalPlayer and LocalPlayer:FindFirstChild("Backpack")

	if char then
		for _, item in ipairs(char:GetChildren()) do
			if item:IsA("Tool") then
				tool = item
				break
			end
		end
	end
	if not tool and backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") then
				tool = item
				break
			end
		end
	end

	if tool and tool.Parent then
		pcall(function()
			local tmMod = tool.Parent:FindFirstChild("ToolManagment")
			if tmMod and tmMod:IsA("ModuleScript") then
				cachedTM = require(tmMod)
			end
		end)
		pcall(function()
			local mm = tool.Parent:FindFirstChild("Module_Management")
			local twMod = mm and mm:FindFirstChild("Tweening")
			if twMod and twMod:IsA("ModuleScript") then
				cachedTW = require(twMod)
			end
		end)
	end

	return cachedTM, cachedTW
end

local Out = Enum.EasingDirection.Out
local Quad = Enum.EasingStyle.Quad
local InOut = Enum.EasingDirection.InOut
local Linear = Enum.EasingStyle.Linear

local v5 = CFrame.new(0.5, -1.5, 1) * CFrame.fromEulerAnglesXYZ(-0.785, -0.5, 0)
local v6 = CFrame.new(0.5, -1.5, -1) * CFrame.fromEulerAnglesXYZ(0.3490658503988659, 0, 0)
local v7 = CFrame.new(-0.5, -1.5, 1) * CFrame.fromEulerAnglesXYZ(-0.785, 0.5, 0)
local v8 = CFrame.new(-0.5, -1.5, -1) * CFrame.fromEulerAnglesXYZ(0.3490658503988659, 0, 0)

local armWindupRightCF = CFrame.new(1.75, 0.25, -0.5) * CFrame.fromEulerAnglesXYZ(-3.141592653589793, -4, 4)
local armFollowRightCF = CFrame.new(1.75, 0.25, 0.5) * CFrame.fromEulerAnglesXYZ(-3.141592653589793, 4, 4)
local armWindupLeftCF = CFrame.new(-1.75, 0.25, 0.5) * CFrame.fromEulerAnglesXYZ(-3.141592653589793, 4, -4)
local armFollowLeftCF = CFrame.new(-1.75, 0.25, -0.5) * CFrame.fromEulerAnglesXYZ(-3.141592653589793, -4, -4)

local animBusy = false
local fakeShotHolding = false
local fakeShotFootIsRight = true

local function getPreferredFootIsRight(tm)
	if tm and type(tm.check) == "function" then
		local ok, side = pcall(tm.check)
		if ok then
			return side ~= "L"
		end
	end
	return true
end

local function resetShootWelds(tm, tw, useRightFoot, kickPose)
	if tw and type(tw.TweenWeld) == "function" then
		pcall(function()
			if useRightFoot then
				tw.TweenWeld("Right Leg", kickPose or v6, CFrame.new(0.5, -2, 0), InOut, Linear, 0.1)
			else
				tw.TweenWeld("Left Leg", kickPose or v8, CFrame.new(-0.5, -2, 0), InOut, Linear, 0.1)
			end
			tw.TweenWeld("Right Arm", armFollowRightCF, CFrame.new(1.5, 0, 0), InOut, Linear, 0.1)
			tw.TweenWeld("Left Arm", armFollowLeftCF, CFrame.new(-1.5, 0, 0), InOut, Linear, 0.1)
		end)
	end
	if tm and type(tm.ResetWelds) == "function" then
		task.delay(0.11, function()
			pcall(tm.ResetWelds)
		end)
	end
end

local function playShootFullAnim(char)
	if animBusy or not char then return end
	animBusy = true
	task.delay(0.32, function()
		animBusy = false
	end)

	local tm, tw = getGameModules()
	local useRight = getPreferredFootIsRight(tm)

	if tw and type(tw.TweenWeld) == "function" then
		pcall(function()
			if useRight then
				tw.TweenWeld("Right Leg", CFrame.new(0.5, -2, 0), v5, Out, Quad, 0.08)
			else
				tw.TweenWeld("Left Leg", CFrame.new(-0.5, -2, 0), v7, Out, Quad, 0.08)
			end
			tw.TweenWeld("Right Arm", CFrame.new(1.5, 0, 0), armWindupRightCF, Out, Quad, 0.08)
			tw.TweenWeld("Left Arm", CFrame.new(-1.5, 0, 0), armWindupLeftCF, Out, Quad, 0.08)
		end)

		task.delay(0.09, function()
			pcall(function()
				if useRight then
					tw.TweenWeld("Right Leg", v5, v6, Out, Quad, 0.06)
				else
					tw.TweenWeld("Left Leg", v7, v8, Out, Quad, 0.06)
				end
				tw.TweenWeld("Right Arm", armWindupRightCF, armFollowRightCF, Out, Quad, 0.06)
				tw.TweenWeld("Left Arm", armWindupLeftCF, armFollowLeftCF, Out, Quad, 0.06)
			end)

			task.delay(0.15, function()
				resetShootWelds(tm, tw, useRight, useRight and v6 or v8)
			end)
		end)
		return
	end

	local torso = char:FindFirstChild("Torso")
	local hip = torso and torso:FindFirstChild("Right Hip")
	if hip and hip:IsA("Motor6D") then
		local origC0 = hip.C0
		pcall(function()
			hip.C0 = origC0 * CFrame.Angles(-1.0, 0, 0.22)
		end)
		task.delay(0.08, function()
			if hip.Parent then
				pcall(function() hip.C0 = origC0 * CFrame.Angles(0.85, 0, -0.18) end)
			end
		end)
		task.delay(0.18, function()
			if hip.Parent then
				pcall(function() hip.C0 = origC0 end)
			end
		end)
	end
end

local function startFakeShotWindup()
	local char = LocalPlayer and LocalPlayer.Character
	if not char or fakeShotHolding then return end
	fakeShotHolding = true
	animBusy = true

	local tm, tw = getGameModules()
	fakeShotFootIsRight = getPreferredFootIsRight(tm)

	if tw and type(tw.TweenWeld) == "function" then
		pcall(function()
			if fakeShotFootIsRight then
				tw.TweenWeld("Right Leg", CFrame.new(0.5, -2, 0), v5, Out, Quad, 0.09)
			else
				tw.TweenWeld("Left Leg", CFrame.new(-0.5, -2, 0), v7, Out, Quad, 0.09)
			end
			tw.TweenWeld("Right Arm", CFrame.new(1.5, 0, 0), armWindupRightCF, Out, Quad, 0.09)
			tw.TweenWeld("Left Arm", CFrame.new(-1.5, 0, 0), armWindupLeftCF, Out, Quad, 0.09)
		end)
	end
end

local function releaseFakeShotKick()
	if not fakeShotHolding then return end
	fakeShotHolding = false

	local char = LocalPlayer and LocalPlayer.Character
	if not char then
		animBusy = false
		return
	end

	local tm, tw = getGameModules()
	local useRight = fakeShotFootIsRight
	local kickCF = useRight and v6 or v8

	if tw and type(tw.TweenWeld) == "function" then
		pcall(function()
			if useRight then
				tw.TweenWeld("Right Leg", v5, kickCF, Out, Quad, 0.06)
			else
				tw.TweenWeld("Left Leg", v7, kickCF, Out, Quad, 0.06)
			end
			tw.TweenWeld("Right Arm", armWindupRightCF, armFollowRightCF, Out, Quad, 0.06)
			tw.TweenWeld("Left Arm", armWindupLeftCF, armFollowLeftCF, Out, Quad, 0.06)
		end)

		task.delay(0.15, function()
			resetShootWelds(tm, tw, useRight, kickCF)
			animBusy = false
		end)
	else
		animBusy = false
	end
end

local cachedTPSBalls = {}
local lastBallScan = 0

local function isValidTPSBallPart(obj)
	if not obj or not obj:IsA("BasePart") then return false end
	if obj.Name == "TPS" then return true end
	if string.find(string.lower(obj.Name), "tps") and obj.Size.Magnitude < 25 then
		return true
	end
	return false
end

local function scanBallsFast()
	local balls = {}
	local idx = 0

	for _, child in ipairs(workspace:GetChildren()) do
		if isValidTPSBallPart(child) then
			idx += 1
			balls[idx] = child
		elseif child:IsA("Folder") or child:IsA("Model") then
			for _, sub in ipairs(child:GetChildren()) do
				if isValidTPSBallPart(sub) then
					idx += 1
					balls[idx] = sub
				end
			end
		end
	end

	if idx == 0 then
		pcall(function()
			for _, desc in ipairs(workspace:GetDescendants()) do
				if isValidTPSBallPart(desc) then
					idx += 1
					balls[idx] = desc
					if idx >= 12 then break end
				end
			end
		end)
	end

	return balls
end

local function getAllTPSBalls()
	local now = os.clock()
	if now - lastBallScan < 2.2 then
		local valid = {}
		local idx = 0
		for _, b in ipairs(cachedTPSBalls) do
			if b and b.Parent then
				idx += 1
				valid[idx] = b
			end
		end
		if idx > 0 then
			cachedTPSBalls = valid
			return cachedTPSBalls
		end
	end
	lastBallScan = now
	cachedTPSBalls = scanBallsFast()
	return cachedTPSBalls
end

pcall(function()
	workspace.DescendantAdded:Connect(function(desc)
		if isValidTPSBallPart(desc) then
			table.insert(cachedTPSBalls, desc)
		end
	end)
end)

local function getClosestTPSBall(fromPos)
	if not fromPos then return nil end
	local bestBall = nil
	local bestDist = math.huge
	for _, ball in ipairs(getAllTPSBalls()) do
		if ball and ball.Parent then
			local d = (ball.Position - fromPos).Magnitude
			if d < bestDist then
				bestDist = d
				bestBall = ball
			end
		end
	end
	return bestBall, bestDist
end

_G.PolotMenuReach = currentReach

local BODY_PART_NAMES = {
	"Right Leg",
	"Left Leg",
	"Torso",
	"UpperTorso",
	"LowerTorso",
	"Right Arm",
	"Left Arm",
}

local function getCharacterBodyParts()
	local char = LocalPlayer and LocalPlayer.Character
	if not char then return nil, nil, nil, nil, {} end
	local root = char:FindFirstChild("HumanoidRootPart")
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local head = char:FindFirstChild("Head")
	local parts = {}
	local idx = 0
	for _, partName in ipairs(BODY_PART_NAMES) do
		local p = char:FindFirstChild(partName)
		if p and p:IsA("BasePart") then
			idx += 1
			parts[idx] = p
		end
	end
	return char, root, humanoid, head, parts
end

local function isBallInsideReach(ball, rootPos, reachSize)
	if not ball or not ball:IsA("BasePart") or not rootPos then return false end
	local ballRadius = math.max(ball.Size.X, ball.Size.Y, ball.Size.Z) * 0.5
	local horizontalDist = Vector2.new(ball.Position.X - rootPos.X, ball.Position.Z - rootPos.Z).Magnitude
	local halfHeight = math.max(reachSize * 0.5, 1.5)
	local verticalDist = math.abs(ball.Position.Y - rootPos.Y)
	return (horizontalDist <= reachSize + ballRadius) and (verticalDist <= halfHeight + ballRadius)
end

local reachRingFolder = Instance.new("Folder")
reachRingFolder.Name = "PolotReachRing"
reachRingFolder.Parent = workspace:FindFirstChildOfClass("Camera") or workspace

local reachRingPart = nil

local function destroyReachRing()
	if reachRingPart and reachRingPart.Parent then
		pcall(function() reachRingPart:Destroy() end)
	end
	reachRingPart = nil
end

local function ensureReachRing()
	if reachRingPart and reachRingPart.Parent then
		return reachRingPart
	end
	local p = Instance.new("Part")
	p.Name = "FlatReachCircle"
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.SmoothPlastic
	p.Color = C_MINT
	p.Transparency = 0.76
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Anchored = true
	p.Size = Vector3.new(currentReach, currentReach * 2, currentReach * 2)
	p.Parent = reachRingFolder
	reachRingPart = p
	return p
end

local function updateReachRing(root)
	if not showReachRing then
		destroyReachRing()
		return
	end
	if not root then return end
	local ring = ensureReachRing()
	local diameter = currentReach * 2
	ring.Size = Vector3.new(currentReach, diameter, diameter)
	ring.CFrame = CFrame.new(root.Position.X, root.Position.Y, root.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
end

local canFireTouch = type(firetouchinterest) == "function"

local function triggerPartTouches(bodyParts, targetPart)
	if not canFireTouch then return end
	for _, limb in ipairs(bodyParts) do
		if limb.Parent and targetPart.Parent then
			pcall(function()
				firetouchinterest(limb, targetPart, 0)
				firetouchinterest(limb, targetPart, 1)
			end)
		end
	end
end

local wasBallInsideReach = setmetatable({}, { __mode = "k" })

local function claimBallOwnership(ball)
	if not ball or not LocalPlayer then return end
	local ownerVal = ball:FindFirstChild("Owner")
	if ownerVal and ownerVal:IsA("ObjectValue") and ownerVal.Value ~= LocalPlayer then
		pcall(function()
			ownerVal.Value = LocalPlayer
		end)
		local changeOwner = ReplicatedStorage:FindFirstChild("ChangeOwner")
		if changeOwner and changeOwner:IsA("RemoteEvent") then
			pcall(function()
				changeOwner:FireServer(ball)
			end)
		end
	end
end

local function hasOpponentNearBall(ball, rootPos)
	if not ball or not rootPos or not LocalPlayer then return false end
	local reachLimit = math.max(currentReach + 4, 8)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local otherRoot = plr.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot then
				local distToMe = (otherRoot.Position - rootPos).Magnitude
				local distToBall = (otherRoot.Position - ball.Position).Magnitude
				if distToMe <= reachLimit or distToBall <= reachLimit then
					return true
				end
			end
		end
	end
	return false
end

local function winTPSAgainstOpponents(ball, rootPos, myBodyParts)
	if not ball or not ball.Parent or not LocalPlayer then return end
	claimBallOwnership(ball)

	if canFireTouch then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				for _, partName in ipairs(BODY_PART_NAMES) do
					local otherLimb = plr.Character:FindFirstChild(partName)
					if otherLimb and otherLimb:IsA("BasePart") then
						pcall(function()
							firetouchinterest(otherLimb, ball, 1)
						end)
					end
				end
			end
		end
		triggerPartTouches(myBodyParts, ball)
	end

	if hasOpponentNearBall(ball, rootPos) and rootPos and not ball.Anchored then
		pcall(function()
			local toMe = rootPos - ball.Position
			if toMe.Magnitude > 0.35 then
				local pullVel = toMe.Unit * math.clamp(toMe.Magnitude * 4.5, 4, 18) + Vector3.new(0, 0.6, 0)
				ball.AssemblyLinearVelocity = pullVel
			end
		end)
	end
end

local function applyControlledShotVelocity(ball, vel, limbName)
	if not ball or not ball.Parent then return end
	local tm = getGameModules()
	pcall(function()
		if not ball.Anchored then
			if tm and type(tm.ApplyForce) == "function" then
				tm.ApplyForce(ball, Vector3.new(5e5, 5e5, 5e5), vel, limbName or "Right Leg", true)
			end
			ball.AssemblyLinearVelocity = vel
		end
	end)
end

local function executeBackShotOnce(char, root, bodyParts, ball)
	playShootFullAnim(char)
	triggerPartTouches(bodyParts, ball)
	claimBallOwnership(ball)

	local look = root and root.CFrame.LookVector or Vector3.new(0, 0, -1)
	local flatBackDir = Vector3.new(-look.X, 0, -look.Z)
	if flatBackDir.Magnitude < 0.001 then
		flatBackDir = Vector3.new(0, 0, 1)
	else
		flatBackDir = flatBackDir.Unit
	end

	local backVel = flatBackDir * 58 + Vector3.new(0, 1.2, 0)
	applyControlledShotVelocity(ball, backVel, "Right Leg")
end

local function executeDefensaClearOnce(char, root, head, bodyParts, ball)
	playShootFullAnim(char)
	triggerPartTouches(bodyParts, ball)
	claimBallOwnership(ball)

	if head and canFireTouch then
		pcall(function()
			firetouchinterest(head, ball, 0)
			firetouchinterest(head, ball, 1)
		end)
	end

	local look = root and root.CFrame.LookVector or Vector3.new(0, 0, -1)
	local clearDir = (look * 0.85 + Vector3.new(0, 0.5, 0)).Unit
	local clearVel = clearDir * 66
	applyControlledShotVelocity(ball, clearVel, "Right Leg")
end

local function executeAutoPassOnce(char, root, bodyParts, ball)
	playShootFullAnim(char)
	triggerPartTouches(bodyParts, ball)
	claimBallOwnership(ball)

	local cam = workspace.CurrentCamera
	local look = (root and root.CFrame.LookVector) or (cam and cam.CFrame.LookVector) or Vector3.new(0, 0, -1)
	local forwardDir = Vector3.new(look.X, 0, look.Z)
	if forwardDir.Magnitude < 0.001 then
		forwardDir = Vector3.new(0, 0, -1)
	else
		forwardDir = forwardDir.Unit
	end

	local forwardPassVel = forwardDir * 25 + Vector3.new(0, 0.9, 0)
	applyControlledShotVelocity(ball, forwardPassVel, "Right Leg")
end

local function executeSombreritoBlast()
	local char, root, _, head, bodyParts = getCharacterBodyParts()
	if not char or not root then return end

	local ball = getClosestTPSBall(root.Position)
	if ball and ball.Parent and isBallInsideReach(ball, root.Position, currentReach) then
		triggerPartTouches(bodyParts, ball)
		claimBallOwnership(ball)

		local r6PlusFiveY = root.Position.Y + 10
		if head then
			r6PlusFiveY = math.max(head.Position.Y + 5, r6PlusFiveY)
		end

		local targetAbovePos = Vector3.new(root.Position.X, r6PlusFiveY, root.Position.Z)
		local delta = targetAbovePos - ball.Position
		local g = math.abs(workspace.Gravity)
		if g < 1 then g = 196.2 end

		local neededUpSpeed = math.sqrt(math.max(2 * g * math.max(delta.Y, 1.5), 18))
		neededUpSpeed = math.clamp(neededUpSpeed, 16, 36)
		local horizVel = Vector3.new(delta.X * 2.2, 0, delta.Z * 2.2)
		if horizVel.Magnitude > 14 then
			horizVel = horizVel.Unit * 14
		end

		applyControlledShotVelocity(ball, Vector3.new(horizVel.X, neededUpSpeed, horizVel.Z), "Torso")
	end
end

local function updateCameraFOVAndFollow(root)
	local cam = workspace.CurrentCamera
	if not cam then return end
	if math.abs(cam.FieldOfView - fovVal) > 0.2 then
		pcall(function()
			cam.FieldOfView = fovVal
		end)
	end

	if followBallCamEnabled and root then
		local ball = getClosestTPSBall(root.Position)
		if ball and ball.Parent then
			pcall(function()
				local camPos = cam.CFrame.Position
				local targetCF = CFrame.lookAt(camPos, ball.Position)
				cam.CFrame = cam.CFrame:Lerp(targetCF, 0.14)
			end)
		end
	end
end

local function applyCharacterVisibility(makeInvisible)
	local char = LocalPlayer and LocalPlayer.Character
	if not char then return end
	local humanoid = char:FindFirstChildOfClass("Humanoid")

	if makeInvisible then
		savedCharacterStates = {}
		if humanoid then
			savedHumanoidState = humanoid.DisplayDistanceType
			pcall(function()
				humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end)
		end

		for _, desc in ipairs(char:GetDescendants()) do
			if desc:IsA("BasePart") or desc:IsA("Decal") then
				if desc.Name ~= "HumanoidRootPart" then
					savedCharacterStates[desc] = { kind = "transparency", value = desc.Transparency }
					pcall(function()
						desc.Transparency = 1
					end)
				end
			elseif desc:IsA("BillboardGui") or desc:IsA("SurfaceGui") then
				savedCharacterStates[desc] = { kind = "enabled", value = desc.Enabled }
				pcall(function()
					desc.Enabled = false
				end)
			end
		end
	else
		if humanoid and savedHumanoidState then
			pcall(function()
				humanoid.DisplayDistanceType = savedHumanoidState
			end)
			savedHumanoidState = nil
		end
		for obj, state in pairs(savedCharacterStates) do
			if obj and obj.Parent then
				pcall(function()
					if state.kind == "transparency" then
						obj.Transparency = state.value
					elseif state.kind == "enabled" then
						obj.Enabled = state.value
					end
				end)
			end
		end
		savedCharacterStates = {}
	end
end

if LocalPlayer then
	pcall(function()
		LocalPlayer.CharacterAdded:Connect(function(newChar)
			fakeShotHolding = false
			animBusy = false
			cachedTM = nil
			cachedTW = nil
			task.delay(0.25, function()
				if invisibleActive then
					applyCharacterVisibility(true)
				end
				local root = newChar:FindFirstChild("HumanoidRootPart")
				if root and showReachRing then
					updateReachRing(root)
				end
			end)
		end)
	end)
end

local lastTripTick = 0
local lastMoveSync = 0
local lastRingTick = 0
local lastFpsTick = 0
local headerMetaLabel = nil

pcall(function()
	RunService.RenderStepped:Connect(function(dt)
		fpsFrameCount += 1
		fpsElapsed += dt
		local now = os.clock()
		if now - lastFpsTick >= 0.65 then
			lastFpsTick = now
			if fpsElapsed > 0 then
				realFps = math.clamp(math.floor((fpsFrameCount / fpsElapsed) + 0.5), 1, 999)
			end
			fpsFrameCount = 0
			fpsElapsed = 0
			if headerMetaLabel and headerMetaLabel.Parent then
				headerMetaLabel.Text = currentGameName .. " • " .. tostring(realFps) .. " FPS"
			end
		end

		local _, root = getCharacterBodyParts()
		if followBallCamEnabled or math.abs((workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView or fovVal) - fovVal) > 0.2 then
			updateCameraFOVAndFollow(root)
		end
	end)
end)

pcall(function()
	RunService.Heartbeat:Connect(function()
		local char, root, humanoid, head, bodyParts = getCharacterBodyParts()
		local now = os.clock()

		if showReachRing and (now - lastRingTick >= 0.05) then
			lastRingTick = now
			updateReachRing(root)
		elseif not showReachRing and reachRingPart then
			destroyReachRing()
		end

		if humanoid and (now - lastMoveSync >= 0.35) then
			lastMoveSync = now
			pcall(function()
				if humanoid.WalkSpeed ~= walkSpeedVal then
					humanoid.WalkSpeed = walkSpeedVal
				end
				if humanoid.UseJumpPower then
					if humanoid.JumpPower ~= jumpPowerVal then
						humanoid.JumpPower = jumpPowerVal
					end
				else
					local targetH = math.max(1, jumpPowerVal * 0.25)
					if math.abs(humanoid.JumpHeight - targetH) > 0.05 then
						humanoid.JumpHeight = targetH
					end
				end
			end)
		end

		_G.PolotMenuReach = currentReach
		if not char or not root or #bodyParts == 0 then return end

		local balls = getAllTPSBalls()
		for _, ball in ipairs(balls) do
			local inside = isBallInsideReach(ball, root.Position, currentReach)
			local prevInside = wasBallInsideReach[ball] == true

			if inside then
				triggerPartTouches(bodyParts, ball)
				if autoTimingEnabled then
					winTPSAgainstOpponents(ball, root.Position, bodyParts)
				end
				if not prevInside then
					wasBallInsideReach[ball] = true
					if autoBackShotEnabled then
						executeBackShotOnce(char, root, bodyParts, ball)
					elseif autoDefensaEnabled then
						executeDefensaClearOnce(char, root, head, bodyParts, ball)
					elseif autoPassEnabled then
						executeAutoPassOnce(char, root, bodyParts, ball)
					end
				end
			elseif prevInside then
				wasBallInsideReach[ball] = false
			end
		end

		if now - lastTripTick >= 0.7 then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character then
					local otherRoot = plr.Character:FindFirstChild("HumanoidRootPart")
					local otherHum = plr.Character:FindFirstChildOfClass("Humanoid")
					if otherRoot and otherHum and otherHum.Health > 0 and isBallInsideReach(otherRoot, root.Position, currentReach) then
						triggerPartTouches(bodyParts, otherRoot)
						local tripRemote = ReplicatedStorage:FindFirstChild("Trip_Player")
						if tripRemote and tripRemote:IsA("RemoteEvent") and _G.ShiftLockPaused then
							lastTripTick = now
							pcall(function()
								tripRemote:FireServer(plr.Character)
							end)
						end
					end
				end
			end
		end
	end)
end)

local playersVisualFolder = Instance.new("Folder")
playersVisualFolder.Name = "PolotVisualPlayers"
playersVisualFolder.Parent = workspace:FindFirstChildOfClass("Camera") or workspace

local ballsVisualFolder = Instance.new("Folder")
ballsVisualFolder.Name = "PolotVisualBalls"
ballsVisualFolder.Parent = workspace:FindFirstChildOfClass("Camera") or workspace

local function clearFolder(folder)
	for _, child in ipairs(folder:GetChildren()) do
		pcall(function() child:Destroy() end)
	end
end

local function refreshPlayersVisual()
	clearFolder(playersVisualFolder)
	if not visualPlayersEnabled or hideOtherPlayersLagActive then return end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			pcall(function()
				local hl = Instance.new("Highlight")
				hl.Name = "PlayerVisual_" .. plr.Name
				hl.Adornee = plr.Character
				hl.FillColor = C_MINT
				hl.OutlineColor = C_TEXT
				hl.FillTransparency = 0.58
				hl.OutlineTransparency = 0.25
				hl.Parent = playersVisualFolder
			end)
		end
	end
end

local function refreshBallsVisual()
	clearFolder(ballsVisualFolder)
	if not visualBallsEnabled then return end

	for _, ball in ipairs(getAllTPSBalls()) do
		pcall(function()
			local hl = Instance.new("Highlight")
			hl.Name = "BallVisual"
			hl.Adornee = ball
			hl.FillColor = C_CELESTE
			hl.OutlineColor = C_TEXT
			hl.FillTransparency = 0.54
			hl.OutlineTransparency = 0.25
			hl.Parent = ballsVisualFolder
		end)
	end
end

local function setSingleOtherPlayerHidden(plr, hide)
	if not plr or plr == LocalPlayer or not plr.Character then return end
	local char = plr.Character
	local hum = char:FindFirstChildOfClass("Humanoid")

	if hide then
		local cache = hiddenPlayersCache[plr] or { props = {} }
		if hum and cache.displayType == nil then
			cache.displayType = hum.DisplayDistanceType
			pcall(function()
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end)
		end
		for _, desc in ipairs(char:GetDescendants()) do
			if desc:IsA("BasePart") or desc:IsA("Decal") then
				if cache.props[desc] == nil then
					cache.props[desc] = {
						kind = "transparency",
						value = desc.Transparency,
						localTrans = desc:IsA("BasePart") and desc.LocalTransparencyModifier or nil,
					}
				end
				pcall(function()
					desc.Transparency = 1
					if desc:IsA("BasePart") then
						desc.LocalTransparencyModifier = 1
					end
				end)
			elseif desc:IsA("BillboardGui") or desc:IsA("SurfaceGui") then
				if cache.props[desc] == nil then
					cache.props[desc] = { kind = "enabled", value = desc.Enabled }
				end
				pcall(function()
					desc.Enabled = false
				end)
			end
		end
		hiddenPlayersCache[plr] = cache
	else
		local cache = hiddenPlayersCache[plr]
		if cache then
			if hum and cache.displayType then
				pcall(function()
					hum.DisplayDistanceType = cache.displayType
				end)
			end
			for obj, st in pairs(cache.props or {}) do
				if obj and obj.Parent then
					pcall(function()
						if st.kind == "transparency" then
							obj.Transparency = st.value
							if st.localTrans ~= nil and obj:IsA("BasePart") then
								obj.LocalTransparencyModifier = st.localTrans
							end
						elseif st.kind == "enabled" then
							obj.Enabled = st.value
						end
					end)
				end
			end
			hiddenPlayersCache[plr] = nil
		end
	end
end

local function applyHideOtherPlayersLag(hide)
	hideOtherPlayersLagActive = hide
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			setSingleOtherPlayerHidden(plr, hide)
		end
	end
	refreshPlayersVisual()
end

pcall(function()
	Players.PlayerAdded:Connect(function(plr)
		if plr ~= LocalPlayer then
			plr.CharacterAdded:Connect(function()
				task.delay(0.2, function()
					if hideOtherPlayersLagActive then
						setSingleOtherPlayerHidden(plr, true)
					end
				end)
			end)
		end
		if visualPlayersEnabled then
			task.defer(refreshPlayersVisual)
		end
	end)

	Players.PlayerRemoving:Connect(function(plr)
		hiddenPlayersCache[plr] = nil
		if visualPlayersEnabled then
			task.defer(refreshPlayersVisual)
		end
	end)
end)

for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= LocalPlayer then
		pcall(function()
			plr.CharacterAdded:Connect(function()
				task.delay(0.2, function()
					if hideOtherPlayersLagActive then
						setSingleOtherPlayerHidden(plr, true)
					end
				end)
			end)
		end)
	end
end

local function applyBorder(obj, radius, strokeCol, thickness)
	pcall(function()
		local c = Instance.new("UICorner")
		c.CornerRadius = radius or UDim.new(0, 8)
		c.Parent = obj
	end)

	if strokeCol then
		pcall(function()
			local s = Instance.new("UIStroke")
			s.Color = strokeCol
			s.Thickness = thickness or 1
			s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			s.Parent = obj
		end)
	end
end

local function bindScrollableList(scrollFrame, listLayout, bottomExtra)
	if not scrollFrame or not listLayout then return end
	local extra = bottomExtra or 16
	local function updateCanvas()
		pcall(function()
			scrollFrame.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + extra)
		end)
	end
	listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
	task.defer(updateCanvas)
end

local function createActionPadWithLock(parentGui, namePrefix, titleText, initialPos, accentColor, isLockedGetter, setLockedSetter)
	local padFrame = Instance.new("Frame")
	padFrame.Name = namePrefix .. "Pad"
	padFrame.Size = UDim2.fromOffset(124, 42)
	padFrame.Position = initialPos
	padFrame.BackgroundColor3 = C_CARD_ACTIVE
	padFrame.BorderSizePixel = 0
	padFrame.Visible = false
	padFrame.Active = true
	padFrame.Parent = parentGui
	applyBorder(padFrame, UDim.new(0, 11), accentColor, 1.5)

	local actionBtn = Instance.new("TextButton")
	actionBtn.Name = namePrefix .. "Action"
	actionBtn.Size = UDim2.new(1, -24, 1, 0)
	actionBtn.Position = UDim2.fromOffset(0, 0)
	actionBtn.BackgroundTransparency = 1
	actionBtn.Text = titleText
	actionBtn.TextColor3 = C_TEXT
	actionBtn.Font = F_TITLE
	actionBtn.TextSize = 11
	actionBtn.AutoButtonColor = false
	actionBtn.Parent = padFrame

	local lockBtn = Instance.new("TextButton")
	lockBtn.Name = namePrefix .. "Lock"
	lockBtn.Size = UDim2.fromOffset(20, 20)
	lockBtn.Position = UDim2.new(1, -22, 0, 2)
	lockBtn.BackgroundColor3 = C_SIDEBAR
	lockBtn.Text = "🔓"
	lockBtn.TextColor3 = C_TEXT
	lockBtn.Font = F_TITLE
	lockBtn.TextSize = 11
	lockBtn.AutoButtonColor = false
	lockBtn.ZIndex = padFrame.ZIndex + 2
	lockBtn.Parent = padFrame
	applyBorder(lockBtn, UDim.new(0, 6), C_BORDER, 1)

	local function refreshLockVisual()
		local locked = isLockedGetter()
		lockBtn.Text = locked and "🔒" or "🔓"
		lockBtn.BackgroundColor3 = locked and C_MINT_DARK or C_SIDEBAR
		local st = lockBtn:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = locked and C_MINT or C_BORDER
		end
	end

	lockBtn.MouseButton1Click:Connect(function()
		setLockedSetter(not isLockedGetter())
		refreshLockVisual()
	end)

	refreshLockVisual()
	return padFrame, actionBtn, lockBtn, refreshLockVisual
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PolotMenuGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999999
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local floatButton = Instance.new("TextButton")
floatButton.Name = "FloatingToggle"
floatButton.Size = UDim2.fromOffset(48, 48)
floatButton.Position = UDim2.new(0.03, 0, 0.36, 0)
floatButton.BackgroundColor3 = C_SIDEBAR
floatButton.TextColor3 = C_TEXT
floatButton.Text = "HH"
floatButton.Font = F_TITLE
floatButton.TextSize = 15
floatButton.Visible = false
floatButton.Active = true
floatButton.Parent = screenGui
applyBorder(floatButton, UDim.new(1, 0), C_MINT, 1.8)

local sombreritoPad, sombreritoActionBtn = createActionPadWithLock(
	screenGui,
	"Sombrerito",
	"Sombrerito",
	UDim2.new(0.75, 0, 0.66, 0),
	C_CELESTE,
	function() return sombreritoLocked end,
	function(v) sombreritoLocked = v end
)

local autoPassPad, autoPassActionBtn = createActionPadWithLock(
	screenGui,
	"AutoPass",
	"Auto Pase OFF",
	UDim2.new(0.75, 0, 0.55, 0),
	C_BORDER,
	function() return autoPassLocked end,
	function(v) autoPassLocked = v end
)

local autoTimingPad, autoTimingActionBtn = createActionPadWithLock(
	screenGui,
	"AutoTiming",
	"Auto timing OFF",
	UDim2.new(0.75, 0, 0.33, 0),
	C_MINT,
	function() return autoTimingLocked end,
	function(v) autoTimingLocked = v end
)

local fakeShotPad, fakeShotActionBtn = createActionPadWithLock(
	screenGui,
	"FakeShot",
	"Tiro Falso",
	UDim2.new(0.75, 0, 0.44, 0),
	C_AMBER,
	function() return fakeShotLocked end,
	function(v) fakeShotLocked = v end
)

local function syncAutoPassBtnVisual(enabled)
	autoPassEnabled = enabled
	autoPassActionBtn.Text = enabled and "Auto Pase ON" or "Auto Pase OFF"
	autoPassPad.BackgroundColor3 = enabled and C_MINT_DARK or C_CARD_ACTIVE
	local st = autoPassPad:FindFirstChildOfClass("UIStroke")
	if st then
		st.Color = enabled and C_MINT or C_BORDER
	end
end

local function syncAutoTimingBtnVisual(enabled)
	autoTimingEnabled = enabled
	autoTimingActionBtn.Text = enabled and "Auto timing ON" or "Auto timing OFF"
	autoTimingPad.BackgroundColor3 = enabled and C_MINT_DARK or C_CARD_ACTIVE
	local st = autoTimingPad:FindFirstChildOfClass("UIStroke")
	if st then
		st.Color = enabled and C_MINT or C_BORDER
	end
end

local menuFrame = Instance.new("Frame")
menuFrame.Name = "MenuFrame"
menuFrame.Size = UDim2.fromOffset(600, 332)
menuFrame.Position = UDim2.new(0.13, 0, 0.2, 0)
menuFrame.BackgroundColor3 = C_BACKDROP
menuFrame.BorderSizePixel = 0
menuFrame.Visible = false
menuFrame.Active = true
menuFrame.Parent = screenGui
applyBorder(menuFrame, UDim.new(0, 13), C_BORDER, 1.4)

local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 44)
topBar.Position = UDim2.fromOffset(0, 0)
topBar.BackgroundColor3 = C_SIDEBAR
topBar.BorderSizePixel = 0
topBar.Active = true
topBar.Parent = menuFrame
applyBorder(topBar, UDim.new(0, 13), C_BORDER, 1)

local topCover = Instance.new("Frame")
topCover.Size = UDim2.new(1, 0, 0, 15)
topCover.Position = UDim2.new(0, 0, 1, -15)
topCover.BackgroundColor3 = C_SIDEBAR
topCover.BorderSizePixel = 0
topCover.Parent = topBar

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.fromOffset(8, 8)
statusDot.Position = UDim2.new(0, 14, 0.5, -4)
statusDot.BackgroundColor3 = C_MINT
statusDot.BorderSizePixel = 0
statusDot.Parent = topBar
pcall(function() Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0) end)

local winTitle = Instance.new("TextLabel")
winTitle.Size = UDim2.new(0, 118, 1, 0)
winTitle.Position = UDim2.fromOffset(28, 0)
winTitle.BackgroundTransparency = 1
winTitle.Text = "Helexia Hub"
winTitle.TextColor3 = C_TEXT
winTitle.Font = F_TITLE
winTitle.TextSize = 14
winTitle.TextXAlignment = Enum.TextXAlignment.Left
winTitle.Parent = topBar

local metaBadge = Instance.new("TextLabel")
metaBadge.Size = UDim2.new(1, -242, 0, 24)
metaBadge.Position = UDim2.new(0, 148, 0.5, -12)
metaBadge.BackgroundColor3 = C_CARD
metaBadge.Text = currentGameName .. " • " .. tostring(realFps) .. " FPS"
metaBadge.TextColor3 = C_MINT
metaBadge.Font = F_LABEL
metaBadge.TextSize = 11
metaBadge.TextTruncate = Enum.TextTruncate.AtEnd
metaBadge.Parent = topBar
applyBorder(metaBadge, UDim.new(0, 7), C_BORDER, 1)
headerMetaLabel = metaBadge

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.fromOffset(26, 26)
minBtn.Position = UDim2.new(1, -68, 0.5, -13)
minBtn.BackgroundColor3 = C_CARD
minBtn.TextColor3 = C_TEXT
minBtn.Text = "-"
minBtn.Font = F_TITLE
minBtn.TextSize = 14
minBtn.Parent = topBar
applyBorder(minBtn, UDim.new(0, 7), C_BORDER, 1)

local isCompact = false
minBtn.MouseButton1Click:Connect(function()
	isCompact = not isCompact
	menuFrame.Size = isCompact and UDim2.fromOffset(600, 44) or UDim2.fromOffset(600, 332)
end)

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseButton"
closeBtn.Size = UDim2.fromOffset(26, 26)
closeBtn.Position = UDim2.new(1, -36, 0.5, -13)
closeBtn.BackgroundColor3 = C_CARD
closeBtn.TextColor3 = C_TEXT
closeBtn.Text = "X"
closeBtn.Font = F_TITLE
closeBtn.TextSize = 12
closeBtn.Parent = topBar
applyBorder(closeBtn, UDim.new(0, 7), C_BORDER, 1)

closeBtn.MouseButton1Click:Connect(function()
	menuFrame.Visible = false
end)

local sideNavContainer = Instance.new("Frame")
sideNavContainer.Name = "SideNavContainer"
sideNavContainer.Size = UDim2.new(0, 162, 1, -45)
sideNavContainer.Position = UDim2.fromOffset(0, 45)
sideNavContainer.BackgroundColor3 = C_SIDEBAR
sideNavContainer.BorderSizePixel = 0
sideNavContainer.Active = true
sideNavContainer.Parent = menuFrame

local searchBox = Instance.new("TextBox")
searchBox.Name = "SearchBox"
searchBox.Size = UDim2.new(1, -16, 0, 28)
searchBox.Position = UDim2.fromOffset(8, 8)
searchBox.BackgroundColor3 = C_CARD
searchBox.TextColor3 = C_TEXT
searchBox.PlaceholderText = "Buscar opciones..."
searchBox.PlaceholderColor3 = C_SUB
searchBox.Text = ""
searchBox.Font = F_DESC
searchBox.TextSize = 11
searchBox.ClearTextOnFocus = false
searchBox.Parent = sideNavContainer
applyBorder(searchBox, UDim.new(0, 7), C_BORDER, 1)

local sideNav = Instance.new("ScrollingFrame")
sideNav.Name = "SideNav"
sideNav.Size = UDim2.new(1, 0, 1, -42)
sideNav.Position = UDim2.fromOffset(0, 42)
sideNav.BackgroundTransparency = 1
sideNav.BorderSizePixel = 0
sideNav.ScrollBarThickness = 4
sideNav.ScrollBarImageColor3 = C_MINT
sideNav.ScrollingDirection = Enum.ScrollingDirection.Y
sideNav.ElasticBehavior = Enum.ElasticBehavior.Always
sideNav.AutomaticCanvasSize = Enum.AutomaticSize.Y
sideNav.CanvasSize = UDim2.new(0, 0, 0, 0)
sideNav.Active = true
sideNav.Parent = sideNavContainer

local sidePad = Instance.new("UIPadding")
sidePad.PaddingTop = UDim.new(0, 4)
sidePad.PaddingBottom = UDim.new(0, 18)
sidePad.PaddingLeft = UDim.new(0, 8)
sidePad.PaddingRight = UDim.new(0, 8)
sidePad.Parent = sideNav

local sideLayout = Instance.new("UIListLayout")
sideLayout.Padding = UDim.new(0, 5)
sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
sideLayout.Parent = sideNav
bindScrollableList(sideNav, sideLayout, 24)

local rightPanel = Instance.new("Frame")
rightPanel.Name = "RightPanel"
rightPanel.Size = UDim2.new(1, -163, 1, -45)
rightPanel.Position = UDim2.fromOffset(163, 45)
rightPanel.BackgroundColor3 = C_MAIN
rightPanel.BorderSizePixel = 0
rightPanel.Active = true
rightPanel.Parent = menuFrame

local subPages = {}
local navItems = {}
local searchableRows = {}
local activeSliderUpdater = nil

local function registerSearchableRow(rowObj, pageKey, textBlob)
	table.insert(searchableRows, {
		row = rowObj,
		pageKey = pageKey,
		keywords = string.lower(textBlob or ""),
	})
end

local function createSubPage(key)
	local page = Instance.new("ScrollingFrame")
	page.Name = key .. "Page"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = C_MINT
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.ElasticBehavior = Enum.ElasticBehavior.Always
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.Active = true
	page.Visible = false
	page.Parent = rightPanel

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 22)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = page

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 7)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page
	bindScrollableList(page, layout, 28)

	subPages[key] = page
	return page
end

local function selectCategory(key)
	for k, page in pairs(subPages) do
		page.Visible = (k == key)
	end
	for k, item in pairs(navItems) do
		local st = item.btn:FindFirstChildOfClass("UIStroke")
		if k == key then
			item.btn.BackgroundColor3 = C_MINT_DARK
			item.btn.BackgroundTransparency = 0
			item.lbl.TextColor3 = C_TEXT
			item.dot.BackgroundColor3 = C_MINT
			if st then st.Color = C_MINT end
		else
			item.btn.BackgroundColor3 = C_CARD
			item.btn.BackgroundTransparency = 0.35
			item.lbl.TextColor3 = C_SUB
			item.dot.BackgroundColor3 = C_BORDER
			if st then st.Color = C_BORDER end
		end
	end
end

local navOrderCounter = 0
local function createCategoryButton(key, labelText)
	navOrderCounter += 1
	local btn = Instance.new("TextButton")
	btn.Name = key .. "Nav"
	btn.LayoutOrder = navOrderCounter
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.BackgroundColor3 = C_CARD
	btn.BackgroundTransparency = 0.35
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.Parent = sideNav
	applyBorder(btn, UDim.new(0, 8), C_BORDER, 1)

	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(7, 7)
	dot.Position = UDim2.new(0, 10, 0.5, -3.5)
	dot.BackgroundColor3 = C_BORDER
	dot.BorderSizePixel = 0
	dot.Parent = btn
	pcall(function() Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0) end)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -24, 1, 0)
	lbl.Position = UDim2.fromOffset(23, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = C_SUB
	lbl.Font = F_LABEL
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = btn

	btn.MouseButton1Click:Connect(function()
		selectCategory(key)
	end)

	navItems[key] = { btn = btn, lbl = lbl, dot = dot }
	return btn
end

local function createCategoryHeading(parent, titleText, descText, order)
	local box = Instance.new("Frame")
	box.LayoutOrder = order or 1
	box.Size = UDim2.new(1, 0, 0, 42)
	box.BackgroundTransparency = 1
	box.Parent = parent

	local big = Instance.new("TextLabel")
	big.Size = UDim2.new(1, 0, 0, 20)
	big.Position = UDim2.fromOffset(2, 0)
	big.BackgroundTransparency = 1
	big.Text = titleText
	big.TextColor3 = C_TEXT
	big.Font = F_TITLE
	big.TextSize = 15
	big.TextXAlignment = Enum.TextXAlignment.Left
	big.Parent = box

	local small = Instance.new("TextLabel")
	small.Size = UDim2.new(1, 0, 0, 16)
	small.Position = UDim2.fromOffset(2, 21)
	small.BackgroundTransparency = 1
	small.Text = descText
	small.TextColor3 = C_SUB
	small.Font = F_DESC
	small.TextSize = 11
	small.TextXAlignment = Enum.TextXAlignment.Left
	small.Parent = box

	return box
end

local function createCheckRow(parent, pageKey, order, titleText, descText, initialState, onToggle)
	local row = Instance.new("TextButton")
	row.LayoutOrder = order or 2
	row.Size = UDim2.new(1, 0, 0, 46)
	row.BackgroundColor3 = C_CARD
	row.Text = ""
	row.AutoButtonColor = false
	row.Parent = parent
	applyBorder(row, UDim.new(0, 9), C_BORDER, 1)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -68, 0, 18)
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.BackgroundTransparency = 1
	lbl.Text = titleText
	lbl.TextColor3 = C_TEXT
	lbl.Font = F_LABEL
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(1, -68, 0, 15)
	desc.Position = UDim2.fromOffset(12, 24)
	desc.BackgroundTransparency = 1
	desc.Text = descText
	desc.TextColor3 = C_SUB
	desc.Font = F_DESC
	desc.TextSize = 11
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.Parent = row

	local track = Instance.new("Frame")
	track.Size = UDim2.fromOffset(42, 22)
	track.Position = UDim2.new(1, -54, 0.5, -11)
	track.BackgroundColor3 = initialState and C_MINT or C_MAIN
	track.Parent = row
	applyBorder(track, UDim.new(1, 0), initialState and C_MINT or C_BORDER, 1.2)

	local thumb = Instance.new("Frame")
	thumb.Size = UDim2.fromOffset(16, 16)
	thumb.Position = initialState and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
	thumb.BackgroundColor3 = C_TEXT
	thumb.Parent = track
	pcall(function() Instance.new("UICorner", thumb).CornerRadius = UDim.new(1, 0) end)

	local state = initialState

	local function setState(newVal)
		state = newVal
		track.BackgroundColor3 = state and C_MINT or C_MAIN
		thumb.Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
		local st = track:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = state and C_MINT or C_BORDER
		end
	end

	row.MouseButton1Click:Connect(function()
		state = not state
		setState(state)
		onToggle(state, setState)
	end)

	registerSearchableRow(row, pageKey, titleText .. " " .. descText)
	return row, setState
end

local function createActionRow(parent, pageKey, order, titleText, descText, badgeText, badgeColor, onClick)
	local row = Instance.new("TextButton")
	row.LayoutOrder = order or 2
	row.Size = UDim2.new(1, 0, 0, 46)
	row.BackgroundColor3 = C_CARD
	row.Text = ""
	row.AutoButtonColor = false
	row.Parent = parent
	applyBorder(row, UDim.new(0, 9), C_BORDER, 1)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -98, 0, 18)
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.BackgroundTransparency = 1
	lbl.Text = titleText
	lbl.TextColor3 = C_TEXT
	lbl.Font = F_LABEL
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(1, -98, 0, 15)
	desc.Position = UDim2.fromOffset(12, 24)
	desc.BackgroundTransparency = 1
	desc.Text = descText
	desc.TextColor3 = C_SUB
	desc.Font = F_DESC
	desc.TextSize = 11
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.Parent = row

	local pill = Instance.new("TextLabel")
	pill.Size = UDim2.fromOffset(82, 24)
	pill.Position = UDim2.new(1, -94, 0.5, -12)
	pill.BackgroundColor3 = badgeColor or C_MINT_DARK
	pill.Text = badgeText
	pill.TextColor3 = C_TEXT
	pill.Font = F_LABEL
	pill.TextSize = 11
	pill.Parent = row
	applyBorder(pill, UDim.new(0, 7), C_BORDER, 1)

	row.MouseButton1Click:Connect(function()
		onClick(pill)
	end)

	registerSearchableRow(row, pageKey, titleText .. " " .. descText .. " " .. badgeText)
	return row, pill
end

local function createSliderCard(parent, pageKey, order, titleText, descText, minVal, maxVal, defaultVal, onChanged)
	local card = Instance.new("Frame")
	card.LayoutOrder = order
	card.Size = UDim2.new(1, 0, 0, 66)
	card.BackgroundColor3 = C_CARD
	card.Parent = parent
	applyBorder(card, UDim.new(0, 9), C_BORDER, 1)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -82, 0, 18)
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.BackgroundTransparency = 1
	lbl.Text = titleText
	lbl.TextColor3 = C_TEXT
	lbl.Font = F_LABEL
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(1, -82, 0, 15)
	desc.Position = UDim2.fromOffset(12, 22)
	desc.BackgroundTransparency = 1
	desc.Text = descText
	desc.TextColor3 = C_SUB
	desc.Font = F_DESC
	desc.TextSize = 11
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.Parent = card

	local box = Instance.new("TextBox")
	box.Size = UDim2.fromOffset(58, 22)
	box.Position = UDim2.new(1, -70, 0, 7)
	box.BackgroundColor3 = C_MAIN
	box.TextColor3 = C_MINT
	box.Text = tostring(defaultVal)
	box.Font = F_TITLE
	box.TextSize = 12
	box.ClearTextOnFocus = false
	box.Parent = card
	applyBorder(box, UDim.new(0, 7), C_BORDER, 1)

	local bg = Instance.new("TextButton")
	bg.Size = UDim2.new(1, -24, 0, 12)
	bg.Position = UDim2.fromOffset(12, 45)
	bg.BackgroundColor3 = C_MAIN
	bg.Text = ""
	bg.AutoButtonColor = false
	bg.Parent = card
	pcall(function() Instance.new("UICorner", bg).CornerRadius = UDim.new(1, 0) end)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(math.clamp((defaultVal - minVal) / (maxVal - minVal), 0, 1), 1)
	fill.BackgroundColor3 = C_MINT
	fill.Parent = bg
	pcall(function() Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0) end)

	local knob = Instance.new("TextButton")
	knob.Name = "SliderCircle"
	knob.Size = UDim2.fromOffset(18, 18)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.new(math.clamp((defaultVal - minVal) / (maxVal - minVal), 0, 1), 0, 0.5, 0)
	knob.BackgroundColor3 = C_TEXT
	knob.Text = ""
	knob.AutoButtonColor = false
	knob.ZIndex = bg.ZIndex + 2
	knob.Parent = bg
	applyBorder(knob, UDim.new(1, 0), C_MINT, 2)

	local current = defaultVal

	local function applyVisualPct(pct)
		local cPct = math.clamp(pct, 0, 1)
		fill.Size = UDim2.fromScale(cPct, 1)
		knob.Position = UDim2.new(cPct, 0, 0.5, 0)
	end

	local function setVal(raw, skipCallback)
		local n = tonumber(raw)
		if not n then
			box.Text = tostring(current)
			return
		end
		n = math.clamp(math.floor(n + 0.5), minVal, maxVal)
		current = n
		box.Text = tostring(current)
		applyVisualPct((current - minVal) / (maxVal - minVal))
		if not skipCallback then
			onChanged(current)
		end
	end

	box.FocusLost:Connect(function()
		setVal(box.Text)
	end)

	local function updateFromX(xPos)
		local pct = math.clamp((xPos - bg.AbsolutePosition.X) / math.max(bg.AbsoluteSize.X, 1), 0, 1)
		setVal(minVal + pct * (maxVal - minVal))
	end

	bg.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			updateFromX(input.Position.X)
			activeSliderUpdater = updateFromX
		end
	end)

	knob.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			updateFromX(input.Position.X)
			activeSliderUpdater = updateFromX
		end
	end)

	registerSearchableRow(card, pageKey, titleText .. " " .. descText)
	return function(newExternalVal)
		setVal(newExternalVal, true)
	end
end

createCategoryButton("Reach", "Hitbox / Reach")
local reachPage = createSubPage("Reach")
createCategoryHeading(reachPage, "Hitbox / Reach", "Barra de 1 a 100 con circulo • Radio y altura iguales al valor", 1)

local syncReachSlider = createSliderCard(
	reachPage, "Reach", 2, "Rango y Altura del Iman (1 - 100)", "Mueve el circulo o escribe el tamaño de 1 a 100",
	MIN_REACH, MAX_REACH, currentReach,
	function(val)
		currentReach = val
		_G.PolotMenuReach = currentReach
		if showReachRing then
			local _, root = getCharacterBodyParts()
			updateReachRing(root)
		end
	end
)

createCheckRow(
	reachPage, "Reach", 3, "Ver Hitbox (Cilindro)", "Muestra el cilindro con radio y altura del valor de la barra",
	showReachRing,
	function(active)
		showReachRing = active
		if active then
			local _, root = getCharacterBodyParts()
			updateReachRing(root)
		else
			destroyReachRing()
		end
	end
)

createActionRow(
	reachPage, "Reach", 4, "Reach para Jugador", "Aplica el reach recomendado para jugador (4)",
	"Jug (4)", C_MINT_DARK,
	function(pill)
		currentReach = PLAYER_RECOMMENDED_REACH
		_G.PolotMenuReach = currentReach
		syncReachSlider(currentReach)
		if showReachRing then
			local _, root = getCharacterBodyParts()
			updateReachRing(root)
		end
		pill.Text = "Aplicado"
		task.delay(0.8, function()
			if pill and pill.Parent then pill.Text = "Jug (4)" end
		end)
	end
)

createActionRow(
	reachPage, "Reach", 5, "Reach para GK", "Aplica el reach recomendado para porteria (13)",
	"GK (13)", C_MINT_DARK,
	function(pill)
		currentReach = GK_RECOMMENDED_REACH
		_G.PolotMenuReach = currentReach
		syncReachSlider(currentReach)
		if showReachRing then
			local _, root = getCharacterBodyParts()
			updateReachRing(root)
		end
		pill.Text = "Aplicado"
		task.delay(0.8, function()
			if pill and pill.Parent then pill.Text = "GK (13)" end
		end)
	end
)

createCategoryButton("Teleport", "Transportarse")
local tpPage = createSubPage("Teleport")
createCategoryHeading(tpPage, "Transportarse", "Abre la lista y selecciona un jugador para ir junto a el", 1)

local playersScroll = Instance.new("ScrollingFrame")
playersScroll.LayoutOrder = 3
playersScroll.Size = UDim2.new(1, 0, 0, 100)
playersScroll.BackgroundColor3 = C_BACKDROP
playersScroll.BorderSizePixel = 0
playersScroll.ScrollBarThickness = 3
playersScroll.ScrollBarImageColor3 = C_MINT
playersScroll.Visible = false
playersScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
playersScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
playersScroll.Parent = tpPage
applyBorder(playersScroll, UDim.new(0, 8), C_BORDER, 1)

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 4)
listLayout.SortOrder = Enum.SortOrder.Name
listLayout.Parent = playersScroll
bindScrollableList(playersScroll, listLayout, 14)

local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 5)
listPad.PaddingBottom = UDim.new(0, 5)
listPad.PaddingLeft = UDim.new(0, 5)
listPad.PaddingRight = UDim.new(0, 5)
listPad.Parent = playersScroll

local function teleportToPlayer(targetPlayer)
	local myChar = LocalPlayer and LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local targetChar = targetPlayer and targetPlayer.Character
	local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
	if myRoot and targetRoot then
		pcall(function()
			myRoot.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 3)
		end)
	end
end

local function rebuildPlayersList()
	for _, child in ipairs(playersScroll:GetChildren()) do
		if child:IsA("TextButton") or child:IsA("TextLabel") then
			pcall(function() child:Destroy() end)
		end
	end
	local count = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			count += 1
			local pBtn = Instance.new("TextButton")
			pBtn.Name = plr.Name
			pBtn.Size = UDim2.new(1, 0, 0, 28)
			pBtn.BackgroundColor3 = C_CARD
			pBtn.TextColor3 = C_TEXT
			pBtn.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
			pBtn.Font = F_LABEL
			pBtn.TextSize = 12
			pBtn.Parent = playersScroll
			applyBorder(pBtn, UDim.new(0, 6), C_BORDER, 1)
			pBtn.MouseButton1Click:Connect(function()
				teleportToPlayer(plr)
			end)
		end
	end
	if count == 0 then
		local emptyLbl = Instance.new("TextLabel")
		emptyLbl.Size = UDim2.new(1, 0, 0, 28)
		emptyLbl.BackgroundTransparency = 1
		emptyLbl.Text = "No hay otros jugadores en el servidor"
		emptyLbl.TextColor3 = C_SUB
		emptyLbl.Font = F_DESC
		emptyLbl.TextSize = 12
		emptyLbl.Parent = playersScroll
	end
end

createActionRow(
	tpPage, "Teleport", 2, "Jugadores del Servidor", "Muestra u oculta la lista de jugadores",
	"Lista", C_MINT_DARK,
	function(pill)
		playersScroll.Visible = not playersScroll.Visible
		pill.Text = playersScroll.Visible and "Ocultar" or "Lista"
		if playersScroll.Visible then
			rebuildPlayersList()
		end
	end
)

pcall(function()
	Players.PlayerAdded:Connect(function()
		if playersScroll.Visible then rebuildPlayersList() end
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(function()
			if playersScroll.Visible then rebuildPlayersList() end
		end)
	end)
end)

createCategoryButton("Invisible", "Invisibilidad")
local invisPage = createSubPage("Invisible")
createCategoryHeading(invisPage, "Invisibilidad", "Oculta tu cuerpo, accesorios y nombre en el cliente", 1)

createCheckRow(
	invisPage, "Invisible", 2, "Modo Invisible", "Oculta tu personaje y restaura al desactivar",
	false,
	function(active)
		invisibleActive = active
		applyCharacterVisibility(invisibleActive)
	end
)

createCategoryButton("Visual", "Visuales")
local visualPage = createSubPage("Visual")
createCategoryHeading(visualPage, "Visuales", "Jugadores, balones TPS y anti-lag", 1)

createCheckRow(
	visualPage, "Visual", 2, "Visual Jugadores", "Resalta jugadores en verde menta",
	false,
	function(active)
		visualPlayersEnabled = active
		refreshPlayersVisual()
	end
)

createCheckRow(
	visualPage, "Visual", 3, "Visual TPS (Balon)", "Resalta balones TPS en celeste suave",
	false,
	function(active)
		visualBallsEnabled = active
		refreshBallsVisual()
	end
)

createCheckRow(
	visualPage, "Visual", 4, "Ocultar Jugadores (Anti-Lag)", "Oculta a todos los demas jugadores para reducir lag",
	false,
	function(active)
		applyHideOtherPlayersLag(active)
	end
)

createCategoryButton("Player", "Jugador")
local playerPage = createSubPage("Player")
createCategoryHeading(playerPage, "Jugador", "Velocidad, FOV de jugador, camara y saltos", 1)

local syncSpeedSlider = createSliderCard(
	playerPage, "Player", 2, "Velocidad", "Ajusta velocidad de movimiento (8 - 120)",
	8, 120, walkSpeedVal,
	function(val)
		walkSpeedVal = val
	end
)

createActionRow(
	playerPage, "Player", 3, "Velocidad normal(20)", "Establece la velocidad estandar en 20",
	"Vel 20", C_MINT_DARK,
	function(pill)
		walkSpeedVal = DEFAULT_NORMAL_SPEED
		syncSpeedSlider(DEFAULT_NORMAL_SPEED)
		local hum = LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function() hum.WalkSpeed = DEFAULT_NORMAL_SPEED end)
		end
		pill.Text = "En 20"
		task.delay(0.8, function()
			if pill and pill.Parent then pill.Text = "Vel 20" end
		end)
	end
)

local syncFovSlider = createSliderCard(
	playerPage, "Player", 4, "FOV Jugador", "Campo de vision de camara para jugador (60 - 110)",
	60, 110, fovVal,
	function(val)
		fovVal = val
		local cam = workspace.CurrentCamera
		if cam then
			pcall(function() cam.FieldOfView = fovVal end)
		end
	end
)

createActionRow(
	playerPage, "Player", 5, "FOV Jugador Normal (70)", "Aplica el FOV estandar de jugador (70)",
	"FOV 70", C_MINT_DARK,
	function(pill)
		fovVal = DEFAULT_FOV
		syncFovSlider(DEFAULT_FOV)
		local cam = workspace.CurrentCamera
		if cam then
			pcall(function() cam.FieldOfView = DEFAULT_FOV end)
		end
		pill.Text = "En 70"
		task.delay(0.8, function()
			if pill and pill.Parent then pill.Text = "FOV 70" end
		end)
	end
)

createCheckRow(
	playerPage, "Player", 6, "Seguir balon TPS", "Orienta la camara suavemente hacia el balon TPS",
	false,
	function(active)
		followBallCamEnabled = active
	end
)

createSliderCard(
	playerPage, "Player", 7, "Saltos", "Ajusta potencia de salto (20 - 200)",
	20, 200, jumpPowerVal,
	function(val)
		jumpPowerVal = val
	end
)

createCategoryButton("Gameplay", "Jugabilidad")
local gameplayPage = createSubPage("Gameplay")
createCategoryHeading(gameplayPage, "Jugabilidad", "Auto pase, auto timing, tiro atras, despeje, sombrerito y tiro falso", 1)

local _, setAutoPassMenuCheck = createCheckRow(
	gameplayPage, "Gameplay", 2, "Boton Auto Pase", "Muestra el boton flotante ON/OFF para auto pase",
	false,
	function(active)
		autoPassPad.Visible = active
		if not active then
			syncAutoPassBtnVisual(false)
		end
	end
)

createCheckRow(
	gameplayPage, "Gameplay", 3, "Auto timing", "Gana el TPS cuando un rival se enfrenta contigo y bloquea su toque",
	false,
	function(active)
		autoTimingPad.Visible = active
		syncAutoTimingBtnVisual(active)
	end
)

createCheckRow(
	gameplayPage, "Gameplay", 4, "Auto tiro atras", "1 tiro raso atras al entrar TPS a la reach",
	false,
	function(active)
		autoBackShotEnabled = active
	end
)

createCheckRow(
	gameplayPage, "Gameplay", 5, "Auto despeje", "Despeja con animacion de Shoot al entrar TPS a la reach",
	false,
	function(active)
		autoDefensaEnabled = active
	end
)

createCheckRow(
	gameplayPage, "Gameplay", 6, "Boton Sombrerito", "Sube el balon a altura R6 + 5 studs en reach y cae",
	false,
	function(active)
		sombreritoBtnEnabled = active
		sombreritoPad.Visible = active
	end
)

createCheckRow(
	gameplayPage, "Gameplay", 7, "Boton Tiro Falso", "Manten para preparar tiro; suelta para animar Shoot sin patear",
	false,
	function(active)
		fakeShotBtnEnabled = active
		fakeShotPad.Visible = active
		if not active then
			releaseFakeShotKick()
		end
	end
)

selectCategory("Reach")

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = string.lower(string.gsub(searchBox.Text, "^%s*(.-)%s*$", "%1"))
	if q == "" then
		for _, entry in ipairs(searchableRows) do
			entry.row.Visible = true
		end
		return
	end

	local firstMatchPage = nil
	for _, entry in ipairs(searchableRows) do
		local matched = string.find(entry.keywords, q, 1, true) ~= nil
		entry.row.Visible = matched
		if matched and not firstMatchPage then
			firstMatchPage = entry.pageKey
		end
	end
	if firstMatchPage then
		selectCategory(firstMatchPage)
	end
end)

local draggingFloat = false
local wasDragged = false
local floatDragOrigin = Vector2.zero
local floatButtonOrigin = UDim2.new()

local draggingSombrerito = false
local sombreritoDragged = false
local sombreritoDragOrigin = Vector2.zero
local sombreritoPadOrigin = UDim2.new()

local draggingAutoPass = false
local autoPassDragged = false
local autoPassDragOrigin = Vector2.zero
local autoPassPadOrigin = UDim2.new()

local draggingAutoTiming = false
local autoTimingDragged = false
local autoTimingDragOrigin = Vector2.zero
local autoTimingPadOrigin = UDim2.new()

local draggingFakeShot = false
local fakeShotDragged = false
local fakeShotDragOrigin = Vector2.zero
local fakeShotPadOrigin = UDim2.new()

local draggingMenu = false
local menuDragOrigin = Vector2.zero
local menuFrameOrigin = UDim2.new()

local function isInteractiveGuiChild(target)
	if not target or not target:IsA("GuiObject") then return false end
	if target == menuFrame or target == sideNavContainer or target == rightPanel or target == sideNav then
		return false
	end
	for _, page in pairs(subPages) do
		if target == page then
			return false
		end
	end
	if target:IsA("TextButton") or target:IsA("TextBox") or target:IsA("ImageButton") then
		return true
	end
	return false
end

floatButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingFloat = true
		wasDragged = false
		floatDragOrigin = Vector2.new(input.Position.X, input.Position.Y)
		floatButtonOrigin = floatButton.Position
	end
end)

sombreritoActionBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingSombrerito = true
		sombreritoDragged = false
		sombreritoDragOrigin = Vector2.new(input.Position.X, input.Position.Y)
		sombreritoPadOrigin = sombreritoPad.Position
	end
end)

autoPassActionBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingAutoPass = true
		autoPassDragged = false
		autoPassDragOrigin = Vector2.new(input.Position.X, input.Position.Y)
		autoPassPadOrigin = autoPassPad.Position
	end
end)

autoTimingActionBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingAutoTiming = true
		autoTimingDragged = false
		autoTimingDragOrigin = Vector2.new(input.Position.X, input.Position.Y)
		autoTimingPadOrigin = autoTimingPad.Position
	end
end)

fakeShotActionBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingFakeShot = true
		fakeShotDragged = false
		fakeShotDragOrigin = Vector2.new(input.Position.X, input.Position.Y)
		fakeShotPadOrigin = fakeShotPad.Position
		if fakeShotBtnEnabled then
			startFakeShotWindup()
		end
	end
end)

topBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if input.Target == minBtn or input.Target == closeBtn then return end
		draggingMenu = true
		menuDragOrigin = Vector2.new(input.Position.X, input.Position.Y)
		menuFrameOrigin = menuFrame.Position
	end
end)

menuFrame.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if activeSliderUpdater then return end
		if isInteractiveGuiChild(input.Target) then return end
		draggingMenu = true
		menuDragOrigin = Vector2.new(input.Position.X, input.Position.Y)
		menuFrameOrigin = menuFrame.Position
	end
end)

pcall(function()
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local pos = Vector2.new(input.Position.X, input.Position.Y)

			if draggingFloat then
				local delta = pos - floatDragOrigin
				if delta.Magnitude > 6 then wasDragged = true end
				floatButton.Position = UDim2.new(
					floatButtonOrigin.X.Scale, floatButtonOrigin.X.Offset + delta.X,
					floatButtonOrigin.Y.Scale, floatButtonOrigin.Y.Offset + delta.Y
				)
			end

			if draggingSombrerito then
				local delta = pos - sombreritoDragOrigin
				if delta.Magnitude > 6 then sombreritoDragged = true end
				if not sombreritoLocked then
					sombreritoPad.Position = UDim2.new(
						sombreritoPadOrigin.X.Scale, sombreritoPadOrigin.X.Offset + delta.X,
						sombreritoPadOrigin.Y.Scale, sombreritoPadOrigin.Y.Offset + delta.Y
					)
				end
			end

			if draggingAutoPass then
				local delta = pos - autoPassDragOrigin
				if delta.Magnitude > 6 then autoPassDragged = true end
				if not autoPassLocked then
					autoPassPad.Position = UDim2.new(
						autoPassPadOrigin.X.Scale, autoPassPadOrigin.X.Offset + delta.X,
						autoPassPadOrigin.Y.Scale, autoPassPadOrigin.Y.Offset + delta.Y
					)
				end
			end

			if draggingAutoTiming then
				local delta = pos - autoTimingDragOrigin
				if delta.Magnitude > 6 then autoTimingDragged = true end
				if not autoTimingLocked then
					autoTimingPad.Position = UDim2.new(
						autoTimingPadOrigin.X.Scale, autoTimingPadOrigin.X.Offset + delta.X,
						autoTimingPadOrigin.Y.Scale, autoTimingPadOrigin.Y.Offset + delta.Y
					)
				end
			end

			if draggingFakeShot then
				local delta = pos - fakeShotDragOrigin
				if delta.Magnitude > 6 then fakeShotDragged = true end
				if not fakeShotLocked then
					fakeShotPad.Position = UDim2.new(
						fakeShotPadOrigin.X.Scale, fakeShotPadOrigin.X.Offset + delta.X,
						fakeShotPadOrigin.Y.Scale, fakeShotPadOrigin.Y.Offset + delta.Y
					)
				end
			end

			if draggingMenu then
				local delta = pos - menuDragOrigin
				menuFrame.Position = UDim2.new(
					menuFrameOrigin.X.Scale, menuFrameOrigin.X.Offset + delta.X,
					menuFrameOrigin.Y.Scale, menuFrameOrigin.Y.Offset + delta.Y
				)
			end

			if activeSliderUpdater then
				activeSliderUpdater(input.Position.X)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if draggingFloat then
				draggingFloat = false
				if not wasDragged then
					menuFrame.Visible = not menuFrame.Visible
				end
			end
			if draggingSombrerito then
				draggingSombrerito = false
				if (not sombreritoDragged or sombreritoLocked) and sombreritoBtnEnabled then
					executeSombreritoBlast()
				end
			end
			if draggingAutoPass then
				draggingAutoPass = false
				if (not autoPassDragged or autoPassLocked) and autoPassPad.Visible then
					syncAutoPassBtnVisual(not autoPassEnabled)
					if setAutoPassMenuCheck then
						setAutoPassMenuCheck(autoPassPad.Visible)
					end
				end
			end
			if draggingAutoTiming then
				draggingAutoTiming = false
				if (not autoTimingDragged or autoTimingLocked) and autoTimingPad.Visible then
					syncAutoTimingBtnVisual(not autoTimingEnabled)
				end
			end
			if draggingFakeShot then
				draggingFakeShot = false
				if fakeShotHolding then
					releaseFakeShotKick()
				elseif not fakeShotDragged and fakeShotBtnEnabled then
					playShootFullAnim(LocalPlayer and LocalPlayer.Character)
				end
			end
			draggingMenu = false
			activeSliderUpdater = nil
		end
	end)
end)

local introCard = Instance.new("Frame")
introCard.Name = "PolotSpinIntro"
introCard.Size = UDim2.fromOffset(252, 82)
introCard.Position = UDim2.new(0.5, 0, 0.5, 0)
introCard.AnchorPoint = Vector2.new(0.5, 0.5)
introCard.BackgroundColor3 = C_SIDEBAR
introCard.BorderSizePixel = 0
introCard.Visible = true
introCard.ZIndex = 50
introCard.Parent = screenGui
applyBorder(introCard, UDim.new(0, 12), C_MINT, 1.6)

local introTitle = Instance.new("TextLabel")
introTitle.Size = UDim2.new(1, -18, 0, 22)
introTitle.Position = UDim2.fromOffset(9, 10)
introTitle.BackgroundTransparency = 1
introTitle.Text = "Helexia Hub"
introTitle.TextColor3 = C_TEXT
introTitle.Font = F_TITLE
introTitle.TextSize = 17
introTitle.ZIndex = 51
introTitle.Parent = introCard

local introUpdate = Instance.new("TextLabel")
introUpdate.Size = UDim2.new(1, -18, 0, 16)
introUpdate.Position = UDim2.fromOffset(9, 32)
introUpdate.BackgroundTransparency = 1
introUpdate.Text = "Update: 0.1.0"
introUpdate.TextColor3 = C_MINT
introUpdate.Font = F_TITLE
introUpdate.TextSize = 12
introUpdate.ZIndex = 51
introUpdate.Parent = introCard

local introDesc = Instance.new("TextLabel")
introDesc.Size = UDim2.new(1, -18, 0, 15)
introDesc.Position = UDim2.fromOffset(9, 49)
introDesc.BackgroundTransparency = 1
introDesc.Text = "Cargando Helexia Hub..."
introDesc.TextColor3 = C_SUB
introDesc.Font = F_DESC
introDesc.TextSize = 11
introDesc.ZIndex = 51
introDesc.Parent = introCard

local introLine = Instance.new("Frame")
introLine.Size = UDim2.new(0, 0, 0, 3)
introLine.Position = UDim2.new(0.5, 0, 1, -6)
introLine.AnchorPoint = Vector2.new(0.5, 0.5)
introLine.BackgroundColor3 = C_CELESTE
introLine.BorderSizePixel = 0
introLine.ZIndex = 51
introLine.Parent = introCard
pcall(function() Instance.new("UICorner", introLine).CornerRadius = UDim.new(1, 0) end)

task.spawn(function()
	pcall(function()
		TweenService:Create(introLine, TweenInfo.new(3.0, Linear), {
			Size = UDim2.new(0.84, 0, 0, 3),
		}):Play()
	end)

	task.wait(3.15)

	pcall(function() introCard:Destroy() end)
	floatButton.Visible = true
end)
