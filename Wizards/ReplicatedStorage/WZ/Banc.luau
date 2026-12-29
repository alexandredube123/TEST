-- S'asseoir sur un banc (F), se relever (bouger, sauter ou F). Le serveur donne la place et choisit la façon de s'asseoir.
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local PromptService = game:GetService("ProximityPromptService")
local WZ = script.Parent
local Remote = WZ:WaitForChild("Seat")
local Banc = {}
local who
local pose, since = nil, 0

local function stand(s)
	if not pose then return end
	pose:Stop(0.25)
	pose = nil
	PromptService.Enabled = true
	if s.thing == "Bench" then s.book, s.thing = nil, nil end
end
function Banc.leave()
	local s = who and who()
	if not s then return end
	if s.char:GetAttribute("Sit") then Remote:FireServer() end
	stand(s)
end
function Banc.start(get)
	who = get
	RunService.Heartbeat:Connect(function()
		local s = get()
		if not s or not s.root.Parent then
			pose = nil
			PromptService.Enabled = true
			return
		end
		local sit = s.char:GetAttribute("Sit")
		if sit and not pose and os.clock() - since > 0.4 then
			since = os.clock()
			if s.book then return Remote:FireServer() end -- il lisait : il reste debout
			s.book, s.thing = "open", "Bench"
			pose = s.tr[sit]
			pose:Play(0.1)
			PromptService.Enabled = false
		elseif not sit and pose then
			since = os.clock()
			stand(s)
		elseif pose and os.clock() - since > 0.7 and (s.hum.MoveDirection.Magnitude > 0.1 or UIS:IsKeyDown(Enum.KeyCode.Space) or s.hum.Jump) then
			since = os.clock()
			Banc.leave()
		end
	end)
	UIS.InputBegan:Connect(function(input, used)
		if pose and not used and os.clock() - since > 0.7 and (input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonX) then
			since = os.clock()
			Banc.leave()
		end
	end)
end
return Banc
