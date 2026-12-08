-- Platine : écrans Création, Carrière, Business et Joueurs.
local T = require(script.Parent:WaitForChild("Theme"))
local K = require(script.Parent:WaitForChild("Kit"))
local C, new = T.C, K.new

local P = {}

local function fmtDelta(n, money, D)
	if not n then
		return ""
	end
	local s = money and D.eur(math.abs(n)) or D.fmt(math.abs(n))
	if n >= 0 then
		return K.span("▲ +" .. s, T.HEX.mint)
	end
	return K.span("▼ -" .. s, T.HEX.coral)
end

---------------------------------------------------------------- création d'artiste
function P.Make(A)
	local D, page, mk = A.D, A.page, A.mk
	local hero = K.box(page, UDim2.new(1, 0, 0, 250))
	local v = K.vinyl(hero, 170, T.SIGNATURE, C.violet)
	v.AnchorPoint, v.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 34)
	local tag = K.gradText(page, "Deviens une star,\nune semaine à la fois.", 32, T.SIGNATURE, { ax = K.CENTER })
	tag.LineHeight = 1
	K.text(page, "Enregistre, sors des singles et des albums, signe en label, remplis des stades et grimpe au Bloxboard.", { color = C.mute, ax = K.CENTER })

	local card = K.glass(page, { gap = 12, pad = 18 })
	K.title(card, "Crée ton artiste", 22)
	K.label(card, "Nom d'artiste")
	K.input(card, mk.name, "ex. Nova Kid", 24, function(t)
		mk.name = t
	end)
	K.label(card, "Ton style")
	K.chips(card, D.GENRES, mk.g, function(g)
		mk.g = g
		A.render(true)
	end, nil, function(g)
		return D.GENRE_ICON[g]
	end)
	K.label(card, "Tu viens de")
	K.chips(card, D.RK, mk.h, function(h)
		mk.h = h
		A.render(true)
	end, function(k)
		return D.RN[k]
	end)
	K.small(card, "Ton nom d'artiste sera visible par les autres joueurs dans le classement.", C.dim)
	K.button(card, "Lancer ma carrière  ✨", { style = "primary", disabled = A.pending }, function()
		local n = (mk.name:gsub("^%s+", ""):gsub("%s+$", ""))
		if (utf8.len(n) or 0) < 2 then
			A.toast("Choisis un nom d'artiste (2 lettres minimum).")
			return
		end
		A.pending = true
		A.call("create", { name = n, genre = mk.g, home = mk.h }, function(res)
			A.pending = false
			if res.hasGame and A.state then
				A.draft.g = A.state.genre
				A.draft.t = A.randomTitle()
				A.tourDraft.r = A.state.home
			end
		end)
	end)
end

---------------------------------------------------------------- Carrière
-- Carte « Rivalité » : toi contre ton rival au Top Artistes, diss en attente, dernier clash
local function rivalCard(A, page)
	local D, S = A.D, A.state
	local R = S.rival
	if not R then
		if (S.rivals or 0) > 0 then
			local c = K.glass(page, { gap = 4, pad = 14 })
			K.text(c, "🥊 " .. S.rivals .. " rivalité" .. (S.rivals > 1 and "s" or "") .. " gagnée" .. (S.rivals > 1 and "s" or ""), { size = 16, w = "heavy" })
			K.small(c, "Un nouveau rival va bientôt se manifester…")
		end
		return
	end
	local card = K.glass(page, { gap = 12, pad = 16 })
	local st = card:FindFirstChildOfClass("UIStroke")
	st.Thickness, st.Transparency = 1.5, 0.2
	st:FindFirstChildOfClass("UIGradient"):Destroy()
	K.grad(st, ColorSequence.new(C.coral, C.red), 0)
	K.header(card, "🥊 Rivalité")
	local duel = K.box(card, UDim2.new(1, 0, 0, 96))
	local function side(x, anchor, avatarFn, name, pos)
		local col = K.box(duel, UDim2.new(0.4, 0, 1, 0), { AnchorPoint = Vector2.new(anchor, 0), Position = UDim2.fromScale(x, 0) })
		K.vlist(col, 4, Enum.HorizontalAlignment.Center)
		avatarFn(col)
		K.text(col, name, { size = 15, w = "heavy", ax = K.CENTER, wrap = false })
		K.text(col, pos and ("#" .. pos .. " Top Artistes") or "Hors classement", { size = 12, w = "bold", color = C.mute, ax = K.CENTER, wrap = false })
	end
	side(0, 0, function(col)
		K.avatar(col, A.player.UserId, 52)
	end, S.artist, R.mypos)
	side(1, 1, function(col)
		local i = K.initial(col, R.n, 52)
		K.stroke(i, C.red, 2, 0)
	end, R.n, R.pos)
	local vs = K.gradText(duel, "VS", 30, ColorSequence.new(C.coral, C.red), { ax = K.CENTER, sz = UDim2.new(0.2, 0, 0, 52), auto = K.NONE })
	vs.Position = UDim2.fromScale(0.4, 0)
	-- score
	local tot = math.max(1, R.me + R.them)
	local sc = K.box(card, UDim2.new(1, 0, 0, 18))
	K.text(sc, tostring(R.me), { size = 15, w = "heavy", color = C.mint, sz = UDim2.new(0, 40, 1, 0), auto = K.NONE })
	local bar = K.progress(sc, R.me / tot, { sz = UDim2.new(1, -90, 0, 8), seq = T.MINTSEQ, track = C.red, trackT = 0.4 })
	bar.Position = UDim2.new(0, 45, 0.5, -4)
	local th = K.text(sc, tostring(R.them), { size = 15, w = "heavy", color = C.red, ax = K.RIGHT, sz = UDim2.new(0, 40, 1, 0), auto = K.NONE })
	th.AnchorPoint, th.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
	local streak = R.streak or 0
	K.small(card, streak > 0 and string.format("Tu es devant depuis %d semaine%s. Encore %d pour remporter la rivalité.", streak, streak > 1 and "s" or "", math.max(0, 8 - streak))
		or streak < 0 and string.format("%s te devance depuis %d semaine%s. Sors du lourd !", R.n, -streak, streak < -1 and "s" or "")
		or "Chaque semaine, celui qui est devant au Top Artistes marque un point.")
	if R.beef then
		local b = K.glass(card, { gap = 8, pad = 12, tint = C.red, transp = 0.82, radius = 16 })
		K.text(b, string.format("🔥 %s t'a clashé avec « %s » !", R.n, R.beef.t), { size = 15, w = "heavy" })
		K.small(b, string.format("Réponds avec un diss track avant %d semaine%s, sinon ta hype va chuter.", R.beef.left, R.beef.left > 1 and "s" or ""), C.ink)
		K.button(b, "Répondre avec un diss track", { style = "danger", icon = "🥊", sz = UDim2.new(1, 0, 0, 44) }, function()
			A.draft.diss = true
			A.wizard()
		end)
	elseif R.last then
		K.small(card, (R.last.win and "✅ Dernier clash gagné avec « " or (R.last.why == "silence" and "❌ Tu n'as pas répondu à « " or "❌ Dernier clash perdu avec « ")) .. R.last.t .. " »")
	end
	if not R.beef then
		K.button(card, "Lancer un diss track", { style = "glass", icon = "🥊", sz = UDim2.new(1, 0, 0, 44) }, function()
			A.draft.diss = true
			A.wizard()
		end)
	end
end

function P.Home(A)
	local D, S, page = A.D, A.state, A.page
	local L = S.last

	-- Profil
	local prof = K.glass(page, { gap = 14, pad = 18 })
	local top = K.box(prof, UDim2.new(1, 0, 0, 84))
	K.avatar(top, A.player.UserId, 84)
	local info = K.box(top, UDim2.new(1, -184, 1, 0), { Position = UDim2.new(0, 98, 0, 0) })
	K.vlist(info, 6).VerticalAlignment = Enum.VerticalAlignment.Center
	K.text(info, S.artist, { size = 26, w = "heavy", wrap = false })
	local tags = K.box(info, UDim2.new(1, 0, 0, 22))
	K.hlist(tags, 6)
	K.badge(tags, (D.GENRE_ICON[S.genre] or "") .. " " .. S.genre, C.pink, { h = 22, size = 12 })
	K.badge(tags, "📍 " .. D.RN[S.home], C.dia, { h = 22, size = 12 })
	if S.label then
		K.badge(tags, "🏷️ " .. S.label.n, C.gold, { h = 22, size = 12 })
	end
	local rank = K.glass(top, { sz = UDim2.new(0, 76, 0, 76), pad = 6, gap = 0, radius = 20 })
	rank.AnchorPoint, rank.Position = Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, 0)
	rank:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Center
	rank:FindFirstChildOfClass("UIListLayout").VerticalAlignment = Enum.VerticalAlignment.Center
	K.gradText(rank, S.artRank and S.artRank <= 100 and ("#" .. S.artRank) or "—", 24, T.SIGNATURE, { ax = K.CENTER })
	K.text(rank, "TOP ARTISTES", { size = 9, w = "heavy", color = C.mute, ax = K.CENTER })

	local en = K.box(prof, UDim2.new(1, 0, 0, 18))
	K.text(en, "⚡ Énergie", { size = 13, w = "bold", color = C.mute, sz = UDim2.new(0, 90, 1, 0), auto = K.NONE })
	local ebar = K.progress(en, S.energy / 100, { sz = UDim2.new(1, -140, 0, 8), seq = T.MINTSEQ })
	ebar.Position = UDim2.new(0, 92, 0.5, -4)
	local ev = K.text(en, math.round(S.energy) .. "%", { size = 13, w = "heavy", ax = K.RIGHT, sz = UDim2.new(0, 44, 1, 0), auto = K.NONE })
	ev.AnchorPoint, ev.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 0)

	-- Chiffres clés
	local g = K.grid(page, 2, 96, 12)
	K.stat(g, "Argent", D.eur(S.money), { icon = "💰", sub = L and (fmtDelta(L.money, true, D) .. " cette sem.") or " ", color = C.mint })
	K.stat(g, "Fans", D.fmt(S.fans), { icon = "👥", sub = L and (fmtDelta(L.fans, false, D) .. " cette sem.") or " " })
	K.stat(g, "Auditeurs mensuels", D.fmt(S.ml), { icon = "🎧", sub = "sur Wavely" })
	K.stat(g, "Hype", math.round(S.hype) .. " / 100", { icon = "🔥", seq = T.SIGNATURE, sub = S.hype > 60 and "Tout le monde en parle" or (S.hype > 25 and "Ça bouge" or "Calme plat") })

	rivalCard(A, page)

	-- Actions rapides
	K.header(page, "Cette semaine")
	local c = D.costs(S.fans, S.skill)
	local acts = K.tag(K.box(page, UDim2.new(1, 0, 0, 112)), "actions")
	K.hlist(acts, 10)
	for _, a in {
		{ "gig", "🎤", "Concert", S.tour and "En tournée" or ("-" .. c.gig.e .. " ⚡") },
		{ "promo", "📣", "Promo", D.eur(c.promo.m) .. " · -" .. c.promo.e .. " ⚡" },
		{ "train", "🎹", "Bosser", D.eur(c.train.m) .. " · -" .. c.train.e .. " ⚡" },
	} do
		local k = a[1]
		local dis = S.energy < c[k].e or (k == "gig" and S.tour ~= nil)
		local b = new("TextButton", {
			Parent = acts, Size = UDim2.new(1 / 3, -7, 1, 0), BackgroundColor3 = C.white, BackgroundTransparency = dis and 0.97 or 0.93,
			AutoButtonColor = false, Text = "",
		})
		K.corner(b, 20)
		K.stroke(b, C.white, 1, 0.86)
		K.pad(b, 12)
		K.vlist(b, 2)
		K.text(b, a[2], { size = 28, transp = dis and 0.5 or 0 })
		K.text(b, a[3], { size = 16, w = "heavy", transp = dis and 0.5 or 0 })
		K.text(b, a[4], { size = 12, w = "bold", color = C.mute, wrap = false })
		K.press(b)
		b.Activated:Connect(function()
			if dis then
				A.toast(k == "gig" and S.tour and "Tu es déjà en tournée." or "Trop fatigué. Passe à la semaine suivante pour récupérer.")
				return
			end
			A.call("act", { k = k })
		end)
	end

	-- Dernière sortie
	local latest
	for i = #S.songs, 1, -1 do
		if S.songs[i].out then
			latest = S.songs[i]
			break
		end
	end
	local rc = K.glass(page, { gap = 12 })
	K.header(rc, "Dernière sortie", latest and "Discographie ›" or nil, function()
		A.view, A.app = "Phone", "disco"
		A.render(false)
	end)
	if latest then
		local r = K.box(rc, UDim2.new(1, 0, 0, 84))
		K.hlist(r, 14)
		K.cover(r, latest.t, 84, { D = D })
		local col = K.box(r, UDim2.new(1, -98, 1, 0))
		K.vlist(col, 4).VerticalAlignment = Enum.VerticalAlignment.Center
		K.text(col, latest.t .. (latest.ex and "  🅴" or ""), { size = 19, w = "heavy", wrap = false })
		K.text(col, (latest.single and "Single" or "Titre d'album") .. " · sem. " .. latest.rel .. " · qualité " .. latest.q, { size = 13, color = C.mute, wrap = false })
		local b = K.box(col, UDim2.new(1, 0, 0, 22))
		K.hlist(b, 6)
		if latest.lp then
			K.badge(b, "#" .. latest.lp .. " TOP 100", C.coral, { solid = true, h = 22 })
		else
			K.badge(b, "HORS CLASSEMENT", C.mute, { h = 22 })
		end
		K.certBadge(b, latest.cert, latest.cert and (latest.cert:find("Diamant") and "dia" or latest.cert:find("Platine") and "plat" or "gold"))
		if latest.cr then
			K.badge(b, "⭐ " .. string.format("%.1f", latest.cr.sc):gsub("%.", ","), C.gold, { h = 22 })
		end
		local g2 = K.grid(rc, 2, 64, 10)
		K.stat(g2, "Streams / sem.", D.fmt(latest.w), { size = 18 })
		K.stat(g2, "Total", D.fmt(latest.tot), { size = 18 })
	else
		K.small(rc, "Rien de sorti pour l'instant. Passe au studio enregistrer ton premier son.")
		K.button(rc, "Aller au studio  🎙️", { style = "glass" }, function()
			A.go("Studio")
		end)
	end

	-- Tendance
	if #S.hist > 1 then
		local tc = K.glass(page, { gap = 10 })
		K.header(tc, "Streams par semaine")
		K.text(tc, D.fmt(S.hist[#S.hist]) .. " " .. K.span("la semaine dernière", T.HEX.mute, 14), { rich = true, size = 24, w = "heavy" })
		K.bars(tc, S.hist, 80)
	end

	-- Journal
	local lc = K.glass(page, { gap = 8 })
	K.header(lc, L and ("Bilan · semaine " .. D.woy(L.week)) or "Journal")
	for i, m in S.log do
		if i > 1 then
			K.line(lc)
		end
		K.text(lc, m, { size = 15 })
	end

	-- Régions
	local rg = K.glass(page, { gap = 10 })
	K.header(rg, "Fans par région")
	local mr = 1
	for _, k in D.RK do
		mr = math.max(mr, S.fansR[k] or 0)
	end
	for _, k in D.RK do
		local r = K.box(rg, UDim2.new(1, 0, 0, 20))
		K.text(r, D.RN[k], { size = 14, w = "bold", sz = UDim2.new(0, 130, 1, 0), auto = K.NONE, wrap = false })
		local bar = K.progress(r, (S.fansR[k] or 0) / mr, { sz = UDim2.new(1, -210, 0, 8), seq = T.COOL })
		bar.Position = UDim2.new(0, 134, 0.5, -4)
		local v = K.text(r, D.fmt(S.fansR[k]), { size = 14, w = "heavy", ax = K.RIGHT, sz = UDim2.new(0, 70, 1, 0), auto = K.NONE })
		v.AnchorPoint, v.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 0)
	end

	-- Bouton flottant
	local cta
	cta = K.button(A.float, A.pending and "Simulation…" or ("SEMAINE SUIVANTE  ›"), {
		style = "primary", sz = UDim2.new(1, -24, 0, 58), size = 19, disabled = A.pending,
	}, function()
		A.nextWeek()
	end)
	K.tag(cta, "nextWeek")
	cta.AnchorPoint, cta.Position, cta.ZIndex = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -(12 + 66 + 12)), 6
	local gr = cta:FindFirstChildOfClass("UIGradient")
	if gr then
		gr.Offset = Vector2.new(-0.25, 0)
		local tw = game:GetService("TweenService"):Create(gr, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Offset = Vector2.new(0.25, 0) })
		tw:Play()
	end
end

---------------------------------------------------------------- Business
local BIZ_TABS = { { "label", "Label" }, { "tour", "Tournée" }, { "merch", "Merch" }, { "awards", "Trophées" } }
local VENUE_ICON = { "🍸", "🎭", "🏟️", "🌍" }
local MERCH_ICON = { tee = "👕", hood = "🧥", post = "🖼️" }

function P.Biz(A)
	local D, S, page = A.D, A.state, A.page
	K.title(page, "Business", 30)
	K.segmented(page, BIZ_TABS, A.bizTab, function(k)
		A.bizTab = k
		A.render(false)
	end)

	if A.bizTab == "label" then
		local L = S.label
		if L then
			local c = K.glass(page, { gap = 12, pad = 20 })
			K.label(c, "Sous contrat", C.gold)
			K.gradText(c, L.n, 28, T.GOLDSEQ)
			local g = K.grid(c, 3, 70, 8)
			K.stat(g, "Part label", math.round(L.cut * 100) .. " %", { size = 18 })
			K.stat(g, "Streams", "×" .. L.mult, { size = 18, color = C.mint })
			K.stat(g, "Fin", "Sem. " .. D.woy(L.fin), { size = 18 })
			local done = math.clamp(1 - (L.fin - S.week) / L.dur, 0, 1)
			K.small(c, string.format("Contrat accompli à %d %%", math.round(done * 100)))
			K.progress(c, done, { seq = T.GOLDSEQ })
			K.button(c, "Rompre le contrat · " .. D.eur(S.breakCost), { style = "danger" }, function()
				A.ask("Rompre le contrat ?", "Ça te coûte " .. D.eur(S.breakCost) .. ". Tu redeviens indépendant.", "Rompre", function()
					A.call("breakLabel")
				end)
			end)
		else
			local c = K.glass(page, { gap = 8, pad = 20 })
			K.label(c, "Statut")
			K.title(c, "Indépendant", 26)
			K.small(c, "Tu gardes 100 % de tes revenus, mais la radio te joue peu." .. (S.fans < 1500 and " Les labels commencent à appeler vers 1 500 fans." or ""))
		end
		if #S.offers > 0 then
			K.header(page, "Offres reçues")
		end
		for _, o in S.offers do
			local tier = o.tier == "major" and "MAJOR" or o.tier == "mid" and "LABEL MOYEN" or "INDÉ"
			local c = K.glass(page, { gap = 10 })
			local r = K.box(c, UDim2.new(1, 0, 0, 24))
			K.hlist(r, 8)
			K.badge(r, tier, o.tier == "major" and C.gold or o.tier == "mid" and C.violet or C.mint, { h = 22 })
			K.small(r, "expire sem. " .. D.woy(o.exp)).Size = UDim2.new(0, 160, 1, 0)
			K.title(c, o.n, 22)
			local g = K.grid(c, 3, 66, 8)
			K.stat(g, "Avance", D.eur(o.adv), { size = 17, color = C.mint })
			K.stat(g, "Part label", math.round(o.cut * 100) .. " %", { size = 17 })
			K.stat(g, "Durée", o.dur .. " sem.", { size = 17 })
			K.small(c, "Streams ×" .. o.mult .. ", beaucoup plus de radio et de la hype chaque semaine.")
			K.button(c, "Signer", { style = "primary", h = 48, disabled = S.label ~= nil, why = "Tu es déjà sous contrat." }, function()
				A.ask("Signer chez " .. o.n .. " ?", string.format("Tu touches %s tout de suite. Pendant %d semaines, le label garde %d %% de tes revenus.", D.eur(o.adv), o.dur, math.round(o.cut * 100)), "Signer", function()
					A.call("sign", { id = o.id })
				end)
			end)
		end
	elseif A.bizTab == "tour" then
		local Tr = S.tour
		if Tr then
			local c = K.glass(page, { gap = 12, pad = 20 })
			K.label(c, "En tournée", C.mint)
			K.title(c, Tr.v .. " · " .. D.RN[Tr.r], 26)
			local total = Tr.left
			for _, v in D.VENUES do
				if v.n == Tr.v then
					total = v.d
				end
			end
			K.small(c, string.format("%d dates jouées sur %d", total - Tr.left, total))
			K.progress(c, 1 - Tr.left / math.max(total, 1), { seq = T.MINTSEQ })
			local g = K.grid(c, 3, 70, 8)
			K.stat(g, "Dates restantes", tostring(Tr.left), { size = 18 })
			K.stat(g, "Billets", D.fmt(Tr.sold), { size = 18 })
			K.stat(g, "Recettes", D.eur(Tr.rev), { size = 18, color = C.mint })
		else
			local td = A.tourDraft
			td.r = td.r or S.home
			local rf = S.fansR[td.r] or 0
			if rf < D.VENUES[td.v].min then
				td.v = 1
			end
			local c = K.glass(page, { gap = 12 })
			K.header(c, "Nouvelle tournée")
			K.label(c, "Région")
			K.chips(c, D.RK, td.r, function(r)
				td.r = r
				A.render(true)
			end, function(k)
				return D.RN[k]
			end)
			K.text(c, D.fmt(rf) .. " fans en " .. D.RN[td.r], { size = 14, w = "bold", color = C.mint })
			K.label(c, "Salles")
			for i, v in D.VENUES do
				K.option(c, {
					icon = VENUE_ICON[i], title = v.n, sub = D.int(v.cap) .. " places · " .. v.d .. " dates · " .. D.fmt(v.min) .. " fans requis",
					right = D.eur(v.c), selected = i == td.v, disabled = rf < v.min,
				}, function()
					td.v = i
					A.render(true)
				end)
			end
			K.label(c, "Prix du billet")
			K.segmented(c, { { 1, "Bas" }, { 2, "Normal" }, { 3, "Élevé" } }, td.p, function(p)
				td.p = p
				A.render(true)
			end)
			local V = D.VENUES[td.v]
			K.small(c, "Billet à " .. D.eur(math.round(V.p * D.PRICES[td.p].m)) .. " · jusqu'à 4 dates par semaine")
			K.button(c, "Lancer la tournée · " .. D.eur(V.c), {
				style = "primary", disabled = rf < V.min or S.money < V.c,
				why = rf < V.min and "Pas assez de fans dans cette région." or "Pas assez d'argent.",
			}, function()
				A.call("tour", { r = td.r, v = td.v, p = td.p })
			end)
		end
		if #S.tours > 0 then
			local h = K.glass(page, { gap = 8 })
			K.header(h, "Tournées passées")
			for _, t in S.tours do
				K.row(h, {
					left = function(r)
						K.text(r, "🎟️", { size = 24, sz = UDim2.new(0, 36, 0, 36), auto = K.NONE, ax = K.CENTER })
					end,
					lw = 36, rw = 90,
					text = "<b>" .. K.esc(t.v) .. " · " .. D.RN[t.r] .. "</b>\n" .. K.span(D.int(t.sold) .. " billets", T.HEX.mute, 13),
					right = function(r)
						K.text(r, D.eur(t.rev), { w = "heavy", ax = K.RIGHT, sz = UDim2.new(0, 90, 0, 0), color = C.mint })
					end,
				})
			end
		end
	elseif A.bizTab == "merch" then
		K.small(page, "Achète du stock : il se vend chaque semaine. Vinyles et CD comptent dans les ventes de ton album.")
		for _, it in S.merch do
			local c = K.glass(page, { gap = 10, pad = 14 })
			K.row(c, {
				left = function(r)
					local ic = K.text(r, it.alb and (it.k:sub(1, 3) == "vin" and "💿" or "📀") or (MERCH_ICON[it.k] or "🛍️"), {
						size = 26, sz = UDim2.new(0, 52, 0, 52), auto = K.NONE, ax = K.CENTER,
					})
					ic.BackgroundTransparency = 0.9
					ic.BackgroundColor3 = C.white
					K.corner(ic, 14)
				end,
				lw = 52, rw = 0,
				text = "<b>" .. K.esc(it.n) .. "</b>\n" .. K.span(string.format("Coût %s · vendu %s", D.eur(it.c), D.eur(it.p)), T.HEX.mute, 13)
					.. "\n" .. K.span(string.format("Stock %s · vendus %s", D.int(it.st), D.int(it.so)), T.HEX.mint, 13),
			})
			local br = K.box(c, UDim2.new(1, 0, 0, 40))
			K.hlist(br, 8)
			for _, n in { 100, 1000 } do
				K.button(br, "+" .. D.int(n) .. " · " .. D.eur(it.c * n), {
					sz = UDim2.new(0.5, -4, 1, 0), size = 14, disabled = S.money < it.c * n, why = "Pas assez d'argent.",
				}, function()
					A.call("merch", { k = it.k, n = n })
				end)
			end
		end
	else
		local c = K.glass(page, { gap = 10, pad = 20 })
		K.label(c, "Les Platines d'Or", C.gold)
		local r = K.box(c, UDim2.new(1, 0, 0, 60))
		K.hlist(r, 12)
		K.text(r, "🏆", { size = 44, sz = UDim2.new(0, 56, 1, 0), auto = K.NONE })
		K.gradText(r, tostring(#S.awards), 48, T.GOLDSEQ, { sz = UDim2.new(0, 90, 1, 0), auto = K.NONE })
		K.text(r, "trophée" .. (#S.awards > 1 and "s" or ""), { size = 18, w = "bold", color = C.mute, sz = UDim2.new(0, 120, 1, 0), auto = K.NONE })
		if #S.awards == 0 then
			K.small(c, "La cérémonie a lieu chaque année en semaine 6. Les nominations viennent du bilan de l'année précédente.")
		end
		for _, a in S.awards do
			K.line(c)
			K.text(c, "🏆  <b>" .. K.esc(a.c) .. "</b>  " .. K.span("an " .. a.y, T.HEX.mute, 13), { rich = true, size = 15 })
		end
		local rec = K.glass(page, { gap = 8 })
		K.header(rec, "Records")
		for _, x in {
			{ "Meilleure place Top 100", S.best and ("n°" .. S.best) or "—" },
			{ "Meilleure place Top Albums", S.bestA and ("n°" .. S.bestA) or "—" },
			{ "Meilleure place Top Artistes", S.bestArt and ("n°" .. S.bestArt) or "—" },
		} do
			local r2 = K.box(rec, UDim2.new(1, 0, 0, 24))
			K.text(r2, x[1], { size = 15, color = C.mute, sz = UDim2.new(0.7, 0, 1, 0), auto = K.NONE })
			local v = K.text(r2, x[2], { size = 16, w = "heavy", ax = K.RIGHT, sz = UDim2.new(0.3, 0, 1, 0), auto = K.NONE })
			v.Position = UDim2.fromScale(0.7, 0)
		end
	end
end

---------------------------------------------------------------- Joueurs
local MEDAL = { T.GOLDSEQ, ColorSequence.new(Color3.fromHex("F1F5F9"), Color3.fromHex("94A3B8")), ColorSequence.new(Color3.fromHex("FDBA74"), Color3.fromHex("B45309")) }

local function serverBoard(A, page)
	local D, B = A.D, A.board
	local S = A.state
	local info = K.glass(page, { gap = 6, pad = 14 })
	K.text(info, "🎮 Les artistes de ce serveur", { size = 17, w = "heavy" })
	K.small(info, "Classés par fans gagnés depuis leur arrivée. 🤝 Feat : vous pourrez chacun inviter l'autre sur un son, gratuitement. ⚔️ Battle : 20 d'énergie, le plus fort sur scène gagne des fans.")
	if S and S.battles then
		K.small(info, string.format("Tes battles : %d victoire%s, %d défaite%s", S.battles.w, S.battles.w > 1 and "s" or "", S.battles.l, S.battles.l > 1 and "s" or ""), C.pink)
	end
	local rows = B.server or {}
	if #rows <= 1 then
		K.small(page, "Tu es seul sur le serveur pour l'instant. Invite des amis à rejoindre la partie !")
	end
	for i, r in rows do
		local c = K.glass(page, { gap = 10, pad = 12, transp = r.me and 0.88 or 0.94 })
		K.row(c, {
			left = function(row)
				K.text(row, tostring(i), { size = 18, w = "heavy", sz = UDim2.new(0, 22, 0, 44), auto = K.NONE, ax = K.CENTER, color = C.mute })
				K.avatar(row, r.id, 44, r.me)
			end,
			lw = 22 + 12 + 44, rw = 96,
			text = "<b>" .. K.esc(r.artist) .. "</b>" .. (r.me and K.span("  (toi)", T.HEX.mute, 13) or "") .. "\n" .. K.span(K.esc(r.genre) .. " · " .. D.fmt(r.fans) .. " fans", T.HEX.mute, 13),
			right = function(row)
				K.text(row, "+" .. D.fmt(r.gain), { size = 16, w = "heavy", ax = K.RIGHT, color = C.mint, sz = UDim2.new(0, 96, 0, 0) })
			end,
		})
		if not r.me and S then
			local bt = K.box(c, UDim2.new(1, 0, 0, 40))
			K.hlist(bt, 8)
			K.button(bt, "Feat", { icon = "🤝", sz = UDim2.new(0.5, -4, 1, 0), size = 14 }, function()
				A.call("invite", { to = r.id, k = "feat" })
			end)
			K.button(bt, "Battle", { icon = "⚔️", style = "danger", sz = UDim2.new(0.5, -4, 1, 0), size = 14, disabled = S.energy < 20, why = "Il faut 20 d'énergie pour une battle." }, function()
				A.call("invite", { to = r.id, k = "battle" })
			end)
		end
	end
end

function P.Board(A)
	local D, page = A.D, A.page
	K.title(page, "Joueurs", 28)
	K.segmented(page, { { "world", "🌍 Monde" }, { "server", "🎮 Ce serveur" } }, A.boardTab, function(k)
		A.boardTab = k
		A.call("board")
	end)
	local B = A.board
	if B and A.boardTab == "server" then
		serverBoard(A, page)
		B = nil
	elseif not B then
		K.small(page, "Chargement du classement…")
	else
		K.small(page, B.note)
		local rows = B.rows
		if #rows > 0 then
			local pod = K.glass(page, { sz = UDim2.new(1, 0, 0, 230), pad = 14, layout = false })
			local order = { 2, 1, 3 }
			for slot, idx in order do
				local r = rows[idx]
				if r then
					local col = K.box(pod, UDim2.new(1 / 3, -6, 1, 0), { Position = UDim2.new((slot - 1) / 3, slot == 1 and 0 or 3, 0, 0) })
					K.vlist(col, 6, Enum.HorizontalAlignment.Center).VerticalAlignment = Enum.VerticalAlignment.Bottom
					local size = idx == 1 and 74 or 60
					local av = K.avatar(col, r.id, size)
					av:FindFirstChildOfClass("UIGradient").Color = MEDAL[idx]
					K.text(col, r.artist, { size = 15, w = "heavy", ax = K.CENTER, wrap = false })
					K.text(col, D.fmt(r.fans) .. " fans", { size = 12, color = C.mute, ax = K.CENTER, wrap = false })
					local step = new("Frame", { Parent = col, Size = UDim2.new(1, 0, 0, idx == 1 and 56 or (idx == 2 and 40 or 28)), BackgroundColor3 = C.white })
					K.corner(step, 12)
					K.grad(step, MEDAL[idx], 90, NumberSequence.new(0.35))
					K.text(step, tostring(idx), { size = 22, w = "heavy", ax = K.CENTER, sz = UDim2.fromScale(1, 1), auto = K.NONE, color = C.bg0 })
				end
			end
		end
		local list = K.glass(page, { gap = 4, pad = 10 })
		if #rows == 0 then
			K.small(list, "Personne encore. Sois le premier : passe une semaine.")
		end
		for i, r in rows do
			if i > 3 or #rows <= 3 then
				K.row(list, {
					bgT = r.me and 0.85 or 1, bg = C.pink,
					left = function(row)
						K.text(row, tostring(i), { size = 18, w = "heavy", sz = UDim2.new(0, 26, 0, 40), auto = K.NONE, ax = K.CENTER, color = C.mute })
						K.avatar(row, r.id, 40, false)
					end,
					lw = 26 + 12 + 40, rw = 90,
					text = "<b>" .. K.esc(r.artist) .. "</b>\n" .. K.span(K.esc(r.genre) .. " · sem. " .. (r.week or 1) .. " · Top 100 " .. ((r.peak or 0) > 0 and ("n°" .. r.peak) or "—"), T.HEX.mute, 13),
					right = function(row)
						K.text(row, D.fmt(r.fans), { size = 16, w = "heavy", ax = K.RIGHT, sz = UDim2.new(0, 90, 0, 0) })
					end,
				})
			end
		end
	end
	local pc = K.glass(page, { gap = 10 })
	K.header(pc, "Ta partie")
	K.small(pc, A.save == "online" and "☁️ Sauvegardée en ligne : tu la retrouves sur tous tes appareils."
		or A.save == "error" and "⚠️ Ta sauvegarde n'a pas pu être lue : rien ne sera écrasé pendant cette session."
		or "💾 La sauvegarde est désactivée sur ce serveur.")
	if A.state and A.restartTuto then
		K.button(pc, "Revoir le tutoriel", { icon = "👩‍💼" }, function()
			A.go("Home")
			A.restartTuto()
		end)
	end
	K.button(pc, "Recommencer une carrière", { style = "danger" }, function()
		A.ask("Recommencer ?", "Ta carrière actuelle sera remplacée par une nouvelle.", "Recommencer", function()
			A.mk.name = ""
			A.call("reset")
		end)
	end)
end

return P
