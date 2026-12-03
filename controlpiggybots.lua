local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = Players.LocalPlayer
local mouse = localPlayer:GetMouse()

local function setupHumanoid(character)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
end

localPlayer.CharacterAdded:Connect(setupHumanoid)
if localPlayer.Character then
	setupHumanoid(localPlayer.Character)
end

if type(sethiddenproperty) == "function" then
	pcall(function() sethiddenproperty(localPlayer, "SimulationRadius", math.huge) end)
elseif type(setsimulationradius) == "function" then
	pcall(function() setsimulationradius(math.huge) end)
end

local itemFolder = Workspace:FindFirstChild("ItemFolder") or Workspace:FindFirstChild("ItemFolder1")
if not itemFolder then
	for _, child in pairs(Workspace:GetChildren()) do
		if string.match(child.Name, "%d") then
			itemFolder = child
			break
		end
	end
end
if itemFolder then
	itemFolder.Name = "ItemFolder1"
end

WindUI:AddTheme({
	Name = "Boost Dark",
	Accent = Color3.fromHex("#FACC15"),
	Background = Color3.fromHex("#101010"),
	BackgroundTransparency = 0,
	Outline = Color3.fromHex("#27272A"),
	Text = Color3.fromHex("#FFFFFF"),
	Placeholder = Color3.fromHex("#7A7A7A"),
	Button = Color3.fromHex("#EAB308"),
	Icon = Color3.fromHex("#FACC15"),
	Hover = Color3.fromHex("#FDE047"),
	WindowBackground = Color3.fromHex("#101010"),
	WindowShadow = Color3.fromHex("#000000"),
	DialogBackground = Color3.fromHex("#141416"),
	DialogBackgroundTransparency = 0,
	DialogTitle = Color3.fromHex("#FFFFFF"),
	DialogContent = Color3.fromHex("#E4E4E7"),
	DialogIcon = Color3.fromHex("#FACC15"),
	WindowTopbarButtonIcon = Color3.fromHex("#A1A1AA"),
	WindowTopbarTitle = Color3.fromHex("#FFFFFF"),
	WindowTopbarAuthor = Color3.fromHex("#FACC15"),
	WindowTopbarIcon = Color3.fromHex("#FACC15"),
	TabBackground = Color3.fromHex("#18181B"),
	TabTitle = Color3.fromHex("#FFFFFF"),
	TabIcon = Color3.fromHex("#FACC15"),
	ElementBackground = Color3.fromHex("#18181B"),
	ElementTitle = Color3.fromHex("#FFFFFF"),
	ElementDesc = Color3.fromHex("#A1A1AA"),
	ElementIcon = Color3.fromHex("#FACC15"),
	PopupBackground = Color3.fromHex("#141416"),
	PopupBackgroundTransparency = 0,
	PopupTitle = Color3.fromHex("#FFFFFF"),
	PopupContent = Color3.fromHex("#E4E4E7"),
	PopupIcon = Color3.fromHex("#FACC15"),
	Toggle = Color3.fromHex("#EAB308"),
	ToggleBar = Color3.fromHex("#FFFFFF"),
	Checkbox = Color3.fromHex("#EAB308"),
	CheckboxIcon = Color3.fromHex("#101010"),
	Slider = Color3.fromHex("#EAB308"),
	SliderThumb = Color3.fromHex("#FEF08A"),
})

local Window = WindUI:CreateWindow({
	Title = "Boost Hub",
	Icon = "rocket",
	Author = "Control Bots | Boost Hub Utilities",
	Folder = "BoostHub_ControlBots",
	Size = UDim2.fromOffset(580, 460),
	Theme = "Boost Dark",
	Transparent = true,
	Resizable = true,
})

local ControlTab = Window:Tab({ Title = "Control", Icon = "bot" })
local MainTab = Window:Tab({ Title = "Main", Icon = "shield" })
local EspTab = Window:Tab({ Title = "ESP", Icon = "eye" })
local PlayerTab = Window:Tab({ Title = "Player", Icon = "user" })
local TrollingTab = Window:Tab({ Title = "Trolling", Icon = "flame" })
local QuestsTab = Window:Tab({ Title = "Quests & Skins", Icon = "trophy" })
local FarmTab = Window:Tab({ Title = "Farming & Items", Icon = "package" })

local selectedNPC = nil
local npcMap = {}
local viewingNPC = nil
local controllingNPC = false
local controlledModel = nil
local jumpGui = nil

local UNDERGROUND_OFFSET = 7
local originalProps = {}
local savedCharParts = {}
local originalCFrame = nil
local physicsConn = nil
local npcDiedConn = nil
local clientHealthConn = nil
local clickToControlEnabled = false

local playerBodyPos = nil
local playerBodyGyro = nil
local npcBodyVel = nil

local function getOwnCharacter()
	return localPlayer.Character
end

local function getOwnHumanoid()
	local char = getOwnCharacter()
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function getOwnRootPart()
	local char = getOwnCharacter()
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function saveOriginalProp(inst, prop, val)
	originalProps[inst] = originalProps[inst] or {}
	if originalProps[inst][prop] == nil then
		originalProps[inst][prop] = val
	end
end

local function clearControllerForces()
	if playerBodyPos then
		pcall(function() playerBodyPos:Destroy() end)
		playerBodyPos = nil
	end
	if playerBodyGyro then
		pcall(function() playerBodyGyro:Destroy() end)
		playerBodyGyro = nil
	end
	if npcBodyVel then
		pcall(function() npcBodyVel:Destroy() end)
		npcBodyVel = nil
	end
end

local function setOwnCharacterHidden(hidden)
	local char = getOwnCharacter()
	if not char then return end
	if hidden then
		table.clear(savedCharParts)
		for _, inst in ipairs(char:GetDescendants()) do
			pcall(function()
				if inst:IsA("BasePart") then
					savedCharParts[inst] = { inst.Transparency, inst.CanCollide, inst.CanTouch }
					inst.Transparency = 1
					inst.CanCollide = false
					inst.CanTouch = false
				elseif inst:IsA("Decal") or inst:IsA("Texture") then
					savedCharParts[inst] = { inst.Transparency }
					inst.Transparency = 1
				elseif inst:IsA("BillboardGui") or inst:IsA("SurfaceGui") then
					savedCharParts[inst] = { inst.Enabled }
					inst.Enabled = false
				end
			end)
		end
	else
		for inst, data in pairs(savedCharParts) do
			if inst and inst.Parent then
				pcall(function()
					if inst:IsA("BasePart") then
						inst.Transparency = data[1]
						inst.CanCollide = data[2]
						inst.CanTouch = data[3]
					elseif inst:IsA("Decal") or inst:IsA("Texture") then
						inst.Transparency = data[1]
					elseif inst:IsA("BillboardGui") or inst:IsA("SurfaceGui") then
						inst.Enabled = data[1]
					end
				end)
			end
		end
		table.clear(savedCharParts)
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CanCollide = true
				part.CanTouch = true
			end
		end
	end
end

local function resetCameraToPlayer()
	local char = getOwnCharacter()
	local hum = getOwnHumanoid()
	local hrp = getOwnRootPart()

	local cam = Workspace.CurrentCamera
	if not cam then
		cam = Workspace:FindFirstChildOfClass("Camera")
	end
	if not cam then return end

	cam.CameraType = Enum.CameraType.Custom
	if hum and hum.Parent then
		hum.PlatformStand = false
		hum.AutoRotate = true
		cam.CameraSubject = hum
	elseif hrp and hrp.Parent then
		cam.CameraSubject = hrp
	elseif char then
		local fallbackHum = char:FindFirstChildOfClass("Humanoid")
		if fallbackHum then
			cam.CameraSubject = fallbackHum
		end
	end
end

local function forceCameraSnapBack()
	for _, delayTime in ipairs({ 0, 0.03, 0.1, 0.25, 0.5 }) do
		task.delay(delayTime, function()
			if controllingNPC or viewingNPC then return end
			resetCameraToPlayer()
		end)
	end
end

local function setCameraSubject(subject)
	local cam = Workspace.CurrentCamera
	if cam and subject then
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = subject
	end
end

local npcHighlight = Instance.new("Highlight")
npcHighlight.FillTransparency = 1
npcHighlight.OutlineColor = Color3.fromRGB(255, 65, 65)
npcHighlight.Enabled = false

local function triggerBotJump()
	if not controllingNPC or not controlledModel then return end
	local npcHum = controlledModel:FindFirstChildOfClass("Humanoid")
	local npcRoot = npcHum and (npcHum.RootPart or controlledModel:FindFirstChild("HumanoidRootPart"))
	if npcHum and npcHum.Health > 0 then
		npcHum.Jump = true
		npcHum:ChangeState(Enum.HumanoidStateType.Jumping)
		if npcRoot then
			local jumpVel = (npcHum.JumpPower and npcHum.JumpPower > 0) and npcHum.JumpPower or 50
			local curVel = npcRoot.AssemblyLinearVelocity
			npcRoot.AssemblyLinearVelocity = Vector3.new(curVel.X, math.max(curVel.Y, jumpVel), curVel.Z)
		end
	end
end

local function ensureJumpGui()
	if jumpGui and jumpGui.Parent then return jumpGui end
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("BoostHubBotJumpGui")
	if existing then existing:Destroy() end

	local gui = Instance.new("ScreenGui")
	gui.Name = "BoostHubBotJumpGui"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = playerGui

	local btn = Instance.new("TextButton")
	btn.Name = "JumpButton"
	btn.Size = UDim2.fromOffset(88, 88)
	btn.Position = UDim2.new(1, -118, 1, -165)
	btn.BackgroundColor3 = Color3.fromRGB(30, 32, 38)
	btn.BackgroundTransparency = 0.2
	btn.Text = "JUMP"
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextSize = 20
	btn.Font = Enum.Font.GothamBold
	btn.AutoButtonColor = true
	btn.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(90, 175, 255)
	stroke.Thickness = 2
	stroke.Parent = btn

	btn.Activated:Connect(triggerBotJump)
	btn.MouseButton1Down:Connect(triggerBotJump)

	jumpGui = gui
	return gui
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not controllingNPC then return end
	if input.KeyCode == Enum.KeyCode.Space then
		triggerBotJump()
	end
end)

local function stopControlling(restorePos)
	local wasControlling = controllingNPC
	controllingNPC = false
	controlledModel = nil

	if physicsConn then
		physicsConn:Disconnect()
		physicsConn = nil
	end
	if npcDiedConn then
		npcDiedConn:Disconnect()
		npcDiedConn = nil
	end
	if clientHealthConn then
		clientHealthConn:Disconnect()
		clientHealthConn = nil
	end

	clearControllerForces()

	npcHighlight.Enabled = false
	npcHighlight.Adornee = nil
	npcHighlight.Parent = nil

	if jumpGui then
		jumpGui.Enabled = false
	end

	for inst, props in pairs(originalProps) do
		if inst and inst.Parent then
			for prop, val in pairs(props) do
				pcall(function() inst[prop] = val end)
			end
		end
		originalProps[inst] = nil
	end

	local char = getOwnCharacter()
	local hum = getOwnHumanoid()
	local hrp = getOwnRootPart()

	setOwnCharacterHidden(false)

	if hum then
		hum.PlatformStand = false
		hum.AutoRotate = true
		hum:ChangeState(Enum.HumanoidStateType.GettingUp)
	end

	if hrp and hrp.Parent then
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		if restorePos and originalCFrame then
			hrp.CFrame = originalCFrame + Vector3.new(0, 2, 0)
		else
			hrp.CFrame = hrp.CFrame + Vector3.new(0, UNDERGROUND_OFFSET + 3, 0)
		end
	end
	originalCFrame = nil

	if wasControlling then
		resetCameraToPlayer()
		forceCameraSnapBack()
	end
end

local function startControlling(npcModel)
	if controllingNPC then
		stopControlling(true)
	end
	if not npcModel or not npcModel.Parent then return end

	local npcHum = npcModel:FindFirstChildOfClass("Humanoid")
	local npcRoot = npcHum and (npcHum.RootPart or npcModel:FindFirstChild("HumanoidRootPart"))
	local char = getOwnCharacter()
	local hum = getOwnHumanoid()
	local hrp = getOwnRootPart()

	if not (npcHum and npcRoot and char and hum and hrp) then return end
	if Players:GetPlayerFromCharacter(npcModel) or npcModel == char then return end

	viewingNPC = nil
	controlledModel = npcModel
	originalCFrame = hrp.CFrame

	clearControllerForces()

	local baseSpeed = (npcHum.WalkSpeed and npcHum.WalkSpeed > 0) and npcHum.WalkSpeed or 16
	saveOriginalProp(npcHum, "WalkSpeed", npcHum.WalkSpeed)
	saveOriginalProp(npcHum, "AutoRotate", npcHum.AutoRotate)
	saveOriginalProp(npcHum, "PlatformStand", npcHum.PlatformStand)
	npcHum.WalkSpeed = math.max(baseSpeed, 18)
	npcHum.AutoRotate = true
	npcHum.PlatformStand = false

	for _, desc in ipairs(npcModel:GetDescendants()) do
		if desc:IsA("BodyPosition") or desc:IsA("BodyGyro") or desc:IsA("BodyVelocity") then
			pcall(function() desc:Destroy() end)
		elseif desc:IsA("BasePart") then
			if desc.Anchored then
				saveOriginalProp(desc, "Anchored", true)
				desc.Anchored = false
			end
		end
	end

	saveOriginalProp(hrp, "Anchored", hrp.Anchored)
	saveOriginalProp(hum, "PlatformStand", hum.PlatformStand)
	saveOriginalProp(hum, "AutoRotate", hum.AutoRotate)

	setOwnCharacterHidden(true)

	local underPos = npcRoot.Position - Vector3.new(0, UNDERGROUND_OFFSET, 0)
	hrp.Anchored = false
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	hrp.CFrame = CFrame.new(underPos)
	hum.PlatformStand = true
	hum.AutoRotate = false

	playerBodyPos = Instance.new("BodyPosition")
	playerBodyPos.Name = "BoostHub_UnderPos"
	playerBodyPos.MaxForce = Vector3.new(1e7, 1e7, 1e7)
	playerBodyPos.P = 5e4
	playerBodyPos.D = 1500
	playerBodyPos.Position = underPos
	playerBodyPos.Parent = hrp

	playerBodyGyro = Instance.new("BodyGyro")
	playerBodyGyro.Name = "BoostHub_UnderGyro"
	playerBodyGyro.MaxTorque = Vector3.new(1e7, 1e7, 1e7)
	playerBodyGyro.P = 5e4
	playerBodyGyro.CFrame = npcRoot.CFrame
	playerBodyGyro.Parent = hrp

	npcBodyVel = Instance.new("BodyVelocity")
	npcBodyVel.Name = "BoostHub_BotMoveVel"
	npcBodyVel.MaxForce = Vector3.new(1e6, 0, 1e6)
	npcBodyVel.P = 1e4
	npcBodyVel.Velocity = Vector3.zero
	npcBodyVel.Parent = npcRoot

	npcHighlight.Adornee = npcModel
	npcHighlight.Parent = npcModel
	npcHighlight.Enabled = true

	npcDiedConn = npcHum.Died:Once(function()
		if controllingNPC then
			stopControlling(true)
		end
	end)

	local function keepAlive()
		if controllingNPC and hum then
			hum.Health = hum.MaxHealth
		end
	end
	clientHealthConn = hum.Changed:Connect(keepAlive)
	keepAlive()

	local gui = ensureJumpGui()
	gui.Enabled = true

	setCameraSubject(npcHum)
	controllingNPC = true

	local controlModule
	pcall(function()
		controlModule = require(localPlayer.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
	end)

	physicsConn = RunService.Heartbeat:Connect(function()
		if not controllingNPC then return end

		local curChar = getOwnCharacter()
		local curHrp = getOwnRootPart()
		local curHum = getOwnHumanoid()

		if not npcModel or not npcModel.Parent or not npcRoot or not npcRoot.Parent or not npcHum or npcHum.Health <= 0 or not curChar or not curHrp or not curHrp.Parent or not curHum or curHum.Health <= 0 then
			stopControlling(true)
			return
		end

		if type(sethiddenproperty) == "function" then
			pcall(function() sethiddenproperty(localPlayer, "SimulationRadius", math.huge) end)
		elseif type(setsimulationradius) == "function" then
			pcall(function() setsimulationradius(math.huge) end)
		end

		local cam = Workspace.CurrentCamera
		if cam and cam.CameraSubject ~= npcHum then
			cam.CameraType = Enum.CameraType.Custom
			cam.CameraSubject = npcHum
		end

		-- Keep your actual character positioned 7 studs directly under the NPC
		local targetUnderPos = npcRoot.Position - Vector3.new(0, UNDERGROUND_OFFSET, 0)
		curHum.PlatformStand = true
		curHrp.Anchored = false
		curHrp.AssemblyLinearVelocity = Vector3.zero
		curHrp.AssemblyAngularVelocity = Vector3.zero
		if playerBodyPos and playerBodyPos.Parent == curHrp then
			playerBodyPos.Position = targetUnderPos
		else
			curHrp.CFrame = CFrame.new(targetUnderPos)
		end
		if playerBodyGyro and playerBodyGyro.Parent == curHrp then
			playerBodyGyro.CFrame = npcRoot.CFrame
		end

		-- Gather movement direction from ControlModule or Humanoid.MoveDirection
		local moveVec = Vector3.zero
		if controlModule then
			local ok, rawVec = pcall(function() return controlModule:GetMoveVector() end)
			if ok and rawVec and rawVec.Magnitude > 0.02 then
				moveVec = rawVec
			end
		end
		if moveVec.Magnitude <= 0.02 and curHum.MoveDirection.Magnitude > 0.02 and cam then
			local md = curHum.MoveDirection
			local right = cam.CFrame.RightVector
			local look = cam.CFrame.LookVector
			local flatRight = Vector3.new(right.X, 0, right.Z)
			local flatLook = Vector3.new(look.X, 0, look.Z)
			if flatRight.Magnitude > 0.01 and flatLook.Magnitude > 0.01 then
				moveVec = Vector3.new(md:Dot(flatRight.Unit), 0, -md:Dot(flatLook.Unit))
			end
		end

		npcHum.PlatformStand = false
		npcHum.AutoRotate = true
		local activeSpeed = (originalProps[npcHum] and originalProps[npcHum].WalkSpeed and originalProps[npcHum].WalkSpeed > 0) and originalProps[npcHum].WalkSpeed or 16
		activeSpeed = math.max(activeSpeed, 18)
		npcHum.WalkSpeed = activeSpeed

		if cam and moveVec.Magnitude > 0.05 then
			local look = cam.CFrame.LookVector
			local right = cam.CFrame.RightVector
			local flatLook = Vector3.new(look.X, 0, look.Z)
			local flatRight = Vector3.new(right.X, 0, right.Z)
			flatLook = flatLook.Magnitude > 0.01 and flatLook.Unit or Vector3.new(0, 0, -1)
			flatRight = flatRight.Magnitude > 0.01 and flatRight.Unit or Vector3.new(1, 0, 0)

			local worldDir = (flatRight * moveVec.X) - (flatLook * moveVec.Z)
			if worldDir.Magnitude > 0.05 then
				local unitDir = Vector3.new(worldDir.X, 0, worldDir.Z).Unit
				npcHum:Move(unitDir, false)
				npcHum:MoveTo(npcRoot.Position + unitDir * 12)
				if npcBodyVel and npcBodyVel.Parent == npcRoot then
					npcBodyVel.Velocity = unitDir * activeSpeed
				end
				local flatLookPt = Vector3.new(npcRoot.Position.X + unitDir.X, npcRoot.Position.Y, npcRoot.Position.Z + unitDir.Z)
				npcRoot.CFrame = CFrame.lookAt(npcRoot.Position, flatLookPt)
				return
			end
		end

		npcHum:Move(Vector3.zero, false)
		npcHum:MoveTo(npcRoot.Position)
		if npcBodyVel and npcBodyVel.Parent == npcRoot then
			npcBodyVel.Velocity = Vector3.zero
		end
	end)
end

local function getNPCList()
	local names, map = {}, {}
	for _, inst in ipairs(Workspace:GetDescendants()) do
		if inst:IsA("Model") and not Players:GetPlayerFromCharacter(inst) then
			local hum = inst:FindFirstChildOfClass("Humanoid")
			local root = hum and (hum.RootPart or inst:FindFirstChild("HumanoidRootPart"))
			if hum and hum.Health > 0 and root then
				local label = inst.Name
				local count = 1
				while map[label] do
					count += 1
					label = inst.Name .. " (" .. count .. ")"
				end
				map[label] = inst
				table.insert(names, label)
			end
		end
	end
	table.sort(names)
	return names, map
end

local initialNames, initialMap = getNPCList()
npcMap = initialMap

local NPCDropdown = ControlTab:Dropdown({
	Title = "Select Bot / NPC",
	Desc = "Browse all active Piggy bots and NPC models currently spawned in the map. This dropdown automatically scans and refreshes every 5 seconds so newly spawned bots always appear.",
	Values = initialNames,
	Multi = false,
	AllowNone = true,
	Callback = function(options)
		local choice = type(options) == "table" and options[1] or options
		selectedNPC = choice and npcMap[choice] or nil
	end,
})

task.spawn(function()
	while true do
		task.wait(5)
		local names, map = getNPCList()
		npcMap = map
		if selectedNPC and not selectedNPC.Parent then
			selectedNPC = nil
		end
		pcall(function()
			if NPCDropdown.Refresh then
				NPCDropdown:Refresh(names)
			elseif NPCDropdown.SetValues then
				NPCDropdown:SetValues(names)
			end
		end)
	end
end)

ControlTab:Button({
	Title = "Control / Release Bot",
	Desc = "Take direct control of the selected Piggy bot or NPC by positioning your actual character 7 studs safely underneath it for network ownership. Press again to cleanly release control, teleport back to your original spot, and snap your camera back to your character.",
	Callback = function()
		if controllingNPC then
			stopControlling(true)
			WindUI:Notify({ Title = "Bot Controller", Content = "Released bot control and restored your camera.", Duration = 2.5, Icon = "rocket" })
			return
		end
		if not selectedNPC or not selectedNPC.Parent then
			WindUI:Notify({ Title = "Bot Controller", Content = "Select a bot from the dropdown or tap one first.", Duration = 3, Icon = "rocket" })
			return
		end
		startControlling(selectedNPC)
		WindUI:Notify({ Title = "Bot Controller", Content = "Now controlling " .. selectedNPC.Name .. "!", Duration = 3, Icon = "rocket" })
	end,
})

ControlTab:Button({
	Title = "View / Unview Bot",
	Desc = "Attach your camera directly to the selected Piggy bot or NPC to spectate its movement around the map without moving your character. Click again to detach and snap your camera right back to your own player.",
	Callback = function()
		if controllingNPC then
			WindUI:Notify({ Title = "Bot Controller", Content = "Release bot control before viewing.", Duration = 3, Icon = "rocket" })
			return
		end
		if viewingNPC then
			viewingNPC = nil
			resetCameraToPlayer()
			forceCameraSnapBack()
			WindUI:Notify({ Title = "Bot Controller", Content = "Camera returned to your character.", Duration = 2.5, Icon = "rocket" })
			return
		end
		if not selectedNPC or not selectedNPC.Parent then
			WindUI:Notify({ Title = "Bot Controller", Content = "Select a bot from the dropdown first.", Duration = 3, Icon = "rocket" })
			return
		end
		local hum = selectedNPC:FindFirstChildOfClass("Humanoid")
		if hum then
			viewingNPC = selectedNPC
			setCameraSubject(hum)
			WindUI:Notify({ Title = "Bot Controller", Content = "Viewing " .. selectedNPC.Name .. ". Click again to unview.", Duration = 3, Icon = "rocket" })
		end
	end,
})

ControlTab:Toggle({
	Title = "Click / Tap Bot in World to Control",
	Desc = "Enable quick world selection so you can click with your mouse on PC or tap directly on any Piggy bot or NPC in 3D space to immediately take control of it without searching through the dropdown list.",
	Value = false,
	Callback = function(Value)
		clickToControlEnabled = Value
	end,
})

mouse.Button1Down:Connect(function()
	if not clickToControlEnabled then return end
	local target = mouse.Target
	if not target then return end

	local model = target
	while model and model ~= Workspace do
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and (hum.RootPart or model:FindFirstChild("HumanoidRootPart")) and not Players:GetPlayerFromCharacter(model) then
			selectedNPC = model
			startControlling(model)
			WindUI:Notify({ Title = "Bot Controller", Content = "Controlling " .. model.Name .. "!", Duration = 2.5, Icon = "rocket" })
			break
		end
		model = model.Parent
	end
end)

local godMode1Active = false
MainTab:Toggle({
	Title = "God Mode (Piggy Bots Only)",
	Desc = "Continuously removes touch damage transmitters from all Piggy enemy bots in the map so they cannot kill or jumpscare your character on contact.",
	Value = false,
	Callback = function(Value)
		godMode1Active = Value
		if Value then
			task.spawn(function()
				while godMode1Active do
					for _, obj in ipairs(Workspace:GetDescendants()) do
						if obj:FindFirstChild("Enemy") and obj:FindFirstChild("HumanoidRootPart") and not obj:FindFirstChild("ToolRequired") then
							for _, er in ipairs(obj:GetDescendants()) do
								if er:IsA("TouchTransmitter") then
									er:Destroy()
								end
							end
						end
					end
					task.wait(1)
				end
			end)
		end
	end,
})

local godMode2Active = false
MainTab:Toggle({
	Title = "God Mode 2 (Objects Only)",
	Desc = "Disables touch detection on your character parts so map hazards, lasers, acid, and lethal environmental objects will not register hits against you.",
	Value = false,
	Callback = function(Value)
		godMode2Active = Value
		if Value then
			task.spawn(function()
				while godMode2Active do
					local char = localPlayer.Character
					if char then
						for _, part in ipairs(char:GetChildren()) do
							if part:IsA("BasePart") then
								part.CanTouch = false
							end
						end
					end
					task.wait(1)
				end
			end)
		else
			local char = localPlayer.Character
			if char then
				for _, part in ipairs(char:GetChildren()) do
					if part:IsA("BasePart") then
						part.CanTouch = true
					end
				end
			end
		end
	end,
})

local godMode3Active = false
MainTab:Toggle({
	Title = "God Mode 3 (Piggy Stunners Only)",
	Desc = "Removes touch triggers from friendly/stunner NPCs that require a tool so they cannot stun you.",
	Value = false,
	Callback = function(Value)
		godMode3Active = Value
		if Value then
			task.spawn(function()
				while godMode3Active do
					for _, obj in ipairs(Workspace:GetDescendants()) do
						if obj:FindFirstChild("Enemy") and obj:FindFirstChild("HumanoidRootPart") and obj:FindFirstChild("ToolRequired") then
							for _, er in ipairs(obj:GetChildren()) do
								if er:IsA("TouchTransmitter") then
									er:Destroy()
								end
							end
						end
					end
					task.wait(1.5)
				end
			end)
		end
	end,
})

local disableTrapsActive = false
MainTab:Toggle({
	Title = "Disable Traps",
	Desc = "Automatically scans the active map item folder and strips touch triggers from all placed Piggy traps so you can walk right over them without getting stunned.",
	Value = false,
	Callback = function(Value)
		disableTrapsActive = Value
		if Value then
			task.spawn(function()
				while disableTrapsActive do
					local folder = Workspace:FindFirstChild("ItemFolder1")
					if folder then
						for _, item in pairs(folder:GetDescendants()) do
							if string.find(item.Name, "Trap") then
								for _, descendant in pairs(item:GetDescendants()) do
									if descendant:IsA("TouchTransmitter") then
										descendant:Destroy()
									end
								end
							end
						end
					end
					task.wait(0.5)
				end
			end)
		end
	end,
})

local disableCollisionActive = false
MainTab:Toggle({
	Title = "Disable Vent Crouch Blocker",
	Desc = "Deletes the invisible crouch blocker attached to your HumanoidRootPart so you can pass through vents and tight crawl spaces freely without getting stuck.",
	Value = false,
	Callback = function(Value)
		disableCollisionActive = Value
		if Value then
			task.spawn(function()
				while disableCollisionActive do
					local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
					if hrp and hrp:FindFirstChild("CrouchBlocker") then
						hrp:FindFirstChild("CrouchBlocker"):Destroy()
					end
					task.wait(2)
				end
			end)
		end
	end,
})

local piggyEspActive = false
EspTab:Toggle({
	Title = "Piggy ESP",
	Desc = "Highlights all active Piggy bots and player-controlled Piggies through walls with bright red and blue outlines so you can track their exact location at all times.",
	Value = false,
	Callback = function(Value)
		piggyEspActive = Value
		if Value then
			task.spawn(function()
				while piggyEspActive do
					for _, obj in ipairs(Workspace:GetDescendants()) do
						if obj:FindFirstChild("Enemy") and obj:FindFirstChild("HumanoidRootPart") and not obj:FindFirstChild("CHICKEN2") and not obj:FindFirstChild("ToolRequired") and obj ~= localPlayer.Character then
							local old = obj:FindFirstChildOfClass("Highlight")
							if old and old.Name ~= "CHICKEN2" then old:Destroy() end

							local highlight = Instance.new("Highlight")
							highlight.Adornee = obj
							highlight.Name = "CHICKEN2"
							highlight.FillTransparency = 0.5
							highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
							highlight.OutlineTransparency = 0.5
							highlight.FillColor = (obj.Parent and obj.Parent.Name == "PiggyNPC") and Color3.fromRGB(0, 0, 255) or Color3.fromRGB(255, 0, 0)
							highlight.Parent = obj
						end
					end
					task.wait(1.5)
				end
			end)
		else
			for _, obj in ipairs(Workspace:GetDescendants()) do
				if obj.Name == "CHICKEN2" then
					obj:Destroy()
				end
			end
		end
	end,
})

local survivorsEspActive = false
EspTab:Toggle({
	Title = "Survivors ESP",
	Desc = "Places a cyan X-ray highlight on all active survivor players currently inside the round map, automatically filtering out players waiting in the lobby.",
	Value = false,
	Callback = function(Value)
		survivorsEspActive = Value
		if Value then
			task.spawn(function()
				while survivorsEspActive do
					local mainSpawn = Workspace:FindFirstChild("GameFolder") and Workspace.GameFolder:FindFirstChild("MainSpawn")
					for _, plr in ipairs(Players:GetPlayers()) do
						local char = plr.Character
						if plr ~= localPlayer and char and not char:FindFirstChild("Enemy") and not char:FindFirstChild("Traitor") then
							local hrp = char:FindFirstChild("HumanoidRootPart")
							local existing = char:FindFirstChild("SurvivorESP_HL")
							if hrp then
								local dist = mainSpawn and (hrp.Position - mainSpawn.Position).Magnitude or 999
								if dist >= 20 then
									if not existing then
										local highlight = Instance.new("Highlight")
										highlight.Name = "SurvivorESP_HL"
										highlight.FillColor = Color3.fromRGB(0, 255, 255)
										highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
										highlight.Parent = char
									end
								elseif existing then
									existing:Destroy()
								end
							end
						end
					end
					task.wait(1)
				end
			end)
		else
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr.Character and plr.Character:FindFirstChild("SurvivorESP_HL") then
					plr.Character.SurvivorESP_HL:Destroy()
				end
			end
		end
	end,
})

local itemsEspActive = false
EspTab:Toggle({
	Title = "Items ESP",
	Desc = "Displays floating name labels and color-coded highlights through walls for every collectible key, tool, and puzzle item spawned in the current chapter.",
	Value = false,
	Callback = function(Value)
		itemsEspActive = Value
		if Value then
			task.spawn(function()
				while itemsEspActive do
					local folder = Workspace:FindFirstChild("ItemFolder1")
					if folder then
						for _, item in pairs(folder:GetChildren()) do
							if item:IsA("BasePart") and item.Transparency ~= 1 and (item:FindFirstChildOfClass("ClickDetector") or item:FindFirstChildOfClass("ProximityPrompt")) then
								if not item:FindFirstChild("CHICKENOA2") or not item:FindFirstChild("CHICKENOA") then
									local billboard = Instance.new("BillboardGui")
									billboard.Size = UDim2.new(4, 0, 1.5, 0)
									billboard.AlwaysOnTop = true
									billboard.Adornee = item
									billboard.StudsOffset = Vector3.new(0, 3, 0)
									billboard.MaxDistance = 1000
									billboard.Name = "CHICKENOA2"
									billboard.Parent = item

									local textLabel = Instance.new("TextLabel")
									textLabel.Text = string.match(item.Name, "%d") and "Item" or item.Name
									textLabel.Size = UDim2.new(1, 0, 1, 0)
									textLabel.BackgroundTransparency = 1
									textLabel.Font = Enum.Font.SourceSansBold
									textLabel.TextColor3 = Color3.new(1, 1, 1)
									textLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
									textLabel.TextStrokeTransparency = 0.5
									textLabel.TextScaled = true
									textLabel.Parent = billboard

									local highlight = Instance.new("Highlight")
									highlight.Name = "CHICKENOA"
									local emitter = item:FindFirstChildOfClass("ParticleEmitter")
									highlight.FillColor = emitter and emitter.Color.Keypoints[1].Value or Color3.fromRGB(0, 255, 0)
									highlight.OutlineColor = Color3.new(1, 1, 1)
									highlight.FillTransparency = 0.6
									highlight.OutlineTransparency = 0.3
									highlight.Adornee = item
									highlight.Parent = item
								end
							end
						end
					end
					task.wait(1)
				end
			end)
		else
			local folder = Workspace:FindFirstChild("ItemFolder1")
			if folder then
				for _, item in pairs(folder:GetDescendants()) do
					if item.Name == "CHICKENOA" or item.Name == "CHICKENOA2" then
						item:Destroy()
					end
				end
			end
		end
	end,
})

local friendlyEspActive = false
EspTab:Toggle({
	Title = "Friendly Bots ESP",
	Desc = "Highlights friendly helper NPCs (such as Doggy, Bunny, Georgie, or Pony) in bright green so you can easily find them and bring them their required items.",
	Value = false,
	Callback = function(Value)
		friendlyEspActive = Value
		if Value then
			task.spawn(function()
				while friendlyEspActive do
					for _, obj in ipairs(Workspace:GetDescendants()) do
						if obj:FindFirstChild("Enemy") and obj:FindFirstChild("HumanoidRootPart") and obj:FindFirstChild("ToolRequired") and not obj:FindFirstChild("CHICKEN") then
							local highlight = Instance.new("Highlight")
							highlight.Adornee = obj
							highlight.Name = "CHICKEN"
							highlight.FillColor = Color3.fromRGB(0, 255, 0)
							highlight.FillTransparency = 0.5
							highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
							highlight.OutlineTransparency = 0.5
							highlight.Parent = obj
						end
					end
					task.wait(1.5)
				end
			end)
		else
			for _, obj in ipairs(Workspace:GetDescendants()) do
				if obj.Name == "CHICKEN" then
					obj:Destroy()
				end
			end
		end
	end,
})

local trapsEspActive = false
EspTab:Toggle({
	Title = "Traps ESP",
	Desc = "Highlights all traps inside ItemFolder1 with a white outline.",
	Value = false,
	Callback = function(Value)
		trapsEspActive = Value
		if Value then
			task.spawn(function()
				while trapsEspActive do
					local folder = Workspace:FindFirstChild("ItemFolder1")
					if folder then
						for _, item in ipairs(folder:GetDescendants()) do
							if not item:FindFirstChild("CHICKEN4") and string.find(item.Name, "Trap") then
								local highlight = Instance.new("Highlight")
								highlight.Name = "CHICKEN4"
								highlight.FillTransparency = 0.5
								highlight.OutlineColor = Color3.fromRGB(0, 0, 0)
								highlight.OutlineTransparency = 0.5
								highlight.FillColor = Color3.fromRGB(255, 255, 255)
								highlight.Adornee = item
								highlight.Parent = item
							end
						end
					end
					task.wait(1.5)
				end
			end)
		else
			local folder = Workspace:FindFirstChild("ItemFolder1")
			if folder then
				for _, v in ipairs(folder:GetDescendants()) do
					if v.Name == "CHICKEN4" then
						v:Destroy()
					end
				end
			end
		end
	end,
})

local traitorEspActive = false
local traitorConns = {}
EspTab:Toggle({
	Title = "Traitor ESP",
	Desc = "Highlights any player with a Traitor tag in orange and shows their display name.",
	Value = false,
	Callback = function(Value)
		traitorEspActive = Value
		if Value then
			local function attachTraitorEsp(char, plr)
				if not char or char:FindFirstChild("TraitorESP_HL") then return end
				local hl = Instance.new("Highlight")
				hl.Name = "TraitorESP_HL"
				hl.Adornee = char
				hl.FillColor = Color3.fromRGB(255, 140, 0)
				hl.FillTransparency = 0.5
				hl.OutlineColor = Color3.fromRGB(255, 255, 255)
				hl.OutlineTransparency = 0.5
				hl.Parent = char

				local adornee = char.PrimaryPart or char:FindFirstChildWhichIsA("BasePart")
				if adornee then
					local bb = Instance.new("BillboardGui")
					bb.Name = "TraitorESP_BB"
					bb.Size = UDim2.new(0, 120, 0, 36)
					bb.AlwaysOnTop = true
					bb.StudsOffset = Vector3.new(0, 3.5, 0)
					bb.Adornee = adornee
					bb.Parent = char

					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.new(1, 0, 1, 0)
					lbl.BackgroundTransparency = 1
					lbl.Text = plr.DisplayName
					lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
					lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
					lbl.TextStrokeTransparency = 0.5
					lbl.Font = Enum.Font.GothamBold
					lbl.TextSize = 14
					lbl.Parent = bb
				end
			end

			local function hookPlayer(plr)
				if traitorConns[plr] then return end
				traitorConns[plr] = plr.CharacterAdded:Connect(function(char)
					if not traitorEspActive then return end
					if char:FindFirstChild("Traitor") then
						attachTraitorEsp(char, plr)
					end
					char.ChildAdded:Connect(function(child)
						if traitorEspActive and child.Name == "Traitor" then
							attachTraitorEsp(char, plr)
						end
					end)
				end)
				if plr.Character then
					if plr.Character:FindFirstChild("Traitor") then
						attachTraitorEsp(plr.Character, plr)
					end
					plr.Character.ChildAdded:Connect(function(child)
						if traitorEspActive and child.Name == "Traitor" then
							attachTraitorEsp(plr.Character, plr)
						end
					end)
				end
			end

			for _, plr in ipairs(Players:GetPlayers()) do
				hookPlayer(plr)
			end
			traitorConns._added = Players.PlayerAdded:Connect(hookPlayer)
		else
			if traitorConns._added then
				traitorConns._added:Disconnect()
			end
			for k, conn in pairs(traitorConns) do
				if k ~= "_added" and conn and conn.Disconnect then
					conn:Disconnect()
				end
			end
			table.clear(traitorConns)

			for _, plr in ipairs(Players:GetPlayers()) do
				if plr.Character then
					local hl = plr.Character:FindFirstChild("TraitorESP_HL")
					local bb = plr.Character:FindFirstChild("TraitorESP_BB")
					if hl then hl:Destroy() end
					if bb then bb:Destroy() end
				end
			end
		end
	end,
})

local IsOnMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local flyingActive = false
local flySpeed = 50
local flyKeyDown, flyKeyUp, mflyConn

local function stopFly()
	flyingActive = false
	if flyKeyDown then flyKeyDown:Disconnect() flyKeyDown = nil end
	if flyKeyUp then flyKeyUp:Disconnect() flyKeyUp = nil end
	if mflyConn then mflyConn:Disconnect() mflyConn = nil end

	local char = localPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum then hum.PlatformStand = false end
	if root then
		if root:FindFirstChild("ControlBots_BV") then root.ControlBots_BV:Destroy() end
		if root:FindFirstChild("ControlBots_BG") then root.ControlBots_BG:Destroy() end
	end
end

local function startFly()
	stopFly()
	flyingActive = true
	local char = localPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and root and hum) then return end

	local bv = Instance.new("BodyVelocity")
	bv.Name = "ControlBots_BV"
	bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
	bv.Velocity = Vector3.zero
	bv.Parent = root

	local bg = Instance.new("BodyGyro")
	bg.Name = "ControlBots_BG"
	bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
	bg.P = 9e4
	bg.CFrame = root.CFrame
	bg.Parent = root

	if IsOnMobile then
		local controlModule
		pcall(function()
			controlModule = require(localPlayer.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
		end)
		mflyConn = RunService.RenderStepped:Connect(function()
			if not flyingActive or not root.Parent then return end
			local cam = Workspace.CurrentCamera
			hum.PlatformStand = true
			bg.CFrame = cam.CFrame
			local dir = controlModule and controlModule:GetMoveVector() or Vector3.zero
			bv.Velocity = (cam.CFrame.RightVector * (dir.X * flySpeed)) - (cam.CFrame.LookVector * (dir.Z * flySpeed))
		end)
	else
		local keys = { F = 0, B = 0, L = 0, R = 0 }
		flyKeyDown = mouse.KeyDown:Connect(function(k)
			k = k:lower()
			if k == "w" then keys.F = 1
			elseif k == "s" then keys.B = -1
			elseif k == "a" then keys.L = -1
			elseif k == "d" then keys.R = 1 end
		end)
		flyKeyUp = mouse.KeyUp:Connect(function(k)
			k = k:lower()
			if k == "w" then keys.F = 0
			elseif k == "s" then keys.B = 0
			elseif k == "a" then keys.L = 0
			elseif k == "d" then keys.R = 0 end
		end)
		mflyConn = RunService.RenderStepped:Connect(function()
			if not flyingActive or not root.Parent then return end
			local cam = Workspace.CurrentCamera
			hum.PlatformStand = true
			bg.CFrame = cam.CFrame
			bv.Velocity = (cam.CFrame.LookVector * (keys.F + keys.B) * flySpeed) + (cam.CFrame.RightVector * (keys.L + keys.R) * flySpeed)
		end)
	end
end

PlayerTab:Toggle({
	Title = "Fly (PC & Mobile)",
	Desc = "Enables smooth directional flight in the direction your camera is facing. Automatically adapts to WASD keyboard controls on PC and the on-screen thumbstick on Mobile.",
	Value = false,
	Callback = function(Value)
		if Value then startFly() else stopFly() end
	end,
})

local noclipActive = false
PlayerTab:Toggle({
	Title = "Noclip",
	Desc = "Disables collisions on all of your character's body parts so you can walk straight through locked doors, walls, and obstacles across the map.",
	Value = false,
	Callback = function(Value)
		noclipActive = Value
		if Value then
			task.spawn(function()
				while noclipActive do
					local char = localPlayer.Character
					if char then
						for _, child in pairs(char:GetDescendants()) do
							if child:IsA("BasePart") then
								child.CanCollide = false
							end
						end
					end
					task.wait(0.2)
				end
			end)
		else
			local char = localPlayer.Character
			if char then
				for _, child in pairs(char:GetDescendants()) do
					if (child.Name == "Torso" or child.Name == "HumanoidRootPart" or child.Name == "UpperTorso") then
						child.CanCollide = true
					end
				end
			end
		end
	end,
})

local customSpeed = 24
local speedToggleActive = false
PlayerTab:Slider({
	Title = "WalkSpeed Amount",
	Desc = "Adjust your desired movement speed between 16 (default) and 150 before enabling the Custom WalkSpeed toggle below.",
	Step = 1,
	Value = { Min = 16, Max = 150, Default = 24 },
	Callback = function(Value)
		customSpeed = Value
	end,
})

PlayerTab:Toggle({
	Title = "Enable Custom WalkSpeed",
	Desc = "Continuously applies your chosen WalkSpeed value to your character so game scripts cannot slow you down while sprinting or escaping.",
	Value = false,
	Callback = function(Value)
		speedToggleActive = Value
		if Value then
			task.spawn(function()
				while speedToggleActive do
					local char = localPlayer.Character
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					if hum then hum.WalkSpeed = customSpeed end
					task.wait(0.3)
				end
			end)
		else
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then hum.WalkSpeed = 16 end
		end
	end,
})

local customJump = 70
local jumpToggleActive = false
PlayerTab:Slider({
	Title = "JumpPower Amount",
	Desc = "Set your custom vertical jump height between 50 (default) and 250 to reach high ledges, roofs, and upper floors effortlessly.",
	Step = 5,
	Value = { Min = 50, Max = 250, Default = 70 },
	Callback = function(Value)
		customJump = Value
	end,
})

PlayerTab:Toggle({
	Title = "Enable Custom JumpPower",
	Desc = "Locks your character's JumpPower to the value selected on the slider above, restoring normal jump height (50) as soon as you switch it off.",
	Value = false,
	Callback = function(Value)
		jumpToggleActive = Value
		if Value then
			task.spawn(function()
				while jumpToggleActive do
					local char = localPlayer.Character
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					if hum then hum.JumpPower = customJump end
					task.wait(0.3)
				end
			end)
		else
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then hum.JumpPower = 50 end
		end
	end,
})

local function GetPlayerNames()
	local names = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer then
			table.insert(names, plr.Name)
		end
	end
	return names
end

local TpDropdown
local function refreshTpDropdown()
	if not TpDropdown then return end
	local names = GetPlayerNames()
	pcall(function()
		if TpDropdown.Refresh then
			TpDropdown:Refresh(names)
		elseif TpDropdown.SetValues then
			TpDropdown:SetValues(names)
		end
	end)
end

TpDropdown = PlayerTab:Dropdown({
	Title = "Teleport to Player",
	Desc = "Select any player currently in your server to instantly teleport your character directly above their position. Updates automatically when players join or leave.",
	Values = GetPlayerNames(),
	Multi = false,
	AllowNone = true,
	Callback = function(options)
		local selectedName = type(options) == "table" and options[1] or options
		if not selectedName then return end
		local targetPlr = Players:FindFirstChild(selectedName)
		local targetRoot = targetPlr and targetPlr.Character and targetPlr.Character:FindFirstChild("HumanoidRootPart")
		local localRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if targetRoot and localRoot then
			localRoot.CFrame = targetRoot.CFrame + Vector3.new(0, 3, 0)
		end
	end,
})

Players.PlayerAdded:Connect(refreshTpDropdown)
Players.PlayerRemoving:Connect(refreshTpDropdown)

TrollingTab:Button({
	Title = "Kill Piggy (FE)",
	Desc = "Strips collisions from the active Piggy bot in PiggyNPC and applies downward velocity to launch it straight into the void, removing the threat from the round.",
	Callback = function()
		local piggyFolder = Workspace:FindFirstChild("PiggyNPC")
		local model = piggyFolder and piggyFolder:FindFirstChildOfClass("Model")
		if model and model.Name ~= "Prototype" then
			local hum = model:FindFirstChildOfClass("Humanoid")
			local rPart = model:FindFirstChild("HumanoidRootPart")
			if hum and rPart then
				for _, v in ipairs(model:GetChildren()) do
					if v:IsA("BasePart") then v.CanCollide = false end
				end
				rPart.Anchored = false
				hum.PlatformStand = true
				local bv = Instance.new("BodyVelocity")
				bv.Velocity = Vector3.new(0, -1000, 0)
				bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
				bv.P = math.huge
				bv.Parent = rPart
				WindUI:Notify({ Title = "Control Bots", Content = "Sent Piggy into the void!", Duration = 3, Icon = "rocket" })
			end
		else
			WindUI:Notify({ Title = "Control Bots", Content = "No valid Piggy bot found.", Duration = 3, Icon = "rocket" })
		end
	end,
})

TrollingTab:Button({
	Title = "Kill Piggy Bots Tool (FE)",
	Desc = "Gives you a tool to launch non-anchored Piggy bots into the void on click (excludes Mr. P and Duocara).",
	Callback = function()
		local backpack = localPlayer:WaitForChild("Backpack")
		if backpack:FindFirstChild("Kill Piggy Bots Tool") then
			backpack["Kill Piggy Bots Tool"]:Destroy()
		end

		local ft = Instance.new("Tool")
		ft.Name = "Kill Piggy Bots Tool"
		ft.RequiresHandle = false
		ft.Parent = backpack

		ft.Activated:Connect(function()
			local obj = mouse.Target
			if not obj or obj.Anchored or obj:FindFirstChildOfClass("BodyVelocity") then return end

			local root = obj.Parent and obj.Parent:FindFirstChild("HumanoidRootPart")
			local hum = obj.Parent and obj.Parent:FindFirstChildOfClass("Humanoid")
			if root and hum and obj.Parent.Name ~= "Prototype" then
				for _, v in ipairs(obj.Parent:GetDescendants()) do
					if v:IsA("BasePart") and v.CanCollide then
						v.CanCollide = false
					end
				end
				hum.PlatformStand = true
				local bv = Instance.new("BodyVelocity")
				bv.Velocity = Vector3.new(0, -1000, 0)
				bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
				bv.P = math.huge
				bv.Parent = root
			end
		end)
	end,
})

local spinBotsActive = false
TrollingTab:Toggle({
	Title = "Spin Piggy Bots",
	Desc = "Attaches a high-speed rotational force to every enemy Piggy bot in the workspace so they spin rapidly in circles while chasing players.",
	Value = false,
	Callback = function(Value)
		spinBotsActive = Value
		if Value then
			task.spawn(function()
				while spinBotsActive do
					for _, obj in ipairs(Workspace:GetDescendants()) do
						if obj:FindFirstChild("Enemy") and not obj:FindFirstChild("ToolRequired") and obj ~= localPlayer.Character then
							local hrp = obj:FindFirstChild("HumanoidRootPart")
							if hrp and not hrp:FindFirstChild("Spinning") then
								local spin = Instance.new("BodyAngularVelocity")
								spin.Name = "Spinning"
								spin.MaxTorque = Vector3.new(0, math.huge, 0)
								spin.AngularVelocity = Vector3.new(0, 35, 0)
								spin.Parent = hrp
							end
						end
					end
					task.wait(1.5)
				end
			end)
		else
			for _, obj in ipairs(Workspace:GetDescendants()) do
				if obj.Name == "Spinning" and obj:IsA("BodyAngularVelocity") then
					obj:Destroy()
				end
			end
		end
	end,
})

local spamDoorsActive = false
TrollingTab:Toggle({
	Title = "Spam Open Doors",
	Desc = "Repeatedly fires ClickDetectors on all interactive doors across the map every half-second to rapidly open and close doors non-stop.",
	Value = false,
	Callback = function(Value)
		spamDoorsActive = Value
		if Value then
			task.spawn(function()
				while spamDoorsActive do
					local foundSound = false
					for _, descendant in ipairs(Workspace:GetDescendants()) do
						if descendant:IsA("Sound") and descendant.SoundId == "rbxassetid://320946744" then
							local cd = descendant.Parent and descendant.Parent:FindFirstChildOfClass("ClickDetector")
							if cd and fireclickdetector then
								fireclickdetector(cd)
								foundSound = true
							end
						end
					end
					if not foundSound then
						for _, descendant in ipairs(Workspace:GetDescendants()) do
							if descendant:IsA("RemoteEvent") and descendant.Parent then
								local cd = descendant.Parent:FindFirstChildOfClass("ClickDetector")
								local wc = descendant.Parent:FindFirstChildOfClass("WeldConstraint")
								if cd and wc and fireclickdetector then
									fireclickdetector(cd)
								end
							end
						end
					end
					task.wait(0.5)
				end
			end)
		end
	end,
})

TrollingTab:Button({
	Title = "Vote Heist",
	Desc = "Sends an instant remote vote for the Heist chapter during intermission so you can quickly farm or play the Heist map.",
	Callback = function()
		pcall(function()
			ReplicatedStorage.Remotes.NewVote:FireServer("Map", "Heist")
			WindUI:Notify({ Title = "Control Bots", Content = "Voted for Heist!", Duration = 2, Icon = "rocket" })
		end)
	end,
})

TrollingTab:Button({
	Title = "Vote Distraction",
	Desc = "Sends an instant remote vote for the Distraction chapter during intermission without needing to walk up to the voting pad.",
	Callback = function()
		pcall(function()
			ReplicatedStorage.Remotes.NewVote:FireServer("Map", "Distraction")
			WindUI:Notify({ Title = "Control Bots", Content = "Voted for Distraction!", Duration = 2, Icon = "rocket" })
		end)
	end,
})

FarmTab:Button({
	Title = "Teleport To Piggy Lobby",
	Desc = "Teleports you to the Piggy waiting room.",
	Callback = function()
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.CFrame = CFrame.new(-368.912445, -3.70697975, -88.2102509)
		end
	end,
})

FarmTab:Button({
	Title = "Teleport To Player Lobby",
	Desc = "Teleports you to the dead players lobby.",
	Callback = function()
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.CFrame = CFrame.new(-462.430878, -26.8999672, -92.9122467)
		end
	end,
})

FarmTab:Button({
	Title = "Teleport To Main Menu",
	Desc = "Teleports you to the Main Menu area and ensures the ground below you has collision.",
	Callback = function()
		local char = localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		hrp.CFrame = CFrame.new(-458.074951, -9.62249565, 8.91219902)
		task.wait(0.1)

		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { char }
		params.FilterType = Enum.RaycastFilterType.Blacklist

		local hit = Workspace:Raycast(hrp.Position, Vector3.new(0, -15, 0), params)
		if hit and hit.Instance and hit.Instance:IsA("BasePart") then
			hit.Instance.CanCollide = true
		end
	end,
})

FarmTab:Button({
	Title = "Build Mode Map Stealer",
	Desc = "Saves BuildModel blocks to a JSON file in your executor workspace.",
	Callback = function()
		local HttpService = game:GetService("HttpService")
		local build = Workspace:FindFirstChild("BuildModel")
		if not build then
			WindUI:Notify({ Title = "Build Stealer", Content = "BuildModel not found in Workspace.", Duration = 3, Icon = "rocket" })
			return
		end
		if not writefile then
			WindUI:Notify({ Title = "Build Stealer", Content = "writefile is not supported by this executor.", Duration = 3, Icon = "rocket" })
			return
		end

		local data = {}
		for _, object in ipairs(build:GetChildren()) do
			local part = object:FindFirstChild("Base") or object:FindFirstChild("ColorPart")
			if part and part:IsA("BasePart") then
				table.insert(data, {
					Name = object.Name,
					CFrame = { X = part.CFrame.X, Y = part.CFrame.Y, Z = part.CFrame.Z },
					Material = part.Material.Name,
					Color = part.BrickColor.Number,
					Size = { X = part.Size.X, Y = part.Size.Y, Z = part.Size.Z },
					Rotation = { X = part.Rotation.X, Y = part.Rotation.Y, Z = part.Rotation.Z },
				})
			end
		end

		local fileName = "BuildData_" .. tostring(os.time()) .. ".json"
		pcall(function()
			writefile(fileName, HttpService:JSONEncode(data))
			WindUI:Notify({ Title = "Build Stealer", Content = "Saved " .. #data .. " parts to " .. fileName, Duration = 4, Icon = "rocket" })
		end)
	end,
})

FarmTab:Button({
	Title = "Items Gui / Unlocker [REWORK]",
	Desc = "Opens the Veno Hub Items GUI with ITEMS COLLECTER and ITEMS UNLOCKER tabs, item previews, auto-collect, and lock unlocking.",
	Callback = function()
		local PlayersService = game:GetService("Players")
		local UIS = game:GetService("UserInputService")
		local targetParent = gethui and gethui() or game:GetService("CoreGui")

		local existing = targetParent:FindFirstChild("PiggyGui")
		if existing then
			existing:Destroy()
		end

		local PiggyGui = Instance.new("ScreenGui")
		PiggyGui.Name = "PiggyGui"
		PiggyGui.Parent = targetParent
		PiggyGui.ResetOnSpawn = false
		PiggyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

		local Frame = Instance.new("Frame", PiggyGui)
		Frame.Name = "MainFrame"
		Frame.BackgroundColor3 = Color3.fromRGB(24, 24, 27)
		Frame.Position = UDim2.new(0.21, 10, 0.05, 0)
		Frame.Size = UDim2.new(0, 450, 0, 320)
		Frame.Visible = true
		Frame.Active = true
		Frame.BorderSizePixel = 0

		local FrameCorner = Instance.new("UICorner", Frame)
		FrameCorner.CornerRadius = UDim.new(0, 10)

		local FrameStroke = Instance.new("UIStroke", Frame)
		FrameStroke.Color = Color3.fromRGB(250, 204, 21)
		FrameStroke.Thickness = 1.5

		local TitleBar = Instance.new("Frame", Frame)
		TitleBar.Size = UDim2.new(1, 0, 0, 40)
		TitleBar.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
		TitleBar.BorderSizePixel = 0

		local TitleBarCorner = Instance.new("UICorner", TitleBar)
		TitleBarCorner.CornerRadius = UDim.new(0, 10)

		local TitlePatch = Instance.new("Frame", TitleBar)
		TitlePatch.Size = UDim2.new(1, 0, 0.5, 0)
		TitlePatch.Position = UDim2.new(0, 0, 0.5, 0)
		TitlePatch.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
		TitlePatch.BorderSizePixel = 0

		local TitleLabel = Instance.new("TextLabel", TitleBar)
		TitleLabel.Size = UDim2.new(1, -100, 1, 0)
		TitleLabel.Position = UDim2.new(0, 15, 0, 0)
		TitleLabel.BackgroundTransparency = 1
		TitleLabel.Text = "Items Gui (Boost Hub)"
		TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		TitleLabel.Font = Enum.Font.GothamBold
		TitleLabel.TextSize = 15
		TitleLabel.TextXAlignment = Enum.TextXAlignment.Left

		local CloseBtn = Instance.new("TextButton", TitleBar)
		CloseBtn.Size = UDim2.new(0, 22, 0, 22)
		CloseBtn.Position = UDim2.new(1, -28, 0.5, -11)
		CloseBtn.Text = "X"
		CloseBtn.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
		CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		CloseBtn.Font = Enum.Font.GothamBold
		CloseBtn.TextSize = 11
		CloseBtn.BorderSizePixel = 0
		Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(1, 0)

		CloseBtn.MouseButton1Click:Connect(function()
			Frame.Visible = false
		end)

		local TabFrame = Instance.new("Frame", Frame)
		TabFrame.Size = UDim2.new(1, 0, 0, 30)
		TabFrame.Position = UDim2.new(0, 0, 0, 40)
		TabFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 27)
		TabFrame.BorderSizePixel = 0

		local currentMode = "Items"

		local function createTab(name, pos)
			local btn = Instance.new("TextButton", TabFrame)
			btn.Size = UDim2.new(0.5, 0, 1, 0)
			btn.Position = UDim2.new(pos, 0, 0, 0)
			btn.Text = name
			btn.BackgroundColor3 = Color3.fromRGB(39, 39, 42)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.Font = Enum.Font.GothamBold
			btn.TextSize = 12
			btn.BorderSizePixel = 0
			return btn
		end

		local ItemsTab = createTab("ITEMS COLLECTER", 0)
		local UnlocksTab = createTab("ITEMS UNLOCKER", 0.5)

		local ScrollingFrame = Instance.new("ScrollingFrame", Frame)
		ScrollingFrame.Name = "ScrollingFrame"
		ScrollingFrame.BackgroundTransparency = 1
		ScrollingFrame.Position = UDim2.new(0, 10, 0, 75)
		ScrollingFrame.Size = UDim2.new(1, -20, 1, -105)
		ScrollingFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
		ScrollingFrame.ScrollBarThickness = 4
		ScrollingFrame.ScrollBarImageColor3 = Color3.fromRGB(250, 204, 21)
		ScrollingFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
		ScrollingFrame.BorderSizePixel = 0

		local UIGridLayout = Instance.new("UIGridLayout", ScrollingFrame)
		UIGridLayout.CellSize = UDim2.new(0, 95, 0, 100)
		UIGridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
		UIGridLayout.SortOrder = Enum.SortOrder.Name

		local function updateTabs()
			ItemsTab.BackgroundColor3 = currentMode == "Items" and Color3.fromRGB(234, 179, 8) or Color3.fromRGB(39, 39, 42)
			ItemsTab.TextColor3 = currentMode == "Items" and Color3.fromRGB(16, 16, 16) or Color3.fromRGB(255, 255, 255)
			UnlocksTab.BackgroundColor3 = currentMode == "Unlocks" and Color3.fromRGB(234, 179, 8) or Color3.fromRGB(39, 39, 42)
			UnlocksTab.TextColor3 = currentMode == "Unlocks" and Color3.fromRGB(16, 16, 16) or Color3.fromRGB(255, 255, 255)
			for _, child in ipairs(ScrollingFrame:GetChildren()) do
				if child:IsA("TextButton") then
					child:Destroy()
				end
			end
		end

		ItemsTab.MouseButton1Click:Connect(function()
			currentMode = "Items"
			updateTabs()
		end)
		UnlocksTab.MouseButton1Click:Connect(function()
			currentMode = "Unlocks"
			updateTabs()
		end)

		local Footer = Instance.new("Frame", Frame)
		Footer.Name = "Footer"
		Footer.Size = UDim2.new(1, 0, 0, 24)
		Footer.Position = UDim2.new(0, 0, 1, -24)
		Footer.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
		Footer.BorderSizePixel = 0

		local ItemCountLabel = Instance.new("TextLabel", Footer)
		ItemCountLabel.Size = UDim2.new(1, -10, 1, 0)
		ItemCountLabel.Position = UDim2.new(0, 10, 0, 0)
		ItemCountLabel.BackgroundTransparency = 1
		ItemCountLabel.Text = "Scanning..."
		ItemCountLabel.TextColor3 = Color3.fromRGB(250, 204, 21)
		ItemCountLabel.Font = Enum.Font.Gotham
		ItemCountLabel.TextSize = 11
		ItemCountLabel.TextXAlignment = Enum.TextXAlignment.Left

		local ToggleButton = Instance.new("TextButton", PiggyGui)
		ToggleButton.Size = UDim2.new(0, 56, 0, 56)
		ToggleButton.Position = UDim2.new(0.85, 0, 0.13, 0)
		ToggleButton.Text = "⭐"
		ToggleButton.BackgroundColor3 = Color3.fromRGB(24, 24, 27)
		ToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
		ToggleButton.BackgroundTransparency = 0.2
		ToggleButton.Font = Enum.Font.GothamBold
		ToggleButton.TextSize = 24
		ToggleButton.Active = true
		Instance.new("UICorner", ToggleButton).CornerRadius = UDim.new(0, 12)

		local dragging = false
		local dragInput, dragStart, startPos
		local dragThreshold = 5
		local hasMoved = false

		local function updateDrag(input)
			local delta = input.Position - dragStart
			if delta.Magnitude > dragThreshold then
				hasMoved = true
			end
			ToggleButton.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end

		ToggleButton.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				hasMoved = false
				dragStart = input.Position
				startPos = ToggleButton.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
					end
				end)
			end
		end)

		ToggleButton.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end)

		UIS.InputChanged:Connect(function(input)
			if input == dragInput and dragging then
				updateDrag(input)
			end
		end)

		ToggleButton.MouseButton1Up:Connect(function()
			if not hasMoved then
				Frame.Visible = not Frame.Visible
			end
		end)

		local function buildItemFrame(item)
			local ItemFrame = Instance.new("TextButton", ScrollingFrame)
			ItemFrame.Name = item.Name
			ItemFrame.BackgroundColor3 = Color3.fromRGB(39, 39, 42)
			ItemFrame.Size = UDim2.new(0, 100, 0, 100)
			ItemFrame.Text = ""
			Instance.new("UICorner", ItemFrame).CornerRadius = UDim.new(0, 8)

			local View = Instance.new("ViewportFrame", ItemFrame)
			View.Size = UDim2.new(1, 0, 1, -24)
			View.BackgroundTransparency = 1
			pcall(function()
				local viewportclone = item:Clone()
				viewportclone.Parent = View
				local cam = Instance.new("Camera", View)
				local objectPosition = item:IsA("Model") and item:GetPivot().Position or (item:IsA("BasePart") and item.Position or Vector3.zero)
				cam.CFrame = CFrame.new(objectPosition + Vector3.new(0, 3, 1), objectPosition)
				View.CurrentCamera = cam
			end)

			local NameLabel = Instance.new("TextLabel", ItemFrame)
			NameLabel.Size = UDim2.new(1, 0, 0, 24)
			NameLabel.Position = UDim2.new(0, 0, 1, -24)
			NameLabel.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
			NameLabel.Text = item.Name
			NameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			NameLabel.Font = Enum.Font.Gotham
			NameLabel.TextSize = 10

			ItemFrame.MouseButton1Click:Connect(function()
				local character = PlayersService.LocalPlayer.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				if hrp and item and item.Parent then
					local originalPos = hrp.CFrame
					local targetPos = item:IsA("BasePart") and item.CFrame or (item:IsA("Model") and item:GetPivot() or nil)
					if targetPos then
						hrp.CFrame = targetPos + Vector3.new(0, 2, 0)
						task.wait(0.15)
					end
					local interact = item:FindFirstChildOfClass("ClickDetector") or item:FindFirstChildOfClass("ProximityPrompt")
					if interact then
						pcall(function()
							if interact:IsA("ClickDetector") and fireclickdetector then
								fireclickdetector(interact)
							elseif interact:IsA("ProximityPrompt") and fireproximityprompt then
								fireproximityprompt(interact)
							end
						end)
					end
					task.wait(0.05)
					if currentMode == "Unlocks" then
						for _, lock in ipairs(Workspace:GetDescendants()) do
							if lock:IsA("StringValue") and lock.Value == item.Name then
								for _, click in ipairs(lock.Parent:GetDescendants()) do
									if click:IsA("ClickDetector") then
										local clickCF
										if click.Parent:IsA("Model") then
											clickCF = click.Parent.PrimaryPart and click.Parent.PrimaryPart.CFrame or click.Parent:GetPivot()
										elseif click.Parent:IsA("BasePart") then
											clickCF = click.Parent.CFrame
										end
										if clickCF then
											hrp.CFrame = clickCF + Vector3.new(0, 2, 0)
											task.wait(0.05)
										end
										if fireclickdetector then
											pcall(function() fireclickdetector(click) end)
										end
										task.wait(0.05)
										break
									end
								end
							end
						end
					end
					hrp.CFrame = originalPos
				end
			end)
		end

		updateTabs()

		task.spawn(function()
			while PiggyGui.Parent do
				if Frame.Visible then
					local folder = Workspace:FindFirstChild("ItemFolder1")
					if folder then
						local validItems = {}
						local locks = {}
						if currentMode == "Unlocks" then
							for _, v in ipairs(Workspace:GetDescendants()) do
								if v:IsA("StringValue") then
									table.insert(locks, v)
								end
							end
						end

						for _, obj in ipairs(folder:GetChildren()) do
							local hasPrompt = obj:FindFirstChildOfClass("ClickDetector") or obj:FindFirstChildOfClass("ProximityPrompt")
							local isHidden = obj:IsA("BasePart") and obj.Transparency == 1
							if hasPrompt and not isHidden then
								if currentMode == "Unlocks" then
									for _, lock in ipairs(locks) do
										if lock.Value == obj.Name then
											table.insert(validItems, obj)
											break
										end
									end
								else
									table.insert(validItems, obj)
								end
							end
						end

						ItemCountLabel.Text = #validItems .. " " .. currentMode .. " found"

						for _, item in ipairs(validItems) do
							if not ScrollingFrame:FindFirstChild(item.Name) then
								buildItemFrame(item)
							end
						end
						for _, child in ipairs(ScrollingFrame:GetChildren()) do
							if child:IsA("TextButton") then
								local stillValid = false
								for _, v in ipairs(validItems) do
									if v.Name == child.Name then
										stillValid = true
										break
									end
								end
								if not stillValid then
									child:Destroy()
								end
							end
						end
					end
				end
				task.wait(1)
			end
		end)

		WindUI:Notify({ Title = "Items GUI", Content = "Opened Items GUI / Unlocker!", Duration = 3, Icon = "rocket" })
	end,
})

FarmTab:Button({
	Title = "Farm Tool Setup",
	Desc = "Equips a custom 'Farm Tool' into your backpack with a floating confirmation panel. Equip the tool, click or tap any door or interactive object to highlight it in green, and press Confirm to teleport and interact with it.",
	Callback = function()
		local playerGui = localPlayer:WaitForChild("PlayerGui")
		local backpack = localPlayer:WaitForChild("Backpack")

		if backpack:FindFirstChild("Farm Tool") then
			backpack["Farm Tool"]:Destroy()
		end
		if localPlayer.Character and localPlayer.Character:FindFirstChild("Farm Tool") then
			localPlayer.Character["Farm Tool"]:Destroy()
		end
		if playerGui:FindFirstChild("BoostHubFarmGui") then
			playerGui.BoostHubFarmGui:Destroy()
		end

		local selectedDoor = nil
		local selectionBox = Instance.new("SelectionBox")
		selectionBox.Name = "FarmToolHighlight"
		selectionBox.Color3 = Color3.fromRGB(0, 255, 140)
		selectionBox.LineThickness = 0.08
		selectionBox.SurfaceTransparency = 0.75
		selectionBox.SurfaceColor3 = Color3.fromRGB(0, 255, 140)
		selectionBox.Parent = Workspace

		local farmGui = Instance.new("ScreenGui")
		farmGui.Name = "BoostHubFarmGui"
		farmGui.ResetOnSpawn = false
		farmGui.Parent = playerGui

		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromOffset(220, 118)
		frame.Position = UDim2.new(0.5, -110, 0.72, 0)
		frame.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		frame.BorderSizePixel = 0
		frame.Visible = false
		frame.Parent = farmGui
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Size = UDim2.new(1, -16, 0, 28)
		titleLbl.Position = UDim2.fromOffset(8, 6)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Text = "Door: None"
		titleLbl.TextColor3 = Color3.fromRGB(235, 235, 245)
		titleLbl.TextSize = 13
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
		titleLbl.Parent = frame

		local confirmBtn = Instance.new("TextButton")
		confirmBtn.Size = UDim2.new(1, -16, 0, 32)
		confirmBtn.Position = UDim2.fromOffset(8, 38)
		confirmBtn.BackgroundColor3 = Color3.fromRGB(45, 165, 95)
		confirmBtn.Text = "Confirm Door & Farm"
		confirmBtn.TextColor3 = Color3.new(1, 1, 1)
		confirmBtn.TextSize = 13
		confirmBtn.Font = Enum.Font.GothamBold
		confirmBtn.Parent = frame
		Instance.new("UICorner", confirmBtn).CornerRadius = UDim.new(0, 7)

		local clearBtn = Instance.new("TextButton")
		clearBtn.Size = UDim2.new(1, -16, 0, 26)
		clearBtn.Position = UDim2.fromOffset(8, 76)
		clearBtn.BackgroundColor3 = Color3.fromRGB(65, 65, 75)
		clearBtn.Text = "Cancel / Clear"
		clearBtn.TextColor3 = Color3.fromRGB(220, 220, 225)
		clearBtn.TextSize = 12
		clearBtn.Font = Enum.Font.Gotham
		clearBtn.Parent = frame
		Instance.new("UICorner", clearBtn).CornerRadius = UDim.new(0, 7)

		local function getPartCFrame(inst)
			if not inst then return nil end
			if inst:IsA("BasePart") then return inst.CFrame end
			if inst:IsA("Model") then
				return inst:GetPivot()
			end
			if inst.Parent and inst.Parent:IsA("BasePart") then
				return inst.Parent.CFrame
			end
			if inst.Parent and inst.Parent:IsA("Model") then
				return inst.Parent:GetPivot()
			end
			return nil
		end

		local function findClickable(inst)
			if not inst then return nil end
			local cd = inst:FindFirstChildOfClass("ClickDetector") or (inst.Parent and inst.Parent:FindFirstChildOfClass("ClickDetector"))
			if cd then return "ClickDetector", cd end
			local pp = inst:FindFirstChildOfClass("ProximityPrompt") or (inst.Parent and inst.Parent:FindFirstChildOfClass("ProximityPrompt"))
			if pp then return "ProximityPrompt", pp end
			return nil, nil
		end

		confirmBtn.MouseButton1Click:Connect(function()
			if not selectedDoor or not selectedDoor.Parent then
				WindUI:Notify({ Title = "Farm Tool", Content = "No valid door selected.", Duration = 3, Icon = "rocket" })
				return
			end
			local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
			local targetCF = getPartCFrame(selectedDoor)
			if hrp and targetCF then
				hrp.CFrame = targetCF * CFrame.new(0, 0, 4) + Vector3.new(0, 2, 0)
				task.wait(0.15)
				local kind, trigger = findClickable(selectedDoor)
				if kind == "ClickDetector" and fireclickdetector then
					pcall(function() fireclickdetector(trigger) end)
				elseif kind == "ProximityPrompt" and fireproximityprompt then
					pcall(function() fireproximityprompt(trigger) end)
				end
				WindUI:Notify({ Title = "Farm Tool", Content = "Teleported to " .. selectedDoor.Name .. "!", Duration = 2.5, Icon = "rocket" })
			end
		end)

		clearBtn.MouseButton1Click:Connect(function()
			selectedDoor = nil
			selectionBox.Adornee = nil
			titleLbl.Text = "Door: None"
			frame.Visible = false
		end)

		local highlightTool = Instance.new("Tool")
		highlightTool.Name = "Farm Tool"
		highlightTool.ToolTip = "Equip, click a door, then press Confirm"
		highlightTool.RequiresHandle = false
		highlightTool.Parent = backpack

		local equipped = false
		local clickConn

		highlightTool.Equipped:Connect(function()
			equipped = true
			frame.Visible = true
			if clickConn then clickConn:Disconnect() end
			clickConn = mouse.Button1Down:Connect(function()
				if not equipped then return end
				local target = mouse.Target
				if target then
					local doorCandidate = target
					if target.Parent and (target.Parent:FindFirstChildOfClass("ClickDetector") or target.Parent:FindFirstChildOfClass("ProximityPrompt") or string.find(string.lower(target.Parent.Name), "door")) then
						doorCandidate = target.Parent
					end
					selectedDoor = doorCandidate
					selectionBox.Adornee = doorCandidate:IsA("BasePart") and doorCandidate or target
					titleLbl.Text = "Door: " .. doorCandidate.Name
					frame.Visible = true
				end
			end)
		end)

		highlightTool.Unequipped:Connect(function()
			equipped = false
			if clickConn then
				clickConn:Disconnect()
				clickConn = nil
			end
		end)

		highlightTool.Destroying:Connect(function()
			if clickConn then clickConn:Disconnect() end
			if selectionBox then selectionBox:Destroy() end
			if farmGui then farmGui:Destroy() end
		end)

		WindUI:Notify({ Title = "Farm Tool", Content = "Equip 'Farm Tool', click a door, then tap Confirm!", Duration = 4, Icon = "rocket" })
	end,
})

local autoBlueprintsActive = false
FarmTab:Toggle({
	Title = "Auto Find Blueprints",
	Desc = "Automatically searches the entire map for hidden blueprint meshes, teleports you to pick them up via ClickDetector, and returns you safely to your previous spot.",
	Value = false,
	Callback = function(Value)
		autoBlueprintsActive = Value
		if Value then
			task.spawn(function()
				local meshIds = { "60791940" }
				while autoBlueprintsActive do
					local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
					if hrp then
						for _, child in ipairs(Workspace:GetDescendants()) do
							if child:IsA("Part") and child:FindFirstChildOfClass("ClickDetector") then
								for _, mesh in ipairs(child:GetChildren()) do
									if mesh:IsA("SpecialMesh") then
										for _, id in ipairs(meshIds) do
											if tostring(mesh.MeshId):find(id) then
												local orig = hrp.CFrame
												hrp.CFrame = child.CFrame * CFrame.new(0, 3, 0)
												task.wait(0.2)
												fireclickdetector(child:FindFirstChildOfClass("ClickDetector"))
												task.wait(0.3)
												hrp.CFrame = orig
												break
											end
										end
									end
								end
							end
						end
					end
					task.wait(2)
				end
			end)
		end
	end,
})

local autoPagesActive = false
FarmTab:Toggle({
	Title = "Auto Find Pages",
	Desc = "Scans the map every 2 seconds for hidden lore pages, briefly teleports to collect each page automatically, and restores your starting position.",
	Value = false,
	Callback = function(Value)
		autoPagesActive = Value
		if Value then
			task.spawn(function()
				local targetId = "rbxassetid://6714051581"
				while autoPagesActive do
					local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
					if hrp then
						for _, child in ipairs(Workspace:GetDescendants()) do
							if child:IsA("Part") then
								local cd = child:FindFirstChildOfClass("ClickDetector")
								if cd then
									for _, mesh in ipairs(child:GetChildren()) do
										if mesh:IsA("SpecialMesh") and mesh.MeshId == targetId then
											local orig = hrp.CFrame
											hrp.CFrame = child.CFrame + Vector3.new(0, 3, 0)
											task.wait(0.2)
											fireclickdetector(cd)
											task.wait(0.3)
											hrp.CFrame = orig
										end
									end
								end
							end
						end
					end
					task.wait(2)
				end
			end)
		end
	end,
})

QuestsTab:Button({
	Title = "Breakout Skin (Bunker)",
	Desc = "Teleports to the Bunker Breakout quest area and clears the Post2 obstacle rope.",
	Callback = function()
		local b = Workspace:FindFirstChild("Bunker") or Workspace:FindFirstChild("Bunker", true)
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		if b then
			hrp.CFrame = CFrame.new(821.329407, 13.0502357, -81.8983536)
			task.wait(0.3)
			local loaded = Workspace:FindFirstChild("LoadedMap")
			local part4 = loaded and loaded:FindFirstChild("Part4")
			local rope = part4 and part4:FindFirstChild("ObstacleCourse")
			local post2 = rope and rope:FindFirstChild("RopeEvent") and rope.RopeEvent:FindFirstChild("Post2")
			if post2 then
				pcall(function() post2:Destroy() end)
			end
			WindUI:Notify({ Title = "Breakout", Content = "Positioned & Post2 cleared.", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "Breakout", Content = "Bunker map not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "Phenna Skin (Temple)",
	Desc = "Collects candles across the Temple map to progress the Phenna skin quest.",
	Callback = function()
		local map = Workspace:FindFirstChild("Temple") or Workspace:FindFirstChild("Temple", true)
		local folder = Workspace:FindFirstChild("ItemFolder1")
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if map and hrp and folder then
			for _, can in ipairs(folder:GetChildren()) do
				if can.Name == "Candle" then
					local cf = can:IsA("BasePart") and can.CFrame or (can:IsA("Model") and can:GetPivot())
					if cf then
						hrp.CFrame = cf + Vector3.new(0, 3, 0)
						task.wait(0.25)
					end
					local cd = can:FindFirstChildOfClass("ClickDetector") or can:FindFirstChildWhichIsA("ClickDetector", true)
					if cd and fireclickdetector then
						pcall(function() fireclickdetector(cd) end)
					end
				end
			end
			WindUI:Notify({ Title = "Temple", Content = "Candles collected!", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "Temple", Content = "Temple map not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "Laura Skin (Camp)",
	Desc = "Clicks puzzle decals inside the Camp chapter to advance the Laura skin quest.",
	Callback = function()
		local map = Workspace:FindFirstChild("Camp") or Workspace:FindFirstChild("Camp", true)
		if map then
			for _, value in ipairs(map:GetDescendants()) do
				if value:IsA("Decal") and string.find(tostring(value.Texture), "6075543224") then
					local cd = value.Parent and (value.Parent:FindFirstChildOfClass("ClickDetector") or value.Parent:FindFirstChildWhichIsA("ClickDetector", true))
					if cd and fireclickdetector then
						pcall(function() fireclickdetector(cd) end)
					end
				end
			end
			WindUI:Notify({ Title = "Camp", Content = "Camp puzzle initiated.", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "Camp", Content = "Camp map not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "Bela Skin (Mansion)",
	Desc = "Enables Hard Mode when the Mansion chapter is active.",
	Callback = function()
		local map = Workspace:FindFirstChild("Mansion") or Workspace:FindFirstChild("Mansion", true)
		if map then
			pcall(function()
				local btn = localPlayer.PlayerGui.MainMenu.Title.SettingsMenu.HardModeOn
				if firesignal then
					firesignal(btn.MouseButton1Click)
				end
			end)
			WindUI:Notify({ Title = "Mansion", Content = "Hard mode enabled & Mansion solver running.", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "Mansion", Content = "Mansion map not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "Mall: Collect Wrench & Hard Mode",
	Desc = "Enables Hard Mode and collects the Wrench in the Mall chapter.",
	Callback = function()
		local map = Workspace:FindFirstChild("Mall") or Workspace:FindFirstChild("Mall", true)
		local folder = Workspace:FindFirstChild("ItemFolder1")
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if map and hrp then
			pcall(function()
				local btn = localPlayer.PlayerGui.MainMenu.Title.SettingsMenu.HardModeOn
				if firesignal then
					firesignal(btn.MouseButton1Click)
				end
			end)
			if folder then
				for _, w in ipairs(folder:GetChildren()) do
					if w.Name == "Wrench" then
						local cf = w:IsA("BasePart") and w.CFrame or (w:IsA("Model") and w:GetPivot())
						if cf then
							hrp.CFrame = cf + Vector3.new(0, 3, 0)
							task.wait(0.2)
						end
						local cd = w:FindFirstChildOfClass("ClickDetector") or w:FindFirstChildWhichIsA("ClickDetector", true)
						if cd and fireclickdetector then
							pcall(function() fireclickdetector(cd) end)
						end
					end
				end
			end
			WindUI:Notify({ Title = "Mall", Content = "Wrench collected & Mall routine started.", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "Mall", Content = "Mall map not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "Plant: Auto Collect Items & Hard Mode",
	Desc = "Enables Hard Mode and collects quest items inside the Plant map.",
	Callback = function()
		local map = Workspace:FindFirstChild("Plant") or Workspace:FindFirstChild("Plant", true)
		local folder = Workspace:FindFirstChild("ItemFolder1")
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if map and hrp then
			pcall(function()
				local btn = localPlayer.PlayerGui.MainMenu.Title.SettingsMenu.HardModeOn
				if firesignal then
					firesignal(btn.MouseButton1Click)
				end
			end)
			if folder then
				for _, item in ipairs(folder:GetChildren()) do
					local part = item:IsA("BasePart") and item or item:FindFirstChildWhichIsA("BasePart", true)
					local cd = item:FindFirstChildOfClass("ClickDetector") or item:FindFirstChildWhichIsA("ClickDetector", true)
					local pp = item:FindFirstChildOfClass("ProximityPrompt") or item:FindFirstChildWhichIsA("ProximityPrompt", true)
					if part and (cd or pp) then
						hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0)
						task.wait(0.2)
						if cd and fireclickdetector then
							pcall(function() fireclickdetector(cd) end)
						elseif pp and fireproximityprompt then
							pcall(function() fireproximityprompt(pp) end)
						end
					end
				end
			end
			WindUI:Notify({ Title = "Plant", Content = "Hard mode enabled & Plant items checked.", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "Plant", Content = "Plant map not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "The Hunt: Complete Past",
	Desc = "Teleports to the YellowKey inside TimeTravel and triggers its ProximityPrompt.",
	Callback = function()
		local map = Workspace:FindFirstChild("TimeTravel") or Workspace:FindFirstChild("TimeTravel", true)
		local folder = Workspace:FindFirstChild("ItemFolder1")
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if map and hrp and folder then
			for _, yk in ipairs(folder:GetChildren()) do
				if yk.Name == "YellowKey" and yk:FindFirstChild("Item") then
					hrp.CFrame = yk.Item.CFrame + Vector3.new(0, 3, 0)
					task.wait(0.2)
					local pp = yk.Item:FindFirstChildOfClass("ProximityPrompt")
					if pp and fireproximityprompt then
						pcall(function() fireproximityprompt(pp) end)
					end
				end
			end
			WindUI:Notify({ Title = "The Hunt", Content = "Past section triggered.", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "The Hunt", Content = "TimeTravel map not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "Docks: Collect Crawling Trap Candles",
	Desc = "Collects quest candles in the Docks chapter to progress Crawling Trap.",
	Callback = function()
		local map = Workspace:FindFirstChild("Docks") or Workspace:FindFirstChild("Docks", true)
		local folder = Workspace:FindFirstChild("ItemFolder1")
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if map and hrp and folder then
			for _, candle in ipairs(folder:GetChildren()) do
				if candle.Name == "Candle" then
					local cf = candle:IsA("BasePart") and candle.CFrame or (candle:IsA("Model") and candle:GetPivot())
					if cf then
						hrp.CFrame = cf + Vector3.new(0, 3, 0)
						task.wait(0.2)
					end
					local cd = candle:FindFirstChildOfClass("ClickDetector") or candle:FindFirstChildWhichIsA("ClickDetector", true)
					if cd and fireclickdetector then
						pcall(function() fireclickdetector(cd) end)
					end
				end
			end
			WindUI:Notify({ Title = "Docks", Content = "Crawling Trap sequence initiated.", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "Docks", Content = "Docks map not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "Holiday Spirit: Theater Hard Mode",
	Desc = "Enables Hard Mode in the menu when the Theater chapter is loaded.",
	Callback = function()
		local map = Workspace:FindFirstChild("Theater") or Workspace:FindFirstChild("Theater", true)
		if map then
			pcall(function()
				local btn = localPlayer.PlayerGui.MainMenu.Title.SettingsMenu.HardModeOn
				if firesignal then
					firesignal(btn.MouseButton1Click)
				end
			end)
			WindUI:Notify({ Title = "Holiday Spirit", Content = "Hard mode enabled & Theater routine started.", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "Holiday Spirit", Content = "Theater map not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "Decay: Grab Bunny Crossbow",
	Desc = "Teleports to the Crossbow in the Bunny chapter and triggers its ProximityPrompt.",
	Callback = function()
		local map = Workspace:FindFirstChild("Bunny") or Workspace:FindFirstChild("Bunny", true)
		local folder = Workspace:FindFirstChild("ItemFolder1")
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if map and hrp and folder and folder:FindFirstChild("Crossbow") then
			local cbItem = folder.Crossbow
			local cf = cbItem:IsA("BasePart") and cbItem.CFrame or (cbItem:IsA("Model") and cbItem:GetPivot())
			if cf then
				hrp.CFrame = cf + Vector3.new(0, 3, 0)
				task.wait(0.3)
			end
			local pp = cbItem:FindFirstChildOfClass("ProximityPrompt") or cbItem:FindFirstChildWhichIsA("ProximityPrompt", true)
			if pp and fireproximityprompt then
				pcall(function() fireproximityprompt(pp) end)
			end
			WindUI:Notify({ Title = "Decay", Content = "Crossbow acquired & routine started.", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "Decay", Content = "Bunny chapter not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "Delirium: Safety Platform",
	Desc = "Spawns an anchored platform above ForestPart1 in Delirium and teleports you onto it.",
	Callback = function()
		local loaded = Workspace:FindFirstChild("LoadedMap")
		local forest = loaded and loaded:FindFirstChild("ForestPart1")
		if forest then
			local part = Instance.new("Part")
			part.Parent = Workspace
			part.Size = Vector3.new(10, 1.5, 10)
			part.Anchored = true
			part.CFrame = CFrame.new(-300.542755, 249.32283, -594.703308)
			local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
			if root then
				root.CFrame = part.CFrame + Vector3.new(0, 3, 0)
			end
			WindUI:Notify({ Title = "Delirium", Content = "Teleported to safety platform.", Duration = 3, Icon = "rocket" })
		else
			WindUI:Notify({ Title = "Delirium", Content = "Delirium map not detected!", Duration = 3, Icon = "rocket" })
		end
	end,
})

QuestsTab:Button({
	Title = "The Hunt: Complete Future",
	Desc = "Collects ElevatorKey in TimeTravel and clicks nearby ClickDetectors in the Future section.",
	Callback = function()
		local map = Workspace:FindFirstChild("TimeTravel") or Workspace:FindFirstChild("TimeTravel", true)
		local folder = Workspace:FindFirstChild("ItemFolder1")
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not (map and hrp and folder) then
			WindUI:Notify({ Title = "The Hunt", Content = "TimeTravel map not detected!", Duration = 3, Icon = "rocket" })
			return
		end

		for _, elek in ipairs(folder:GetChildren()) do
			if elek.Name == "ElevatorKey" and elek:FindFirstChild("Item") then
				hrp.CFrame = elek.Item.CFrame + Vector3.new(0, 3, 0)
				task.wait(0.3)
				local pp = elek.Item:FindFirstChildOfClass("ProximityPrompt")
				if pp and fireproximityprompt then
					pcall(function() fireproximityprompt(pp) end)
				end
			end
		end

		for _, cf in ipairs({
			CFrame.new(548.789856, 408.825012, 287.943878),
			CFrame.new(413.911926, 408.199982, 396.380157),
			CFrame.new(538.059875, 424.45929, 351.074829),
		}) do
			hrp.CFrame = cf
			task.wait(0.25)
			for _, desc in ipairs(Workspace:GetDescendants()) do
				if desc:IsA("ClickDetector") and desc.Parent and desc.Parent:IsA("BasePart") then
					if (hrp.Position - desc.Parent.Position).Magnitude < 40 and fireclickdetector then
						pcall(function() fireclickdetector(desc) end)
						break
					end
				end
			end
		end
		WindUI:Notify({ Title = "The Hunt", Content = "Future steps triggered.", Duration = 3, Icon = "rocket" })
	end,
})

QuestsTab:Button({
	Title = "Teleport To PIGGY.EXE HouseHold",
	Desc = "Teleports you to the PIGGY.EXE place (17687435907).",
	Callback = function()
		pcall(function()
			game:GetService("TeleportService"):Teleport(17687435907, localPlayer)
		end)
	end,
})

QuestsTab:Button({
	Title = "PIGGY.EXE: Auto Win",
	Desc = "Collects items in ItemFolder1 and teleports to the PIGGY.EXE escape position.",
	Callback = function()
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		local folder = Workspace:FindFirstChild("ItemFolder1")
		if not hrp then return end

		if folder then
			for _, key in ipairs(folder:GetChildren()) do
				local cf = key:IsA("BasePart") and key.CFrame or (key:IsA("Model") and key:GetPivot())
				if cf then
					hrp.CFrame = cf + Vector3.new(0, 2, 0)
					task.wait(0.15)
				end
				local cd = key:FindFirstChildOfClass("ClickDetector") or key:FindFirstChildWhichIsA("ClickDetector", true)
				if cd and fireclickdetector then
					pcall(function() fireclickdetector(cd) end)
				end
			end
		end
		hrp.CFrame = CFrame.new(184.999969, 17.5, -98)
	end,
})
