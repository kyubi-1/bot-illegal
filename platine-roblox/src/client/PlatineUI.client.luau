-- Platine : interface du joueur (coque d'app, 5 onglets, mini-jeu, fenêtres).
-- L'état vient du serveur ; ce script ne fait qu'afficher et envoyer des actions.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")

local player = Players.LocalPlayer
local Folder = ReplicatedStorage:WaitForChild("Platine")
local D = require(Folder:WaitForChild("Data"))
local Remote = Folder:WaitForChild("Remote")

---------------------------------------------------------------- style
local COL = {
	bg = Color3.fromRGB(12, 43, 42), card = Color3.fromRGB(18, 59, 57), card2 = Color3.fromRGB(15, 52, 50),
	ink = Color3.fromRGB(233, 246, 240), mute = Color3.fromRGB(156, 195, 184), line = Color3.fromRGB(31, 77, 74),
	acc = Color3.fromRGB(255, 90, 60), mint = Color3.fromRGB(143, 227, 200), gold = Color3.fromRGB(255, 207, 90),
	white = Color3.new(1, 1, 1), black = Color3.fromRGB(6, 6, 6),
}
local HEX = { mute = "#9CC3B8", acc = "#FF5A3C", mint = "#8FE3C8", gold = "#FFCF5A", up = "#8FE3C8", down = "#FF5A3C" }
local FAMILY = "rbxasset://fonts/families/Montserrat.json"
local WEIGHTS = { black = Enum.FontWeight.Heavy, bold = Enum.FontWeight.Bold, semi = Enum.FontWeight.SemiBold }
local function font(w)
	return Font.new(FAMILY, WEIGHTS[w] or Enum.FontWeight.Regular)
end
local function esc(s)
	return (tostring(s or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end
local fmt, eur, int = D.fmt, D.eur, D.int
local AUTO_Y, AUTO_X, AUTO_XY = Enum.AutomaticSize.Y, Enum.AutomaticSize.X, Enum.AutomaticSize.XY
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

---------------------------------------------------------------- briques d'interface
local ORD = 0
local function new(class, props)
	local o = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	for k, v in props do
		o[k] = v
	end
	if o:IsA("GuiObject") and props.LayoutOrder == nil then
		ORD += 1
		o.LayoutOrder = ORD
	end
	if o:IsA("GuiObject") and props.BorderSizePixel == nil then
		o.BorderSizePixel = 0
	end
	o.Parent = parent
	return o
end
local function corner(o, r)
	new("UICorner", { Parent = o, CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 14) })
	return o
end
local function stroke(o, c, th)
	new("UIStroke", { Parent = o, Color = c or COL.line, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	return o
end
local function pad(o, t, r, b, l)
	r = r or t
	new("UIPadding", {
		Parent = o, PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r),
		PaddingBottom = UDim.new(0, b or t), PaddingLeft = UDim.new(0, l or r),
	})
	return o
end
local function vlist(o, gap, halign)
	new("UIListLayout", {
		Parent = o, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap or 8),
		HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
	})
	return o
end
local function hlist(o, gap, wraps, valign, halign)
	new("UIListLayout", {
		Parent = o, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap or 8),
		FillDirection = Enum.FillDirection.Horizontal, Wraps = wraps or false,
		VerticalAlignment = valign or Enum.VerticalAlignment.Center,
		HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
	})
	return o
end
local function box(parent, size, props)
	props = props or {}
	props.Parent = parent
	props.Size = size or UDim2.new(1, 0, 0, 0)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	if props.AutomaticSize == nil and not size then
		props.AutomaticSize = AUTO_Y
	end
	return new("Frame", props)
end

-- o : size, color, w (black|bold|semi), ax, rich, sz (UDim2), auto
local function txt(parent, s, o)
	o = o or {}
	return new("TextLabel", {
		Parent = parent, BackgroundTransparency = 1, Size = o.sz or UDim2.new(1, 0, 0, 0),
		AutomaticSize = o.auto or AUTO_Y, Text = s, TextWrapped = o.wrap ~= false,
		TextTruncate = o.wrap == false and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None, RichText = o.rich or false,
		TextXAlignment = o.ax or LEFT, TextYAlignment = o.ay or Enum.TextYAlignment.Center,
		TextColor3 = o.color or COL.ink, TextSize = o.size or 16, FontFace = font(o.w), LineHeight = o.lh or 1.1,
	})
end
local function h2(parent, s)
	return txt(parent, s, { size = 28, w = "black" })
end
local function h3(parent, s)
	return txt(parent, s, { size = 19, w = "black" })
end
local function small(parent, s, color)
	return txt(parent, s, { size = 14, color = color or COL.mute })
end

local toast -- défini plus bas

-- o : main, sz, auto, size, disabled, why, bg, rich, ax
local function btn(parent, label, o, onClick)
	o = o or {}
	local main = o.main
	local b = new("TextButton", {
		Parent = parent, Text = label, AutoButtonColor = not o.disabled, RichText = o.rich or false,
		Size = o.sz or (main and UDim2.new(1, 0, 0, 58) or UDim2.new(0, 0, 0, 46)),
		AutomaticSize = o.auto or (main and Enum.AutomaticSize.None or AUTO_X),
		BackgroundColor3 = main and COL.acc or (o.bg or COL.card2), TextColor3 = main and COL.white or COL.ink,
		TextSize = o.size or (main and 18 or 16), FontFace = font("bold"), TextWrapped = o.wrap or false,
		TextXAlignment = o.ax or CENTER,
	})
	corner(b, 14)
	if not main then
		stroke(b)
	end
	pad(b, o.padY or 0, o.padX or 16)
	if o.disabled then
		b.BackgroundTransparency = 0.55
		b.TextTransparency = 0.5
	end
	b.Activated:Connect(function()
		if o.disabled then
			if o.why then
				toast(o.why)
			end
			return
		end
		if onClick then
			onClick()
		end
	end)
	return b
end

local function chips(parent, list, cur, onPick, label)
	local wrap = box(parent, nil)
	hlist(wrap, 8, true)
	for _, x in list do
		local on = x == cur
		local b = new("TextButton", {
			Parent = wrap, Text = label and label(x) or tostring(x), AutoButtonColor = true,
			Size = UDim2.new(0, 0, 0, 44), AutomaticSize = AUTO_X,
			BackgroundColor3 = on and COL.ink or COL.card, TextColor3 = on and COL.bg or COL.ink,
			TextSize = 15, FontFace = font("semi"),
		})
		corner(b, 22)
		stroke(b, on and COL.ink or COL.line)
		pad(b, 0, 14)
		b.Activated:Connect(function()
			onPick(x)
		end)
	end
	return wrap
end

-- Liste d'options : items = { n, sub?, price, disabled? }
local function options(parent, items, cur, onPick)
	local wrap = box(parent, nil)
	vlist(wrap, 8)
	for i, x in items do
		local on = i == cur
		local b = new("TextButton", {
			Parent = wrap, Text = "", AutoButtonColor = not x.disabled, Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = AUTO_Y, BackgroundColor3 = COL.card2,
			BackgroundTransparency = x.disabled and 0.6 or 0,
		})
		corner(b, 14)
		stroke(b, on and COL.acc or COL.line, on and 2 or 1)
		pad(b, 12, 14)
		local label = "<b>" .. esc(x.n) .. "</b>"
		if x.sub then
			label ..= '\n<font size="13" color="' .. HEX.mute .. '">' .. esc(x.sub) .. "</font>"
		end
		txt(b, label, { rich = true, sz = UDim2.new(1, -110, 0, 0) }).TextTransparency = x.disabled and 0.5 or 0
		local price = txt(b, x.price or "", { sz = UDim2.new(0, 104, 0, 0), ax = RIGHT, w = "semi" })
		price.AnchorPoint = Vector2.new(1, 0)
		price.Position = UDim2.new(1, 0, 0, 0)
		b.Activated:Connect(function()
			if not x.disabled then
				onPick(i)
			end
		end)
	end
	return wrap
end

local function bar(parent, frac, color, sz)
	local f = new("Frame", { Parent = parent, BackgroundColor3 = COL.card2, Size = sz or UDim2.new(1, 0, 0, 6) })
	corner(f, 9)
	local inner = new("Frame", { Parent = f, BackgroundColor3 = color or COL.mint, Size = UDim2.new(math.clamp(frac or 0, 0, 1), 0, 1, 0) })
	corner(inner, 9)
	return f, inner
end

local function line(parent)
	return new("Frame", { Parent = parent, BackgroundColor3 = COL.line, Size = UDim2.new(1, 0, 0, 1) })
end

-- Ligne « libellé | barre | valeur »
local function kv(parent, label, frac, value, color)
	local r = box(parent, UDim2.new(1, 0, 0, 24))
	hlist(r, 8)
	txt(r, label, { sz = UDim2.new(0, 130, 0, 20), auto = Enum.AutomaticSize.None, size = 15, wrap = false })
	if frac then
		bar(r, frac, color, UDim2.new(1, -224, 0, 6))
	else
		box(r, UDim2.new(1, -224, 0, 6))
	end
	txt(r, value, { sz = UDim2.new(0, 78, 0, 20), auto = Enum.AutomaticSize.None, ax = RIGHT, w = "bold", size = 15 })
	return r
end

-- Carré de qualité
local function qbox(parent, q, s)
	s = s or 42
	local f = new("TextLabel", {
		Parent = parent, Size = UDim2.new(0, s, 0, s), BackgroundColor3 = COL.card2, Text = tostring(q),
		TextColor3 = COL.ink, TextSize = 17, FontFace = font("black"),
	})
	corner(f, 10)
	return f
end

-- Ligne de liste : [carré] [texte riche] [élément de droite de largeur rw]
local function itemRow(parent, q, rich, rw)
	line(parent)
	local r = box(parent, nil)
	hlist(r, 10)
	local used = rw or 0
	if q then
		qbox(r, q)
		used += 52
	end
	txt(r, rich, { rich = true, sz = UDim2.new(1, -(used + (rw and 10 or 0)), 0, 0) })
	return r
end

local function card(parent, gap)
	local c = new("Frame", { Parent = parent, BackgroundColor3 = COL.card, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y })
	corner(c, 18)
	stroke(c)
	pad(c, 16)
	vlist(c, gap or 8)
	return c
end

local function muteSpan(s, size)
	return '<font size="' .. (size or 13) .. '" color="' .. HEX.mute .. '">' .. s .. "</font>"
end

-- Vinyle dessiné en 2D ; renvoie le groupe à faire tourner
local spinning = {}
local function vinyl(parent, size, labelColor)
	local g = new("CanvasGroup", { Parent = parent, Size = UDim2.new(0, size, 0, size), BackgroundTransparency = 1 })
	local function disc(frac, color, transp)
		local f = new("Frame", {
			Parent = g, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(frac, frac), BackgroundColor3 = color, BackgroundTransparency = transp or 0,
		})
		corner(f, UDim.new(0.5, 0))
		return f
	end
	disc(1, Color3.fromRGB(10, 10, 10))
	for _, fr in { 0.8, 0.64 } do
		local ring = disc(fr, Color3.new(), 1)
		stroke(ring, Color3.new(1, 1, 1), 1).UIStroke.Transparency = 0.9
	end
	disc(0.4, labelColor or COL.acc)
	new("Frame", {
		Parent = g, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.39),
		Size = UDim2.new(0.22, 0, 0, 3), BackgroundColor3 = COL.white, BackgroundTransparency = 0.4,
	})
	disc(0.05, Color3.new())
	table.insert(spinning, g)
	return g
end

---------------------------------------------------------------- coque
local gui = new("ScreenGui", {
	Parent = player:WaitForChild("PlayerGui"), Name = "Platine", ResetOnSpawn = false,
	IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local app = new("Frame", {
	Parent = gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
	Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = COL.bg,
})
new("UISizeConstraint", { Parent = app, MaxSize = Vector2.new(540, math.huge) })
stroke(app)

local TOP_H, NAV_H = 108, 64
local top = new("Frame", { Parent = app, Size = UDim2.new(1, 0, 0, TOP_H), BackgroundColor3 = COL.bg, ZIndex = 3 })
pad(top, 10, 14)
vlist(top, 8)
local brandRow = box(top, UDim2.new(1, 0, 0, 30))
txt(brandRow, 'Plat<font color="' .. HEX.acc .. '">i</font>ne', { rich = true, size = 24, w = "black", sz = UDim2.new(0.5, 0, 1, 0), auto = Enum.AutomaticSize.None })
local syncLbl = txt(brandRow, "", { size = 13, color = COL.mute, ax = RIGHT, sz = UDim2.new(0.5, 0, 1, 0), auto = Enum.AutomaticSize.None })
syncLbl.Position = UDim2.fromScale(0.5, 0)
local stats = box(top, UDim2.new(1, 0, 0, 52))
hlist(stats, 6)
local function statTile(label)
	local t = new("Frame", { Parent = stats, Size = UDim2.new(0.25, -5, 1, 0), BackgroundColor3 = COL.card })
	corner(t, 12)
	stroke(t)
	pad(t, 6, 8)
	vlist(t, 2)
	local a = txt(t, label, { size = 13, color = COL.mute, wrap = false })
	return t, a
end
local yearTile, sYear = statTile("An 1")
local tWeek = txt(yearTile, "", { w = "bold", size = 15, wrap = false })
local sMoney = txt((statTile("Argent")), "", { w = "bold", size = 15, wrap = false })
local sFans = txt((statTile("Fans")), "", { w = "bold", size = 15, wrap = false })
local enTile = statTile("Énergie")
local _, sEnergy = bar(enTile, 1, COL.mint, UDim2.new(1, 0, 0, 6))

local content = new("ScrollingFrame", {
	Parent = app, Position = UDim2.new(0, 0, 0, TOP_H), Size = UDim2.new(1, 0, 1, -(TOP_H + NAV_H)),
	BackgroundTransparency = 1, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = AUTO_Y,
	ScrollBarThickness = 4, ScrollBarImageColor3 = COL.line, ScrollingDirection = Enum.ScrollingDirection.Y,
})
pad(content, 4, 14, 24, 14)
vlist(content, 12)

local nav = new("Frame", {
	Parent = app, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, NAV_H), BackgroundColor3 = COL.card, ZIndex = 3,
})
stroke(nav)
hlist(nav, 0)
local TABS = {
	{ "Home", "💿", "Carrière" }, { "Studio", "🎙️", "Studio" }, { "Charts", "📊", "Charts" },
	{ "Biz", "💼", "Business" }, { "Board", "🏆", "Joueurs" },
}
local navBtns = {}

---------------------------------------------------------------- état
local state, hasGame, saveMode = nil, nil, nil
local view = "Home"
local chTab, chSub, chartData, boardData = "hot", nil, nil, nil
local draft = { t = "", g = nil, th = "Ambition", st = 1, pr = 1, ft = nil }
local tourDraft = { r = nil, v = 1, p = 2 }
local mk = { name = "", g = "Rap", h = "EU" }
local pending, heroDisc = false, nil
local render, call, showCeremony
local cerOpen = false

local function randomTitle()
	return D.W1[math.random(#D.W1)] .. D.W2[math.random(#D.W2)]
end

---------------------------------------------------------------- toast et fenêtres
local toastLbl = new("TextLabel", {
	Parent = gui, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -(NAV_H + 16)),
	Size = UDim2.new(0.9, 0, 0, 0), AutomaticSize = AUTO_Y, BackgroundColor3 = COL.ink, TextColor3 = COL.bg,
	TextSize = 15, FontFace = font("bold"), TextWrapped = true, Visible = false, ZIndex = 80, Text = "",
})
new("UISizeConstraint", { Parent = toastLbl, MaxSize = Vector2.new(440, math.huge) })
corner(toastLbl, 14)
pad(toastLbl, 10, 16)
local toastId = 0
function toast(msg)
	if not msg or msg == "" then
		return
	end
	toastId += 1
	local id = toastId
	toastLbl.Text = msg
	toastLbl.Visible = true
	task.delay(2.8, function()
		if toastId == id then
			toastLbl.Visible = false
		end
	end)
end

local function overlay(halign)
	local ov = new("TextButton", {
		Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(4, 20, 19),
		BackgroundTransparency = 0.16, AutoButtonColor = false, Text = "", ZIndex = 50,
	})
	local panel = new("ScrollingFrame", {
		Parent = ov, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.92, 0, 0, 0), AutomaticSize = AUTO_Y, AutomaticCanvasSize = AUTO_Y,
		CanvasSize = UDim2.new(), BackgroundColor3 = COL.card, ScrollBarThickness = 4, ZIndex = 51,
		ScrollBarImageColor3 = COL.line,
	})
	local cam = workspace.CurrentCamera
	new("UISizeConstraint", { Parent = panel, MaxSize = Vector2.new(460, math.max(300, (cam and cam.ViewportSize.Y or 700) * 0.82)) })
	corner(panel, 22)
	pad(panel, 20)
	vlist(panel, 10, halign)
	return ov, panel
end

local function ask(title, body, yes, onYes)
	local ov, p = overlay(Enum.HorizontalAlignment.Center)
	txt(p, title, { size = 24, w = "black", ax = CENTER })
	txt(p, body, { color = COL.mute, ax = CENTER })
	local r = box(p, UDim2.new(1, 0, 0, 48))
	hlist(r, 10, false, nil, Enum.HorizontalAlignment.Center)
	btn(r, "Annuler", {}, function()
		ov:Destroy()
	end)
	btn(r, yes, { bg = COL.acc }, function()
		ov:Destroy()
		onYes()
	end)
end

---------------------------------------------------------------- serveur
function call(action, payload, onDone)
	task.spawn(function()
		local ok, res = pcall(function()
			return Remote:InvokeServer(action, payload or {})
		end)
		if not ok or type(res) ~= "table" then
			toast("Connexion perdue, réessaie.")
			res = {}
		end
		if res.hasGame ~= nil then
			if res.hasGame ~= hasGame and res.hasGame then
				view = "Home"
			end
			hasGame = res.hasGame
			state = res.state
		end
		if res.save then
			saveMode = res.save
		end
		if res.chart then
			chartData = res.chart
			chTab, chSub = res.chart.tab, res.chart.sub
		end
		if res.board then
			boardData = res.board
		end
		if res.toast then
			toast(res.toast)
		end
		if onDone then
			onDone(res)
		end
		render(true)
		if state and state.cer and not cerOpen then
			showCeremony()
		end
	end)
end

---------------------------------------------------------------- création
local function renderMake()
	local hero = box(content, UDim2.new(1, 0, 0, 150))
	local sleeve = new("Frame", { Parent = hero, Position = UDim2.new(0, 10, 0, 12), Size = UDim2.new(0, 120, 0, 120), BackgroundColor3 = COL.acc })
	corner(sleeve, 8)
	txt(sleeve, "PLATINE", { size = 20, w = "black", color = COL.white, sz = UDim2.new(1, -16, 0, 24), auto = Enum.AutomaticSize.None }).Position = UDim2.new(0, 10, 1, -34)
	local v = vinyl(hero, 132, COL.mint)
	v.Position = UDim2.new(0, 120, 0, 6)
	txt(content, "Deviens une star, une semaine à la fois.", { size = 34, w = "black", lh = 1 })
	txt(content, "Enregistre, sors des singles et des albums, signe en label, pars en tournée, gagne des trophées et grimpe au Hot 100.", { color = COL.mute })
	txt(content, "Ton nom d'artiste", { w = "black" })
	local nameBox = new("TextBox", {
		Parent = content, Text = mk.name, PlaceholderText = "ex. Nova Kid", ClearTextOnFocus = false,
		Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = COL.card, TextColor3 = COL.ink,
		PlaceholderColor3 = COL.mute, TextSize = 17, FontFace = font(), TextXAlignment = LEFT,
	})
	corner(nameBox, 14)
	stroke(nameBox)
	pad(nameBox, 0, 14)
	nameBox:GetPropertyChangedSignal("Text"):Connect(function()
		local c = D.clip(nameBox.Text, 24)
		if c ~= nameBox.Text then
			nameBox.Text = c
		end
		mk.name = c
	end)
	txt(content, "Ton style", { w = "black" })
	chips(content, D.GENRES, mk.g, function(g)
		mk.g = g
		render(true)
	end)
	txt(content, "Tu viens de", { w = "black" })
	chips(content, D.RK, mk.h, function(h)
		mk.h = h
		render(true)
	end, function(k)
		return D.RN[k]
	end)
	small(content, "Ton nom d'artiste sera visible par les autres joueurs dans le classement.")
	btn(content, "Commencer ma carrière", { main = true, disabled = pending }, function()
		local n = mk.name:gsub("^%s+", ""):gsub("%s+$", "")
		if utf8.len(n) == nil or utf8.len(n) < 2 then
			toast("Choisis un nom d'artiste (2 lettres minimum).")
			return
		end
		pending = true
		call("create", { name = n, genre = mk.g, home = mk.h }, function(res)
			pending = false
			if res.hasGame then
				draft.g = state.genre
				draft.t = randomTitle()
				tourDraft.r = state.home
				chSub = state.home
			end
		end)
	end)
end

---------------------------------------------------------------- Carrière
local function renderHome()
	local S = state
	local hero = card(content)
	hero:FindFirstChildOfClass("UIListLayout"):Destroy()
	hlist(hero, 14)
	heroDisc = vinyl(hero, 132)
	local info = box(hero, UDim2.new(1, -146, 0, 0), { AutomaticSize = AUTO_Y })
	vlist(info, 2)
	small(info, "Ton meilleur titre")
	txt(info, S.top and S.top.t or "Rien de sorti", { size = 22, w = "black" })
	small(info, S.top and (fmt(S.top.tot) .. " streams au total") or "Va au studio enregistrer ton premier son.")
	txt(info, (S.top and S.top.pos <= 100) and ("n°" .. S.top.pos) or "—", { size = 38, w = "black", color = COL.acc })
	small(info, "au Hot 100")

	btn(content, pending and "…" or "Semaine suivante", { main = true, disabled = pending }, function()
		pending = true
		call("next", nil, function()
			pending = false
			chartData = nil
		end)
		render(true)
	end)

	local c = D.costs(S.fans, S.skill)
	local acts = box(content, UDim2.new(1, 0, 0, 88))
	hlist(acts, 8)
	for _, a in {
		{ "gig", "Concert", S.tour and "en tournée" or ("-" .. c.gig.e .. " énergie") },
		{ "promo", "Promo", eur(c.promo.m) .. " · -" .. c.promo.e .. " én." },
		{ "train", "Bosser", eur(c.train.m) .. " · -" .. c.train.e .. " én." },
	} do
		local k = a[1]
		local dis = S.energy < c[k].e or (k == "gig" and S.tour ~= nil)
		local b = btn(acts, "<b>" .. a[2] .. "</b>\n" .. muteSpan(esc(a[3])), {
			rich = true, sz = UDim2.new(1 / 3, -6, 1, 0), auto = Enum.AutomaticSize.None, bg = COL.card,
			ax = LEFT, wrap = true, size = 17, disabled = dis, padY = 12, padX = 12,
			why = (k == "gig" and S.tour) and "Tu es déjà en tournée." or "Trop fatigué. Passe à la semaine suivante pour récupérer.",
		}, function()
			call("act", { k = k })
		end)
		b.TextYAlignment = Enum.TextYAlignment.Top
	end

	-- Bilan
	local rc = card(content)
	local hdr = box(rc, UDim2.new(1, 0, 0, 24))
	txt(hdr, "Bilan de la semaine", { size = 19, w = "black", sz = UDim2.new(0.7, 0, 1, 0), auto = Enum.AutomaticSize.None })
	local wk = small(hdr, S.last and ("semaine " .. D.woy(S.last.week)) or "")
	wk.Size, wk.AutomaticSize, wk.Position, wk.TextXAlignment = UDim2.new(0.3, 0, 1, 0), Enum.AutomaticSize.None, UDim2.fromScale(0.7, 0), RIGHT
	local tiles = box(rc, UDim2.new(1, 0, 0, 58))
	hlist(tiles, 8)
	local L = S.last
	for _, t in {
		{ "Streams", L and fmt(L.streams) or "0", COL.ink },
		{ "Revenus", L and ((L.money >= 0 and "+" or "") .. eur(L.money)) or "0 €", (L and L.money < 0) and COL.acc or COL.mint },
		{ "Nouveaux fans", L and ("+" .. fmt(L.fans)) or "0", COL.mint },
	} do
		local f = new("Frame", { Parent = tiles, Size = UDim2.new(1 / 3, -6, 1, 0), BackgroundColor3 = COL.card2 })
		corner(f, 12)
		pad(f, 6, 8)
		vlist(f, 0)
		small(f, t[1])
		txt(f, t[2], { size = 18, w = "black", color = t[3] })
	end
	if #S.hist > 0 then
		local spark = box(rc, UDim2.new(1, 0, 0, 56))
		hlist(spark, 3, false, Enum.VerticalAlignment.Bottom)
		local mx = 1
		for _, v in S.hist do
			mx = math.max(mx, v)
		end
		for _, v in S.hist do
			local b = new("Frame", { Parent = spark, BackgroundColor3 = COL.mint, Size = UDim2.new(1 / 24, -3, math.max(0.05, v / mx), 0) })
			corner(b, 3)
		end
	end
	for _, m in S.log do
		line(rc)
		txt(rc, m, { size = 15 })
	end

	-- Artiste
	local ac = card(content)
	h3(ac, "Ton artiste")
	kv(ac, "Hype", S.hype / 100, tostring(math.round(S.hype)), COL.acc)
	kv(ac, "Talent", S.skill / 100, tostring(S.skill), COL.mint)
	local parts = {
		S.label and ("Label : " .. S.label.n) or "Indépendant",
		"meilleur Hot 100 : " .. (S.best and ("n°" .. S.best) or "—"),
		"meilleur album : " .. (S.bestA and ("n°" .. S.bestA) or "—"),
		#S.awards .. " trophée" .. (#S.awards > 1 and "s" or ""),
	}
	if S.tour then
		table.insert(parts, "en tournée en " .. D.RN[S.tour.r])
	end
	small(ac, table.concat(parts, " · "))

	-- Régions
	local rg = card(content)
	h3(rg, "Fans par région")
	local mr = 1
	for _, k in D.RK do
		mr = math.max(mr, S.fansR[k] or 0)
	end
	for _, k in D.RK do
		kv(rg, D.RN[k], (S.fansR[k] or 0) / mr, fmt(S.fansR[k]))
	end
end

---------------------------------------------------------------- Studio : mini-jeu
local function featById(id)
	for _, f in state.feats do
		if f.id == id then
			return f
		end
	end
	return nil
end
local function draftPot()
	local f = draft.ft and featById(draft.ft)
	return D.pot(state.skill, state.genre, draft, f and f.p)
end
local function draftCost()
	local f = draft.ft and featById(draft.ft)
	return D.cost(draft, f and f.p)
end

local function startRecording()
	local title = D.clip((draft.t or ""):gsub("^%s+", ""):gsub("%s+$", ""), 30)
	if title == "" then
		toast("Donne un titre à ton son.")
		return
	end
	if state.money < draftCost() then
		toast("Pas assez d'argent.")
		return
	end
	local Z, SPEED = D.STUDIOS[draft.st].z, D.PRODS[draft.pr].s
	local G = { take = 1, accs = {}, pos = 0, dir = 1, c = 50, lock = 0, done = false }
	local ov, p = overlay(Enum.HorizontalAlignment.Center)
	txt(p, "Cabine vocale", { size = 26, w = "black", ax = CENTER })
	local info = txt(p, "", { size = 14, color = COL.mute, ax = CENTER, rich = true })
	local rail = new("Frame", { Parent = p, Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = Color3.fromRGB(10, 20, 20), ClipsDescendants = true })
	corner(rail, 32)
	local zone = new("Frame", { Parent = rail, Size = UDim2.new(Z / 100, 0, 1, 0), BackgroundColor3 = COL.mint, BackgroundTransparency = 0.65 })
	stroke(zone, COL.mint, 2)
	local needle = new("Frame", { Parent = rail, Size = UDim2.new(0, 4, 1, -12), Position = UDim2.new(0, -2, 0, 6), BackgroundColor3 = COL.white })
	corner(needle, 2)
	local hitBtn = new("TextButton", {
		Parent = p, Size = UDim2.new(0, 116, 0, 116), BackgroundColor3 = COL.acc, Text = "REC",
		TextColor3 = COL.white, TextSize = 22, FontFace = font("black"), AutoButtonColor = true,
	})
	corner(hitBtn, UDim.new(0.5, 0))
	local flash = txt(p, "", { size = 22, w = "black", ax = CENTER, sz = UDim2.new(1, 0, 0, 30), auto = Enum.AutomaticSize.None })
	small(p, "Clique sur REC ou appuie sur Espace quand le trait blanc est dans la zone verte.").TextXAlignment = CENTER

	local conn
	local function close()
		G.done = true
		if conn then
			conn:Disconnect()
		end
		ContextActionService:UnbindAction("PlatineRec")
		ov:Destroy()
	end
	local function setZone()
		G.c = 15 + Z / 2 + math.random() * (70 - Z)
		zone.Position = UDim2.new((G.c - Z / 2) / 100, 0, 0, 0)
		info.Text = "Appuie quand le trait blanc est dans la zone verte. Prise <b>" .. G.take .. "</b>/4"
	end
	local function finish()
		close()
		call("record", {
			t = title, g = draft.g, th = draft.th, st = draft.st, pr = draft.pr, ft = draft.ft, accs = G.accs,
		}, function(res)
			if res.ok then
				draft.t = randomTitle()
				draft.ft = nil
			end
		end)
	end
	local function hit()
		if G.done or os.clock() < G.lock then
			return
		end
		G.lock = os.clock() + 0.35
		local d, h = math.abs(G.pos - G.c), Z / 2
		local a, m, col
		if d <= 1.5 then
			a, m, col = 1, "PARFAIT", COL.mint
		elseif d <= h then
			a, m, col = 1 - d / h * 0.4, "BIEN", COL.gold
		else
			a, m, col = 0.1, "RATÉ", COL.acc
		end
		table.insert(G.accs, a)
		flash.Text, flash.TextColor3 = m, col
		if G.take >= 4 then
			G.done = true
			task.delay(0.45, finish)
			return
		end
		G.take += 1
		setZone()
	end
	hitBtn.MouseButton1Down:Connect(hit)
	ContextActionService:BindActionAtPriority("PlatineRec", function(_, st)
		if st == Enum.UserInputState.Begin then
			hit()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonR2)
	btn(p, "Annuler (rien n'est payé)", {}, function()
		close()
		toast("Session annulée. Rien n'a été payé.")
	end)
	setZone()
	conn = RunService.RenderStepped:Connect(function(dt)
		G.pos += G.dir * SPEED * math.min(dt, 0.05)
		if G.pos >= 100 then
			G.pos, G.dir = 100, -1
		elseif G.pos <= 0 then
			G.pos, G.dir = 0, 1
		end
		needle.Position = UDim2.new(G.pos / 100, -2, 0, 6)
	end)
end

local function openProject()
	local sel, order = {}, {}
	local ov, p = overlay()
	txt(p, "Nouveau projet", { size = 26, w = "black" })
	small(p, "3 à 6 titres : EP. 7 titres ou plus : album. Les titres pas encore sortis sortent avec le projet.")
	local tb = new("TextBox", {
		Parent = p, Text = D.AL[math.random(#D.AL)], PlaceholderText = "Titre du projet", ClearTextOnFocus = false,
		Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = COL.card2, TextColor3 = COL.ink,
		PlaceholderColor3 = COL.mute, TextSize = 17, FontFace = font(), TextXAlignment = LEFT,
	})
	corner(tb, 14)
	stroke(tb)
	pad(tb, 0, 14)
	local list = box(p, nil)
	vlist(list, 6)
	local infoLbl = txt(p, "", { size = 14 })
	local goBtn
	local function refresh()
		local n = #order
		if n < 3 then
			infoLbl.Text = n .. " titre" .. (n > 1 and "s" or "") .. " choisi" .. (n > 1 and "s" or "") .. ". Il en faut au moins 3."
		else
			infoLbl.Text = (n >= 7 and "Album" or "EP") .. " de " .. n .. " titres."
		end
		if goBtn then
			goBtn.BackgroundTransparency = n < 3 and 0.55 or 0
		end
	end
	for _, s in state.songs do
		if not s.inAlb then
			local b = new("TextButton", {
				Parent = list, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, BackgroundColor3 = COL.card2,
				Text = "", AutoButtonColor = true,
			})
			corner(b, 12)
			local st = stroke(b):FindFirstChildOfClass("UIStroke")
			pad(b, 10, 12)
			txt(b, "<b>" .. esc(s.t) .. "</b>  " .. muteSpan("qualité " .. s.q .. " · " .. (s.out and "déjà sorti en single" or "inédit")), { rich = true })
			b.Activated:Connect(function()
				if sel[s.id] then
					sel[s.id] = nil
					table.remove(order, table.find(order, s.id))
					st.Color, st.Thickness = COL.line, 1
				else
					sel[s.id] = true
					table.insert(order, s.id)
					st.Color, st.Thickness = COL.acc, 2
				end
				refresh()
			end)
		end
	end
	local r = box(p, UDim2.new(1, 0, 0, 48))
	hlist(r, 10)
	btn(r, "Annuler", {}, function()
		ov:Destroy()
	end)
	goBtn = btn(r, "Sortir le projet", { bg = COL.acc }, function()
		if #order < 3 then
			toast("Choisis au moins 3 titres.")
			return
		end
		ov:Destroy()
		call("project", { title = tb.Text, ids = order })
	end)
	refresh()
end

---------------------------------------------------------------- Studio
local function renderStudio()
	local S = state
	if not featById(draft.ft or "") then
		draft.ft = nil
	end
	local c = card(content, 10)
	h2(c, "Studio")
	small(c, "Tu ne paies qu'une fois l'enregistrement terminé.")
	txt(c, "Titre", { w = "black" })
	local tr = box(c, UDim2.new(1, 0, 0, 48))
	hlist(tr, 8)
	local tIn = new("TextBox", {
		Parent = tr, Text = draft.t, ClearTextOnFocus = false, Size = UDim2.new(1, -138, 1, 0),
		BackgroundColor3 = COL.card2, TextColor3 = COL.ink, TextSize = 17, FontFace = font(), TextXAlignment = LEFT,
		PlaceholderText = "Titre du son", PlaceholderColor3 = COL.mute,
	})
	corner(tIn, 14)
	stroke(tIn)
	pad(tIn, 0, 14)
	tIn:GetPropertyChangedSignal("Text"):Connect(function()
		local cl = D.clip(tIn.Text, 30)
		if cl ~= tIn.Text then
			tIn.Text = cl
		end
		draft.t = cl
	end)
	btn(tr, "Au hasard", { sz = UDim2.new(0, 130, 1, 0), auto = Enum.AutomaticSize.None }, function()
		draft.t = randomTitle()
		tIn.Text = draft.t
	end)
	txt(c, "Style", { w = "black" })
	chips(c, D.GENRES, draft.g, function(g)
		draft.g = g
		render(true)
	end)
	txt(c, "Thème", { w = "black" })
	chips(c, D.THEMES, draft.th, function(t)
		draft.th = t
		render(true)
	end)
	local function priced(list)
		local r = {}
		for _, x in list do
			table.insert(r, { n = x.n, price = x.c > 0 and eur(x.c) or "Gratuit" })
		end
		return r
	end
	txt(c, "Studio", { w = "black" })
	options(c, priced(D.STUDIOS), draft.st, function(i)
		draft.st = i
		render(true)
	end)
	txt(c, "Production", { w = "black" })
	options(c, priced(D.PRODS), draft.pr, function(i)
		draft.pr = i
		render(true)
	end)
	txt(c, "Featuring", { w = "black" })
	local fl, cur = { { n = "Personne", price = "Gratuit" } }, 1
	for i, f in S.feats do
		table.insert(fl, { n = f.n .. " · " .. f.g, price = eur(f.c) })
		if f.id == draft.ft then
			cur = i + 1
		end
	end
	options(c, fl, cur, function(i)
		draft.ft = i > 1 and S.feats[i - 1].id or nil
		render(true)
	end)
	local pot, cost = draftPot(), draftCost()
	local pr = box(c, UDim2.new(1, 0, 0, 22))
	txt(pr, "Potentiel", { w = "black", sz = UDim2.new(0.5, 0, 1, 0), auto = Enum.AutomaticSize.None })
	local pv = txt(pr, pot .. " / 100", { w = "bold", ax = RIGHT, sz = UDim2.new(0.5, 0, 1, 0), auto = Enum.AutomaticSize.None })
	pv.Position = UDim2.fromScale(0.5, 0)
	local _, inner = bar(c, pot / 100, COL.white, UDim2.new(1, 0, 0, 12))
	new("UIGradient", { Parent = inner, Color = ColorSequence.new(COL.mint, COL.acc) })
	btn(c, cost > 0 and ("Enregistrer · " .. eur(cost)) or "Enregistrer · gratuit", {
		main = true, disabled = S.money < cost, why = "Pas assez d'argent.",
	}, startRecording)

	-- Sons prêts
	local dc = card(content)
	local hdr = box(dc, UDim2.new(1, 0, 0, 46))
	txt(hdr, "Sons prêts", { size = 19, w = "black", sz = UDim2.new(0.45, 0, 1, 0), auto = Enum.AutomaticSize.None })
	local avail = 0
	for _, s in S.songs do
		if not s.inAlb then
			avail += 1
		end
	end
	local pb = btn(hdr, "Créer un EP / album", { disabled = avail < 3, why = "Il faut au moins 3 sons hors album." }, openProject)
	pb.AnchorPoint, pb.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
	local any = false
	for _, s in S.songs do
		if not s.out then
			any = true
			local r = itemRow(dc, s.q, "<b>" .. esc(s.t) .. "</b>" .. (s.feat and ("\n" .. muteSpan("feat. " .. esc(s.feat), 14)) or "") .. "\n" .. muteSpan(esc(s.genre) .. " · " .. esc(s.th), 14), 112)
			btn(r, "Sortir en single", { sz = UDim2.new(0, 112, 0, 46), auto = Enum.AutomaticSize.None, size = 13, wrap = true, padX = 4 }, function()
				call("release", { id = s.id })
			end)
		end
	end
	if not any then
		small(dc, "Aucun son en attente.")
	end

	local ac = card(content)
	h3(ac, "Albums et EP")
	if #S.albums == 0 then
		small(ac, "Regroupe au moins 3 sons pour sortir un EP.")
	end
	for i = #S.albums, 1, -1 do
		local a = S.albums[i]
		local r = itemRow(ac, a.q, "<b>" .. esc(a.t) .. "</b>  " .. muteSpan(a.ty, 13) .. "\n" .. muteSpan(a.n .. " titres · sem. " .. a.rel .. " · meilleure place " .. (a.pp and ("n°" .. a.pp) or "—"), 14), 80)
		txt(r, "<b>" .. fmt(a.tot) .. "</b>\n" .. muteSpan("ventes"), { rich = true, ax = RIGHT, sz = UDim2.new(0, 80, 0, 0) })
	end

	local oc = card(content)
	h3(oc, "Tes singles")
	local outAny = false
	for i = #S.songs, 1, -1 do
		local s = S.songs[i]
		if s.out then
			outAny = true
			local meta = "Sem. " .. s.rel .. " · meilleure place " .. (s.pp and ("n°" .. s.pp) or "—") .. ((s.wk or 0) > 0 and (" · " .. s.wk .. " sem. au Hot 100") or "")
			local r = itemRow(oc, s.q, "<b>" .. esc(s.t) .. "</b>" .. (s.single and "" or ("  " .. muteSpan("album", 12))) .. "\n" .. muteSpan(meta, 14), 80)
			txt(r, "<b>" .. fmt(s.tot) .. "</b>\n" .. muteSpan("streams"), { rich = true, ax = RIGHT, sz = UDim2.new(0, 80, 0, 0) })
		end
	end
	if not outAny then
		small(oc, "Pas encore de sortie.")
	end
end

---------------------------------------------------------------- Charts
local CT = {
	{ "hot", "Hot 100" }, { "alb", "Top 200 albums" }, { "reg", "Régions" }, { "str", "Streaming" },
	{ "sal", "Ventes" }, { "rad", "Radio" }, { "ye", "Fin d'année" },
}
local function loadCharts(tab, sub)
	chTab, chSub = tab, sub
	call("charts", { tab = tab, sub = sub })
end
local function renderCharts()
	local c = card(content)
	local keys, labels = {}, {}
	for _, t in CT do
		table.insert(keys, t[1])
		labels[t[1]] = t[2]
	end
	chips(c, keys, chTab, function(k)
		loadCharts(k, nil)
	end, function(k)
		return labels[k]
	end)
	local data = chartData
	if not data or data.tab ~= chTab then
		small(c, "Chargement des charts…")
		return
	end
	if #data.subs > 0 then
		local ks, ls = {}, {}
		for _, s in data.subs do
			table.insert(ks, s.k)
			ls[s.k] = s.l
		end
		chips(c, ks, data.sub, function(k)
			loadCharts(chTab, k)
		end, function(k)
			return ls[k]
		end)
	end
	h2(c, data.title)
	small(c, data.note)
	if data.mine ~= "" then
		txt(c, data.mine, { size = 14 })
	end
	local list = box(c, nil)
	vlist(list, 0)
	for i, r in data.rows do
		if r.h then
			local h = h3(list, r.h)
			pad(h, 14, 0, 6, 0)
			continue
		end
		local row = new("Frame", {
			Parent = list, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y,
			BackgroundColor3 = r.me and COL.acc or COL.card2,
			BackgroundTransparency = r.me and 0.75 or (i % 2 == 0 and 0.4 or 1),
		})
		corner(row, 8)
		pad(row, 7, 6)
		hlist(row, 6)
		txt(row, tostring(r.p), { w = "black", size = 18, sz = UDim2.new(0, 38, 0, 0) })
		txt(row, r.m, { w = "bold", size = 12, sz = UDim2.new(0, 40, 0, 0), color = r.mc == "up" and COL.mint or r.mc == "down" and COL.acc or r.mc == "gold" and COL.gold or COL.mute })
		txt(row, "<b>" .. esc(r.t) .. "</b>\n" .. muteSpan(esc(r.a)), { rich = true, size = 15, sz = UDim2.new(1, -(38 + 40 + 96 + 18), 0, 0) })
		txt(row, r.r, { size = 12, color = COL.mute, ax = RIGHT, sz = UDim2.new(0, 96, 0, 0) })
	end
end

---------------------------------------------------------------- Business
local function renderBiz()
	local S, F = state, state.fans
	local L = S.label
	local lc = card(content)
	h2(lc, "Label")
	if L then
		txt(lc, "Sous contrat avec <b>" .. esc(L.n) .. "</b> jusqu'à la semaine " .. L.fin .. ".", { rich = true })
		small(lc, string.format("Le label garde %d %% de tes revenus streaming et ventes. En échange : streams ×%s, beaucoup plus de radio, hype chaque semaine.", math.round(L.cut * 100), tostring(L.mult)))
		btn(lc, "Rompre le contrat · " .. eur(S.breakCost), {}, function()
			ask("Rompre le contrat ?", "Ça te coûte " .. eur(S.breakCost) .. ". Tu redeviens indépendant.", "Rompre", function()
				call("breakLabel")
			end)
		end)
	else
		small(lc, "Indépendant : tu gardes 100 % de tes revenus, mais la radio te joue peu." .. (F < 1500 and " Les labels commencent à appeler vers 1 500 fans." or ""))
	end
	for _, o in S.offers do
		local tier = o.tier == "major" and "Major" or o.tier == "mid" and "Label moyen" or "Indé"
		local r = itemRow(lc, nil, "<b>" .. esc(o.n) .. "</b>  " .. muteSpan(tier) .. "\n" .. muteSpan(string.format("Avance %s · garde %d %% · %d semaines · streams ×%s · expire sem. %d", eur(o.adv), math.round(o.cut * 100), o.dur, tostring(o.mult), o.exp), 14), 90)
		btn(r, "Signer", { sz = UDim2.new(0, 90, 0, 46), auto = Enum.AutomaticSize.None, disabled = L ~= nil }, function()
			ask("Signer chez " .. o.n .. " ?", string.format("Tu touches %s tout de suite. Pendant %d semaines, le label garde %d %% de tes revenus streaming et ventes.", eur(o.adv), o.dur, math.round(o.cut * 100)), "Signer", function()
				call("sign", { id = o.id })
			end)
		end)
	end

	local tc = card(content)
	h2(tc, "Tournée")
	local T = S.tour
	if T then
		txt(tc, "En tournée <b>" .. esc(T.v) .. "</b> en " .. D.RN[T.r] .. ".", { rich = true })
		kv(tc, "Dates restantes", nil, tostring(T.left))
		kv(tc, "Billets vendus", nil, int(T.sold))
		kv(tc, "Recettes", nil, eur(T.rev))
	else
		tourDraft.r = tourDraft.r or S.home
		local rf = S.fansR[tourDraft.r] or 0
		if rf < D.VENUES[tourDraft.v].min then
			tourDraft.v = 1
		end
		small(tc, "Choisis une région, une taille de salle et un prix. Chaque semaine joue jusqu'à 4 dates.")
		chips(tc, D.RK, tourDraft.r, function(r)
			tourDraft.r = r
			render(true)
		end, function(k)
			return D.RN[k]
		end)
		local vs = {}
		for _, v in D.VENUES do
			table.insert(vs, { n = v.n, sub = int(v.cap) .. " places · " .. v.d .. " dates · " .. fmt(v.min) .. " fans requis", price = eur(v.c), disabled = rf < v.min })
		end
		options(tc, vs, tourDraft.v, function(i)
			tourDraft.v = i
			render(true)
		end)
		chips(tc, { 1, 2, 3 }, tourDraft.p, function(p)
			tourDraft.p = p
			render(true)
		end, function(p)
			return "Prix " .. string.lower(D.PRICES[p].n)
		end)
		local V = D.VENUES[tourDraft.v]
		txt(tc, fmt(rf) .. " fans en " .. D.RN[tourDraft.r] .. " · billet à " .. eur(math.round(V.p * D.PRICES[tourDraft.p].m)), { size = 14 })
		btn(tc, "Lancer la tournée · " .. eur(V.c), {
			main = true, disabled = rf < V.min or S.money < V.c,
			why = rf < V.min and "Pas assez de fans dans cette région." or "Pas assez d'argent.",
		}, function()
			call("tour", { r = tourDraft.r, v = tourDraft.v, p = tourDraft.p })
		end)
	end
	if #S.tours > 0 then
		local done = {}
		for _, t in S.tours do
			table.insert(done, t.v .. " " .. D.RN[t.r] .. " (" .. int(t.sold) .. " billets)")
		end
		small(tc, "Dernières tournées : " .. table.concat(done, ", "))
	end

	local mc = card(content)
	h2(mc, "Merch")
	small(mc, "Achète du stock, il se vend chaque semaine. Les vinyles et CD comptent dans les ventes de ton album.")
	for _, it in S.merch do
		local r = itemRow(mc, nil, "<b>" .. esc(it.n) .. "</b>\n" .. muteSpan(string.format("Coût %s · vendu %s · stock %s · vendus %s", eur(it.c), eur(it.p), int(it.st), int(it.so)), 14), 150)
		local bx = box(r, UDim2.new(0, 150, 0, 46))
		hlist(bx, 6)
		for _, n in { 100, 1000 } do
			btn(bx, "+" .. n, { sz = UDim2.new(0.5, -3, 1, 0), auto = Enum.AutomaticSize.None, size = 14, disabled = S.money < it.c * n, why = "Pas assez d'argent.", padX = 2 }, function()
				call("merch", { k = it.k, n = n })
			end)
		end
	end

	local wc = card(content)
	h2(wc, "Trophées")
	if #S.awards > 0 then
		txt(wc, tostring(#S.awards) .. " trophée" .. (#S.awards > 1 and "s" or ""), { size = 26, w = "black", color = COL.gold })
		for _, a in S.awards do
			txt(wc, "• " .. a.c .. " · an " .. a.y, { size = 15 })
		end
	else
		small(wc, "Les Platines d'Or ont lieu chaque année en semaine 6. Les nominations viennent du bilan de l'année précédente.")
	end
end

---------------------------------------------------------------- Joueurs
local function renderBoard()
	local c = card(content)
	h2(c, "Joueurs")
	if not boardData then
		small(c, "Chargement du classement…")
	else
		small(c, boardData.note)
		if #boardData.rows == 0 then
			small(c, "Personne encore. Sois le premier : passe une semaine.")
		end
		for i, r in boardData.rows do
			local row = new("Frame", {
				Parent = c, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y,
				BackgroundColor3 = r.me and COL.acc or COL.card2, BackgroundTransparency = r.me and 0.75 or (i % 2 == 0 and 0.4 or 1),
			})
			corner(row, 8)
			pad(row, 8, 6)
			hlist(row, 6)
			txt(row, tostring(i), { w = "black", size = 18, sz = UDim2.new(0, 34, 0, 0) })
			local meta = string.format("%s · sem. %d · Hot 100 %s · %d trophée(s)", esc(r.genre), r.week or 1, (r.peak or 0) > 0 and ("n°" .. r.peak) or "—", r.awards or 0)
			txt(row, "<b>" .. esc(r.artist) .. "</b>\n" .. muteSpan(meta), { rich = true, size = 15, sz = UDim2.new(1, -(34 + 100 + 12), 0, 0) })
			txt(row, fmt(r.fans) .. " fans", { size = 13, color = COL.mute, ax = RIGHT, sz = UDim2.new(0, 100, 0, 0) })
		end
	end
	local pc = card(content)
	h3(pc, "Partie")
	small(pc, saveMode == "online" and "Ta partie est sauvegardée en ligne : tu la retrouves sur tous tes appareils."
		or saveMode == "error" and "Ta sauvegarde n'a pas pu être lue : rien ne sera écrasé pendant cette session. Reviens plus tard."
		or "La sauvegarde est désactivée sur ce serveur (DataStores indisponibles).")
	btn(pc, "Recommencer une carrière", {}, function()
		ask("Recommencer ?", "Ta carrière actuelle sera remplacée. Ta ligne au classement sera mise à jour avec la nouvelle.", "Recommencer", function()
			mk.name = ""
			call("reset")
		end)
	end)
end

---------------------------------------------------------------- cérémonie
function showCeremony()
	local c = state.cer
	cerOpen = true
	local ov, p = overlay()
	small(p, "Cérémonie annuelle")
	txt(p, "Les Platines d'Or, an " .. c.y, { size = 28, w = "black" })
	if c.won > 0 then
		txt(p, "Tu repars avec " .. c.won .. " trophée" .. (c.won > 1 and "s" or "") .. " !", { w = "bold", color = COL.gold })
	else
		small(p, "Pas de trophée cette fois. Vise plus haut l'an prochain.")
	end
	for _, k in c.cats do
		line(p)
		txt(p, k.n, { w = "black" })
		for i, n in k.noms do
			local s = "• " .. n.t .. ((n.a and n.a ~= "") and (" · " .. n.a) or "") .. (i == k.win and " : gagnant" or "")
			txt(p, s, { size = 15, w = i == k.win and "black" or nil, color = i == k.win and COL.gold or (n.me and COL.mint or COL.ink) })
		end
	end
	btn(p, "Continuer", { main = true }, function()
		ov:Destroy()
		cerOpen = false
		call("cerSeen")
	end)
end

---------------------------------------------------------------- navigation et rendu
local function go(v)
	view = v
	content.CanvasPosition = Vector2.zero
	if v == "Charts" then
		loadCharts(chTab, chSub)
	elseif v == "Board" then
		call("board")
	end
	render(false)
end

for _, t in TABS do
	local b = new("TextButton", {
		Parent = nav, Size = UDim2.new(0.2, 0, 1, 0), BackgroundTransparency = 1, RichText = true,
		Text = t[2] .. "\n" .. t[3], TextSize = 13, FontFace = font("bold"), TextColor3 = COL.mute, ZIndex = 3,
	})
	navBtns[t[1]] = b
	b.Activated:Connect(function()
		go(t[1])
	end)
end

function render(keepScroll)
	local pos = content.CanvasPosition
	for _, ch in content:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
	table.clear(spinning)
	heroDisc = nil
	ORD = 0
	local inGame = hasGame == true and state ~= nil
	top.Visible, nav.Visible = inGame, inGame
	content.Position = UDim2.new(0, 0, 0, inGame and TOP_H or 0)
	content.Size = UDim2.new(1, 0, 1, inGame and -(TOP_H + NAV_H) or 0)
	if hasGame == nil then
		txt(content, "Chargement de ta partie…", { color = COL.mute, ax = CENTER })
		return
	end
	if not inGame then
		renderMake()
	else
		local S = state
		draft.g = draft.g or S.genre
		if draft.t == "" then
			draft.t = randomTitle()
		end
		sYear.Text = "An " .. D.year(S.week)
		tWeek.Text = "Sem. " .. D.woy(S.week)
		sMoney.Text = eur(S.money)
		sFans.Text = fmt(S.fans)
		sEnergy.Size = UDim2.new(math.clamp(S.energy / 100, 0, 1), 0, 1, 0)
		syncLbl.Text = saveMode == "online" and "Sauvegardé en ligne" or saveMode == "error" and "Sauvegarde en pause" or "Sans sauvegarde"
		for k, b in navBtns do
			b.TextColor3 = (k == view) and COL.acc or COL.mute
		end
		if view == "Home" then
			renderHome()
		elseif view == "Studio" then
			renderStudio()
		elseif view == "Charts" then
			renderCharts()
		elseif view == "Biz" then
			renderBiz()
		else
			renderBoard()
		end
	end
	if keepScroll then
		task.spawn(function()
			RunService.Heartbeat:Wait()
			content.CanvasPosition = pos
		end)
	end
end

-- Animations : vinyles de l'interface et vinyle géant du décor
local worldVinyl, worldBase
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, g in spinning do
		if g.Parent then
			g.Rotation = (t * 72) % 360
		end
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

render(false)
call("init")
