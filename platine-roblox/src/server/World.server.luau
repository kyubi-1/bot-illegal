-- Platine : décor 3D construit au lancement (studio, scène, vinyle géant, enseigne).
-- Le vinyle est mis en rotation par chaque client (voir PlatineUI), pour ne rien envoyer sur le réseau.
local Lighting = game:GetService("Lighting")

local TEAL = Color3.fromRGB(12, 43, 42)
local TEAL2 = Color3.fromRGB(18, 59, 57)
local MINT = Color3.fromRGB(143, 227, 200)
local CORAL = Color3.fromRGB(255, 90, 60)

local world = Instance.new("Model")
world.Name = "PlatineWorld"

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	p.Parent = props.Parent or world
	return p
end

-- Sol, murs, scène
part({ Name = "Floor", Size = Vector3.new(160, 1, 160), Position = Vector3.new(0, -0.5, 0), Color = TEAL2 })
part({ Name = "BackWall", Size = Vector3.new(160, 60, 2), Position = Vector3.new(0, 30, -60), Color = TEAL })
part({ Name = "LeftWall", Size = Vector3.new(2, 60, 160), Position = Vector3.new(-80, 30, 0), Color = TEAL })
part({ Name = "RightWall", Size = Vector3.new(2, 60, 160), Position = Vector3.new(80, 30, 0), Color = TEAL })
part({ Name = "Stage", Size = Vector3.new(60, 3, 24), Position = Vector3.new(0, 1.5, -44), Color = Color3.fromRGB(10, 30, 29) })
part({ Name = "StageEdge", Size = Vector3.new(60, 0.4, 0.6), Position = Vector3.new(0, 3.1, -32), Color = MINT, Material = Enum.Material.Neon })

-- Mousse acoustique sur le mur du fond
for x = -72, 72, 8 do
	for y = 8, 52, 8 do
		if math.abs(x) > 34 or y > 44 then
			part({
				Name = "Foam", Size = Vector3.new(7, 7, 1.2), Position = Vector3.new(x, y, -58.6),
				Color = ((x + y) / 8) % 2 == 0 and Color3.fromRGB(16, 52, 50) or Color3.fromRGB(21, 66, 63),
				Material = Enum.Material.Fabric,
			})
		end
	end
end

-- Vinyle géant (tourné par les clients)
local vinyl = Instance.new("Model")
vinyl.Name = "Vinyl"
pcall(function()
	vinyl.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
end)
vinyl.Parent = world
local center = CFrame.new(0, 24, -55) * CFrame.Angles(0, math.rad(90), 0)
local disc = part({ Name = "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 34, 34), CFrame = center, Color = Color3.fromRGB(8, 8, 8), Material = Enum.Material.Glass, Reflectance = 0.15, Parent = vinyl })
vinyl.PrimaryPart = disc
for i, r in { 28, 22, 16 } do
	part({ Name = "Groove" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.05, r, r), CFrame = center, Color = i % 2 == 0 and Color3.fromRGB(20, 20, 20) or Color3.fromRGB(12, 12, 12), Parent = vinyl })
end
part({ Name = "Label", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.15, 11, 11), CFrame = center, Color = CORAL, Parent = vinyl })
part({ Name = "Shine", Size = Vector3.new(1.2, 0.6, 7), CFrame = center * CFrame.new(0, 2.5, 0), Color = Color3.new(1, 1, 1), Transparency = 0.4, Parent = vinyl })
part({ Name = "Hole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.25, 1.2, 1.2), CFrame = center, Color = Color3.new(0, 0, 0), Parent = vinyl })
for _, p in vinyl:GetChildren() do
	p.CanCollide = false
end

-- Enseigne
local sign = part({ Name = "Sign", Size = Vector3.new(44, 9, 1), Position = Vector3.new(0, 50, -58.5), Color = TEAL, CanCollide = false })
local sg = Instance.new("SurfaceGui")
sg.Face = Enum.NormalId.Front
sg.PixelsPerStud = 40
sg.LightInfluence = 0
sg.Parent = sign
local tl = Instance.new("TextLabel")
tl.Size = UDim2.fromScale(1, 1)
tl.BackgroundTransparency = 1
tl.RichText = true
tl.Text = 'PLAT<font color="#FF5A3C">I</font>NE'
tl.TextColor3 = Color3.fromRGB(233, 246, 240)
tl.TextScaled = true
tl.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
tl.Parent = sg

-- Néons, enceintes, lumières
for _, x in { -30, 30 } do
	part({ Name = "Speaker", Size = Vector3.new(8, 14, 6), Position = Vector3.new(x, 10, -46), Color = Color3.fromRGB(14, 14, 14) })
	part({ Name = "Cone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 6, 6), CFrame = CFrame.new(x, 12, -42.9) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(35, 35, 35) })
	part({ Name = "NeonBar", Size = Vector3.new(0.6, 40, 0.6), Position = Vector3.new(x * 1.6, 24, -58), Color = CORAL, Material = Enum.Material.Neon })
	local lamp = part({ Name = "Lamp", Size = Vector3.new(2, 2, 2), Position = Vector3.new(x, 40, -30), Transparency = 1, CanCollide = false })
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 70
	light.Range = 60
	light.Brightness = 3
	light.Color = x < 0 and MINT or CORAL
	light.Parent = lamp
end
local glow = Instance.new("PointLight")
glow.Color = CORAL
glow.Range = 40
glow.Brightness = 1.5
glow.Parent = disc

local spawnPad = Instance.new("SpawnLocation")
spawnPad.Anchored = true
spawnPad.Size = Vector3.new(10, 1, 10)
spawnPad.Position = Vector3.new(0, 0.5, -10)
spawnPad.Color = TEAL2
spawnPad.Material = Enum.Material.SmoothPlastic
local decal = spawnPad:FindFirstChildOfClass("Decal")
if decal then
	decal:Destroy()
end
spawnPad.Parent = world

-- Quartier général : chaque zone ouvre une partie de l'appli (voir PlatineUI, ProximityPromptService)
local PINK = Color3.fromRGB(255, 61, 139)
local VIOLET = Color3.fromRGB(139, 92, 246)
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

local function screen(name, size, cf, title, body, color)
	local p = part({ Name = name, Size = size, CFrame = cf, Color = Color3.fromRGB(8, 10, 14), Material = Enum.Material.SmoothPlastic })
	part({ Name = name .. "Frame", Size = size + Vector3.new(0.8, 0.8, -0.4), CFrame = cf * CFrame.new(0, 0, 0.3), Color = color, Material = Enum.Material.Neon })
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.PixelsPerStud = 30
	g.LightInfluence = 0
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.Size = UDim2.fromScale(1, 0.24)
	t.BackgroundTransparency = 1
	t.Text = title
	t.TextColor3 = color
	t.TextScaled = true
	t.FontFace = FONT
	t.Parent = g
	local b = Instance.new("TextLabel")
	b.Name = "Body"
	b.Position = UDim2.fromScale(0.05, 0.28)
	b.Size = UDim2.fromScale(0.9, 0.68)
	b.BackgroundTransparency = 1
	b.Text = body
	b.TextColor3 = Color3.fromRGB(240, 240, 245)
	b.TextScaled = true
	b.TextYAlignment = Enum.TextYAlignment.Top
	b.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
	b.Parent = g
	return p
end

local function zone(name, pos, zoneKey, action, label, icon, color)
	local pad = part({ Name = name, Size = Vector3.new(10, 0.3, 10), Position = pos, Color = color, Material = Enum.Material.Neon, Transparency = 0.55, CanCollide = false })
	local anchor = part({ Name = name .. "Anchor", Size = Vector3.new(1, 1, 1), Position = pos + Vector3.new(0, 3, 0), Transparency = 1, CanCollide = false })
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "PlatineZone"
	pr.ActionText = action
	pr.ObjectText = label
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 12
	pr.RequiresLineOfSight = false
	pr:SetAttribute("Zone", zoneKey)
	pr.Parent = anchor
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(260, 64)
	bb.StudsOffset = Vector3.new(0, 6, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 90
	bb.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
	t.BackgroundTransparency = 0.25
	t.Text = icon .. "  " .. label
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	t.FontFace = FONT
	t.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = t
	local st = Instance.new("UIStroke")
	st.Color = color
	st.Thickness = 2
	st.Parent = t
	local pd = Instance.new("UIPadding")
	pd.PaddingLeft = UDim.new(0, 14)
	pd.PaddingRight = UDim.new(0, 14)
	pd.PaddingTop = UDim.new(0, 8)
	pd.PaddingBottom = UDim.new(0, 8)
	pd.Parent = t
	return pad
end

-- Cabine vocale vitrée (gauche)
local bx, bz = -48, -14
part({ Name = "BoothFloor", Size = Vector3.new(16, 1, 14), Position = Vector3.new(bx, 0.5, bz), Color = Color3.fromRGB(20, 20, 26) })
part({ Name = "BoothBack", Size = Vector3.new(16, 14, 1), Position = Vector3.new(bx, 8, bz - 7), Color = Color3.fromRGB(16, 52, 50), Material = Enum.Material.Fabric })
for _, dx in { -8, 8 } do
	part({ Name = "BoothGlass", Size = Vector3.new(0.4, 14, 14), Position = Vector3.new(bx + dx, 8, bz), Color = Color3.fromRGB(180, 220, 255), Material = Enum.Material.Glass, Transparency = 0.6 })
end
part({ Name = "MicStand", Size = Vector3.new(0.3, 5, 0.3), Position = Vector3.new(bx, 3.5, bz - 2), Color = Color3.fromRGB(30, 30, 30) })
part({ Name = "Mic", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Position = Vector3.new(bx, 6.3, bz - 2), Color = Color3.fromRGB(200, 200, 210), Material = Enum.Material.Metal })
part({ Name = "OnAir", Size = Vector3.new(6, 1.6, 0.4), Position = Vector3.new(bx, 13.5, bz + 7.2), Color = Color3.fromRGB(255, 40, 60), Material = Enum.Material.Neon })
zone("ZoneStudio", Vector3.new(bx, 1.1, bz + 10), "studio", "Enregistrer", "Cabine vocale", "🎙️", PINK)

-- Bureau du manager (droite)
local ox, oz = 48, -14
part({ Name = "Desk", Size = Vector3.new(12, 3.4, 5), Position = Vector3.new(ox, 1.7, oz), Color = Color3.fromRGB(60, 40, 30), Material = Enum.Material.Wood })
part({ Name = "Chair", Size = Vector3.new(3, 5, 3), Position = Vector3.new(ox, 2.5, oz - 4.5), Color = Color3.fromRGB(20, 20, 20) })
part({ Name = "Laptop", Size = Vector3.new(3, 0.2, 2), Position = Vector3.new(ox - 2, 3.5, oz), Color = Color3.fromRGB(180, 180, 190), Material = Enum.Material.Metal })
part({ Name = "Contracts", Size = Vector3.new(2, 0.4, 2.6), Position = Vector3.new(ox + 3, 3.6, oz + 0.5), Color = Color3.fromRGB(245, 240, 225) })
zone("ZoneBiz", Vector3.new(ox, 1.1, oz + 9), "biz", "Négocier", "Bureau du manager", "💼", Color3.fromRGB(250, 204, 21))

-- Mur des disques (mur gauche) et écran Bloxboard (mur droit)
for i = 0, 5 do
	local y, z = 12 + (i % 2) * 10, 10 + math.floor(i / 2) * 14 - 14
	part({ Name = "RecordFrame", Size = Vector3.new(0.6, 8, 8), Position = Vector3.new(-78.7, y, z), Color = Color3.fromRGB(30, 22, 12), Material = Enum.Material.Wood })
	part({ Name = "RecordDisc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 6, 6), Position = Vector3.new(-78.2, y, z),
		Color = i % 3 == 0 and Color3.fromRGB(185, 242, 255) or (i % 3 == 1 and Color3.fromRGB(229, 231, 235) or Color3.fromRGB(250, 204, 21)),
		Material = Enum.Material.Foil })
end
zone("ZoneDisco", Vector3.new(-68, 1.1, 10), "disco", "Admirer", "Mur des disques", "💿", Color3.fromRGB(229, 231, 235))
screen("ChartScreen", Vector3.new(36, 20, 1), CFrame.new(78.5, 16, 10) * CFrame.Angles(0, math.rad(90), 0),
	"BLOXBOARD", "Top 100 · Top Albums · Top Artistes\nApproche-toi pour consulter les classements", Color3.fromRGB(255, 90, 60))
zone("ZoneCharts", Vector3.new(68, 1.1, 10), "charts", "Consulter", "Écran Bloxboard", "📈", Color3.fromRGB(255, 90, 60))

-- Scène : battles entre joueurs
screen("StageScreen", Vector3.new(30, 10, 1), CFrame.new(-54, 28, -57.2) * CFrame.Angles(0, math.pi, 0), "SCÈNE · BATTLES",
	"Défie un joueur du serveur\ndepuis l'onglet Joueurs ou ici", PINK)
zone("ZoneStage", Vector3.new(0, 3.2, -36), "stage", "Défier", "Scène · Battles & feats", "⚔️", PINK)

-- Écran « Top du serveur » près du point d'apparition
screen("ServerBoard", Vector3.new(18, 12, 1), CFrame.new(-22, 8, 14) * CFrame.Angles(0, math.rad(-42), 0), "TOP DU SERVEUR", "Chargement…", VIOLET)
zone("ZoneBoard", Vector3.new(-17, 0.6, 6), "board", "Voir", "Top du serveur", "🏆", VIOLET)

world.Parent = workspace
local base = workspace:FindFirstChild("Baseplate")
if base then
	base:Destroy()
end

Lighting.ClockTime = 20
Lighting.Brightness = 1
Lighting.Ambient = Color3.fromRGB(40, 70, 68)
Lighting.OutdoorAmbient = Color3.fromRGB(40, 70, 68)
