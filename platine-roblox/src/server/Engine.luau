-- Platine : moteur de jeu. Toute la simulation tourne côté serveur.
-- Un état S par joueur ; C contient les charts calculés (non sauvegardés).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local D = require(ReplicatedStorage:WaitForChild("Platine"):WaitForChild("Data"))

local Engine = {}
local RK, RN, CAP = D.RK, D.RN, D.CAP
local RNG = Random.new()

---------------------------------------------------------------- outils
local function rnd(a, b)
	return a + RNG:NextNumber() * (b - a)
end
local function pick(t)
	return t[RNG:NextInteger(1, #t)]
end
local function uid()
	return (string.gsub(HttpService:GenerateGUID(false), "-", "")):sub(1, 10)
end
local function wpick(a, f)
	local ws, total = {}, 0
	for i, x in a do
		ws[i] = math.max(0, f(x))
		total += ws[i]
	end
	local t = total * RNG:NextNumber()
	for i, x in a do
		t -= ws[i]
		if t <= 0 then
			return x
		end
	end
	return a[#a]
end
local function filter(t, f)
	local r = {}
	for _, x in t do
		if f(x) then
			table.insert(r, x)
		end
	end
	return r
end
local function slice(t, n)
	local r = {}
	for i = 1, math.min(n, #t) do
		r[i] = t[i]
	end
	return r
end
local function sortBy(t, f)
	table.sort(t, function(x, y)
		return f(x) > f(y)
	end)
	return t
end
local function has(t, v)
	return table.find(t, v) ~= nil
end

local SHARE = {}
for _, h in RK do
	local t = {}
	for _, k in RK do
		t[k] = (k == h) and 0.6 or 0.1
	end
	SHARE[h] = t
end

local function fans(S)
	local s = 0
	for _, k in RK do
		s += S.fansR[k] or 0
	end
	return s
end
Engine.fans = fans

local function addFans(S, k, n)
	S.fansR[k] += n * math.max(0, 1 - S.fansR[k] / CAP[k])
end
local function findBy(t, id)
	for _, x in t do
		if x.id == id then
			return x
		end
	end
	return nil
end
local function anyOut(S)
	for _, s in S.songs do
		if s.out then
			return true
		end
	end
	return false
end
local function inAlbums(S)
	local set = {}
	for _, a in S.albums do
		for _, id in a.tr do
			set[id] = true
		end
	end
	return set
end

---------------------------------------------------------------- monde PNJ
local function npcSong(S, age)
	local a = wpick(S.arts, function(x)
		return x.p
	end)
	return {
		id = "s" .. uid(), t = pick(D.W1) .. pick(D.W2), ai = a.id, an = a.n, g = a.g, r = a.r,
		pk = 15e3 * (a.p / 10) ^ 2.2 * rnd(0.4, 1.5), age = age, d = rnd(0.8, 0.93), wk = 0,
	}
end
local function npcAlb(S, age)
	local a = wpick(S.arts, function(x)
		return x.p
	end)
	return {
		id = "a" .. uid(), t = pick(D.AL), ai = a.id, an = a.n, g = a.g,
		pk = 300 * (a.p / 10) ^ 2 * rnd(0.4, 1.5), age = age, d = rnd(0.88, 0.96), wk = 0,
	}
end
local function ramp(a)
	if a == 0 then
		return 0.5
	elseif a == 1 then
		return 0.85
	end
	return 1
end
local function npcVals(S)
	for _, n in S.ns do
		n.w = n.pk * ramp(n.age) * n.d ^ math.max(0, n.age - 1) * rnd(0.92, 1.08)
		n.s = n.w / rnd(250, 700)
		n.ra = n.w * rnd(0.3, 1.3)
		n.pts = n.w + n.s * 80 + n.ra * 0.3
	end
	for _, n in S.na do
		n.u = n.pk * ramp(n.age) * n.d ^ math.max(0, n.age - 1) * rnd(0.92, 1.08)
	end
end

function Engine.new(name, genre, home)
	local fansR = {}
	for _, k in RK do
		fansR[k] = (k == home) and 45 or 1
	end
	local arts = {}
	for _, n in D.NPCN do
		table.insert(arts, {
			id = "p" .. uid(), n = n, g = pick(D.GENRES), r = pick(RK),
			p = math.round(math.exp(rnd(math.log(15), math.log(100)))),
		})
	end
	local S = {
		v = 1, artist = name, genre = genre, home = home, week = 1, money = 3000, fansR = fansR,
		hype = 10, energy = 100, skill = 20, songs = {}, albums = {}, arts = arts, ns = {}, na = {},
		offers = {}, tours = {}, merch = {}, awards = {}, years = {}, ye = { y = 1, s = {}, a = {} },
		hist = {}, log = { "Bienvenue ! Enregistre ton premier son au studio." }, ach = {},
		meArt = {}, news = {}, feed = {}, ml = 0, pfeats = {}, rivals = 0, tuto = 1,
	}
	for _ = 1, 170 do
		table.insert(S.ns, npcSong(S, math.floor(rnd(0, 22))))
	end
	for _ = 1, 230 do
		table.insert(S.na, npcAlb(S, math.floor(rnd(0, 60))))
	end
	npcVals(S)
	return S
end

-- Remet d'aplomb une sauvegarde chargée (tables vides relues comme tableaux, etc.).
function Engine.fix(S)
	for _, k in { "songs", "albums", "arts", "ns", "na", "offers", "tours", "awards", "hist", "log" } do
		S[k] = S[k] or {}
	end
	for _, k in { "merch", "years", "ach", "meArt", "news", "feed", "pfeats" } do
		S[k] = S[k] or {}
	end
	S.ml = S.ml or 0
	S.rivals = S.rivals or 0
	if S.tuto == nil then
		S.tuto = (S.week or 1) <= 3 and 1 or 99 -- anciennes sauvegardes : tuto seulement en tout début de partie
	end
	S.ye = S.ye or { y = 1, s = {}, a = {} }
	S.ye.s = S.ye.s or {}
	S.ye.a = S.ye.a or {}
	for _, k in RK do
		S.fansR[k] = S.fansR[k] or 0
	end
	return S
end

---------------------------------------------------------------- charts
local function top(arr, f, n)
	local copy = table.clone(arr)
	sortBy(copy, f)
	local r = {}
	for i = 1, math.min(n, #copy) do
		local x = copy[i]
		r[i] = { o = x.o, t = x.t, a = x.a, me = x.me, g = x.g, pos = x.pos, rp = i, val = f(x) }
	end
	return r
end

function Engine.charts(S, weekly)
	local F = math.max(1, fans(S))
	local sh = {}
	for _, k in RK do
		sh[k] = (S.fansR[k] or 0) / F
	end
	local so, al = {}, {}
	for _, n in S.ns do
		table.insert(so, { o = n, t = n.t, a = n.an, sh = SHARE[n.r], g = n.g, me = false })
	end
	for _, s in S.songs do
		if s.out and (s.w or 0) > 0 then
			local t = s.t .. (s.feat and (" (feat. " .. s.feat .. ")") or "")
			table.insert(so, { o = s, t = t, a = S.artist, sh = sh, g = s.genre, me = true })
		end
	end
	for _, n in S.na do
		table.insert(al, { o = n, t = n.t, a = n.an, me = false, v = n.u })
	end
	for _, a in S.albums do
		if (a.u or 0) > 0 then
			table.insert(al, { o = a, t = a.t, a = S.artist, me = true, ty = a.ty, v = a.u })
		end
	end
	sortBy(so, function(r)
		return r.o.pts or 0
	end)
	sortBy(al, function(r)
		return r.v or 0
	end)
	for i, r in so do
		r.pos = i
	end
	for i, r in al do
		r.pos = i
	end

	-- Top Artistes : points cumulés de tous les titres de chaque artiste
	local artById = {}
	for _, a in S.arts do
		artById[a.id] = a
	end
	local byA, ar = {}, {}
	for _, r in so do
		local key = r.me and "__me" or r.o.ai
		local e = byA[key]
		if not e then
			local obj = r.me and S.meArt or artById[r.o.ai] or {}
			e = { o = obj, t = r.a, a = "", me = r.me, v = 0, g = r.g }
			byA[key] = e
			table.insert(ar, e)
		end
		e.v += r.o.pts or 0
		if e.a == "" then
			e.a = "Titre phare : " .. r.t
		end
	end
	sortBy(ar, function(r)
		return r.v
	end)
	for i, r in ar do
		r.pos = i
	end

	if weekly then
		local function track(list, limit, bestKey)
			for i, r in list do
				local o = r.o
				o.lp0 = o.lp
				o.lp = (i <= limit) and i or nil
				if o.lp then
					o.wk = (o.wk or 0) + 1
					o.pp = math.min(o.pp or 999, i)
					if i == 1 then
						o.n1 = (o.n1 or 0) + 1
					end
					if r.me then
						S[bestKey] = math.min(S[bestKey] or 999, i)
					end
				end
			end
		end
		track(so, 100, "best")
		track(al, 200, "bestA")
		track(ar, 100, "bestArt")
	end

	local reg = {}
	for _, k in RK do
		reg[k] = top(so, function(r)
			return (r.o.pts or 0) * r.sh[k]
		end, 20)
	end
	return {
		hot = slice(so, 100),
		alb = slice(al, 200),
		reg = reg,
		str = top(so, function(r)
			return r.o.w or 0
		end, 25),
		sal = top(so, function(r)
			return r.o.s or 0
		end, 25),
		rad = top(so, function(r)
			return r.o.ra or 0
		end, 25),
		mine = filter(so, function(r)
			return r.me
		end),
		mineA = filter(al, function(r)
			return r.me
		end),
		art = slice(ar, 100),
		mineArt = byA["__me"],
	}
end

---------------------------------------------------------------- semaine
local function merchItems(S)
	local t = {}
	for _, m in D.MERCH do
		table.insert(t, m)
	end
	for _, a in S.albums do
		table.insert(t, { k = "vin:" .. a.id, n = "Vinyle « " .. a.t .. " »", c = 12, p = 32, r = 0.0012, alb = a.id })
		table.insert(t, { k = "cd:" .. a.id, n = "CD « " .. a.t .. " »", c = 3, p = 14, r = 0.0012, alb = a.id })
	end
	return t
end

local TIERS = {
	indie = { a = { 1, 2.5 }, cut = 0.5, mult = 1.15, radio = 0.6, hyp = 2, dur = 52 },
	mid = { a = { 1.5, 3 }, cut = 0.65, mult = 1.25, radio = 1, hyp = 3, dur = 78 },
	major = { a = { 2, 4 }, cut = 0.8, mult = 1.4, radio = 1.6, hyp = 5, dur = 104 },
}
local function makeOffer(S, F)
	local tier = (F >= 150e3 and "major") or (F >= 20e3 and "mid") or "indie"
	local T = TIERS[tier]
	return {
		id = uid(), n = pick(D.LABELS[tier]), tier = tier,
		adv = math.round(F * rnd(T.a[1], T.a[2]) / 100) * 100,
		cut = T.cut, mult = T.mult, radio = T.radio, hyp = T.hyp, dur = T.dur, exp = S.week + 4,
	}
end

local EVENTS = {
	function(S)
		S.hype = math.min(100, S.hype + 15)
		return "Un créateur de contenu utilise ton son : +15 hype."
	end,
	function(S)
		local m = math.max(0, math.min(S.money, 150 + S.week * 10))
		S.money -= m
		return "Ton ordi a lâché. Réparation : -" .. D.eur(m) .. "."
	end,
	function(S)
		local f = math.round(30 + fans(S) * 0.04)
		addFans(S, S.home, f)
		return "Passage à la radio : +" .. D.fmt(f) .. " fans."
	end,
	function(S)
		S.energy = math.max(0, S.energy - 30)
		return "Grosse grippe : -30 énergie."
	end,
	function(S)
		local m = math.round(200 + fans(S) * 0.15)
		S.money += m
		return "Ton son est placé dans une pub : +" .. D.eur(m) .. "."
	end,
	function(S)
		local big = filter(S.arts, function(x)
			return x.p > 30
		end)
		if #big == 0 then
			S.hype = math.min(100, S.hype + 10)
			return "Une star repartage ton son : +10 hype."
		end
		local a = wpick(big, function(x)
			return x.p
		end)
		local m = math.round(500 + a.p * a.p * 4)
		local f = math.round(a.p * a.p * 1.5)
		S.money += m
		addFans(S, a.r, f)
		return string.format("%s t'invite en featuring : +%s et +%s fans (%s).", a.n, D.eur(m), D.fmt(f), RN[a.r])
	end,
}

local function closeYear(S, y, msgs)
	local so, al = {}, {}
	for _, v in S.ye.s do
		table.insert(so, v)
	end
	for _, v in S.ye.a do
		table.insert(al, v)
	end
	so = slice(sortBy(so, function(r)
		return r.v
	end), 50)
	al = slice(sortBy(al, function(r)
		return r.v
	end), 25)
	S.years[tostring(y)] = { s = so, a = al }
	local ks = {}
	for k in S.years do
		table.insert(ks, tonumber(k))
	end
	table.sort(ks)
	while #ks > 3 do
		S.years[tostring(table.remove(ks, 1))] = nil
	end
	S.ye = { y = y + 1, s = {}, a = {} }
	local me
	for i, r in so do
		if r.me then
			me = i
			break
		end
	end
	if me then
		table.insert(msgs, string.format("Bilan de l'an %d : ton meilleur titre finit n°%d de l'année.", y, me))
	else
		table.insert(msgs, string.format("Bilan de l'an %d publié dans les Charts.", y))
	end
end

local function ceremony(S, y)
	local Y = S.years[tostring(y)]
	Y.aw = true
	local cats = {}
	local myQ = 0
	for _, s in S.songs do
		if s.out then
			myQ = math.max(myQ, s.q)
		end
	end
	myQ /= 70
	local function vote(noms)
		local items = {}
		for i, n in noms do
			table.insert(items, { i = i, n = n })
		end
		return wpick(items, function(x)
			return (x.n.v or 0) ^ 1.2 * (x.n.me and myQ or rnd(0.7, 1.3))
		end).i
	end
	local function add(name, noms)
		if #noms < 2 then
			return
		end
		local list = {}
		for _, x in noms do
			table.insert(list, { t = x.t, a = x.a or "", me = x.me == true, v = x.v })
		end
		table.insert(cats, { n = name, noms = list, win = vote(list) })
	end
	local function byArtist(rows)
		local by, list = {}, {}
		for _, r in rows do
			if not by[r.a] then
				by[r.a] = { t = r.a, a = "", v = 0, me = r.me }
				table.insert(list, by[r.a])
			end
			by[r.a].v += r.v
		end
		return by, sortBy(list, function(x)
			return x.v
		end)
	end
	add("Chanson de l'année", slice(Y.s, 5))
	add("Album de l'année", slice(Y.a, 5))
	local by, byList = byArtist(Y.s)
	add("Artiste de l'année", slice(byList, 5))
	local _, genreList = byArtist(filter(Y.s, function(r)
		return r.g == S.genre
	end))
	add("Meilleur artiste " .. S.genre, slice(genreList, 5))
	local mine = by[S.artist]
	if mine and #S.awards == 0 and y <= 2 then
		local low = filter(S.arts, function(a)
			return a.p < 45
		end)
		for i = #low, 2, -1 do
			local j = RNG:NextInteger(1, i)
			low[i], low[j] = low[j], low[i]
		end
		local noms = { { t = S.artist, a = "", v = mine.v, me = true } }
		for i = 1, math.min(4, #low) do
			table.insert(noms, { t = low[i].n, a = "", v = mine.v * rnd(0.5, 1.4), me = false })
		end
		add("Révélation de l'année", noms)
	end
	local won = 0
	for _, c in cats do
		if c.noms[c.win].me then
			won += 1
			table.insert(S.awards, { y = y, c = c.n })
		end
	end
	if won > 0 then
		for _, k in RK do
			addFans(S, k, S.fansR[k] * 0.08 * won)
		end
		S.hype = math.min(100, S.hype + 25 * won)
	end
	S.cer = { y = y, cats = cats, seen = false, won = won }
end

local rivalry, clash -- définis plus bas (section rivalité)

function Engine.nextWeek(S)
	local W, F0, m0, msgs, lab = S.week, fans(S), S.money, {}, S.label
	local F = math.max(1, F0)
	local sh = {}
	for _, k in RK do
		sh[k] = S.fansR[k] / F
	end

	-- monde PNJ
	for _, n in S.ns do
		n.age += 1
	end
	for _, n in S.na do
		n.age += 1
	end
	npcVals(S)
	S.ns = filter(S.ns, function(n)
		return n.w > 3000 or n.lp ~= nil
	end)
	while #S.ns < 170 do
		table.insert(S.ns, npcSong(S, 0))
	end
	for _ = 1, 4 do
		table.insert(S.ns, npcSong(S, 0))
	end
	S.na = filter(S.na, function(n)
		return n.u > 80 or n.lp ~= nil
	end)
	while #S.na < 230 do
		table.insert(S.na, npcAlb(S, 0))
	end
	for _ = 1, 3 do
		table.insert(S.na, npcAlb(S, 0))
	end
	npcVals(S)
	for _, a in S.arts do
		a.p = math.max(10, math.min(100, a.p + rnd(-0.6, 0.6)))
	end

	-- tes sons
	local str, sal = 0, 0
	for _, s in S.songs do
		if not s.out then
			continue
		end
		local age = W - s.rel
		local decay = (s.q >= 80 and 0.9 or 0.84) ^ age
		local vir = (s.vir and age < 5) and 3 or 1
		local deep = s.single and 1 or 0.35
		local fm = ((s.fp or 0) > 0) and (1 + s.fp / 150) or 1
		s.w = (s.q / 100) ^ 1.3 * (3 * F ^ 0.9 + 4000) * (0.6 + S.hype / 60) * decay * vir * deep * fm
			* (lab and lab.mult or 1) * (s.genre == S.genre and 1.08 or 1) * (s.ex and 1.06 or 1) * ((s.diss and age < 4) and 1.3 or 1) * rnd(0.88, 1.12)
		s.s = s.w / 500 * (1 + S.hype / 100)
		s.ra = s.w * (lab and lab.radio or 0.15) * (s.ex and 0.5 or 1) * rnd(0.8, 1.2)
		s.pts = s.w + s.s * 80 + s.ra * 0.3
		s.tot = (s.tot or 0) + s.w
		str += s.w
		sal += s.s
		local g = s.w / 50 * (s.q / 100)
		for _, k in RK do
			local part = sh[k]
			if s.fr then
				part = sh[k] * 0.7 + (k == s.fr and 0.3 or 0)
			end
			addFans(S, k, g * part)
		end
	end
	for _, k in RK do
		S.fansR[k] *= 0.996
	end

	-- merch
	local phys, mrev = {}, 0
	for _, it in merchItems(S) do
		local m = S.merch[it.k]
		if not m or m.st <= 0 then
			continue
		end
		local al = it.alb and findBy(S.albums, it.alb)
		local d = F * it.r * (0.5 + S.hype / 100) * (S.tour and 1.8 or 1) * rnd(0.8, 1.2)
		if al then
			d *= 0.25 + 0.75 * 0.88 ^ (W - al.rel)
		end
		local sold = math.min(m.st, math.floor(d))
		m.st -= sold
		m.so = (m.so or 0) + sold
		mrev += sold * it.p
		if al then
			phys[al.id] = (phys[al.id] or 0) + sold
		end
	end

	-- albums
	for _, a in S.albums do
		local ws, ss = 0, 0
		for _, s in S.songs do
			if has(a.tr, s.id) then
				ws += s.w or 0
				ss += s.s or 0
			end
		end
		a.u = ws / 120 + ss / 2 + (phys[a.id] or 0)
		a.tot = (a.tot or 0) + a.u
	end
	local gross = str * 0.004 + sal * 0.9
	S.money += gross * (1 - (lab and lab.cut or 0)) + mrev

	-- tournée
	if S.tour then
		local t = S.tour
		local n = math.min(4, t.left)
		local pf = D.PRICES[t.p]
		local per = math.min(t.cap, S.fansR[t.r] * 0.05 * (0.6 + S.hype / 100) * pf.d * rnd(0.85, 1.15))
		local sold = math.round(per * n)
		t.sold += sold
		t.rev += sold * t.price
		S.money += sold * t.price
		addFans(S, t.r, sold * 0.12)
		t.left -= n
		S.hype = math.min(100, S.hype + 3)
		if t.left <= 0 then
			table.insert(msgs, string.format("Tournée %s terminée en %s : %s billets, %s.", t.v, RN[t.r], D.int(t.sold), D.eur(t.rev)))
			local done = table.clone(t)
			done.fin = W
			table.insert(S.tours, 1, done)
			while #S.tours > 5 do
				table.remove(S.tours)
			end
			S.tour = nil
			S.ach.tour = 1
		end
	end

	-- label
	if lab then
		S.hype = math.min(100, S.hype + lab.hyp)
		if W >= lab.fin then
			table.insert(msgs, "Ton contrat avec " .. lab.n .. " est terminé. Tu es de nouveau indépendant.")
			S.label = nil
		end
	end
	S.offers = filter(S.offers, function(o)
		return o.exp > W
	end)
	if not S.label and F >= 1500 and #S.offers < 3 and RNG:NextNumber() < 0.2 then
		local o = makeOffer(S, F)
		table.insert(S.offers, o)
		table.insert(msgs, o.n .. " te propose un contrat. Va voir dans Business.")
	end
	S.hype = math.max(0, S.hype * 0.82)
	if S.tour then
		S.energy = math.min(30, S.energy + 50)
	else
		S.energy = math.min(100, S.energy + 50)
	end

	-- charts et fin d'année
	local C = Engine.charts(S, true)
	for _, r in C.hot do
		local k = r.o.id
		local e = S.ye.s[k]
		S.ye.s[k] = { t = r.t, a = r.a, v = (e and e.v or 0) + (r.o.pts or 0), me = r.me, g = r.g }
	end
	for _, r in C.alb do
		local k = r.o.id
		local e = S.ye.a[k]
		S.ye.a[k] = { t = r.t, a = r.a, v = (e and e.v or 0) + (r.v or 0), me = r.me }
	end
	if D.woy(W) == 52 then
		closeYear(S, D.year(W), msgs)
	end
	local prev = S.years[tostring(D.year(W) - 1)]
	if D.woy(W) == 6 and prev and not prev.aw then
		ceremony(S, D.year(W) - 1)
	end
	if RNG:NextNumber() < 0.28 then
		table.insert(msgs, pick(EVENTS)(S))
	end
	local best = C.mine[1]
	if best then
		if best.pos <= 100 then
			table.insert(msgs, 1, string.format("« %s » est n°%d au Bloxboard Top 100.", best.t, best.pos))
		else
			table.insert(msgs, 1, string.format("« %s » n'est pas encore dans le Bloxboard Top 100.", best.t))
		end
	end
	local bestA = C.mineA[1]
	if bestA and bestA.pos <= 200 then
		table.insert(msgs, string.format("« %s » est n°%d au Top Albums.", bestA.t, bestA.pos))
	end
	local B, BA, FF = S.best or 1e9, S.bestA or 1e9, fans(S)
	for _, c in {
		{ "t100", B <= 100, "Première entrée au Bloxboard Top 100 !" },
		{ "t40", B <= 40, "Top 40 du Bloxboard Top 100 !" },
		{ "t10", B <= 10, "Top 10 ! Tout le monde parle de toi." },
		{ "n1", B == 1, "NUMÉRO 1 AU BLOXBOARD TOP 100 !" },
		{ "a1", BA == 1, "Ton album est n°1 du Top Albums !" },
		{ "art1", (S.bestArt or 1e9) == 1, "Tu es l'artiste n°1 du Top Artistes !" },
		{ "f10k", FF >= 1e4, "10 000 fans !" },
		{ "f100k", FF >= 1e5, "100 000 fans !" },
		{ "f1m", FF >= 1e6, "Un million de fans !" },
	} do
		if c[2] and not S.ach[c[1]] then
			S.ach[c[1]] = 1
			table.insert(msgs, c[3])
		end
	end
	-- certifications
	local certs = {}
	for _, s in S.songs do
		if s.out then
			local label, kind = D.cert(s.tot or 0, false)
			s.cert = label
			if kind and kind ~= s.ck then
				s.ck = kind
				table.insert(certs, string.format("« %s » : %s", s.t, label))
			end
		end
	end
	for _, a in S.albums do
		local label, kind = D.cert(a.tot or 0, true)
		a.cert = label
		if kind and kind ~= a.ck then
			a.ck = kind
			table.insert(certs, string.format("%s « %s » : %s", a.ty, a.t, label))
		end
	end
	for _, c in certs do
		table.insert(msgs, "Certification ! " .. c)
	end

	-- mouvements de tes titres au Top 100
	local moves = {}
	for _, r in C.mine do
		if r.pos <= 100 and #moves < 5 then
			table.insert(moves, { t = r.t, pos = r.pos, prev = r.o.lp0 })
		end
	end
	S.last = { week = W, streams = str, money = S.money - m0, fans = fans(S) - F0, certs = certs, moves = moves }
	table.insert(S.hist, math.round(str))
	if #S.hist > 24 then
		table.remove(S.hist, 1)
	end
	local ml = 0
	for i = math.max(1, #S.hist - 3), #S.hist do
		ml += S.hist[i]
	end
	S.ml = math.round(ml * 0.6)
	rivalry(S, C, W, msgs)
	Engine.weeklyMedia(S, C, W, certs)
	S.log = (#msgs > 0) and msgs or { "Semaine calme." }
	S.week += 1

	-- On ne garde que les 60 singles sortis les plus récents (hors albums et hors classement).
	local keep = inAlbums(S)
	local old = {}
	for i, s in S.songs do
		if s.out and not keep[s.id] and s.lp == nil then
			table.insert(old, i)
		end
	end
	if #old > 60 then
		local drop = {}
		for j = 1, #old - 60 do
			drop[old[j]] = true
		end
		local out = {}
		for i, s in S.songs do
			if not drop[i] then
				table.insert(out, s)
			end
		end
		S.songs = out
	end
	return C
end

---------------------------------------------------------------- médias : actus, réseau social, critiques
local OUTLETS = { "Pitchblox", "Sonar Mag", "RollingBlox", "Le Son du Jour", "Groove Hebdo", "Booth Review" }
local QUOTES = {
	{ 85, { "Un classique instantané.", "Le meilleur titre de l'année, sans débat.", "Une claque du début à la fin." } },
	{ 70, { "Solide, efficace, taillé pour les playlists.", "On le remet en boucle sans se lasser.", "Une vraie montée en puissance." } },
	{ 55, { "Correct, mais il manque une étincelle.", "Quelques bonnes idées noyées dans le reste.", "Agréable sans être marquant." } },
	{ 0, { "Un faux pas.", "On attendait beaucoup mieux.", "Brouillon et sans direction." } },
}
local FANS = {
	"lilou.wav", "maxdu93", "sarah_beats", "kenji.mp3", "noahfm", "ines_vibes", "tom_drill", "ambre.rnb",
	"yanis.prod", "clara_pop", "djibril.afro", "zoe.synth", "leo_charts", "maya.stan", "bloxboard_fr",
}
local FAN_LINES = {
	"« {t} » de {a} tourne en boucle depuis ce matin 🔥",
	"Qui d'autre a « {t} » de {a} dans la tête ?? 😭",
	"{a} a encore frappé avec « {t} »… le refrain est illégal",
	"« {t} » c'est la bande-son de mon été, merci {a} 🙏",
	"Je viens de découvrir {a} avec « {t} », pourquoi personne ne m'a prévenu ?",
}
local function fill(line, t, a)
	return (string.gsub(line, "{(%a)}", function(k)
		return k == "t" and t or a
	end))
end
function Engine.score(sc)
	return (string.gsub(string.format("%.1f", sc), "%.", ","))
end
local function handle(name)
	return "@" .. string.lower((string.gsub(name, "[^%w]", "")))
end
local function post(S, u, name, text, likes, verified, me)
	table.insert(S.feed, 1, { u = u, n = name, t = text, l = math.round(likes), w = S.week, v = verified == true, me = me == true })
end

function Engine.review(s)
	local sc = math.clamp(s.q * 0.9 + rnd(-10, 12), 15, 100)
	local quotes = QUOTES[#QUOTES][2]
	for _, b in QUOTES do
		if sc >= b[1] then
			quotes = b[2]
			break
		end
	end
	return { sc = math.round(sc) / 10, o = pick(OUTLETS), q = pick(quotes) }
end

function Engine.weeklyMedia(S, C, W, certs)
	local news = {}
	local function add(k, t)
		table.insert(news, { w = W, k = k, t = t })
	end
	local n1 = C.hot[1]
	if n1 then
		if (n1.o.n1 or 0) > 1 then
			add("n1", string.format("« %s » de %s reste n°1 du Top 100 pour la %de semaine.", n1.t, n1.a, n1.o.n1))
		else
			add("n1", string.format("« %s » de %s prend la tête du Top 100.", n1.t, n1.a))
		end
	end
	local debut, gain, gainV = nil, nil, 0
	for _, r in C.hot do
		if r.o.lp0 == nil and (r.o.wk or 0) == 1 and not debut then
			debut = r
		end
		if r.o.lp0 and r.o.lp0 - r.pos > gainV then
			gain, gainV = r, r.o.lp0 - r.pos
		end
	end
	if debut then
		add("debut", string.format("Plus gros démarrage : « %s » de %s entre n°%d.", debut.t, debut.a, debut.pos))
	end
	if gain and gainV >= 5 then
		add("gain", string.format("Plus forte progression : « %s » de %s gagne %d places (n°%d).", gain.t, gain.a, gainV, gain.pos))
	end
	local a1 = C.alb[1]
	if a1 then
		add("alb", string.format("« %s » de %s en tête du Top Albums avec %s ventes.", a1.t, a1.a, D.fmt(a1.v)))
	end
	local ar1 = C.art[1]
	if ar1 then
		add("art", string.format("%s est l'artiste n°1 du Top Artistes.", ar1.t))
	end
	local mine = C.mine[1]
	if mine and mine.pos <= 100 then
		add("me", string.format("%s place « %s » au n°%d du Top 100.", S.artist, mine.t, mine.pos))
	end
	for _, c in certs do
		add("cert", S.artist .. " certifié — " .. c .. ".")
	end
	for i = #news, 1, -1 do
		table.insert(S.news, 1, news[i])
	end
	while #S.news > 40 do
		table.remove(S.news)
	end

	-- réseau social « Pulse »
	local F = fans(S)
	local me = handle(S.artist)
	for _, s in S.songs do
		if s.out and s.rel == W and s.single then
			local u = pick(FANS)
			post(S, "@" .. u, u, fill(pick(FAN_LINES), s.t, me), 20 + F * rnd(0.002, 0.01), false, true)
			if s.cr then
				post(S, handle(s.cr.o), s.cr.o, string.format("« %s » de %s : %s/10. %s", s.t, S.artist, Engine.score(s.cr.sc), s.cr.q), 50 + F * 0.003, true, true)
			end
		end
	end
	if mine and mine.pos <= 10 then
		post(S, "@bloxboard", "Bloxboard", string.format("%s est dans le top 10 du Top 100 avec « %s » (n°%d) 📈", me, mine.t, mine.pos), 500 + F * 0.01, true, true)
	end
	for _, c in certs do
		post(S, "@bloxboard", "Bloxboard", "💿 " .. S.artist .. " : " .. c, 300 + F * 0.008, true, true)
	end
	if n1 and not n1.me and RNG:NextNumber() < 0.6 then
		post(S, handle(n1.a), n1.a, pick({ "Merci pour le n°1 ❤️ On ne s'arrête pas là.", "N°1 cette semaine. Vous êtes incroyables 🙏", "Je n'ai pas de mots. Merci. 🏆" }), 4000 * rnd(1, 4), true, false)
	end
	if RNG:NextNumber() < 0.5 then
		local a = wpick(S.arts, function(x)
			return x.p
		end)
		post(S, handle(a.n), a.n, pick({ "Nouveau son vendredi 👀", "Studio toute la nuit. Ça arrive bientôt.", "Tournée annoncée, les places partent vite 🎟️", "Qui veut un feat ? 😏" }), a.p * a.p * rnd(2, 6), a.p > 60, false)
	end
	while #S.feed > 30 do
		table.remove(S.feed)
	end
end


---------------------------------------------------------------- rivalité
-- Un artiste proche de toi au Top Artistes devient ton rival. Chaque semaine, celui qui est
-- devant l'autre marque un point. Le rival peut sortir un diss ; tu réponds avec un diss track
-- (option de l'assistant) et le clash se joue à la sortie. 8 semaines de suite devant lui = rivalité gagnée.
local DISS = { "Pas de place pour deux", "Copie conforme", "Fin de règne", "Trop tard", "Petit joueur",
	"Message reçu", "Retour à l'envoyeur", "Couronne en plastique", "Faux départ", "Dernier avertissement" }
local PROVOKE = { "Le trône, c'est pour moi. Que le meilleur gagne 😤", "Tu fais du bruit… on va voir combien de temps 👀",
	"Il paraît qu'on se compare à moi. Mauvaise idée.", "Rendez-vous au Top Artistes. Je t'attends." }

local function artPos(C, id)
	for _, r in C.art do
		if not r.me and r.o and r.o.id == id then
			return r.pos
		end
	end
	return nil
end
local function pushNews(S, k, t)
	table.insert(S.news, 1, { w = S.week, k = k, t = t })
	while #S.news > 40 do
		table.remove(S.news)
	end
end

local function pickRival(S, C)
	local mine = C.mineArt and C.mineArt.pos or 110
	local best, bd
	for _, r in C.art do
		if not r.me and r.o and r.o.id and r.o.n then
			local d = math.abs(mine - r.pos) * (r.pos < mine and 1 or 1.6)
			if r.o.g == S.genre then
				d *= 0.6
			end
			if mine <= 100 and d < 1 then
				d = 1
			end
			if not bd or d < bd then
				best, bd = r.o, d
			end
		end
	end
	return best
end

rivalry = function(S, C, W, msgs)
	local R = S.rival
	if not R then
		if W >= 6 and anyOut(S) and W >= (S.rivalCd or 0) then
			local a = pickRival(S, C)
			if a then
				S.rival = { id = a.id, n = a.n, g = a.g, since = W, me = 0, them = 0, streak = 0 }
				table.insert(msgs, a.n .. " te provoque : c'est ton nouveau rival ! Passe devant au Top Artistes.")
				pushNews(S, "rival", string.format("Ça chauffe entre %s et %s : une nouvelle rivalité est née.", S.artist, a.n))
				post(S, handle(a.n), a.n, pick(PROVOKE), a.p * a.p * rnd(3, 8), a.p > 60, false)
			end
		end
		return
	end
	local a = findBy(S.arts, R.id)
	if not a then
		S.rival = nil
		return
	end
	local rp = artPos(C, R.id) or 999
	local mp = C.mineArt and C.mineArt.pos or 999
	R.pos = rp < 999 and rp or nil
	R.mypos = mp < 999 and mp or nil
	local ahead = mp < rp
	if mp ~= rp then
		if ahead then
			R.me += 1
			R.streak = math.max(1, R.streak + 1)
		else
			R.them += 1
			R.streak = math.min(-1, R.streak - 1)
		end
	end
	if R.ahead == false and ahead then
		S.hype = math.min(100, S.hype + 6)
		table.insert(msgs, "Tu passes devant " .. a.n .. " au Top Artistes !")
		pushNews(S, "rival", string.format("%s dépasse son rival %s au Top Artistes.", S.artist, a.n))
	end
	R.ahead = ahead

	if R.beef then
		if W >= R.beef.w + 4 then
			S.hype = math.max(0, S.hype - 12)
			R.them += 2
			R.last = { w = W, win = false, t = R.beef.t, why = "silence" }
			table.insert(msgs, "Tu n'as pas répondu au diss de " .. a.n .. ". Les fans trouvent ça louche… (hype en baisse)")
			pushNews(S, "beef", string.format("%s laisse le diss de %s sans réponse.", S.artist, a.n))
			R.beef = nil
		end
	elseif W - R.since >= 2 and RNG:NextNumber() < 0.08 then
		R.beef = { w = W, t = pick(DISS), q = math.clamp(a.p * 0.6 + 35 + rnd(-10, 15), 30, 99) }
		table.insert(msgs, string.format("%s sort « %s », un diss contre toi ! Réponds avec un diss track (Studio) avant 3 semaines.", a.n, R.beef.t))
		pushNews(S, "beef", string.format("Clash : %s attaque %s avec « %s ».", a.n, S.artist, R.beef.t))
		post(S, handle(a.n), a.n, string.format("« %s » est dispo. %s, à toi de jouer 🎤", R.beef.t, handle(S.artist)), a.p * a.p * rnd(5, 12), a.p > 60, false)
	end

	if R.streak >= 8 then
		S.hype = math.min(100, S.hype + 15)
		addFans(S, S.home, a.p * 60)
		S.rivals = (S.rivals or 0) + 1
		S.rivalCd = W + 4
		S.ach.rival = 1
		table.insert(msgs, "Rivalité gagnée ! " .. a.n .. " n'arrive plus à suivre. 🏆")
		pushNews(S, "rival", string.format("%s remporte sa rivalité contre %s.", S.artist, a.n))
		S.rival = nil
	end
end

clash = function(S, s)
	local R = S.rival
	local a = R and R.id == s.diss and findBy(S.arts, R.id)
	if not a then
		return nil
	end
	local answer = R.beef ~= nil
	local them = R.beef and R.beef.q or math.clamp(a.p * 0.6 + 35 + rnd(-10, 15), 30, 99)
	local mine = s.q + S.hype * 0.08 + rnd(-10, 10) + (answer and 6 or 0)
	local win = mine >= them
	local msg
	if win then
		local g = math.round(math.min(fans(S) * (answer and 0.03 or 0.02), 5e5) + a.p * 40)
		for _, k in RK do
			addFans(S, k, g * (k == S.home and 0.6 or 0.4 / (#RK - 1)))
		end
		S.hype = math.min(100, S.hype + 20)
		a.p = math.max(10, a.p - 5)
		R.me += 3
		msg = string.format("Clash remporté ! « %s » met %s KO : +%s fans.", s.t, a.n, D.fmt(g))
		pushNews(S, "clash", string.format("%s gagne le clash contre %s avec « %s ».", S.artist, a.n, s.t))
		post(S, "@bloxboard", "Bloxboard", string.format("🥊 Le public a tranché : %s remporte le clash contre %s.", S.artist, a.n), 800 + fans(S) * 0.01, true, true)
	else
		S.hype = math.max(0, S.hype - 15)
		R.them += 3
		a.p = math.min(100, a.p + 2)
		msg = string.format("Clash perdu… Le public préfère %s. Travaille ton prochain son.", a.n)
		pushNews(S, "clash", string.format("%s prend le dessus sur %s dans leur clash.", a.n, S.artist))
		post(S, handle(a.n), a.n, "C'était trop facile 😴", a.p * a.p * rnd(6, 14), a.p > 60, false)
	end
	R.last = { w = S.week, win = win, t = s.t, why = answer and "réponse" or "attaque" }
	R.beef = nil
	s.clash = win and "win" or "lose"
	return msg
end

---------------------------------------------------------------- battles entre joueurs
-- Puissance de scène : talent, hype, meilleur son, et une part de chance.
function Engine.battlePower(S)
	local bq = 0
	for _, s in S.songs do
		if s.out then
			bq = math.max(bq, s.q)
		end
	end
	return math.round(S.skill * 0.6 + S.hype * 0.4 + bq * 0.5 + rnd(0, 25))
end
function Engine.battleResult(S, win, opp, oppFans)
	S.energy = math.max(0, S.energy - 20)
	S.battles = S.battles or { w = 0, l = 0 }
	local F = fans(S)
	local g, msg
	if win then
		-- le gain dépend du plus petit des deux publics : battre un débutant ne rapporte presque rien
		g = math.round(20 + math.min(oppFans, F) * 0.05)
		S.hype = math.min(100, S.hype + 15)
		S.battles.w += 1
		msg = string.format("Battle gagnée contre %s : +%s fans !", opp, D.fmt(g))
		pushNews(S, "battle", string.format("%s remporte une battle en live contre %s.", S.artist, opp))
	else
		g = math.round(5 + math.min(oppFans, F) * 0.01)
		S.hype = math.max(0, S.hype - 5)
		S.battles.l += 1
		msg = string.format("Battle perdue contre %s. Le public t'a quand même remarqué : +%s fans.", opp, D.fmt(g))
	end
	addFans(S, S.home, g)
	table.insert(S.log, 1, msg)
	return msg, g
end

---------------------------------------------------------------- tutoriel
Engine.TUTO_DONE = 99
Engine.TUTO_BONUS = 2000
function Engine.tuto(S, step)
	if type(step) ~= "number" or step ~= step then
		return nil, false
	end
	step = math.clamp(math.floor(step), 1, Engine.TUTO_DONE)
	S.tuto = step
	if step >= Engine.TUTO_DONE and not S.ach.tuto then
		S.ach.tuto = 1
		S.money += Engine.TUTO_BONUS
		return "Prime de bienvenue de Mia : +" .. D.eur(Engine.TUTO_BONUS) .. " 🎁", true
	end
	return nil, true
end

---------------------------------------------------------------- actions
-- Chaque action renvoie (message, réussite).
function Engine.act(S, k)
	local F = fans(S)
	local c = D.costs(F, S.skill)[k]
	if not c then
		return "Action inconnue.", false
	end
	if k == "gig" and S.tour then
		return "Tu es déjà en tournée.", false
	end
	if S.energy < c.e then
		return "Trop fatigué. Passe à la semaine suivante pour récupérer.", false
	end
	if c.m and S.money < c.m then
		return "Pas assez d'argent.", false
	end
	local msg
	if k == "gig" then
		if not anyOut(S) then
			return "Sors au moins un son avant de faire un concert.", false
		end
		local pay = math.round(120 + S.fansR[S.home] * 0.5 * rnd(0.8, 1.2))
		local g = math.round(10 + F * 0.02 + S.hype * 0.6)
		S.money += pay
		addFans(S, S.home, g)
		S.hype = math.min(100, S.hype + 4)
		msg = "Concert : +" .. D.eur(pay) .. " et +" .. D.fmt(g) .. " fans"
	elseif k == "promo" then
		S.money -= c.m
		S.hype = math.min(100, S.hype + 16)
		msg = "Campagne sur les réseaux : la hype monte."
	else
		S.money -= c.m
		S.skill = math.min(100, S.skill + 4)
		msg = "Séance de travail : +4 talent."
	end
	S.energy -= c.e
	return msg, true
end

function Engine.featA(S)
	local copy = table.clone(S.arts)
	sortBy(copy, function(a)
		return a.p
	end)
	local list = slice(copy, 10)
	-- featurings conclus avec de vrais joueurs du serveur (gratuits)
	for _, f in S.pfeats do
		table.insert(list, 1, { id = f.id, n = f.n, g = f.g, r = f.r, p = f.p, pl = true })
	end
	return list
end

-- Featuring accepté entre deux joueurs : chacun peut inviter l'autre sur un son.
function Engine.addPlayerFeat(S, uid, name, genre, home, F)
	local id = "u" .. tostring(uid)
	S.pfeats = filter(S.pfeats, function(f)
		return f.id ~= id
	end)
	local p = math.clamp(math.round(12 + math.log10(math.max(10, F)) * 11), 15, 99)
	table.insert(S.pfeats, 1, { id = id, n = name, g = genre, r = home, p = p, w = S.week })
	while #S.pfeats > 5 do
		table.remove(S.pfeats)
	end
end

-- d = { t, g, th, st, pr, ft }, accs = précisions des 4 prises (0.1 à 1)
function Engine.record(S, d, accs)
	if not table.find(D.GENRES, d.g) or not table.find(D.THEMES, d.th) then
		return "Choix invalide.", false
	end
	if not D.STUDIOS[d.st] or not D.PRODS[d.pr] then
		return "Choix invalide.", false
	end
	local f
	if d.ft then
		f = findBy(Engine.featA(S), d.ft)
		if not f then
			return "Cet artiste n'est plus disponible pour un featuring.", false
		end
	end
	local drafts = 0
	for _, s in S.songs do
		if not s.out then
			drafts += 1
		end
	end
	if drafts >= D.MAX_DRAFTS then
		return "Trop de sons en attente (" .. D.MAX_DRAFTS .. "). Sors-en quelques-uns d'abord.", false
	end
	if d.diss and not S.rival then
		return "Tu n'as pas de rival à clasher pour l'instant.", false
	end
	local featP = f and f.p or nil
	local c = D.cost(d, (f and not f.pl) and featP or nil)
	if S.money < c then
		return "Pas assez d'argent.", false
	end
	local sum, n = 0, 0
	for _, a in accs do
		if type(a) == "number" and a == a then
			sum += math.clamp(a, 0.1, 1)
			n += 1
		end
	end
	if n ~= 4 then
		return "Session invalide.", false
	end
	local acc = sum / n
	local q = math.max(5, math.min(100, math.round(D.pot(S.skill, S.genre, d, featP) * (0.55 + 0.45 * acc) + rnd(-2, 2))))
	S.money -= c
	table.insert(S.songs, {
		id = "m" .. uid(), t = d.t, genre = d.g, th = d.th, q = q, out = false, single = true,
		feat = f and f.n or nil, fp = f and f.p or 0, fr = f and f.r or nil, tot = 0, w = 0, wk = 0,
		ex = d.ex == true, diss = (d.diss and S.rival) and S.rival.id or nil, pf = (f and f.pl) and true or nil,
	})
	if f and f.pl then
		S.pfeats = filter(S.pfeats, function(x)
			return x.id ~= f.id
		end)
	end
	return string.format("« %s » enregistré. Qualité %d/100.", d.t, q), true
end

local function releaseSong(S, s, single)
	s.out = true
	s.rel = S.week
	s.single = single
	s.w = 0
	s.tot = 0
	s.vir = single and s.q >= 75 and RNG:NextNumber() < (s.q - 70) / 100
	s.cr = s.cr or Engine.review(s)
	S.hype = math.clamp(S.hype + (s.cr.sc - 6) * 2, 0, 100)
	if single and s.diss then
		return clash(S, s)
	end
	return nil
end

function Engine.release(S, id)
	local s = findBy(S.songs, id)
	if not s or s.out then
		return "Ce son n'est pas disponible.", false
	end
	local cl = releaseSong(S, s, true)
	return cl or string.format("« %s » sort cette semaine. Résultats à la semaine suivante.", s.t), true
end

function Engine.project(S, title, ids)
	local inAlb, chosen, seen = inAlbums(S), {}, {}
	for _, id in ids do
		if type(id) == "string" and not seen[id] and not inAlb[id] then
			local s = findBy(S.songs, id)
			if s then
				seen[id] = true
				table.insert(chosen, s)
			end
		end
	end
	if #chosen < 3 then
		return "Choisis au moins 3 titres.", false
	end
	local tr, qs = {}, 0
	for _, s in chosen do
		if not s.out then
			releaseSong(S, s, false)
		end
		table.insert(tr, s.id)
		qs += s.q
	end
	local ty = (#tr >= 7) and "Album" or "EP"
	local a = { id = "b" .. uid(), t = title, ty = ty, tr = tr, q = math.round(qs / #tr), rel = S.week, u = 0, tot = 0, wk = 0 }
	table.insert(S.albums, a)
	S.hype = math.min(100, S.hype + (ty == "Album" and 20 or 10))
	S.ach.alb = 1
	return string.format("%s « %s » sorti ! Pense au vinyle et au CD dans Business.", ty, a.t), true
end

function Engine.breakCost(S)
	local L = S.label
	if not L then
		return 0
	end
	return math.max(0, math.round(L.adv * (L.fin - S.week) / L.dur * 1.2))
end

function Engine.sign(S, id)
	if S.label then
		return "Tu es déjà sous contrat.", false
	end
	local o = findBy(S.offers, id)
	if not o then
		return "Cette offre a expiré.", false
	end
	local L = table.clone(o)
	L.fin = S.week + o.dur
	S.label = L
	S.money += o.adv
	S.offers = {}
	S.ach.label = 1
	return "Signé chez " .. o.n .. " !", true
end

function Engine.breakLabel(S)
	if not S.label then
		return "Tu n'as pas de contrat.", false
	end
	local c = Engine.breakCost(S)
	if S.money < c then
		return "Pas assez d'argent pour rompre.", false
	end
	S.money -= c
	S.label = nil
	return "Contrat rompu. Tu es de nouveau indépendant.", true
end

function Engine.startTour(S, r, v, p)
	if S.tour then
		return "Tu es déjà en tournée.", false
	end
	local V, P = D.VENUES[v], D.PRICES[p]
	if not RN[r] or not V or not P then
		return "Choix invalide.", false
	end
	if S.fansR[r] < V.min then
		return "Pas assez de fans dans cette région.", false
	end
	if S.money < V.c then
		return "Pas assez d'argent.", false
	end
	S.money -= V.c
	S.tour = { v = V.n, r = r, cap = V.cap, left = V.d, price = math.round(V.p * P.m), p = p, sold = 0, rev = 0 }
	S.energy = math.min(S.energy, 30)
	return string.format("Tournée %s lancée en %s !", V.n, RN[r]), true
end

function Engine.buyMerch(S, k, n)
	if n ~= 100 and n ~= 1000 then
		return "Quantité invalide.", false
	end
	local it
	for _, x in merchItems(S) do
		if x.k == k then
			it = x
		end
	end
	if not it then
		return "Article introuvable.", false
	end
	if S.money < it.c * n then
		return "Pas assez d'argent.", false
	end
	S.money -= it.c * n
	local m = S.merch[k] or { st = 0, so = 0 }
	m.st += n
	S.merch[k] = m
	return string.format("+%d %s en stock.", n, it.n), true
end

---------------------------------------------------------------- vues pour le client
function Engine.snapshot(S, C)
	local inAlb = inAlbums(S)
	local songs = {}
	for _, s in S.songs do
		table.insert(songs, {
			id = s.id, t = s.t, genre = s.genre, th = s.th, q = s.q, out = s.out == true, single = s.single == true,
			feat = s.feat, rel = s.rel, pp = s.pp, wk = s.wk or 0, tot = s.tot or 0, inAlb = inAlb[s.id] == true,
			w = s.out and (s.w or 0) or 0, lp = s.lp, cert = s.cert, ex = s.ex == true, diss = s.diss ~= nil, clash = s.clash,
			cr = s.cr and { sc = s.cr.sc, o = s.cr.o, q = s.cr.q } or nil,
		})
	end
	local albums = {}
	for _, a in S.albums do
		table.insert(albums, {
			id = a.id, t = a.t, ty = a.ty, n = #a.tr, q = a.q, rel = a.rel, pp = a.pp, tot = a.tot or 0,
			lp = a.lp, cert = a.cert, u = a.u or 0, wk = a.wk or 0,
		})
	end
	local merch = {}
	for _, it in merchItems(S) do
		local m = S.merch[it.k] or { st = 0, so = 0 }
		table.insert(merch, { k = it.k, n = it.n, c = it.c, p = it.p, st = m.st, so = m.so or 0, alb = it.alb ~= nil })
	end
	local feats = {}
	for _, a in Engine.featA(S) do
		table.insert(feats, { id = a.id, n = a.n, g = a.g, p = a.p, c = a.pl and 0 or D.fcost(a.p), r = a.r, pl = a.pl == true })
	end
	local best = C and C.mine[1]
	local mineArt = C and C.mineArt
	return {
		artist = S.artist, genre = S.genre, home = S.home, week = S.week, money = S.money,
		fans = fans(S), fansR = S.fansR, hype = S.hype, energy = S.energy, skill = S.skill,
		songs = songs, albums = albums, merch = merch, feats = feats,
		label = S.label, offers = S.offers, tour = S.tour, tours = S.tours, awards = S.awards,
		last = S.last, hist = S.hist, log = S.log, best = S.best, bestA = S.bestA, bestArt = S.bestArt,
		cer = (S.cer and not S.cer.seen) and S.cer or nil,
		top = best and { t = best.t, pos = best.pos, tot = best.o.tot or 0, prev = best.o.lp0 } or nil,
		artRank = mineArt and mineArt.pos or nil,
		breakCost = Engine.breakCost(S), ml = S.ml or 0, news = S.news, feed = S.feed, rivals = S.rivals or 0,
		battles = S.battles, pfeats = #S.pfeats, tuto = S.tuto or 99,
		rival = S.rival and {
			n = S.rival.n, g = S.rival.g, pos = S.rival.pos, mypos = S.rival.mypos, me = S.rival.me, them = S.rival.them,
			streak = S.rival.streak, since = S.rival.since, last = S.rival.last,
			beef = S.rival.beef and { t = S.rival.beef.t, left = math.max(1, S.rival.beef.w + 4 - S.week) } or nil,
		} or nil,
		drafts = (function()
			local n = 0
			for _, s in S.songs do
				if not s.out then
					n += 1
				end
			end
			return n
		end)(),
	}
end

local CT = {
	hot = "Top 100", alb = "Top Albums", art = "Top Artistes", reg = "Global", str = "Streaming",
	sal = "Ventes", rad = "Radio", ye = "Fin d'année",
}
local function mv(r)
	local o = r.o
	if o.lp0 == nil then
		if (o.wk or 0) > 1 then
			return "RE", "gold"
		end
		return "NEW", "new"
	elseif o.lp0 > r.pos then
		return "▲" .. (o.lp0 - r.pos), "up"
	elseif o.lp0 < r.pos then
		return "▼" .. (r.pos - o.lp0), "down"
	end
	return "=", "mute"
end
local function row(r, p, withMove, right)
	local m, mc = "", "mute"
	if withMove then
		m, mc = mv(r)
	end
	return {
		p = p, m = m, mc = mc, t = r.t, a = r.a, r = right, me = r.me == true,
		pk = withMove and (r.o.pp or r.pos) or nil, wk = withMove and math.max(1, r.o.wk or 1) or nil,
		lw = withMove and r.o.lp0 or nil,
	}
end

function Engine.chartView(S, C, tab, sub)
	tab = CT[tab] and tab or "hot"
	local lw = S.week - 1
	local rows, subs, title, note, mine = {}, {}, CT[tab], "Semaine " .. math.max(1, lw), ""
	if tab == "hot" then
		for _, r in C.hot do
			table.insert(rows, row(r, r.pos, true, D.fmt(r.o.pts or 0) .. " pts"))
		end
		note ..= " · streams, ventes et radio combinés"
		local o = {}
		for _, r in C.mine do
			if r.pos > 100 and #o < 4 then
				table.insert(o, string.format("« %s » n°%d", r.t, r.pos))
			end
		end
		if #o > 0 then
			mine = "Hors classement : " .. table.concat(o, ", ")
		end
	elseif tab == "alb" then
		for _, r in C.alb do
			table.insert(rows, row(r, r.pos, true, D.fmt(r.v) .. " ventes"))
		end
		note ..= " · ventes équivalentes album"
		local o = {}
		for _, r in C.mineA do
			if r.pos > 200 then
				table.insert(o, string.format("« %s » n°%d", r.t, r.pos))
			end
		end
		if #o > 0 then
			mine = "Hors classement : " .. table.concat(o, ", ")
		end
	elseif tab == "art" then
		for _, r in C.art do
			table.insert(rows, row(r, r.pos, true, D.fmt(r.v) .. " pts"))
		end
		note ..= " · tous les titres de chaque artiste"
		local me = C.mineArt
		if me and me.pos > 100 then
			mine = string.format("%s : n°%d", S.artist, me.pos)
		end
	elseif tab == "reg" then
		sub = RN[sub] and sub or S.home
		for _, k in RK do
			table.insert(subs, { k = k, l = RN[k] })
		end
		title = "Global · " .. RN[sub]
		for _, r in C.reg[sub] do
			table.insert(rows, row(r, r.rp, false, D.fmt(r.val) .. " pts"))
		end
	elseif tab == "str" or tab == "sal" or tab == "rad" then
		local unit = ({ str = "streams", sal = "ventes", rad = "auditeurs" })[tab]
		title ..= " · Top 25"
		for _, r in C[tab] do
			table.insert(rows, row(r, r.rp, false, D.fmt(r.val) .. " " .. unit))
		end
	else
		local ys = {}
		for k in S.years do
			table.insert(ys, tonumber(k))
		end
		table.sort(ys, function(a, b)
			return a > b
		end)
		if #ys == 0 then
			note = string.format("Le premier bilan sort à la fin de l'an 1 (semaine 52). Encore %d semaines.", math.max(0, 52 - lw))
		else
			local sn = type(sub) == "string" and tonumber(sub) or nil
			local y = (sn and table.find(ys, sn)) and sn or ys[1]
			sub = tostring(y)
			for _, k in ys do
				table.insert(subs, { k = tostring(k), l = "An " .. k })
			end
			local Y = S.years[sub]
			title = "Bilan de l'an " .. y
			note = "Top 50 titres puis Top 25 albums de l'année"
			for i, r in Y.s do
				table.insert(rows, { p = i, m = "", mc = "mute", t = r.t, a = r.a, r = D.fmt(r.v) .. " pts", me = r.me == true })
			end
			table.insert(rows, { h = "Albums de l'année" })
			for i, r in Y.a do
				table.insert(rows, { p = i, m = "", mc = "mute", t = r.t, a = r.a, r = D.fmt(r.v), me = r.me == true })
			end
		end
	end
	if lw < 1 and tab ~= "ye" then
		note = "Passe une semaine : le Bloxboard se met à jour chaque semaine."
	end
	return { tab = tab, sub = sub, subs = subs, title = title, note = note, mine = mine, rows = rows }
end

return Engine
