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

world.Parent = workspace
local base = workspace:FindFirstChild("Baseplate")
if base then
	base:Destroy()
end

Lighting.ClockTime = 20
Lighting.Brightness = 1
Lighting.Ambient = Color3.fromRGB(40, 70, 68)
Lighting.OutdoorAmbient = Color3.fromRGB(40, 70, 68)
