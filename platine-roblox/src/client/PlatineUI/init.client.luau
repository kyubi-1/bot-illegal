-- Platine : application du joueur. Coque, navigation, réseau et boucle d'animation.
-- Les écrans sont dans les modules voisins : Pages, Studio, Apps, Overlays.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("Platine")
local D = require(Folder:WaitForChild("Data"))
local Remote = Folder:WaitForChild("Remote")
local Push = Folder:WaitForChild("Push")
local ProximityPromptService = game:GetService("ProximityPromptService")
local T = require(script:WaitForChild("Theme"))
local K = require(script:WaitForChild("Kit"))
K.D = D
local Pages = require(script:WaitForChild("Pages"))
local Studio = require(script:WaitForChild("Studio"))
local Apps = require(script:WaitForChild("Apps"))
local Overlays = require(script:WaitForChild("Overlays"))
local Tutorial = require(script:WaitForChild("Tutorial"))
local C, new = T.C, K.new

---------------------------------------------------------------- état partagé
local A = {
	D = D, K = K, T = T, player = player,
	state = nil, hasGame = nil, save = nil,
	view = "Home", app = nil,
	studioTab = "ready", bizTab = "label", discTab = "singles", boardTab = "world", qg = false,
	chTab = "hot", chSub = nil, chart = nil, board = nil, streamTop = nil,
	pending = false, cerOpen = false, holdCer = false,
	draft = { t = "", g = nil, th = "Ambition", st = 1, pr = 1, ft = nil, ex = false },
	tourDraft = { r = nil, v = 1, p = 2 },
	mk = { name = "", g = "Rap", h = "EU" },
}
function A.randomTitle()
	return D.W1[math.random(#D.W1)] .. D.W2[math.random(#D.W2)]
end

---------------------------------------------------------------- coque
local gui = new("ScreenGui", {
	Parent = player:WaitForChild("PlayerGui"), Name = "Platine", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
})
A.gui = gui

-- Fond : dégradé nuit + halos colorés qui dérivent ; le décor 3D reste visible, flouté, derrière.
local bg = new("Frame", { Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.white, BackgroundTransparency = 0.12 })
K.grad(bg, ColorSequence.new(C.bg2, C.bg0), 90)
local blobs = {}
for i, b in { { C.violet, 0.2, 0.15, 0.7 }, { C.pink, 0.85, 0.35, 0.6 }, { C.teal, 0.1, 0.8, 0.55 }, { C.coral, 0.75, 0.9, 0.5 } } do
	local holder = new("Frame", {
		Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(b[2], b[3]),
		Size = UDim2.fromScale(b[4], b[4]), BackgroundTransparency = 1, SizeConstraint = Enum.SizeConstraint.RelativeYY,
	})
	for j = 1, 7 do
		local c = new("Frame", {
			Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(j / 7, j / 7), BackgroundColor3 = b[1], BackgroundTransparency = 0.955,
		})
		K.round(c)
	end
	blobs[i] = { f = holder, x = b[2], y = b[3], ph = i * 1.7 }
end

local root = new("Frame", { Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local rootScale = new("UIScale", { Parent = root })
A.root = root

local HEADER_H, NAV_H = 64, 66
local shell = new("Frame", {
	Parent = root, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.new(0, 480, 1, 0), BackgroundTransparency = 1,
})

-- En-tête
local header = new("Frame", { Parent = shell, Size = UDim2.new(1, 0, 0, HEADER_H), BackgroundTransparency = 1, ZIndex = 5 })
K.pad(header, 12, 16, 6, 16)
local logo = K.gradText(header, "PLATINE", 26, T.SIGNATURE, { sz = UDim2.new(0, 140, 1, 0), auto = K.NONE, wrap = false })
logo.ZIndex = 5
local chipsRow = K.box(header, UDim2.new(1, -140, 1, 0), { Position = UDim2.new(0, 140, 0, 0), ZIndex = 5 })
K.hlist(chipsRow, 8, nil, Enum.HorizontalAlignment.Right)
local function headerChip()
	local f = new("TextLabel", {
		Parent = chipsRow, Size = UDim2.new(0, 0, 0, 34), AutomaticSize = K.AUTO_X, BackgroundColor3 = C.white,
		BackgroundTransparency = 0.9, TextColor3 = C.ink, TextSize = 14, FontFace = T.font("heavy"), Text = "", RichText = true, ZIndex = 5,
	})
	K.round(f)
	K.stroke(f, C.white, 1, 0.85)
	K.pad(f, 0, 12)
	return f
end
-- Bouton « QG » : réduit l'appli pour se balader dans le quartier général 3D
local qgBtn = new("TextButton", {
	Parent = chipsRow, Size = UDim2.new(0, 40, 0, 34), BackgroundColor3 = C.white, BackgroundTransparency = 0.9,
	Text = "🚶", TextSize = 18, FontFace = T.font("heavy"), ZIndex = 5, AutoButtonColor = false,
})
K.round(qgBtn)
K.stroke(qgBtn, C.white, 1, 0.85)
K.press(qgBtn)
K.tag(qgBtn, "qg")
local dateChip = headerChip()
local moneyChip = headerChip()
moneyChip.TextColor3 = C.mint
local saveChip = headerChip()

-- Pages
local page = new("ScrollingFrame", {
	Parent = shell, Position = UDim2.new(0, 0, 0, HEADER_H), Size = UDim2.new(1, 0, 1, -HEADER_H),
	BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 3, ScrollBarImageColor3 = C.white, ScrollBarImageTransparency = 0.7,
	ScrollingDirection = Enum.ScrollingDirection.Y,
})
local pagePad = Instance.new("UIPadding")
pagePad.PaddingLeft, pagePad.PaddingRight, pagePad.PaddingTop = UDim.new(0, 14), UDim.new(0, 14), UDim.new(0, 6)
pagePad.PaddingBottom = UDim.new(0, 170)
pagePad.Parent = page
K.vlist(page, 14)
A.page = page

-- Éléments flottants (bouton « Semaine suivante »…)
local float = new("Frame", { Parent = shell, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 })
A.float = float

-- Barre de navigation flottante
local nav = new("Frame", {
	Parent = shell, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(1, -24, 0, NAV_H), BackgroundColor3 = C.bg2, BackgroundTransparency = 0.12, ZIndex = 7,
})
K.round(nav)
local navStroke = K.stroke(nav, C.white, 1, 0.8)
K.grad(navStroke, T.SIGNATURE, 0, NumberSequence.new(0.3))
local navInd = new("Frame", {
	Parent = nav, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.1, 0.5),
	Size = UDim2.new(0.2, -10, 1, -12), BackgroundColor3 = C.white, ZIndex = 7,
})
K.round(navInd)
K.grad(navInd, T.SIGNATURE, 0, NumberSequence.new(0.35))
local TABS = {
	{ "Home", "🏠", "Carrière" }, { "Studio", "🎙️", "Studio" }, { "Phone", "📱", "Appli" },
	{ "Biz", "💼", "Business" }, { "Board", "🏆", "Joueurs" },
}
local navBtns = {}
for i, t in TABS do
	local b = new("TextButton", {
		Parent = nav, Position = UDim2.fromScale((i - 1) / 5, 0), Size = UDim2.fromScale(0.2, 1),
		BackgroundTransparency = 1, Text = "", ZIndex = 8,
	})
	local ic = K.text(b, t[2], { size = 20, ax = K.CENTER, sz = UDim2.new(1, 0, 0, 24), auto = K.NONE })
	ic.Position, ic.ZIndex = UDim2.new(0, 0, 0, 10), 8
	local lb = K.text(b, t[3], { size = 11, w = "heavy", ax = K.CENTER, sz = UDim2.new(1, 0, 0, 14), auto = K.NONE, color = C.mute })
	lb.Position, lb.ZIndex = UDim2.new(0, 0, 0, 38), 8
	K.press(b)
	navBtns[t[1]] = { b = b, lb = lb, i = i }
	K.tag(b, "nav:" .. t[1])
	b.Activated:Connect(function()
		A.go(t[1])
	end)
end

-- Toast (glisse depuis le haut)
local toastF = new("TextLabel", {
	Parent = root, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -80),
	Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = C.bg2,
	BackgroundTransparency = 0.05, TextColor3 = C.ink, TextSize = 15, FontFace = T.font("bold"), TextWrapped = true,
	ZIndex = 200, Text = "",
})
new("UISizeConstraint", { Parent = toastF, MaxSize = Vector2.new(420, 200) })
K.round(toastF)
K.grad(K.stroke(toastF, C.white, 1.5, 0.2), T.SIGNATURE, 0)
K.pad(toastF, 12, 18)
local toastId = 0
function A.toast(msg)
	if not msg or msg == "" then
		return
	end
	toastId += 1
	local id = toastId
	toastF.Text = msg
	if A.qg and A.hudToast then
		A.hudToast(msg)
	end
	T.tween(toastF, 0.45, { Position = UDim2.new(0.5, 0, 0, 14) }, Enum.EasingStyle.Back)
	task.delay(3, function()
		if toastId == id then
			T.tween(toastF, 0.35, { Position = UDim2.new(0.5, 0, 0, -120) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		end
	end)
end
K.setToast(A.toast)

---------------------------------------------------------------- fenêtres
-- Fenêtre centrée en verre ; renvoie (panneau, fermer)
function A.modal(o)
	o = o or {}
	local layer = new("TextButton", {
		Parent = root, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.black, BackgroundTransparency = 1,
		AutoButtonColor = false, Text = "", ZIndex = 100,
	})
	T.tween(layer, 0.25, { BackgroundTransparency = 0.35 })
	local panel = new("ScrollingFrame", {
		Parent = layer, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -28, 0, 0), AutomaticSize = K.AUTO_Y, AutomaticCanvasSize = K.AUTO_Y, CanvasSize = UDim2.new(),
		BackgroundColor3 = C.bg2, BackgroundTransparency = 0.04, ScrollBarThickness = 3, ZIndex = 101,
		ScrollBarImageColor3 = C.white,
	})
	new("UISizeConstraint", { Parent = panel, MaxSize = Vector2.new(o.w or 440, math.max(300, root.AbsoluteSize.Y / rootScale.Scale * 0.86)) })
	K.corner(panel, 28)
	local st = K.stroke(panel, C.white, 1.2, 0.5)
	K.grad(st, o.seq or T.SIGNATURE, 30)
	K.pad(panel, 22)
	K.vlist(panel, 12, o.center and Enum.HorizontalAlignment.Center or nil)
	local sc = new("UIScale", { Parent = panel, Scale = 0.9 })
	T.tween(sc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		T.tween(sc, 0.18, { Scale = 0.94 })
		T.tween(layer, 0.2, { BackgroundTransparency = 1 })
		panel.Visible = false
		task.delay(0.2, function()
			layer:Destroy()
		end)
	end
	if o.dismiss then
		layer.Activated:Connect(close)
	end
	return panel, close
end

-- Écran plein (assistant, chargement) ; renvoie (calque, fermer)
function A.screen(o)
	o = o or {}
	local layer = new("TextButton", {
		Parent = root, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bg0, BackgroundTransparency = o.transp or 0.02,
		AutoButtonColor = false, Text = "", ZIndex = o.z or 120,
	})
	K.grad(layer, ColorSequence.new(C.bg2, C.bg0), 90)
	local col = new("Frame", {
		Parent = layer, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0, shell.AbsoluteSize.X / rootScale.Scale, 1, 0), BackgroundTransparency = 1, ZIndex = layer.ZIndex,
	})
	local function close(instant)
		if instant then
			layer:Destroy()
			return
		end
		T.tween(layer, 0.3, { BackgroundTransparency = 1 })
		col.Visible = false
		task.delay(0.3, function()
			layer:Destroy()
		end)
	end
	return col, close, layer
end

function A.ask(title, body, yes, onYes, style)
	local p, close = A.modal({ center = true, dismiss = true })
	K.text(p, title, { size = 24, w = "heavy", ax = K.CENTER })
	K.text(p, body, { color = C.mute, ax = K.CENTER })
	local r = K.box(p, UDim2.new(1, 0, 0, 50))
	K.hlist(r, 10, nil, Enum.HorizontalAlignment.Center)
	K.button(r, "Annuler", { sz = UDim2.new(0.5, -5, 1, 0) }, close)
	K.button(r, yes, { style = style or "primary", sz = UDim2.new(0.5, -5, 1, 0), size = 16 }, function()
		close()
		onYes()
	end)
end

---------------------------------------------------------------- réseau
function A.checkCeremony()
	if A.state and A.state.cer and not A.cerOpen and not A.holdCer then
		Overlays.ceremony(A)
	end
end

function A.call(action, payload, onDone)
	task.spawn(function()
		local ok, res = pcall(function()
			return Remote:InvokeServer(action, payload or {})
		end)
		if not ok or type(res) ~= "table" then
			A.toast("Connexion perdue, réessaie.")
			res = {}
		end
		if res.hasGame ~= nil then
			if res.hasGame and not A.hasGame then
				A.view = "Home"
			end
			A.hasGame = res.hasGame
			A.state = res.state
		end
		if res.save then
			A.save = res.save
		end
		if res.chart then
			A.chart = res.chart
			if res.chart.tab == "str" then
				A.streamTop = res.chart
			end
		end
		if res.board then
			A.board = res.board
		end
		if res.toast then
			A.toast(res.toast)
		end
		if onDone then
			onDone(res)
		end
		A.render(true)
		A.checkCeremony()
	end)
end

-- Semaine suivante : chargement animé → serveur → récap → cérémonie éventuelle
function A.nextWeek()
	if A.pending then
		return
	end
	A.pending, A.holdCer = true, true
	local loader = Overlays.weekLoading(A)
	local t0 = os.clock()
	A.call("next", nil, function(res)
		task.spawn(function()
			local wait = 2.4 - (os.clock() - t0)
			if wait > 0 then
				task.wait(wait)
			end
			A.chart, A.streamTop = nil, nil
			loader.finish(function()
				A.pending = false
				local function after()
					A.holdCer = false
					A.checkCeremony()
				end
				if res.state then
					Overlays.recap(A, after)
				else
					after()
				end
			end)
		end)
	end)
end

---------------------------------------------------------------- navigation et rendu
local lastView
function A.go(v)
	if v == A.view and v == "Phone" and A.app then
		A.app = nil
	end
	A.view = v
	if v == "Board" then
		A.call("board")
	end
	A.render(false)
end

function A.wizard()
	if A.state then
		Studio.wizard(A)
	end
end

function A.openApp(name)
	A.app = name
	A.render(false)
end

local function moveNav()
	local cur = navBtns[A.view]
	if not cur then
		return
	end
	T.tween(navInd, 0.45, { Position = UDim2.fromScale((cur.i - 0.5) / 5, 0.5) }, Enum.EasingStyle.Back)
	for k, nb in navBtns do
		nb.lb.TextColor3 = (k == A.view) and C.white or C.mute
	end
end

function A.render(keep)
	local pos = page.CanvasPosition
	for _, ch in page:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
	for _, ch in float:GetChildren() do
		ch:Destroy()
	end
	K.resetOrder()
	local inGame = A.hasGame == true and A.state ~= nil
	local appMode = inGame and A.view == "Phone" and A.app ~= nil
	header.Visible = inGame and not appMode
	nav.Visible = inGame
	page.Position = UDim2.new(0, 0, 0, (inGame and not appMode) and HEADER_H or 0)
	page.Size = UDim2.new(1, 0, 1, -((inGame and not appMode) and HEADER_H or 0))
	pagePad.PaddingLeft = UDim.new(0, appMode and 0 or 14)
	pagePad.PaddingRight = UDim.new(0, appMode and 0 or 14)
	pagePad.PaddingTop = UDim.new(0, appMode and 0 or 6)
	if A.hasGame == nil then
		K.text(page, "Chargement de ta carrière…", { color = C.mute, ax = K.CENTER })
		return
	end
	if not inGame then
		Pages.Make(A)
	else
		local S = A.state
		dateChip.Text = "An " .. D.year(S.week) .. " · S" .. D.woy(S.week)
		moneyChip.Text = D.eur(S.money)
		saveChip.Text = A.save == "online" and "☁️" or (A.save == "error" and "⚠️" or "💾")
		A.draft.g = A.draft.g or S.genre
		if A.draft.t == "" then
			A.draft.t = A.randomTitle()
		end
		if A.view == "Home" then
			Pages.Home(A)
		elseif A.view == "Studio" then
			Studio.page(A)
		elseif A.view == "Phone" then
			Apps.render(A)
		elseif A.view == "Biz" then
			Pages.Biz(A)
		else
			Pages.Board(A)
		end
		moveNav()
	end
	local key = tostring(A.view) .. tostring(A.app)
	if keep and key == lastView then
		task.spawn(function()
			RunService.Heartbeat:Wait()
			page.CanvasPosition = pos
		end)
	else
		page.CanvasPosition = Vector2.zero
		local base = page.Position
		page.Position = base + UDim2.new(0, 0, 0, 18)
		T.tween(page, 0.35, { Position = base })
	end
	lastView = key
end

---------------------------------------------------------------- mise à l'échelle
local function relayout()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local vs = gui.AbsoluteSize
	if vs.Y < 10 then
		vs = cam.ViewportSize
	end
	local s = math.clamp(vs.Y / 800, 0.55, 1)
	rootScale.Scale = s
	root.Size = UDim2.fromScale(1 / s, 1 / s)
	shell.Size = UDim2.new(0, math.min(480, vs.X / s), 1, 0)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
relayout()

---------------------------------------------------------------- animations
local blur = Instance.new("BlurEffect")
blur.Size = 14
blur.Parent = workspace.CurrentCamera
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	blur.Parent = workspace.CurrentCamera
end)

local worldVinyl, worldBase
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for i = #K.spinning, 1, -1 do
		local g = K.spinning[i]
		if g.Parent then
			g.Rotation = (t * 60) % 360
		else
			table.remove(K.spinning, i)
		end
	end
	for _, b in blobs do
		b.f.Position = UDim2.fromScale(b.x + math.sin(t * 0.12 + b.ph) * 0.06, b.y + math.cos(t * 0.1 + b.ph) * 0.05)
	end
	if not worldVinyl then
		local w = workspace:FindFirstChild("PlatineWorld")
		local v = w and w:FindFirstChild("Vinyl")
		if v and v.PrimaryPart then
			worldVinyl, worldBase = v, v.PrimaryPart.CFrame
		end
	elseif worldVinyl.Parent then
		worldVinyl:PivotTo(worldBase * CFrame.Angles((t * 1.2) % (math.pi * 2), 0, 0))
	end
end)

---------------------------------------------------------------- quartier général 3D
-- Mode QG : l'appli se replie, le joueur se balade ; les zones lumineuses (touche E) rouvrent la bonne page.
local hud = new("Frame", {
	Parent = gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.new(0, 0, 0, 56),
	AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.bg2, BackgroundTransparency = 0.12, Visible = false, ZIndex = 50,
})
K.round(hud)
K.grad(K.stroke(hud, C.white, 1.5, 0.2), T.SIGNATURE, 0)
K.pad(hud, 8, 10, 8, 18)
K.hlist(hud, 12)
local hudInfo = K.text(hud, "", { size = 15, w = "heavy", rich = true, sz = UDim2.new(0, 0, 1, 0), auto = Enum.AutomaticSize.X, wrap = false })
hudInfo.ZIndex = 50
local hudBtn = K.button(hud, "Ouvrir Platine", { style = "primary", sz = UDim2.new(0, 190, 0, 40), size = 15, icon = "📱" }, function()
	A.setQG(false)
end)
hudBtn.ZIndex = 50
local hudTip = K.text(gui, "Approche-toi d'une zone lumineuse et appuie sur E", {
	size = 14, w = "bold", color = C.white, ax = K.CENTER, sz = UDim2.new(0, 420, 0, 0),
})
hudTip.AnchorPoint, hudTip.Position, hudTip.Visible, hudTip.ZIndex = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 76), false, 50
hudTip.TextStrokeTransparency = 0.5
function A.hudToast(msg)
	hudTip.Text = msg
	task.delay(4, function()
		if hudTip.Text == msg then
			hudTip.Text = "Approche-toi d'une zone lumineuse et appuie sur E"
		end
	end)
end

function A.setQG(on)
	A.qg = on
	root.Visible = not on
	bg.Visible = not on
	for _, b in blobs do
		b.f.Visible = not on
	end
	blur.Enabled = not on
	hud.Visible = on
	hudTip.Visible = on
	if on and A.state then
		hudInfo.Text = K.esc(A.state.artist) .. "  " .. K.span("An " .. D.year(A.state.week) .. " · S" .. D.woy(A.state.week) .. " · " .. D.eur(A.state.money), T.HEX.mute, 13)
	elseif on then
		hudInfo.Text = "PLATINE"
	end
end
qgBtn.Activated:Connect(function()
	A.setQG(true)
end)

local ZONES = {
	studio = function()
		A.go("Studio")
		A.wizard()
	end,
	biz = function()
		A.go("Biz")
	end,
	disco = function()
		A.view = "Phone"
		A.openApp("disco")
	end,
	charts = function()
		A.view, A.chTab = "Phone", "hot"
		A.openApp("bloxboard")
	end,
	stage = function()
		A.boardTab = "server"
		A.go("Board")
	end,
	board = function()
		A.boardTab = "server"
		A.go("Board")
	end,
}
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player or prompt.Name ~= "PlatineZone" then
		return
	end
	local f = ZONES[prompt:GetAttribute("Zone")]
	A.setQG(false)
	if f and A.hasGame and A.state then
		f()
	end
end)

---------------------------------------------------------------- notifications multijoueur
Push.OnClientEvent:Connect(function(m)
	if type(m) ~= "table" then
		return
	end
	if m.k == "invite" then
		if A.qg then
			A.setQG(false)
		end
		Overlays.invite(A, m)
	elseif m.k == "battle" then
		if A.qg then
			A.setQG(false)
		end
		if type(m.r) == "table" then
			Overlays.battle(A, m.r)
		end
		A.call("init")
	elseif m.k == "refresh" then
		A.toast(m.t)
		A.call("init")
	elseif type(m.t) == "string" then
		A.toast(m.t)
	end
end)

---------------------------------------------------------------- démarrage
function A.uiScale()
	return rootScale.Scale
end
A.render(false)
Overlays.splash(A)
Tutorial.start(A)
A.call("init")
