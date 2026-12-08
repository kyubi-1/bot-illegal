-- Platine : Studio (page, assistant de session en 4 étapes, cabine vocale, projets).
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local T = require(script.Parent:WaitForChild("Theme"))
local K = require(script.Parent:WaitForChild("Kit"))
local C, new = T.C, K.new

local St = {}

local STUDIO_ICON = { "🛏️", "🏠", "🎚️", "👑" }
local PROD_ICON = { "🧑‍💻", "🎧", "🎛️", "🌟" }
local STEPS = { "Concept", "Production", "Featuring", "Récap" }

local function certKind(label)
	if not label then
		return nil
	end
	return label:find("Diamant") and "dia" or label:find("Platine") and "plat" or "gold"
end
St.certKind = certKind

local function featById(A, id)
	for _, f in A.state.feats do
		if f.id == id then
			return f
		end
	end
	return nil
end
local function pot(A)
	local f = A.draft.ft and featById(A, A.draft.ft)
	return A.D.pot(A.state.skill, A.state.genre, A.draft, f and f.p)
end
local function cost(A)
	local f = A.draft.ft and featById(A, A.draft.ft)
	return A.D.cost(A.draft, (f and not f.pl) and f.p or nil)
end

---------------------------------------------------------------- cabine vocale
function St.booth(A)
	local D, d = A.D, A.draft
	local title = D.clip((d.t or ""):gsub("^%s+", ""):gsub("%s+$", ""), 30)
	local Z, SPEED = D.STUDIOS[d.st].z, D.PRODS[d.pr].s
	local G = { take = 1, accs = {}, pos = 0, dir = 1, c = 50, lock = 0, done = false }
	local col, close0 = A.screen({ z = 140 })
	A.boothOpen = true
	local function close(i)
		A.boothOpen = false
		close0(i)
	end
	K.pad(col, 40, 20, 30, 20)
	K.vlist(col, 16, Enum.HorizontalAlignment.Center)
	local v = K.vinyl(col, 120, T.SIGNATURE, C.pink)
	v.LayoutOrder = 1
	K.label(col, "Cabine vocale", C.pink).TextXAlignment = K.CENTER
	K.text(col, "« " .. title .. " »", { size = 26, w = "heavy", ax = K.CENTER })
	local dots = K.box(col, UDim2.new(1, 0, 0, 14))
	K.hlist(dots, 10, nil, Enum.HorizontalAlignment.Center)
	local dotF = {}
	for i = 1, 4 do
		dotF[i] = new("Frame", { Parent = dots, Size = UDim2.new(0, 36, 0, 8), BackgroundColor3 = C.white, BackgroundTransparency = 0.85 })
		K.round(dotF[i])
	end
	local info = K.text(col, "", { size = 15, color = C.mute, ax = K.CENTER })
	local rail = new("Frame", { Parent = col, Size = UDim2.new(1, 0, 0, 72), BackgroundColor3 = C.black, BackgroundTransparency = 0.3, ClipsDescendants = true })
	K.round(rail)
	K.stroke(rail, C.white, 1, 0.8)
	local zone = new("Frame", { Parent = rail, Size = UDim2.new(Z / 100, 0, 1, 0), BackgroundColor3 = C.mint, BackgroundTransparency = 0.7 })
	K.stroke(zone, C.mint, 2, 0)
	local sweet = new("Frame", { Parent = zone, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = C.mint, BackgroundTransparency = 0.3 })
	sweet.ZIndex = 2
	local needle = new("Frame", { Parent = rail, Size = UDim2.new(0, 4, 1, -14), Position = UDim2.new(0, -2, 0, 7), BackgroundColor3 = C.white, ZIndex = 3 })
	K.round(needle)
	local hitBtn = new("TextButton", {
		Parent = col, Size = UDim2.new(0, 128, 0, 128), BackgroundColor3 = C.white, Text = "REC",
		TextColor3 = C.white, TextSize = 26, FontFace = T.font("heavy"), AutoButtonColor = false,
	})
	K.round(hitBtn)
	K.grad(hitBtn, ColorSequence.new(C.coral, C.pink), 45)
	K.stroke(hitBtn, C.white, 4, 0.6)
	K.press(hitBtn)
	local flash = K.text(col, " ", { size = 26, w = "heavy", ax = K.CENTER, sz = UDim2.new(1, 0, 0, 32), auto = K.NONE })
	K.small(col, "Clique sur REC, ou appuie sur Espace, quand le trait blanc passe dans la zone verte.", C.dim).TextXAlignment = K.CENTER

	local conn
	local function finish()
		ContextActionService:UnbindAction("PlatineRec")
		if conn then
			conn:Disconnect()
		end
		local before = #A.state.songs
		A.call("record", { t = title, g = d.g, th = d.th, st = d.st, pr = d.pr, ft = d.ft, ex = d.ex, diss = (d.diss and A.state.rival) and true or nil, accs = G.accs }, function(res)
			close()
			if res.ok and A.state and #A.state.songs > before then
				local s = A.state.songs[#A.state.songs]
				d.t = A.randomTitle()
				d.diss = false
				d.ft = nil
				St.result(A, s)
			end
		end)
	end
	local function setZone()
		G.c = 15 + Z / 2 + math.random() * (70 - Z)
		zone.Position = UDim2.new((G.c - Z / 2) / 100, 0, 0, 0)
		info.Text = "Prise " .. G.take .. " sur 4"
		for i, f in dotF do
			if i == G.take then
				T.tween(f, 0.3, { BackgroundTransparency = 0.2 })
			end
		end
	end
	local function hit()
		if G.done or os.clock() < G.lock then
			return
		end
		G.lock = os.clock() + 0.35
		local dist, h = math.abs(G.pos - G.c), Z / 2
		local a, m, col2
		if dist <= 1.5 then
			a, m, col2 = 1, "PARFAIT ✨", C.mint
		elseif dist <= h then
			a, m, col2 = 1 - dist / h * 0.4, "BIEN", C.gold
		else
			a, m, col2 = 0.1, "RATÉ", C.coral
		end
		table.insert(G.accs, a)
		flash.Text, flash.TextColor3 = m, col2
		dotF[G.take].BackgroundColor3 = col2
		dotF[G.take].BackgroundTransparency = 0
		local sc = flash:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = flash })
		sc.Scale = 1.35
		T.tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		if G.take >= 4 then
			G.done = true
			info.Text = "Mixage en cours…"
			task.delay(0.6, finish)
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
	K.button(col, "Annuler (rien n'est payé)", { style = "ghost" }, function()
		G.done = true
		ContextActionService:UnbindAction("PlatineRec")
		if conn then
			conn:Disconnect()
		end
		close()
		A.toast("Session annulée. Rien n'a été payé.")
	end)
	setZone()
	conn = RunService.RenderStepped:Connect(function(dt)
		if G.done then
			return
		end
		G.pos += G.dir * SPEED * math.min(dt, 0.05)
		if G.pos >= 100 then
			G.pos, G.dir = 100, -1
		elseif G.pos <= 0 then
			G.pos, G.dir = 0, 1
		end
		needle.Position = UDim2.new(G.pos / 100, -2, 0, 7)
	end)
end

-- Résultat d'enregistrement
function St.result(A, s)
	local D = A.D
	local p, close = A.modal({ center = true })
	K.label(p, "Son enregistré", C.mint).TextXAlignment = K.CENTER
	local cv = K.cover(p, s.t, 150, { D = D, radius = 24 })
	cv.LayoutOrder = cv.LayoutOrder
	K.text(p, s.t, { size = 26, w = "heavy", ax = K.CENTER })
	K.text(p, s.genre .. " · " .. (D.THEME_ICON[s.th] or "") .. " " .. s.th .. (s.feat and (" · feat. " .. s.feat) or ""), { size = 14, color = C.mute, ax = K.CENTER })
	local q = K.gradText(p, "0", 64, s.q >= 80 and T.MINTSEQ or (s.q >= 60 and T.SIGNATURE or T.GOLDSEQ), { ax = K.CENTER })
	K.text(p, "QUALITÉ / 100", { size = 12, w = "heavy", color = C.mute, ax = K.CENTER })
	local nv = Instance.new("NumberValue")
	nv.Changed:Connect(function(x)
		q.Text = tostring(math.round(x))
	end)
	T.tween(nv, 1.1, { Value = s.q })
	local r = K.box(p, UDim2.new(1, 0, 0, 52))
	K.hlist(r, 10)
	K.button(r, "Plus tard", { sz = UDim2.new(0.42, -5, 1, 0) }, close)
	K.tag(K.button(r, "Sortir en single 🚀", { style = "primary", sz = UDim2.new(0.58, -5, 1, 0), size = 16 }, function()
		close()
		A.call("release", { id = s.id })
	end), "release")
end

---------------------------------------------------------------- assistant de session
function St.wizard(A)
	local D, d = A.D, A.draft
	if d.ft and not featById(A, d.ft) then
		d.ft = nil -- featuring consommé ou plus disponible
	end
	local step = 1
	local col, close0 = A.screen({ z = 130 })
	A.wizardOpen = true
	local function close(i)
		A.wizardOpen = false
		close0(i)
	end

	local top = K.box(col, UDim2.new(1, 0, 0, 120))
	K.pad(top, 16, 16, 0, 16)
	local back = K.button(top, "←", { sz = UDim2.new(0, 44, 0, 44), padX = 0, size = 20 }, function()
		close()
	end)
	back.Position = UDim2.new(0, 0, 0, 0)
	local tl = K.text(top, "Session studio", { size = 22, w = "heavy", sz = UDim2.new(1, -170, 0, 44), auto = K.NONE, wrap = false })
	tl.Position = UDim2.new(0, 56, 0, 0)
	local money = K.badge(top, D.eur(A.state.money), C.mint, { h = 32, size = 14 })
	money.AnchorPoint, money.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 6)
	local stepper = K.box(top, UDim2.new(1, 0, 0, 50), { Position = UDim2.new(0, 0, 0, 58) })

	local body = new("ScrollingFrame", {
		Parent = col, Position = UDim2.new(0, 0, 0, 120), Size = UDim2.new(1, 0, 1, -(120 + 96)),
		BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = K.AUTO_Y, ScrollBarThickness = 3,
		ZIndex = col.ZIndex,
	})
	K.pad(body, 6, 16, 20, 16)
	K.vlist(body, 12)

	local footer = K.glass(col, { sz = UDim2.new(1, -24, 0, 72), pad = 10, layout = false, transp = 0.88, radius = 36 })
	footer.AnchorPoint, footer.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -14)
	footer.BackgroundColor3 = C.bg2
	footer.BackgroundTransparency = 0.1

	local draw
	local function drawStepper()
		for _, ch in stepper:GetChildren() do
			ch:Destroy()
		end
		local track = new("Frame", { Parent = stepper, Position = UDim2.new(0, 20, 0, 15), Size = UDim2.new(1, -40, 0, 3), BackgroundColor3 = C.white, BackgroundTransparency = 0.85 })
		local fill = new("Frame", { Parent = track, Size = UDim2.new((step - 1) / 3, 0, 1, 0), BackgroundColor3 = C.white })
		K.grad(fill, T.SIGNATURE, 0)
		for i, name in STEPS do
			local x = (i - 1) / 3
			local on, done = i == step, i < step
			local dot = new("TextLabel", {
				Parent = stepper, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, (1 - 2 * x) * 20, 0, 0),
				Size = UDim2.new(0, 32, 0, 32), BackgroundColor3 = C.white, BackgroundTransparency = (on or done) and 0 or 0.85,
				Text = done and "✓" or tostring(i), TextColor3 = (on or done) and C.white or C.mute, TextSize = 14, FontFace = T.font("heavy"),
			})
			K.round(dot)
			if on or done then
				K.grad(dot, T.SIGNATURE, 45)
			end
			local lb = K.text(stepper, name, { size = 11, w = "heavy", ax = K.CENTER, sz = UDim2.new(0, 80, 0, 14), auto = K.NONE, color = on and C.white or C.mute })
			lb.AnchorPoint, lb.Position = Vector2.new(0.5, 0), UDim2.new(x, (1 - 2 * x) * 20, 0, 36)
		end
	end

	local function stepConcept()
		K.title(body, "💡 Concept", 24)
		K.label(body, "Titre")
		local r = K.box(body, UDim2.new(1, 0, 0, 52))
		local inp = K.input(r, d.t, "Titre du son", 30, function(t)
			d.t = t
		end, { sz = UDim2.new(1, -62, 1, 0) })
		local dice = K.button(r, "🎲", { sz = UDim2.new(0, 52, 0, 52), padX = 0, size = 22 }, function()
			d.t = A.randomTitle()
			inp.Text = d.t
		end)
		dice.Position = UDim2.new(1, -52, 0, 0)
		K.label(body, "Style")
		K.chips(body, D.GENRES, d.g, function(g)
			d.g = g
			draw()
		end, nil, function(g)
			return D.GENRE_ICON[g]
		end)
		if d.g == A.state.genre then
			K.small(body, "✓ Ton style de prédilection : +3 de potentiel et +8 % de streams.", C.mint)
		end
		K.label(body, "Thème")
		local g = K.grid(body, 4, 78, 8)
		for _, th in D.THEMES do
			local on = th == d.th
			local b = new("TextButton", {
				Parent = g, BackgroundColor3 = C.white, BackgroundTransparency = on and 0.86 or 0.95, AutoButtonColor = false, Text = "",
			})
			K.corner(b, 16)
			local st = K.stroke(b, on and C.pink or C.white, on and 2 or 1, on and 0 or 0.88)
			if on then
				K.grad(st, T.SIGNATURE, 0)
			end
			local ic = K.text(b, D.THEME_ICON[th], { size = 26, ax = K.CENTER, sz = UDim2.new(1, 0, 0, 34), auto = K.NONE })
			ic.Position = UDim2.new(0, 0, 0, 10)
			local nm = K.text(b, th, { size = 12, w = "heavy", ax = K.CENTER, sz = UDim2.new(1, -6, 0, 18), auto = K.NONE, wrap = false })
			nm.Position = UDim2.new(0, 3, 0, 50)
			K.press(b)
			b.Activated:Connect(function()
				d.th = th
				draw()
			end)
		end
		K.label(body, "Contenu")
		K.segmented(body, { { false, "Clean (radio)" }, { true, "Explicite 🅴" } }, d.ex, function(v)
			d.ex = v
			draw()
		end)
		K.small(body, d.ex and "Explicite : +6 % de streams, mais la radio le diffuse deux fois moins." or "Clean : diffusion radio normale.")
		local R = A.state.rival
		if R then
			K.label(body, "Clash")
			K.segmented(body, { { false, "Son normal" }, { true, "🥊 Diss track" } }, d.diss == true, function(v)
				d.diss = v
				draw()
			end)
			if d.diss then
				K.small(body, string.format("Ce son vise %s. À sa sortie en single, le public tranche : gagne et tu prends des fans, perds et ta hype chute.%s",
					R.n, R.beef and " Tu réponds à son diss : bonus de riposte !" or ""), C.pink)
			end
		else
			d.diss = false
		end
	end

	local function stepProd()
		K.title(body, "🎚️ Production", 24)
		K.label(body, "Studio")
		for i, s in D.STUDIOS do
			K.option(body, {
				icon = STUDIO_ICON[i], title = s.n, sub = "+" .. s.p .. " potentiel · zone de visée " .. s.z .. " %",
				right = s.c > 0 and D.eur(s.c) or "Gratuit", selected = d.st == i,
			}, function()
				d.st = i
				draw()
			end)
		end
		K.label(body, "Production")
		for i, p in D.PRODS do
			K.option(body, {
				icon = PROD_ICON[i], title = p.n, sub = "+" .. p.p .. " potentiel · trait " .. (p.s >= 100 and "très rapide" or p.s >= 85 and "rapide" or p.s >= 65 and "posé" or "lent"),
				right = p.c > 0 and D.eur(p.c) or "Gratuit", selected = d.pr == i,
			}, function()
				d.pr = i
				draw()
			end)
		end
	end

	local function stepFeat()
		K.title(body, "🎤 Featuring", 24)
		K.small(body, "Un invité populaire augmente le potentiel et t'ouvre ses fans dans sa région.")
		K.option(body, { icon = "🙅", title = "Personne", sub = "Solo, 100 % toi", right = "Gratuit", selected = d.ft == nil }, function()
			d.ft = nil
			draw()
		end)
		for _, f in A.state.feats do
			K.option(body, {
				icon = f.pl and "🤝" or "⭐", title = f.n, sub = (f.pl and "Joueur du serveur · " or "") .. f.g .. " · popularité " .. math.round(f.p) .. " · " .. D.RN[f.r],
				right = f.c > 0 and D.eur(f.c) or "Offert", selected = d.ft == f.id,
			}, function()
				d.ft = f.id
				draw()
			end)
		end
	end

	local function stepRecap()
		local p, c = pot(A), cost(A)
		K.title(body, "📋 Récap", 24)
		local card = K.glass(body, { gap = 6, pad = 20 })
		card:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Center
		K.label(card, "Potentiel").TextXAlignment = K.CENTER
		K.gradText(card, tostring(p), 72, p >= 80 and T.MINTSEQ or T.SIGNATURE, { ax = K.CENTER })
		K.progress(card, p / 100, { h = 10 })
		K.small(card, "La qualité finale dépend de ta précision en cabine (jusqu'à -45 %).").TextXAlignment = K.CENTER
		local f = d.ft and featById(A, d.ft)
		local list = K.glass(body, { gap = 8 })
		for _, x in {
			{ "Titre", d.t },
			{ "Style", (D.GENRE_ICON[d.g] or "") .. " " .. d.g },
			{ "Thème", (D.THEME_ICON[d.th] or "") .. " " .. d.th },
			{ "Contenu", d.ex and "Explicite" or "Clean" },
			{ "Studio", D.STUDIOS[d.st].n },
			{ "Production", D.PRODS[d.pr].n },
			{ "Featuring", f and f.n or "Personne" },
			{ "Clash", (d.diss and A.state.rival) and ("🥊 contre " .. A.state.rival.n) or "—" },
		} do
			local r = K.box(list, UDim2.new(1, 0, 0, 22))
			K.text(r, x[1], { size = 14, color = C.mute, sz = UDim2.new(0.4, 0, 1, 0), auto = K.NONE })
			local v = K.text(r, x[2], { size = 15, w = "heavy", ax = K.RIGHT, sz = UDim2.new(0.6, 0, 1, 0), auto = K.NONE, wrap = false })
			v.Position = UDim2.fromScale(0.4, 0)
		end
		K.line(list)
		local tot = K.box(list, UDim2.new(1, 0, 0, 30))
		K.text(tot, "Coût total", { size = 17, w = "heavy", sz = UDim2.new(0.5, 0, 1, 0), auto = K.NONE })
		local tv = K.text(tot, c > 0 and D.eur(c) or "Gratuit", { size = 20, w = "heavy", ax = K.RIGHT, color = A.state.money >= c and C.mint or C.coral, sz = UDim2.new(0.5, 0, 1, 0), auto = K.NONE })
		tv.Position = UDim2.fromScale(0.5, 0)
		K.small(list, "Tu ne paies qu'à la fin de l'enregistrement.", C.dim)
	end

	function draw()
		local pos = body.CanvasPosition
		for _, ch in body:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		for _, ch in footer:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		drawStepper()
		if step == 1 then
			stepConcept()
		elseif step == 2 then
			stepProd()
		elseif step == 3 then
			stepFeat()
		else
			stepRecap()
		end
		task.defer(function()
			body.CanvasPosition = pos
		end)
		local fr = K.box(footer, UDim2.fromScale(1, 1))
		K.hlist(fr, 10)
		if step > 1 then
			K.button(fr, "Retour", { sz = UDim2.new(0.34, -5, 1, 0) }, function()
				step -= 1
				body.CanvasPosition = Vector2.zero
				draw()
			end)
		end
		local w = step > 1 and UDim2.new(0.66, -5, 1, 0) or UDim2.new(1, 0, 1, 0)
		if step < 4 then
			K.button(fr, "Suivant  ›", { style = "primary", sz = w, size = 17 }, function()
				if step == 1 and (D.clip((d.t or ""):gsub("^%s+", ""), 30) == "") then
					A.toast("Donne un titre à ton son.")
					return
				end
				step += 1
				body.CanvasPosition = Vector2.zero
				draw()
			end)
		else
			local c = cost(A)
			K.button(fr, "Entrer en cabine  🎙️", {
				style = "primary", sz = w, size = 17, disabled = A.state.money < c or (A.state.drafts or 0) >= D.MAX_DRAFTS,
				why = (A.state.drafts or 0) >= D.MAX_DRAFTS and "Trop de sons en attente : sors-en quelques-uns." or "Pas assez d'argent.",
			}, function()
				close(true)
				St.booth(A)
			end)
		end
	end
	draw()
end

---------------------------------------------------------------- projets (EP / album)
function St.project(A)
	local D = A.D
	local sel, order = {}, {}
	local p, close = A.modal({ dismiss = true })
	K.title(p, "💿 Nouveau projet", 24)
	K.small(p, "3 à 6 titres : EP. 7 titres ou plus : album. Les inédits sortent avec le projet.")
	local tb = K.input(p, D.AL[math.random(#D.AL)], "Titre du projet", 30)
	local list = K.box(p, nil)
	K.vlist(list, 6)
	local info = K.text(p, "", { size = 14, w = "bold" })
	local goBtn
	local function refresh()
		local n = #order
		info.Text = n < 3 and string.format("%d titre%s choisi%s · il en faut au moins 3", n, n > 1 and "s" or "", n > 1 and "s" or "")
			or string.format("%s de %d titres", n >= 7 and "Album" or "EP", n)
		info.TextColor3 = n < 3 and C.mute or C.mint
		if goBtn then
			goBtn.TextTransparency = n < 3 and 0.5 or 0
		end
	end
	for _, s in A.state.songs do
		if not s.inAlb then
			local b = new("TextButton", {
				Parent = list, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = K.AUTO_Y, BackgroundColor3 = C.white,
				BackgroundTransparency = 0.95, Text = "", AutoButtonColor = false,
			})
			K.corner(b, 14)
			local st = K.stroke(b, C.white, 1, 0.88)
			K.pad(b, 8, 10)
			K.hlist(b, 10)
			K.cover(b, s.t, 42, { D = D })
			K.text(b, "<b>" .. K.esc(s.t) .. "</b>\n" .. K.span("qualité " .. s.q .. " · " .. (s.out and "déjà sorti" or "inédit"), T.HEX.mute, 13), { rich = true, sz = UDim2.new(1, -96, 0, 0) })
			local check = new("TextLabel", { Parent = b, Size = UDim2.new(0, 26, 0, 26), BackgroundColor3 = C.white, BackgroundTransparency = 0.9, Text = "", TextColor3 = C.white, TextSize = 15, FontFace = T.font("heavy") })
			K.round(check)
			b.Activated:Connect(function()
				if sel[s.id] then
					sel[s.id] = nil
					table.remove(order, table.find(order, s.id))
					st.Color, st.Transparency = C.white, 0.88
					check.Text, check.BackgroundTransparency = "", 0.9
					check.BackgroundColor3 = C.white
				else
					sel[s.id] = true
					table.insert(order, s.id)
					st.Color, st.Transparency = C.pink, 0
					check.Text, check.BackgroundTransparency = "✓", 0
					check.BackgroundColor3 = C.pink
				end
				refresh()
			end)
		end
	end
	local r = K.box(p, UDim2.new(1, 0, 0, 52))
	K.hlist(r, 10)
	K.button(r, "Annuler", { sz = UDim2.new(0.4, -5, 1, 0) }, close)
	goBtn = K.button(r, "Sortir le projet", { style = "primary", sz = UDim2.new(0.6, -5, 1, 0), size = 16 }, function()
		if #order < 3 then
			A.toast("Choisis au moins 3 titres.")
			return
		end
		close()
		A.call("project", { title = tb.Text, ids = order })
	end)
	refresh()
end

---------------------------------------------------------------- page Studio
local TABS = { { "ready", "Prêts" }, { "albums", "Projets" }, { "out", "Sortis" } }

local function songMeta(D, s)
	local parts = {}
	if s.feat then
		table.insert(parts, "feat. " .. K.esc(s.feat))
	end
	table.insert(parts, K.esc(s.genre) .. " · " .. K.esc(s.th))
	if s.ex then
		table.insert(parts, "🅴")
	end
	return table.concat(parts, " · ")
end

function St.page(A)
	local D, S, page = A.D, A.state, A.page
	K.title(page, "Studio", 30)

	-- Talent
	local tc = K.glass(page, { gap = 10 })
	local tr = K.box(tc, UDim2.new(1, 0, 0, 44))
	local tl = K.text(tr, "🎹 Talent  " .. K.span(S.skill .. " / 100", T.HEX.mute, 15), { rich = true, size = 18, w = "heavy", sz = UDim2.new(1, -150, 1, 0), auto = K.NONE })
	tl.Position = UDim2.new(0, 0, 0, 0)
	local c = D.costs(S.fans, S.skill)
	local bb = K.button(tr, "Bosser · " .. D.eur(c.train.m), { h = 40, size = 14, disabled = S.energy < c.train.e or S.money < c.train.m, why = S.energy < c.train.e and "Trop fatigué." or "Pas assez d'argent." }, function()
		A.call("act", { k = "train" })
	end)
	bb.AnchorPoint, bb.Position = Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, 0)
	K.progress(tc, S.skill / 100, { h = 10, seq = T.COOL })
	K.small(tc, "Chaque point de talent ajoute du potentiel à tous tes prochains sons.", C.dim)

	-- Grandes actions
	local g = K.box(page, UDim2.new(1, 0, 0, 132))
	K.hlist(g, 12)
	local avail = 0
	for _, s in S.songs do
		if not s.inAlb then
			avail += 1
		end
	end
	for i, a in {
		{ "🎵", "Nouveau son", "Assistant 4 étapes + cabine vocale", T.SIGNATURE, function()
			St.wizard(A)
		end, false },
		{ "💿", "Nouveau projet", avail >= 3 and (avail .. " titres disponibles") or "Il faut 3 sons hors album", T.COOL, function()
			St.project(A)
		end, avail < 3 },
	} do
		local b = new("TextButton", { Parent = g, Size = UDim2.new(0.5, -6, 1, 0), BackgroundColor3 = C.white, AutoButtonColor = false, Text = "" })
		K.corner(b, 24)
		K.grad(b, a[4], 35, NumberSequence.new(a[6] and 0.75 or 0.1))
		K.stroke(b, C.white, 1, 0.75)
		K.pad(b, 16)
		K.vlist(b, 2)
		K.text(b, a[1], { size = 34 })
		K.text(b, a[2], { size = 19, w = "heavy" })
		K.text(b, a[3], { size = 12, w = "bold", color = C.white, transp = 0.25 })
		K.press(b)
		b.Activated:Connect(function()
			if a[6] then
				A.toast("Il faut au moins 3 sons hors album.")
				return
			end
			a[5]()
		end)
		if i == 1 then
			b.LayoutOrder = 1
			K.tag(b, "newSong")
		end
	end

	-- Listes
	local nReady = 0
	for _, s in S.songs do
		if not s.out then
			nReady += 1
		end
	end
	K.segmented(page, { { "ready", "Prêts (" .. nReady .. ")" }, { "albums", "Projets (" .. #S.albums .. ")" }, { "out", "Sortis" } }, A.studioTab, function(k)
		A.studioTab = k
		A.render(true)
	end)
	local box = K.glass(page, { gap = 6, pad = 10 })
	if A.studioTab == "ready" then
		if nReady == 0 then
			K.small(box, "Aucun son en attente. Lance une session !")
		end
		for i = #S.songs, 1, -1 do
			local s = S.songs[i]
			if not s.out then
				K.row(box, {
					left = function(r)
						K.cover(r, s.t, 52, { D = D })
					end,
					lw = 52, rw = 96,
					text = "<b>" .. K.esc(s.t) .. "</b>  " .. K.span("Q" .. s.q, s.q >= 80 and T.HEX.mint or T.HEX.gold, 13, "heavy") .. "\n" .. K.span(songMeta(D, s), T.HEX.mute, 13),
					right = function(r)
						K.button(r, "Sortir", { style = "primary", sz = UDim2.new(0, 96, 0, 40), size = 14, padX = 4 }, function()
							A.call("release", { id = s.id })
						end)
					end,
				})
			end
		end
	elseif A.studioTab == "albums" then
		if #S.albums == 0 then
			K.small(box, "Regroupe au moins 3 sons pour sortir un EP, 7 pour un album.")
		end
		for i = #S.albums, 1, -1 do
			local a = S.albums[i]
			K.row(box, {
				left = function(r)
					K.cover(r, a.t, 64, { D = D })
				end,
				lw = 64, rw = 84,
				text = "<b>" .. K.esc(a.t) .. "</b>  " .. K.span(a.ty, T.HEX.violet, 12, "heavy") .. "\n"
					.. K.span(a.n .. " titres · sem. " .. a.rel .. " · pic " .. (a.pp and ("n°" .. a.pp) or "—"), T.HEX.mute, 13)
					.. (a.cert and ("\n" .. K.span("💿 " .. a.cert, T.HEX.gold, 12, "heavy")) or ""),
				right = function(r)
					K.text(r, "<b>" .. D.fmt(a.tot) .. "</b>\n" .. K.span("ventes", T.HEX.mute, 12), { rich = true, ax = K.RIGHT, sz = UDim2.new(0, 84, 0, 0) })
				end,
			})
		end
	else
		local any = false
		for i = #S.songs, 1, -1 do
			local s = S.songs[i]
			if s.out then
				any = true
				K.row(box, {
					left = function(r)
						K.cover(r, s.t, 52, { D = D })
					end,
					lw = 52, rw = 84,
					text = "<b>" .. K.esc(s.t) .. "</b>" .. (s.lp and ("  " .. K.span("#" .. s.lp, T.HEX.coral, 13, "heavy")) or "") .. "\n"
						.. K.span((s.single and "Single" or "Album") .. " · sem. " .. s.rel .. " · pic " .. (s.pp and ("n°" .. s.pp) or "—"), T.HEX.mute, 13)
						.. (s.cert and ("\n" .. K.span("💿 " .. s.cert, T.HEX.gold, 12, "heavy")) or ""),
					right = function(r)
						K.text(r, "<b>" .. D.fmt(s.tot) .. "</b>\n" .. K.span("streams", T.HEX.mute, 12), { rich = true, ax = K.RIGHT, sz = UDim2.new(0, 84, 0, 0) })
					end,
				})
			end
		end
		if not any then
			K.small(box, "Pas encore de sortie.")
		end
	end
end

return St
