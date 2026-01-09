local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
	Name = "Shiruma Auto Aim Hub",
	LoadingTitle = "Shiruma Auto Aim Hub",
	LoadingSubtitle = "by Shiruma",
	ConfigurationSaving = { Enabled = false }
})

local Tab = Window:CreateTab("メイン", 4483362458)

local enabled = false
local wallCheck = false
local showNameTag = false
local highlightEnabled = true

local maxDistance = 120
local aimFOV = 60
local cameraFOV = 100

Tab:CreateToggle({
	Name = "オートエイム ON / OFF",
	CurrentValue = false,
	Callback = function(v) enabled = v end
})

Tab:CreateToggle({
	Name = "壁チェック ON / OFF",
	CurrentValue = false,
	Callback = function(v) wallCheck = v end
})

Tab:CreateToggle({
	Name = "ネームタグ 表示 ON / OFF",
	CurrentValue = false,
	Callback = function(v) showNameTag = v end
})

Tab:CreateToggle({
	Name = "キャラクター発光 ON / OFF",
	CurrentValue = true,
	Callback = function(v)
		highlightEnabled = v
	end
})

Tab:CreateSlider({
	Name = "エイム 視野角",
	Range = {10, 180},
	Increment = 1,
	Suffix = "°",
	CurrentValue = aimFOV,
	Callback = function(v) aimFOV = v end
})

Tab:CreateSlider({
	Name = "カメラ FOV",
	Range = {40, 320},
	Increment = 1,
	CurrentValue = cameraFOV,
	Callback = function(v)
		cameraFOV = v
		camera.FieldOfView = v
	end
})

Tab:CreateSlider({
	Name = "エイム検知最大距離",
	Range = {10, 4000},
	Increment = 5,
	Suffix = "studs",
	CurrentValue = maxDistance,
	Callback = function(v) maxDistance = v end
})

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Blacklist
rayParams.IgnoreWater = true

local function hasLineOfSight(fromPos, targetChar)
	if not wallCheck then return true end
	local hrp = targetChar:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	rayParams.FilterDescendantsInstances = { localPlayer.Character, targetChar }
	local result = Workspace:Raycast(fromPos, hrp.Position - fromPos, rayParams)
	return (not result) or result.Instance:IsDescendantOf(targetChar)
end

local function inAimFOV(targetPos)
	local camCF = camera.CFrame
	local dir = (targetPos - camCF.Position).Unit
	local dot = camCF.LookVector:Dot(dir)
	local angle = math.deg(math.acos(dot))
	return angle <= (aimFOV / 2)
end

local function createNameTag(player)
	if not showNameTag or not player.Character then return end
	local head = player.Character:FindFirstChild("Head")
	if not head or head:FindFirstChild("TargetNameTag") then return end

	local gui = Instance.new("BillboardGui")
	gui.Name = "TargetNameTag"
	gui.Adornee = head
	gui.Size = UDim2.new(0, 180, 0, 45)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = math.huge
	gui.Parent = head

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	frame.BackgroundTransparency = 0.2
	frame.BorderSizePixel = 0
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, 0, 1, 0)
	name.BackgroundTransparency = 1
	name.Text = player.Name
	name.TextScaled = true
	name.Font = Enum.Font.GothamBold
	name.TextColor3 = Color3.new(1,1,1)
	name.TextStrokeTransparency = 0.5
	name.Parent = frame
end

local function removeNameTag(player)
	if player.Character then
		local head = player.Character:FindFirstChild("Head")
		if head then
			local tag = head:FindFirstChild("TargetNameTag")
			if tag then tag:Destroy() end
		end
	end
end

local function applyHighlightSafe(plr)
	task.spawn(function()
		if not highlightEnabled then return end

		local char = plr.Character
		if not char then return end

		local humanoid = char:WaitForChild("Humanoid", 5)
		local hrp = char:WaitForChild("HumanoidRootPart", 5)
		if not humanoid or not hrp then return end

		task.wait(0.3)

		if not char.Parent then return end
		if char:FindFirstChild("TargetHighlight") then return end

		local h = Instance.new("Highlight")
		h.Name = "TargetHighlight"
		h.Adornee = char
		h.FillColor = Color3.fromRGB(255, 80, 80)
		h.OutlineColor = Color3.fromRGB(255, 120, 120)
		h.FillTransparency = 0.6
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Parent = char
	end)
end

local function updateHighlights()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer then
			if highlightEnabled then
				if plr.Character and not plr.Character:FindFirstChild("TargetHighlight") then
					applyHighlightSafe(plr)
				end
			else
				if plr.Character then
					local h = plr.Character:FindFirstChild("TargetHighlight")
					if h then h:Destroy() end
				end
			end
		end
	end
end

local function hookPlayer(plr)
	plr.CharacterAdded:Connect(function()
		applyHighlightSafe(plr)
	end)
end

for _, plr in ipairs(Players:GetPlayers()) do
	hookPlayer(plr)
end
Players.PlayerAdded:Connect(hookPlayer)

local function getTarget()
	local myChar = localPlayer.Character
	if not myChar then return nil end
	local myHRP = myChar:FindFirstChild("HumanoidRootPart")
	if not myHRP then return nil end

	local nearest, minDist = nil, math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character then
			local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local dist = (myHRP.Position - hrp.Position).Magnitude
				if dist <= maxDistance and dist < minDist then
					if inAimFOV(hrp.Position)
					and hasLineOfSight(camera.CFrame.Position, plr.Character) then
						nearest = plr
						minDist = dist
					end
				end
			end
		end
	end
	return nearest
end

local currentTarget = nil
local checkTimer = 0

RunService.RenderStepped:Connect(function(dt)
	checkTimer += dt
	if checkTimer >= 0.5 then
		checkTimer = 0
		updateHighlights()
	end

	if not enabled then
		if currentTarget then
			removeNameTag(currentTarget)
			currentTarget = nil
		end
		return
	end

	local target = getTarget()
	if target ~= currentTarget then
		if currentTarget then
			removeNameTag(currentTarget)
		end
		currentTarget = target
		if currentTarget then
			createNameTag(currentTarget)
		end
	end

	if currentTarget and currentTarget.Character then
		local hrp = currentTarget.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			camera.CFrame = CFrame.new(camera.CFrame.Position, hrp.Position)
		end
		if not showNameTag then
			removeNameTag(currentTarget)
		end
	end
end)
