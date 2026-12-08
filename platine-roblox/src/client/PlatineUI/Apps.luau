-- Platine : le téléphone et ses applis (Bloxboard, Wavely, Critiques, Discographie, Pulse).
local T = require(script.Parent:WaitForChild("Theme"))
local K = require(script.Parent:WaitForChild("Kit"))
local C, new = T.C, K.new

local Ap = {}

local function hex(h)
	return Color3.fromHex(h)
end
local APPS = {
	{ "bloxboard", "Bloxboard", "📈", ColorSequence.new(hex("111114"), hex("FF5A3C")) },
	{ "wavely", "Wavely", "🎧", ColorSequence.new(hex("34D399"), hex("0F766E")) },
	{ "critics", "Critiques", "⭐", ColorSequence.new(hex("FDE68A"), hex("D97706")) },
	{ "disco", "Discographie", "💿", ColorSequence.new(hex("F1F5F9"), hex("64748B")) },
	{ "pulse", "Pulse", "💬", ColorSequence.new(hex("FF3D8B"), hex("8B5CF6")) },
	{ "news", "Actus", "📰", ColorSequence.new(hex("818CF8"), hex("312E81")) },
}

local function certKind(label)
	if not label then
		return nil
	end
	return label:find("Diamant") and "dia" or label:find("Platine") and "plat" or "gold"
end
local function scoreText(sc)
	return (string.gsub(string.format("%.1f", sc), "%.", ","))
end

-- Barre d'en-tête d'une appli
local function appBar(A, title, o)
	o = o or {}
	local bar = new("Frame", {
		Parent = A.page, Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = o.bg or C.bg0, BackgroundTransparency = o.bgT or 0.2,
	})
	K.pad(bar, 10, 14)
	local back = K.button(bar, "‹", { sz = UDim2.new(0, 44, 0, 44), padX = 0, size = 26 }, function()
		A.app = nil
		A.render(false)
	end)
	if o.light then
		back.BackgroundColor3, back.BackgroundTransparency, back.TextColor3 = C.white, 0.85, C.white
	end
	local t = K.text(bar, title, { size = 22, w = "heavy", ax = K.CENTER, sz = UDim2.new(1, -120, 1, 0), auto = K.NONE, color = o.color })
	t.Position = UDim2.new(0, 60, 0, 0)
	if o.seq then
		t.TextColor3 = C.white
		K.grad(t, o.seq, 0)
	end
	return bar
end

-- Conteneur avec marges (le mode appli retire celles de la page)
local function body(A, gap)
	local b = K.box(A.page, nil)
	K.pad(b, 4, 14, 0, 14)
	K.vlist(b, gap or 12)
	return b
end

---------------------------------------------------------------- écran d'accueil du téléphone
local function home(A)
	local D, S, page = A.D, A.state, A.page
	local b = body(A, 16)
	K.title(b, "Applis", 30)
	-- Widget Bloxboard
	local w = new("TextButton", { Parent = b, Size = UDim2.new(1, 0, 0, 150), BackgroundColor3 = C.white, AutoButtonColor = false, Text = "" })
	K.corner(w, 26)
	K.grad(w, ColorSequence.new(hex("1A1A1F"), hex("3B1D2A")), 30)
	K.stroke(w, C.white, 1, 0.8)
	K.pad(w, 18)
	K.vlist(w, 4)
	K.text(w, "BLOXBOARD  " .. K.span("● EN DIRECT", T.HEX.coral, 11), { rich = true, size = 13, w = "heavy", color = C.white })
	local headline = "Passe une semaine pour lancer le Bloxboard."
	for _, n in S.news do
		if n.k == "n1" then
			headline = n.t
			break
		end
	end
	K.text(w, headline, { size = 18, w = "heavy" })
	K.text(w, S.top and S.top.pos <= 100 and ("Ton meilleur titre : n°" .. S.top.pos .. " au Top 100") or "Aucun de tes titres au Top 100 pour l'instant", { size = 13, w = "bold", color = C.mute })
	K.press(w)
	w.Activated:Connect(function()
		A.chTab = "hot"
		A.openApp("bloxboard")
	end)
	-- Grille d'applis
	local g = K.grid(b, 3, 112, 12)
	for _, ap in APPS do
		local cell = K.tag(new("TextButton", { Parent = g, BackgroundTransparency = 1, Text = "", AutoButtonColor = false }), "app:" .. ap[1])
		local ic = new("TextLabel", {
			Parent = cell, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(0, 76, 0, 76),
			BackgroundColor3 = C.white, Text = ap[3], TextSize = 36, FontFace = T.font("bold"),
		})
		K.corner(ic, 22)
		K.grad(ic, ap[4], 135)
		K.stroke(ic, C.white, 1, 0.75)
		local lb = K.text(cell, ap[2], { size = 13, w = "bold", ax = K.CENTER, sz = UDim2.new(1, 0, 0, 18), auto = K.NONE, wrap = false })
		lb.Position = UDim2.new(0, 0, 0, 88)
		if ap[1] == "pulse" and #S.feed > 0 and S.feed[1].w >= S.week - 1 then
			local dot = new("Frame", { Parent = ic, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.new(0, 16, 0, 16), BackgroundColor3 = C.red })
			K.round(dot)
		end
		K.press(cell)
		cell.Activated:Connect(function()
			if ap[1] == "news" then
				A.chTab = "news"
				A.openApp("bloxboard")
			else
				A.openApp(ap[1])
			end
		end)
	end
	K.small(b, "Astuce : le Bloxboard se met à jour à chaque passage de semaine.", C.dim)
end

---------------------------------------------------------------- Bloxboard (magazine clair)
local CHARTS = {
	{ "news", "Actus" }, { "hot", "Top 100" }, { "alb", "Top Albums" }, { "art", "Top Artistes" },
	{ "reg", "Global" }, { "str", "Streaming" }, { "sal", "Ventes" }, { "rad", "Radio" }, { "ye", "Fin d'année" },
}
local MOVE_COL = { up = hex("16A34A"), down = hex("DC2626"), new = hex("FF5A3C"), gold = hex("CA8A04"), mute = hex("9CA3AF") }

local function loadChart(A, tab, sub)
	A.chTab, A.chSub = tab, sub
	if tab == "news" then
		A.render(true)
		return
	end
	A.chartLoading, A.chartErr = true, false
	A.call("charts", { tab = tab, sub = sub }, function(res)
		A.chartLoading = false
		A.chartErr = res.chart == nil
	end)
end

local function bloxboard(A)
	local D, S = A.D, A.state
	-- Bandeau
	local mast = new("Frame", { Parent = A.page, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = K.AUTO_Y, BackgroundColor3 = C.ink2 })
	K.pad(mast, 12, 14, 14, 14)
	K.vlist(mast, 10)
	local top = K.box(mast, UDim2.new(1, 0, 0, 44))
	local back = K.button(top, "‹", { sz = UDim2.new(0, 44, 0, 44), padX = 0, size = 26 }, function()
		A.app = nil
		A.render(false)
	end)
	back.BackgroundTransparency = 0.85
	local logo = K.text(top, 'BLOXBOARD<font color="#FF5A3C">.</font>', { rich = true, size = 30, w = "heavy", ax = K.CENTER, sz = UDim2.new(1, -110, 1, 0), auto = K.NONE, color = C.white })
	logo.Position = UDim2.new(0, 55, 0, 0)
	K.text(mast, K.upper("Semaine " .. D.woy(math.max(1, S.week - 1)) .. " · An " .. D.year(math.max(1, S.week - 1)) .. " · les classements officiels de Platine"), { size = 11, w = "heavy", color = hex("9CA3AF"), ax = K.CENTER })
	K.chipScroll(mast, CHARTS, A.chTab, function(k)
		loadChart(A, k, nil)
	end)

	local paper = new("Frame", { Parent = A.page, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = K.AUTO_Y, BackgroundColor3 = C.paper })
	K.pad(paper, 16, 14, 24, 14)
	K.vlist(paper, 8)

	if A.chTab == "news" then
		K.text(paper, "Actus", { size = 30, w = "heavy", color = C.ink2 })
		K.text(paper, "Ce qui fait bouger les classements", { size = 14, color = C.mute2 })
		if #S.news == 0 then
			K.text(paper, "Pas encore d'actus : passe une semaine.", { size = 15, color = C.mute2 })
		end
		local lastW
		for _, n in S.news do
			if n.w ~= lastW then
				lastW = n.w
				K.text(paper, K.upper("Semaine " .. D.woy(n.w) .. " · An " .. D.year(n.w)), { size = 12, w = "heavy", color = C.coral })
			end
			local card = new("Frame", { Parent = paper, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = K.AUTO_Y, BackgroundColor3 = C.white })
			K.corner(card, 14)
			K.pad(card, 12, 14)
			local icon = ({ n1 = "👑", debut = "🚀", gain = "📈", alb = "💿", art = "⭐", me = "🎤", cert = "🏅" })[n.k] or "📰"
			K.text(card, icon .. "  " .. K.esc(n.t), { rich = true, size = 15, w = n.k == "me" and "heavy" or "med", color = C.ink2 })
		end
		return
	end

	local data = A.chart
	if not data or data.tab ~= A.chTab then
		if A.chartErr then
			K.text(paper, "Impossible de charger ce classement.", { size = 15, color = C.mute2 })
			K.button(paper, "Réessayer", { style = "light" }, function()
				loadChart(A, A.chTab, A.chSub)
			end)
		else
			if not A.chartLoading then
				task.defer(loadChart, A, A.chTab, A.chSub)
			end
			K.text(paper, "Chargement…", { size = 15, color = C.mute2 })
		end
		return
	end
	if #data.subs > 0 then
		local items = {}
		for _, s in data.subs do
			table.insert(items, { s.k, s.l })
		end
		K.chipScroll(paper, items, data.sub, function(k)
			loadChart(A, A.chTab, k)
		end, { light = true })
	end
	K.text(paper, data.title, { size = 30, w = "heavy", color = C.ink2 })
	K.text(paper, data.note, { size = 13, color = C.mute2 })
	if data.mine ~= "" then
		K.text(paper, "🎤 " .. data.mine, { size = 14, w = "bold", color = C.coral })
	end

	for i, r in data.rows do
		if r.h then
			K.text(paper, r.h, { size = 22, w = "heavy", color = C.ink2 })
			continue
		end
		if i == 1 and r.p == 1 and data.tab ~= "ye" then
			-- Numéro 1 en vedette
			local hero = new("Frame", { Parent = paper, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = K.AUTO_Y, BackgroundColor3 = C.ink2 })
			K.corner(hero, 18)
			K.pad(hero, 14)
			K.hlist(hero, 14)
			K.cover(hero, r.t, 108, { D = D, radius = 14 })
			local col = K.box(hero, UDim2.new(1, -122, 0, 0))
			K.vlist(col, 4)
			K.text(col, "N°1" .. (r.m ~= "" and ("  " .. K.span(r.m, "#FF5A3C", 13)) or ""), { rich = true, size = 34, w = "heavy", color = C.white })
			K.text(col, r.t, { size = 19, w = "heavy", color = C.white })
			K.text(col, r.a, { size = 14, w = "med", color = hex("D1D5DB") })
			if r.wk then
				K.text(col, (r.wk or 1) .. " sem. au classement · " .. r.r, { size = 12, w = "bold", color = hex("9CA3AF") })
			else
				K.text(col, r.r, { size = 12, w = "bold", color = hex("9CA3AF") })
			end
			if r.me then
				K.badge(col, "C'EST TOI", C.coral, { solid = true })
			end
			continue
		end
		local row = new("Frame", {
			Parent = paper, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = K.AUTO_Y,
			BackgroundColor3 = r.me and hex("FFE4DC") or C.white,
		})
		K.corner(row, 12)
		K.pad(row, 8, 10)
		K.hlist(row, 10)
		if r.me then
			local accent = new("Frame", { Parent = row, Size = UDim2.new(0, 4, 0, 44), BackgroundColor3 = C.coral, LayoutOrder = 0 })
			K.round(accent)
		end
		local rk = K.box(row, UDim2.new(0, 40, 0, 44))
		local n = K.text(rk, tostring(r.p), { size = r.p < 100 and 24 or 19, w = "heavy", ax = K.CENTER, sz = UDim2.new(1, 0, 0, 28), auto = K.NONE, color = C.ink2 })
		if r.m ~= "" then
			local m = K.text(rk, r.m, { size = 11, w = "heavy", ax = K.CENTER, sz = UDim2.new(1, 0, 0, 14), auto = K.NONE, color = MOVE_COL[r.mc] or MOVE_COL.mute })
			m.Position = UDim2.new(0, 0, 0, 28)
		else
			n.Size = UDim2.new(1, 0, 1, 0)
		end
		K.cover(row, r.t, 44, { D = D, radius = 8 })
		local used = 40 + 44 + 10 * 3 + 76 + (r.me and 14 or 0)
		K.text(row, "<b>" .. K.esc(r.t) .. "</b>\n" .. K.span(K.esc(r.a), T.HEX.mute2, 13), { rich = true, size = 15, color = C.ink2, sz = UDim2.new(1, -used, 0, 0) })
		local right = r.pk and string.format("pic %d\n%d sem.", r.pk, r.wk or 1) or r.r
		K.text(row, right, { size = 11, w = "bold", ax = K.RIGHT, color = C.mute2, sz = UDim2.new(0, 76, 0, 0) })
	end
end

---------------------------------------------------------------- Wavely (streaming)
local function wavely(A)
	local D, S = A.D, A.state
	appBar(A, "Wavely", { seq = T.MINTSEQ })
	local b = body(A, 14)
	local banner = K.glass(b, { gap = 4, pad = 20, transp = 0.2, tint = C.white })
	K.grad(banner, ColorSequence.new(hex("10B981"), hex("064E3B")), 120)
	K.text(banner, "✔ ARTISTE VÉRIFIÉ", { size = 12, w = "heavy", color = C.white })
	K.text(banner, S.artist, { size = 38, w = "heavy" })
	K.text(banner, D.int(S.ml) .. " auditeurs mensuels", { size = 15, w = "bold", color = hex("D1FAE5") })

	K.header(b, "Populaires")
	local mine = {}
	for _, s in S.songs do
		if s.out then
			table.insert(mine, s)
		end
	end
	table.sort(mine, function(x, y)
		return x.w > y.w
	end)
	local list = K.glass(b, { gap = 4, pad = 10 })
	if #mine == 0 then
		K.small(list, "Sors un son pour apparaître sur Wavely.")
	end
	for i = 1, math.min(5, #mine) do
		local s = mine[i]
		K.row(list, {
			left = function(r)
				K.text(r, tostring(i), { size = 16, w = "heavy", color = C.mute, ax = K.CENTER, sz = UDim2.new(0, 18, 0, 0) })
				K.cover(r, s.t, 44, { D = D, radius = 6 })
			end,
			lw = 18 + 12 + 44, rw = 90,
			text = "<b>" .. K.esc(s.t) .. "</b>" .. (s.ex and "  🅴" or "") .. "\n" .. K.span(D.int(s.tot) .. " écoutes", T.HEX.mute, 13),
			right = function(r)
				K.text(r, "+" .. D.fmt(s.w), { size = 14, w = "heavy", color = C.mint, ax = K.RIGHT, sz = UDim2.new(0, 90, 0, 0) })
			end,
		})
	end

	if #S.albums > 0 then
		K.header(b, "Discographie")
		local sf = new("ScrollingFrame", {
			Parent = b, Size = UDim2.new(1, 0, 0, 170), BackgroundTransparency = 1, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0,
		})
		K.hlist(sf, 12, Enum.VerticalAlignment.Top)
		for i = #S.albums, 1, -1 do
			local a = S.albums[i]
			local cell = K.box(sf, UDim2.new(0, 120, 1, 0))
			K.vlist(cell, 4)
			K.cover(cell, a.t, 120, { D = D, radius = 10 })
			K.text(cell, a.t, { size = 13, w = "heavy", wrap = false })
			K.text(cell, a.ty .. " · sem. " .. a.rel, { size = 12, color = C.mute, wrap = false })
		end
	end

	K.header(b, "Top 25 Monde")
	local top = A.streamTop
	local tl = K.glass(b, { gap = 4, pad = 10 })
	if not top then
		K.small(tl, "Chargement…")
		if not A.streamLoading then
			A.streamLoading = true
			task.defer(function()
				A.call("charts", { tab = "str" }, function(res)
					A.streamLoading = false
					if not res.chart then
						A.streamTop = { rows = {} }
					end
				end)
			end)
		end
	else
		for i, r in top.rows do
			if i > 25 then
				break
			end
			K.row(tl, {
				bgT = r.me and 0.85 or 1, bg = C.mint,
				left = function(row)
					K.text(row, tostring(r.p), { size = 15, w = "heavy", color = C.mute, ax = K.CENTER, sz = UDim2.new(0, 22, 0, 0) })
					K.cover(row, r.t, 40, { D = D, radius = 6 })
				end,
				lw = 22 + 12 + 40, rw = 110,
				text = "<b>" .. K.esc(r.t) .. "</b>\n" .. K.span(K.esc(r.a), T.HEX.mute, 13),
				right = function(row)
					K.text(row, r.r, { size = 12, w = "bold", color = C.mute, ax = K.RIGHT, sz = UDim2.new(0, 110, 0, 0) })
				end,
			})
		end
	end
end

---------------------------------------------------------------- Critiques
local function scoreColor(sc)
	return sc >= 8 and C.mint or sc >= 6.5 and C.gold or sc >= 5 and hex("FB923C") or C.red
end

local function critics(A)
	local D, S = A.D, A.state
	appBar(A, "Critiques", { seq = T.GOLDSEQ })
	local b = body(A, 12)
	local rev = {}
	local sum = 0
	for i = #S.songs, 1, -1 do
		local s = S.songs[i]
		if s.cr then
			table.insert(rev, s)
			sum += s.cr.sc
		end
	end
	local head = K.glass(b, { gap = 4, pad = 20 })
	K.label(head, "Note moyenne de la presse", C.gold)
	if #rev > 0 then
		local avg = sum / #rev
		local r = K.box(head, UDim2.new(1, 0, 0, 60))
		K.hlist(r, 10, Enum.VerticalAlignment.Bottom)
		K.gradText(r, scoreText(avg), 56, T.GOLDSEQ, { sz = UDim2.new(0, 110, 1, 0), auto = K.NONE })
		K.text(r, "/ 10 · " .. #rev .. " critique" .. (#rev > 1 and "s" or ""), { size = 16, w = "bold", color = C.mute, sz = UDim2.new(0, 200, 0, 30), auto = K.NONE })
	else
		K.small(head, "Aucune critique pour l'instant : la presse note chaque titre à sa sortie.")
	end
	for _, s in rev do
		local card = K.glass(b, { gap = 8, pad = 16 })
		local r = K.box(card, UDim2.new(1, 0, 0, 64))
		K.hlist(r, 14)
		local ring = new("Frame", { Parent = r, Size = UDim2.new(0, 64, 0, 64), BackgroundColor3 = scoreColor(s.cr.sc), BackgroundTransparency = 0.8 })
		K.round(ring)
		K.stroke(ring, scoreColor(s.cr.sc), 3, 0)
		K.text(ring, scoreText(s.cr.sc), { size = 22, w = "heavy", ax = K.CENTER, sz = UDim2.fromScale(1, 1), auto = K.NONE, color = scoreColor(s.cr.sc) })
		local col = K.box(r, UDim2.new(1, -78, 1, 0))
		K.vlist(col, 2).VerticalAlignment = Enum.VerticalAlignment.Center
		K.text(col, s.t, { size = 18, w = "heavy", wrap = false })
		K.text(col, s.cr.o .. " · sem. " .. (s.rel or "?"), { size = 13, w = "bold", color = C.mute, wrap = false })
		K.text(card, "« " .. s.cr.q .. " »", { size = 16, w = "med", color = hex("E5E7EB") })
	end
end

---------------------------------------------------------------- Discographie (certifications)
local function nextCert(D, units, album)
	local k = album and 0.1 or 1
	local steps = { { D.CERT_GOLD * k, "Or" }, { D.CERT_PLAT * k, "Platine" }, { D.CERT_DIA * k, "Diamant" } }
	for _, st in steps do
		if units < st[1] then
			return st[1], st[2]
		end
	end
	local n = math.floor(units / (D.CERT_DIA * k)) + 1
	return n * D.CERT_DIA * k, n .. "× Diamant"
end

local function disco(A)
	local D, S = A.D, A.state
	appBar(A, "Discographie", { seq = ColorSequence.new(C.plat, hex("94A3B8")) })
	local b = body(A, 12)
	local counts = { gold = 0, plat = 0, dia = 0 }
	for _, s in S.songs do
		local k = certKind(s.cert)
		if k then
			counts[k] += 1
		end
	end
	for _, a in S.albums do
		local k = certKind(a.cert)
		if k then
			counts[k] += 1
		end
	end
	local g = K.grid(b, 3, 96, 10)
	for _, x in { { "gold", "Or", "💿", T.GOLDSEQ }, { "plat", "Platine", "💿", ColorSequence.new(C.white, hex("94A3B8")) }, { "dia", "Diamant", "💎", ColorSequence.new(C.dia, hex("2563EB")) } } do
		local f = K.glass(g, { sz = UDim2.fromScale(1, 1), gap = 0, pad = 10, radius = 20 })
		f:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Center
		K.text(f, x[3], { size = 24, ax = K.CENTER })
		K.gradText(f, tostring(counts[x[1]]), 28, x[4], { ax = K.CENTER })
		K.text(f, K.upper(x[2]), { size = 11, w = "heavy", color = C.mute, ax = K.CENTER })
	end
	K.segmented(b, { { "singles", "Singles" }, { "albums", "Albums & EP" } }, A.discTab, function(k)
		A.discTab = k
		A.render(true)
	end)
	local list = K.glass(b, { gap = 10, pad = 12 })
	local items = {}
	if A.discTab == "singles" then
		for _, s in S.songs do
			if s.out then
				table.insert(items, { t = s.t, tot = s.tot, cert = s.cert, sub = (s.single and "Single" or "Titre d'album") .. " · pic " .. (s.pp and ("n°" .. s.pp) or "—"), album = false })
			end
		end
	else
		for _, a in S.albums do
			table.insert(items, { t = a.t, tot = a.tot, cert = a.cert, sub = a.ty .. " · " .. a.n .. " titres · pic " .. (a.pp and ("n°" .. a.pp) or "—"), album = true })
		end
	end
	table.sort(items, function(x, y)
		return x.tot > y.tot
	end)
	if #items == 0 then
		K.small(list, "Rien ici pour l'instant.")
	end
	for i, it in items do
		if i > 1 then
			K.line(list)
		end
		local r = K.box(list, UDim2.new(1, 0, 0, 56))
		K.hlist(r, 12)
		K.cover(r, it.t, 56, { D = D })
		local col = K.box(r, UDim2.new(1, -68, 1, 0))
		K.vlist(col, 3)
		local tr = K.box(col, UDim2.new(1, 0, 0, 22))
		K.text(tr, it.t, { size = 16, w = "heavy", wrap = false, sz = UDim2.new(1, -130, 1, 0), auto = K.NONE })
		if it.cert then
			local bd = K.certBadge(tr, it.cert, certKind(it.cert))
			bd.AnchorPoint, bd.Position = Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, 0)
		end
		K.text(col, it.sub .. " · " .. D.fmt(it.tot) .. (it.album and " ventes" or " streams"), { size = 12, color = C.mute, wrap = false })
		local goal, name = nextCert(D, it.tot, it.album)
		local bar = K.box(col, UDim2.new(1, 0, 0, 12))
		K.progress(bar, it.tot / goal, { sz = UDim2.new(1, -120, 0, 6), seq = T.GOLDSEQ }).Position = UDim2.new(0, 0, 0.5, -3)
		local nx = K.text(bar, "→ " .. name, { size = 11, w = "heavy", color = C.gold, ax = K.RIGHT, sz = UDim2.new(0, 112, 1, 0), auto = K.NONE })
		nx.AnchorPoint, nx.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 0)
	end
end

---------------------------------------------------------------- Pulse (réseau social)
local function pulse(A)
	local D, S = A.D, A.state
	appBar(A, "Pulse", { seq = T.SIGNATURE })
	local b = body(A, 12)
	local me = K.glass(b, { gap = 8, pad = 16 })
	local r = K.box(me, UDim2.new(1, 0, 0, 56))
	K.hlist(r, 12)
	K.avatar(r, A.player.UserId, 56)
	K.text(r, "<b>" .. K.esc(S.artist) .. "</b> " .. K.span("✔", T.HEX.dia) .. "\n" .. K.span(D.fmt(S.fans) .. " abonnés · " .. #S.feed .. " posts récents", T.HEX.mute, 13), { rich = true, size = 18, sz = UDim2.new(1, -68, 0, 0) })
	if #S.feed == 0 then
		K.small(b, "Le fil se remplit quand tu sors des sons et que le Bloxboard bouge.")
	end
	for _, p in S.feed do
		local card = K.glass(b, { gap = 8, pad = 14, transp = p.me and 0.9 or 0.94 })
		local h = K.box(card, UDim2.new(1, 0, 0, 40))
		K.hlist(h, 10)
		K.initial(h, p.n, 40)
		K.text(h, "<b>" .. K.esc(p.n) .. "</b>" .. (p.v and (" " .. K.span("✔", T.HEX.dia)) or "") .. "\n" .. K.span(K.esc(p.u) .. " · sem. " .. D.woy(p.w), T.HEX.mute, 12), { rich = true, size = 15, sz = UDim2.new(1, -50, 0, 0) })
		K.text(card, p.t, { size = 16 })
		local f = K.box(card, UDim2.new(1, 0, 0, 20))
		K.hlist(f, 18)
		K.text(f, "❤️ " .. D.fmt(p.l), { size = 13, w = "bold", color = C.mute, sz = UDim2.new(0, 90, 1, 0), auto = K.NONE })
		K.text(f, "🔁 " .. D.fmt(p.l / 7), { size = 13, w = "bold", color = C.mute, sz = UDim2.new(0, 90, 1, 0), auto = K.NONE })
		K.text(f, "💬 " .. D.fmt(p.l / 23), { size = 13, w = "bold", color = C.mute, sz = UDim2.new(0, 90, 1, 0), auto = K.NONE })
	end
end

function Ap.render(A)
	if A.app == "bloxboard" then
		bloxboard(A)
	elseif A.app == "wavely" then
		wavely(A)
	elseif A.app == "critics" then
		critics(A)
	elseif A.app == "disco" then
		disco(A)
	elseif A.app == "pulse" then
		pulse(A)
	else
		A.app = nil
		home(A)
	end
end

return Ap
