-- Platine : écrans de transition (accueil, chargement de semaine, récap, cérémonie des Awards).
local T = require(script.Parent:WaitForChild("Theme"))
local K = require(script.Parent:WaitForChild("Kit"))
local C, new = T.C, K.new

local O = {}

-- Compteur animé (0 → valeur) sur un TextLabel
local function countUp(label, target, fmt, dur)
	dur = dur or 1.1
	task.spawn(function()
		local t0 = os.clock()
		while label.Parent do
			local k = math.min(1, (os.clock() - t0) / dur)
			local e = 1 - (1 - k) ^ 3
			label.Text = fmt(target * e)
			if k >= 1 then
				break
			end
			task.wait()
		end
	end)
end

local function signed(D, v, f)
	return (v >= 0 and "+" or "−") .. f(math.abs(v))
end

---------------------------------------------------------------- écran d'accueil
function O.splash(A)
	local col, close, layer = A.screen({ z = 300, transp = 0 })
	A.splashOpen = true
	layer.BackgroundColor3 = C.bg0
	local mid = K.box(col, UDim2.new(1, -40, 0, 0))
	mid.AnchorPoint, mid.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	K.vlist(mid, 18, Enum.HorizontalAlignment.Center)
	local vr = K.vinyl(mid, 200, T.SIGNATURE, C.pink)
	local vsc = new("UIScale", { Parent = vr, Scale = 0.6 })
	T.tween(vsc, 0.9, { Scale = 1 }, Enum.EasingStyle.Back)
	local logo = K.gradText(mid, "PLATINE", 64, T.SIGNATURE, { ax = K.CENTER })
	logo.TextTransparency = 1
	T.tween(logo, 0.8, { TextTransparency = 0 })
	local tag = K.text(mid, "De la cabine au n°1 du Bloxboard.", { size = 18, w = "bold", color = C.mute, ax = K.CENTER })
	tag.TextTransparency = 1
	task.delay(0.3, function()
		T.tween(tag, 0.8, { TextTransparency = 0 })
	end)
	local done = false
	local function go()
		if done then
			return
		end
		done = true
		A.splashOpen = false
		close()
	end
	local b = K.button(mid, "Jouer", { style = "primary", sz = UDim2.new(0, 240, 0, 58), size = 20, icon = "▶" }, go)
	b.Visible = false
	task.delay(0.9, function()
		b.Visible = true
	end)
	K.text(mid, "Ta progression est sauvegardée automatiquement.", { size = 13, color = C.dim, ax = K.CENTER })
end

---------------------------------------------------------------- chargement de la semaine
local STEPS = {
	{ "📈", "Mise à jour du Bloxboard" },
	{ "🎧", "Calcul des streams" },
	{ "💶", "Encaissement des revenus" },
	{ "💬", "Réactions des fans" },
}
local TIPS = {
	"Un single qui démarre fort garde souvent sa place plusieurs semaines.",
	"Les critiques au-dessus de 8/10 boostent ta hype à la sortie.",
	"Un album compte les ventes et les streams de tous ses titres.",
	"Les titres explicites streament un peu mieux, mais passent moins à la radio.",
	"Une tournée rapporte gros quand tu as des fans dans la région.",
	"Les featurings avec des stars attirent de nouveaux publics.",
	"Le bilan de fin d'année (semaine 52) décide des Platine Awards.",
}

function O.weekLoading(A)
	local col, close = A.screen({ z = 250, transp = 0.08 })
	local mid = K.box(col, UDim2.new(1, -48, 0, 0))
	mid.AnchorPoint, mid.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	K.vlist(mid, 14, Enum.HorizontalAlignment.Center)
	K.vinyl(mid, 120, T.SIGNATURE, C.violet)
	local S = A.state
	local nextW = S and (S.week) or 1
	K.text(mid, K.upper("Semaine " .. A.D.woy(nextW) .. " · An " .. A.D.year(nextW)), { size = 13, w = "heavy", color = C.pink, ax = K.CENTER })
	K.text(mid, "La semaine se joue…", { size = 28, w = "heavy", ax = K.CENTER })
	local _, fill = K.progress(mid, 0, { h = 10, instant = true })
	local list = K.glass(mid, { gap = 10, pad = 16 })
	local marks = {}
	for i, st in STEPS do
		local r = K.box(list, UDim2.new(1, 0, 0, 26))
		K.hlist(r, 10)
		local m = K.text(r, "○", { size = 18, w = "heavy", color = C.dim, ax = K.CENTER, sz = UDim2.new(0, 24, 1, 0), auto = K.NONE })
		local l = K.text(r, st[1] .. "  " .. st[2], { size = 16, w = "bold", color = C.dim, sz = UDim2.new(1, -34, 1, 0), auto = K.NONE })
		marks[i] = { m, l }
	end
	K.text(mid, "💡 " .. TIPS[math.random(#TIPS)], { size = 14, color = C.mute, ax = K.CENTER })

	local alive, server = true, false
	local step = 0
	local function tick(i)
		local mk = marks[i]
		if mk then
			mk[1].Text, mk[1].TextColor3, mk[2].TextColor3 = "✓", C.mint, C.ink
		end
	end
	task.spawn(function()
		-- les trois premières étapes avancent seules, la dernière attend le serveur
		for i = 1, 3 do
			task.wait(0.55)
			if not alive then
				return
			end
			step = i
			tick(i)
			T.tween(fill, 0.4, { Size = UDim2.new(i / 4 * 0.92, 0, 1, 0) })
			if marks[i + 1] then
				marks[i + 1][1].Text, marks[i + 1][1].TextColor3 = "●", C.pink
			end
		end
	end)
	if marks[1] then
		marks[1][1].Text, marks[1][1].TextColor3 = "●", C.pink
	end
	return {
		finish = function(cb)
			task.spawn(function()
				while alive and step < 3 do
					task.wait(0.05)
				end
				tick(4)
				T.tween(fill, 0.3, { Size = UDim2.new(1, 0, 1, 0) })
				task.wait(0.4)
				alive = false
				close()
				if cb then
					cb()
				end
			end)
		end,
		cancel = function()
			alive = false
			close(true)
		end,
	}
end

---------------------------------------------------------------- récap de la semaine
function O.recap(A, onClose)
	local D, S = A.D, A.state
	local L = S and S.last
	if not L then
		if onClose then
			onClose()
		end
		return
	end
	local p, close0 = A.modal({ center = true })
	A.recapOpen = true
	local function close()
		A.recapOpen = false
		close0()
	end
	K.label(p, "Récap · semaine " .. D.woy(L.week) .. " · an " .. D.year(L.week), C.pink)
	K.gradText(p, "Ta semaine", 34, T.SIGNATURE, { ax = K.CENTER })
	local g = K.grid(p, 3, 86, 10)
	local tiles = {
		{ "🎧", "Streams", L.streams, function(v)
			return D.fmt(v)
		end, C.mint },
		{ "💶", "Argent", L.money, function(v)
			return signed(D, v, D.eur)
		end, L.money >= 0 and C.gold or C.red },
		{ "👥", "Fans", L.fans, function(v)
			return signed(D, v, D.fmt)
		end, L.fans >= 0 and C.pink or C.red },
	}
	for _, t in tiles do
		local f = K.glass(g, { sz = UDim2.fromScale(1, 1), pad = 10, gap = 2, radius = 18 })
		f:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Center
		K.text(f, t[1] .. " " .. K.upper(t[2]), { size = 11, w = "heavy", color = C.mute, ax = K.CENTER, wrap = false })
		local v = K.text(f, "0", { size = 20, w = "heavy", color = t[5], ax = K.CENTER, wrap = false })
		countUp(v, t[3], t[4])
	end

	if #L.moves > 0 then
		local box = K.glass(p, { gap = 8, pad = 14 })
		K.label(box, "📈 Tes titres au Top 100")
		for _, m in L.moves do
			local mv, col
			if not m.prev then
				mv, col = "NEW", C.coral
			elseif m.prev > m.pos then
				mv, col = "▲" .. (m.prev - m.pos), C.mint
			elseif m.prev < m.pos then
				mv, col = "▼" .. (m.pos - m.prev), C.red
			else
				mv, col = "=", C.mute
			end
			K.row(box, {
				left = function(r)
					K.cover(r, m.t, 40, { D = D, radius = 8 })
				end,
				lw = 40, rw = 90,
				text = "<b>" .. K.esc(m.t) .. "</b>",
				right = function(r)
					K.text(r, "n°" .. m.pos .. "  " .. K.span(mv, "#" .. col:ToHex(), 13), { rich = true, size = 17, w = "heavy", ax = K.RIGHT, sz = UDim2.new(0, 90, 0, 0) })
				end,
			})
		end
	end
	if #L.certs > 0 then
		local box = K.glass(p, { gap = 6, pad = 14, tint = C.gold, transp = 0.88 })
		K.label(box, "🏅 Nouvelles certifications", C.gold)
		for i, c in L.certs do
			if i > 4 then
				K.text(box, string.format("… et %d autre%s", #L.certs - 4, #L.certs > 5 and "s" or ""), { size = 14, color = C.mute })
				break
			end
			K.text(box, c, { size = 15, w = "bold" })
		end
	end
	local news = {}
	for _, n in S.news do
		if n.w == L.week and #news < 3 then
			table.insert(news, n.t)
		end
	end
	if #news > 0 then
		local box = K.glass(p, { gap = 6, pad = 14 })
		K.label(box, "📰 À la une du Bloxboard")
		for _, t in news do
			K.text(box, "• " .. t, { size = 14, color = C.mute })
		end
	end
	K.button(p, "Continuer", { style = "primary" }, function()
		close()
		if onClose then
			onClose()
		end
	end)
	K.button(p, "Voir le Bloxboard", { style = "ghost" }, function()
		close()
		A.view, A.app, A.chTab = "Phone", "bloxboard", "hot"
		A.chart = nil
		A.render(false)
		if onClose then
			onClose()
		end
	end)
end

---------------------------------------------------------------- Platine Awards
function O.ceremony(A)
	local D, S = A.D, A.state
	local cer = S and S.cer
	if not cer then
		return
	end
	A.cerOpen = true
	local col, close = A.screen({ z = 260, transp = 0.02 })
	local sf = new("ScrollingFrame", {
		Parent = col, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = K.AUTO_Y, ScrollBarThickness = 0, ZIndex = col.ZIndex,
	})
	K.pad(sf, 40, 18, 40, 18)
	K.vlist(sf, 14, Enum.HorizontalAlignment.Center)
	K.text(sf, "🏆", { size = 64, ax = K.CENTER })
	K.gradText(sf, "PLATINE AWARDS", 40, T.GOLDSEQ, { ax = K.CENTER })
	K.text(sf, "Cérémonie de l'an " .. cer.y, { size = 16, w = "bold", color = C.mute, ax = K.CENTER })
	local cards = {}
	for _, c in cer.cats do
		local card = K.glass(sf, { gap = 8, pad = 16 })
		K.label(card, c.n, C.gold)
		for i, nm in c.noms do
			local win = i == c.win
			local r = K.row(card, {
				bgT = nm.me and 0.88 or 1, bg = C.pink,
				left = function(row)
					K.initial(row, nm.t, 34)
				end,
				lw = 34, rw = 40,
				text = (nm.me and "<b>" or "") .. K.esc(nm.t) .. (nm.me and "</b>" or "") .. (nm.a ~= "" and ("\n" .. K.span(K.esc(nm.a), T.HEX.mute, 12)) or ""),
				right = function(row)
					local w = K.text(row, win and "🏆" or "", { size = 22, ax = K.CENTER, sz = UDim2.new(0, 40, 0, 0) })
					w.TextTransparency = 1
					table.insert(cards, w)
				end,
			})
			if win then
				table.insert(cards, r)
			end
		end
	end
	-- dévoilement progressif des trophées
	task.spawn(function()
		task.wait(0.6)
		for _, x in cards do
			if x:IsA("TextLabel") and x.Text ~= "" then
				T.tween(x, 0.4, { TextTransparency = 0 })
				task.wait(0.35)
			end
		end
	end)
	local msg = cer.won > 0 and string.format("Tu repars avec %d trophée%s ! Ta hype explose.", cer.won, cer.won > 1 and "s" or "") or "Pas de trophée cette année… L'an prochain sera le bon."
	K.text(sf, msg, { size = 18, w = "heavy", ax = K.CENTER, color = cer.won > 0 and C.gold or C.mute })
	K.button(sf, "Continuer", { style = cer.won > 0 and "gold" or "primary", sz = UDim2.new(1, 0, 0, 54) }, function()
		close()
		A.cerOpen = false
		A.state.cer = nil
		A.call("cerSeen")
	end)
end

---------------------------------------------------------------- multijoueur
-- Invitation reçue d'un autre joueur du serveur (featuring ou battle)
function O.invite(A, m)
	local D = A.D
	local battle = m.kind == "battle"
	local p, close = A.modal({ center = true, seq = battle and ColorSequence.new(C.coral, C.red) or T.MINTSEQ })
	K.avatar(p, m.from, 84)
	K.label(p, battle and "⚔️ Défi de battle" or "🤝 Invitation de featuring", battle and C.red or C.mint).TextXAlignment = K.CENTER
	K.text(p, K.esc(m.artist), { size = 26, w = "heavy", ax = K.CENTER })
	K.small(p, (m.genre or "") .. " · " .. D.fmt(m.fans or 0) .. " fans").TextXAlignment = K.CENTER
	K.text(p, battle and "te défie sur la scène ! Coût : 20 d'énergie. Le gagnant repart avec des fans et de la hype."
		or "veut faire un son avec toi. Vous pourrez chacun inviter l'autre sur un titre, gratuitement.", { size = 15, color = C.mute, ax = K.CENTER })
	local r = K.box(p, UDim2.new(1, 0, 0, 50))
	K.hlist(r, 10, nil, Enum.HorizontalAlignment.Center)
	local answered = false
	local function answer(ok)
		if answered then
			return
		end
		answered = true
		close()
		A.call("answer", { from = m.from, ok = ok }, function(res)
			if res.battle then
				O.battle(A, res.battle)
			end
		end)
	end
	K.button(r, "Refuser", { sz = UDim2.new(0.5, -5, 1, 0) }, function()
		answer(false)
	end)
	K.button(r, battle and "Accepter ⚔️" or "Accepter 🤝", { style = battle and "danger" or "mint", sz = UDim2.new(0.5, -5, 1, 0), size = 16 }, function()
		answer(true)
	end)
	task.delay(85, function()
		if not answered then
			answered = true
			close()
		end
	end)
end

-- Résultat d'une battle : jauges de puissance qui se remplissent, puis le vainqueur
function O.battle(A, r)
	local D = A.D
	local me = A.player.UserId
	local col, close = A.screen({ z = 270, transp = 0.03 })
	local mid = K.box(col, UDim2.new(1, -40, 0, 0))
	mid.AnchorPoint, mid.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	K.vlist(mid, 16, Enum.HorizontalAlignment.Center)
	K.gradText(mid, "⚔️ BATTLE", 44, ColorSequence.new(C.coral, C.red), { ax = K.CENTER })
	K.text(mid, "Sur la scène du QG", { size = 15, w = "bold", color = C.mute, ax = K.CENTER })
	local duel = K.box(mid, UDim2.new(1, 0, 0, 250))
	local mx = math.max(1, r.a.power, r.b.power)
	local crowns = {}
	for i, side in { r.a, r.b } do
		local c = K.glass(duel, { sz = UDim2.new(0.5, -8, 1, 0), gap = 8, pad = 14, radius = 24 })
		c.Position = UDim2.new(i == 1 and 0 or 0.5, i == 1 and 0 or 8, 0, 0)
		c:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Center
		local crown = K.text(c, "👑", { size = 30, ax = K.CENTER })
		crown.TextTransparency = 1
		crowns[side.id] = crown
		K.avatar(c, side.id, 64, side.id == me)
		K.text(c, K.esc(side.artist) .. (side.id == me and "\n" .. K.span("(toi)", T.HEX.mute, 12) or ""), { rich = true, size = 16, w = "heavy", ax = K.CENTER })
		local _, fill = K.progress(c, 0, { h = 12, instant = true, seq = i == 1 and T.SIGNATURE or ColorSequence.new(C.coral, C.red) })
		local v = K.text(c, "0", { size = 24, w = "heavy", ax = K.CENTER })
		task.delay(0.4, function()
			T.tween(fill, 1.4, { Size = UDim2.new(side.power / mx, 0, 1, 0) })
		end)
		countUp(v, side.power, function(x)
			return tostring(math.round(x))
		end, 1.8)
	end
	local res = K.text(mid, "", { size = 22, w = "heavy", ax = K.CENTER })
	local btn = K.button(mid, "Continuer", { style = "primary", sz = UDim2.new(0, 240, 0, 54) }, function()
		close()
	end)
	btn.Visible = false
	task.delay(2.2, function()
		local crown = crowns[r.win]
		if crown then
			T.tween(crown, 0.4, { TextTransparency = 0 })
		end
		local mine = (r.a.id == me) and r.a or r.b
		local won = r.win == me
		res.Text = (won and "🏆 Victoire ! " or "Défaite… ") .. "+" .. D.fmt(mine.gain or 0) .. " fans"
		res.TextColor3 = won and C.gold or C.mute
		btn.Visible = true
	end)
end

return O
