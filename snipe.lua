-- SFA v22
local genv = (getgenv and getgenv()) or _G
if genv.SFA_KILL then pcall(genv.SFA_KILL) end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer
local Remotes = RS:WaitForChild("Remotes", 25)
if not Remotes then return end

local REACH = 40
local running = true
local auto = true
local herd = {}

local gui = Instance.new("ScreenGui")
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2147483646
local okp = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not okp or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local f = Instance.new("Frame")
f.Size = UDim2.fromOffset(340, 210)
f.Position = UDim2.fromOffset(10, 180)
f.BackgroundColor3 = Color3.fromRGB(6, 10, 6)
f.BorderSizePixel = 0
f.Parent = gui
local co = Instance.new("UICorner") co.CornerRadius = UDim.new(0, 6) co.Parent = f
local s = Instance.new("UIStroke") s.Color = Color3.fromRGB(40, 80, 45) s.Parent = f

local head = Instance.new("TextButton")
head.Size = UDim2.new(1, 0, 0, 20)
head.BackgroundColor3 = Color3.fromRGB(14, 24, 14)
head.BorderSizePixel = 0
head.Text = "  SFA v22 :: herd 0 :: hikapa"
head.Font = Enum.Font.Code
head.TextSize = 10
head.TextColor3 = Color3.fromRGB(140, 255, 170)
head.TextXAlignment = Enum.TextXAlignment.Left
head.Parent = f

local log = Instance.new("TextLabel")
log.Size = UDim2.new(1, -12, 1, -56)
log.Position = UDim2.fromOffset(6, 24)
log.BackgroundTransparency = 1
log.Font = Enum.Font.Code
log.TextSize = 9
log.TextWrapped = true
log.TextXAlignment = Enum.TextXAlignment.Left
log.TextYAlignment = Enum.TextYAlignment.Top
log.TextColor3 = Color3.fromRGB(180, 220, 180)
log.Text = ""
log.Parent = f

local lines = {}
local function say(m, bad)
	table.insert(lines, m)
	while #lines > 9 do table.remove(lines, 1) end
	log.Text = table.concat(lines, "\n")
	log.TextColor3 = bad and Color3.fromRGB(255, 140, 120) or Color3.fromRGB(180, 220, 180)
end

local row = Instance.new("Frame")
row.Size = UDim2.new(1, -12, 0, 24)
row.Position = UDim2.new(0, 6, 1, -28)
row.BackgroundTransparency = 1
row.Parent = f
local lay = Instance.new("UIListLayout")
lay.FillDirection = Enum.FillDirection.Horizontal
lay.Padding = UDim.new(0, 4)
lay.Parent = row

local function btn(txt, col, cb, w)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(w, -3, 1, 0)
	b.BackgroundColor3 = col
	b.BorderSizePixel = 0
	b.Font = Enum.Font.Code
	b.TextSize = 10
	b.Text = txt
	b.TextColor3 = Color3.fromRGB(10, 20, 10)
	b.Parent = row
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 4) c.Parent = b
	b.MouseButton1Click:Connect(function() if running then pcall(cb, b) end end)
	return b
end

btn("AUTO ON", Color3.fromRGB(120, 255, 170), function(b)
	auto = not auto
	b.Text = auto and "AUTO ON" or "AUTO OFF"
	b.BackgroundColor3 = auto and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(90, 130, 95)
	say(auto and "AUTO ON" or "AUTO OFF")
end, 0.3)

btn("REACH", Color3.fromRGB(255, 205, 90), function()
	REACH = REACH >= 60 and 20 or REACH + 10
	say("reach = " .. REACH)
end, 0.3)

btn("X", Color3.fromRGB(225, 90, 90), function()
	running = false
	pcall(function() gui:Destroy() end)
end, 0.3)

local function hook(name, fn)
	local r = Remotes:FindFirstChild(name)
	if not r or not r.OnClientEvent then return nil end
	return r.OnClientEvent:Connect(function(...) if running then pcall(fn, ...) end end)
end

hook("HerdSpawn", function(d)
	if type(d) ~= "table" or not d.Id then return end
	herd[d.Id] = { name = d.Name, stage = d.Stage, cool = 0, tries = 0 }
	say(("[spawn] #%s %s st%s"):format(tostring(d.Id), tostring(d.Name), tostring(d.Stage)))
end)

hook("HerdKill", function(id, plr, nm, st, mut, a, b, c, d, e, cash)
	herd[id] = nil
	if plr == LP then
		say(("KILL #%s %s%s +$%s"):format(tostring(id), tostring(nm), mut and (" " .. tostring(mut)) or "", tostring(cash)))
	end
end)

hook("HerdRefused", function(id, why)
	if not herd[id] then return end
	if why == "Gone" then
		herd[id] = nil
		say(("Gone #%s"):format(tostring(id)), true)
	elseif why == "Far" then
		herd[id].cool = os.clock() + 2
	end
end)

local function buildPositions()
	local want = {}
	for _, e in pairs(herd) do want[e.name] = true end
	local map = {}
	for _, m in ipairs(workspace:GetChildren()) do
		if want[m.Name] then
			local ok, p = pcall(function() return m:GetPivot().Position end)
			if ok and p then map[m.Name] = p end
		end
	end
	return map
end

local cam = workspace.CurrentCamera
local scoped = false
local function scope(on)
	if on == scoped then return end
	scoped = on
	pcall(function() Remotes.ScopeUse:FireServer(on) end)
end

task.spawn(function()
	local quiet = 0
	while running do
		task.wait(0.15)
		local myPos = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if not myPos then continue end
		myPos = myPos.Position
		cam = workspace.CurrentCamera

		local n = 0
		for _ in pairs(herd) do n = n + 1 end
		head.Text = ("  SFA v22 :: herd %d :: hikapa"):format(n)

		if not auto then continue end
		if n == 0 then
			quiet = quiet + 1
			if quiet == 60 then say("walay spawn sulod sa 9s", true) end
			continue
		end
		quiet = 0

		local map = buildPositions()
		local now = os.clock()
		local best, bestD
		for id, e in pairs(herd) do
			if now >= e.cool then
				local p = map[e.name]
				if p then
					local d = (p - myPos).Magnitude
					if d <= REACH and (not bestD or d < bestD) then best, bestD = id, d end
				end
			end
		end

		if best then
			local e = herd[best]
			local p = map[e.name]
			scope(true)
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, p)
			pcall(function() Remotes.HerdShoot:FireServer(best, true) end)
			e.cool = now + 0.4
			e.tries = e.tries + 1
			if e.tries > 8 then herd[best] = nil end
			say(("[%d] FIRE #%s %s d%d"):format(e.tries, tostring(best), tostring(e.name), math.floor(bestD)))
		end
	end
end)

say("AUTO ON na — hulat sa spawn")
genv.SFA_KILL = function() running = false; pcall(function() gui:Destroy() end) end


ara
