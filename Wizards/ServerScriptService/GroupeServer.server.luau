-- Les groupes : invitations, chef, départs. Le serveur décide de tout ; les clients demandent.
-- Chaque membre porte l'attribut Party (numéro du groupe) et PartyLead s'il est chef.
local Players = game:GetService("Players")
local WZ = game:GetService("ReplicatedStorage"):WaitForChild("WZ")
local Cfg = require(WZ:WaitForChild("Config"))
local Remote = WZ:WaitForChild("Party")
local MAX, LIFE = Cfg.PartyMax, 20 -- places, et durée d'une invitation (s)
local groups, serial = {}, 0 -- [numéro] = { chef, membres... }
local asked = {} -- [invité] = { [celui qui invite] = fin }
local last = {} -- une demande à la fois : pas de spam

local function groupOf(p) return groups[p:GetAttribute("Party") or 0] end
local function mark(g)
	for i, p in g.list do
		p:SetAttribute("Party", g.id)
		p:SetAttribute("PartyLead", if i == 1 then true else nil)
	end
end
local function clear(p)
	for _, k in { "Party", "PartyLead", "HP", "MP" } do p:SetAttribute(k, nil) end
end
local function remove(p)
	local g = groupOf(p)
	if not g then return end
	local i = table.find(g.list, p)
	if i then table.remove(g.list, i) end
	clear(p)
	if #g.list < 2 then -- plus personne avec lui : le groupe n'existe plus
		for _, x in g.list do clear(x) end
		groups[g.id] = nil
	else
		mark(g)
	end
end
local function tell(p, what, ...) Remote:FireClient(p, what, ...) end

local DO = {}
function DO.Invite(p, to)
	if typeof(to) ~= "Instance" or not to:IsA("Player") or to == p or to:GetAttribute("Choosing") then return end
	local g = groupOf(p)
	if g and (g.list[1] ~= p or #g.list >= MAX) then return end
	if groupOf(to) then return tell(p, "Note", to, "taken") end
	local a = asked[to] or {}
	asked[to] = a
	if a[p] and a[p] > os.clock() then return end
	a[p] = os.clock() + LIFE
	tell(to, "Invite", p, LIFE)
	tell(p, "Note", to, "sent")
end
function DO.Accept(p, from)
	local a = asked[p]
	if typeof(from) ~= "Instance" or not a or not a[from] or a[from] < os.clock() or not from.Parent or groupOf(p) then return end
	asked[p] = nil
	local g = groupOf(from)
	if g and (g.list[1] ~= from or #g.list >= MAX) then return tell(p, "Note", from, "full") end
	if not g then
		serial += 1
		g = { id = serial, list = { from } }
		groups[serial] = g
	end
	table.insert(g.list, p)
	mark(g)
end
function DO.Decline(p, from)
	if typeof(from) ~= "Instance" or not asked[p] or not asked[p][from] then return end
	asked[p][from] = nil
	if from.Parent then tell(from, "Note", p, "no") end
end
function DO.Leave(p) remove(p) end
function DO.Kick(p, who)
	local g = groupOf(p)
	if g and g.list[1] == p and typeof(who) == "Instance" and who ~= p and table.find(g.list, who) then
		remove(who)
		tell(who, "Note", p, "kicked")
	end
end
Remote.OnServerEvent:Connect(function(p, what, x)
	if type(what) ~= "string" or not DO[what] or os.clock() - (last[p] or 0) < 0.15 then return end
	last[p] = os.clock()
	DO[what](p, x)
end)
Players.PlayerRemoving:Connect(function(p)
	remove(p)
	asked[p], last[p] = nil, nil
	for _, a in asked do a[p] = nil end
end)
-- vie et mana des membres : un coéquipier loin n'existe pas toujours chez les autres, le serveur les donne
while true do
	task.wait(0.25)
	for _, g in groups do
		for _, p in g.list do
			local char = p.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			p:SetAttribute("HP", if hum then math.round(100 * hum.Health / hum.MaxHealth) else 0)
			p:SetAttribute("MP", if char then math.round(100 * (char:GetAttribute("Mana") or 0) / (char:GetAttribute("MaxMana") or Cfg.Mana.max)) else 0)
		end
	end
end
