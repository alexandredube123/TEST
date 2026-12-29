-- Vie, mana et sorts, en bas de l'écran.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Art = require(script.Parent:WaitForChild("Art"))
local Cfg = require(script.Parent:WaitForChild("Config"))
local CREAM = Color3.fromRGB(222, 211, 186)
local FONT = Font.fromEnum(Enum.Font.SpecialElite)
local W, SLOT = 400, 76
local CRIT = Cfg.Later.Critical
local SLOTS = if CRIT then 5 else 4 -- quatre sorts (et le critique un peu à part quand il est allumé)
local function spellOf(i) return if i == 5 then "Critical" else Cfg.Slots[i] end

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end

local Hud = {}
function Hud.start(who)
	local gui = new("ScreenGui", { Name = "CombatHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2 }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local box = new("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(W, 160), BackgroundTransparency = 1 }, gui)
	local scale = new("UIScale", {}, box)

	-- cadre, puis dedans : la vie perdue (os), qui descend en retard, et la barre par-dessus. La bande n'est jamais écrasée, seulement coupée
	local function bar(frame, y, fill, inside, lost)
		local f = Art.image(frame, W, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, y) }, box)
		local hole = new("Frame", { Position = UDim2.fromScale(inside[1], inside[3]), Size = UDim2.fromScale(inside[2] - inside[1], inside[4] - inside[3]), BackgroundTransparency = 1 }, f)
		local full = W * (inside[2] - inside[1])
		local function strip(name, z)
			local clip = new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = z }, hole)
			new("ImageLabel", { Image = Art.id(name), Size = UDim2.new(0, full, 1, 0), BackgroundTransparency = 1, ZIndex = z }, clip)
			return clip
		end
		return { now = 1, late = 1, wait = 0, fill = strip(fill, 3), lost = lost and strip(lost, 2) }
	end
	local mana = bar("hud_mana", 0, "fill_mana", { 0.026, 0.974, 0.36, 0.69 })
	local hp = bar("hud_hp", -25, "fill_hp", { 0.035, 0.965, 0.28, 0.73 }, "fill_lost")

	local slots = {}
	for i = 1, SLOTS do
		local known = spellOf(i)
		local s = Art.image(if known then "slot" else "slot_locked", SLOT, { Position = UDim2.new(0.5, (i - (SLOTS + 1) / 2) * (SLOT + 6) - SLOT / 2 + (if not CRIT then 0 elseif i == 5 then 9 else -9), 0, 2) }, box)
		if not known then s.ImageColor3 = Color3.fromRGB(150, 150, 150) end
		local on = Art.image("slot_on", SLOT, { Visible = false }, s)
		new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.905), Size = UDim2.fromOffset(20, 14), BackgroundTransparency = 1, FontFace = FONT, Text = if i == 5 then "R" else tostring(i), TextSize = 13, TextColor3 = CREAM, TextTransparency = if known then 0 else 0.5, ZIndex = 4 }, s)
		local name = new("TextLabel", { Position = UDim2.fromScale(0.15, 0.1), Size = UDim2.fromScale(0.7, 0.72), BackgroundTransparency = 1, FontFace = FONT, Text = "", TextSize = 14, TextColor3 = CREAM, ZIndex = 4 }, s)
				local shade = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0.13, 0.83), Size = UDim2.fromScale(0.74, 0), BackgroundColor3 = Color3.fromRGB(8, 11, 13), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 3 }, s)
		slots[i] = { on = on, name = name, shade = shade, cool = 0, lit = 0 }
	end

	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		scale.Scale = math.clamp(cam.ViewportSize.Y / 1080, 0.8, 1.6)
		box.Visible = not Players.LocalPlayer:GetAttribute("Reading") -- rien derrière le grimoire ouvert
		local me = who()
		if not me or not me.char.Parent then return end
		local now = os.clock()
		local h = math.clamp(me.hum.Health / me.hum.MaxHealth, 0, 1)
		if h < hp.now - 0.001 then hp.wait = now + 0.45 end -- la partie perdue reste un instant, puis fond
		hp.now = h
		hp.late = if h >= hp.late then h elseif now > hp.wait then math.max(h, hp.late - dt * 0.55) else hp.late
		hp.fill.Size, hp.lost.Size = UDim2.fromScale(h, 1), UDim2.fromScale(hp.late, 1)
		local most = me.char:GetAttribute("MaxMana") or Cfg.Mana.max
		local m = (me.char:GetAttribute("Mana") or 0) / most
		mana.now += (m - mana.now) * (1 - math.exp(-14 * dt))
		mana.fill.Size = UDim2.fromScale(mana.now, 1)
		for i, s in slots do
			local name = spellOf(i)
			local spell = name and Cfg.Spells[name]
			if not spell then continue end
			local ready = me.cool[name] or 0
			if ready ~= s.cool then
				s.cool = ready
				s.lit = now + 0.3 -- le cadre clair s'allume quand le sort part
			end
			local left = math.max(0, ready - now)
			s.on.Visible = now < s.lit
			s.shade.Size = UDim2.fromScale(0.74, 0.7 * left / spell.cooldown)
			s.name.Text = if left > 0.05 then tostring(math.ceil(left)) else spell.name
			s.name.TextSize = if left > 0.05 then 24 else math.min(14, math.floor(100 / #spell.name)) -- les noms longs tiennent dans la case
			s.name.TextTransparency = if left <= 0.05 and m * most < spell.mana then 0.55 else 0
		end
	end)
	task.spawn(function() game:GetService("ContentProvider"):PreloadAsync(Art.all()) end)
	return gui
end
return Hud
