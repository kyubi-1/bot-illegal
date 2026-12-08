-- Platine : tutoriel guidé. Mia, la manageuse, explique chaque étape dans une bulle ;
-- un anneau lumineux entoure le bouton à toucher, et l'étape avance quand le joueur fait l'action.
-- La progression est sauvegardée sur le serveur (action « tuto »), la prime est versée à la fin.
local RunService = game:GetService("RunService")
local T = require(script.Parent:WaitForChild("Theme"))
local K = require(script.Parent:WaitForChild("Kit"))
local C, new = T.C, K.new

local Tu = {}
local DONE = 99

local function hasSong(A)
	return #A.state.songs > 0
end
local function anyOut(A)
	for _, s in A.state.songs do
		if s.out then
			return true
		end
	end
	return false
end

-- t : texte ({a} = nom d'artiste) ; target : nom d'élément repéré (K.tag) ou fonction ;
-- done : condition qui fait avancer ; btn : bouton « Compris » à la place ; skipIf : étape inutile
local STEPS = {
	{
		t = "Salut {a} ! Moi c'est Mia, ta manageuse. 👋\nNotre objectif : le n°1 du Bloxboard. Je te montre comment ça marche, ça prend deux minutes.",
		btn = "C'est parti !", center = true,
	},
	{
		t = "Tout commence au studio. Touche l'onglet Studio, en bas.",
		target = "nav:Studio", skipIf = hasSong,
		done = function(A)
			return A.view == "Studio"
		end,
	},
	{
		t = "Crée ton premier son : touche « Nouveau son ».",
		target = function(A)
			return A.view ~= "Studio" and "nav:Studio" or "newSong"
		end,
		skipIf = hasSong,
		done = function(A)
			return A.wizardOpen == true
		end,
	},
	{
		t = "Choisis un titre (🎲 pour en tirer un au hasard), ton style et un thème, puis avance avec « Suivant ».\nEn cabine : appuie sur REC (ou Espace) quand le trait blanc passe dans la zone verte. 4 prises !",
		skipIf = hasSong, done = hasSong, inWizard = true,
		target = function(A)
			if A.wizardOpen then
				return nil
			end
			return A.view ~= "Studio" and "nav:Studio" or "newSong"
		end,
	},
	{
		t = "Joli ! Sors-le en single pour que le public l'écoute.\nSi tu as fermé la fenêtre : Studio › Prêts › « Sortir ».",
		target = function(A)
			if K.tags.release and K.tags.release.Parent then
				return "release"
			end
			return A.view ~= "Studio" and "nav:Studio" or nil
		end,
		skipIf = anyOut, done = anyOut,
	},
	{
		t = "Ton son sort cette semaine. Passe à la semaine suivante pour voir comment il démarre !",
		target = function(A)
			return A.view ~= "Home" and "nav:Home" or "nextWeek"
		end,
		done = function(A, ctx)
			return A.state.week > ctx.week
		end,
	},
	{
		t = "Chaque semaine, tes sons gagnent des streams, des ventes et des passages radio. Allons voir les classements : ouvre l'Appli, puis Bloxboard.",
		target = function(A)
			return A.view ~= "Phone" and "nav:Phone" or (A.app == nil and "app:bloxboard" or nil)
		end,
		done = function(A)
			return A.view == "Phone" and A.app == "bloxboard"
		end,
	},
	{
		t = "Voici le Bloxboard ! Top 100 des titres, Top Albums, Top Artistes… Entre dans le Top 100, puis vise la 1re place. Les gros succès sont certifiés Or, Platine et Diamant 💿",
		btn = "Compris",
	},
	{
		t = "Sur Carrière : 🎤 Concert (argent + fans), 📣 Promo (hype), 🎹 Bosser (talent). Chaque action coûte de l'énergie ⚡, qui se recharge chaque semaine.",
		target = "actions", btn = "Compris",
		enter = function(A)
			A.app = nil
			A.go("Home")
		end,
	},
	{
		t = "Dernières choses : dès la semaine 6, un rival va te provoquer 🥊. Dans Joueurs › Ce serveur, fais des feats et des battles avec les autres joueurs. Et le bouton 🚶 te fait visiter le QG en 3D. À toi de jouer !",
		target = "qg", btn = "Terminer  🎁 +2 000 €",
	},
}
Tu.STEPS = STEPS

local function visibleChain(o)
	local x = o
	while x and not x:IsA("ScreenGui") do
		if x:IsA("GuiObject") and not x.Visible then
			return false
		end
		x = x.Parent
	end
	return x ~= nil and x.Enabled ~= false
end

function Tu.start(A)
	local gui = new("ScreenGui", {
		Parent = A.player:WaitForChild("PlayerGui"), Name = "PlatineTuto", ResetOnSpawn = false, IgnoreGuiInset = true,
		DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})

	-- anneau + doigt
	local ring = new("Frame", { Parent = gui, BackgroundTransparency = 1, Visible = false })
	K.corner(ring, 20)
	local rs = K.stroke(ring, C.white, 3, 0)
	K.grad(rs, T.SIGNATURE, 0)
	local finger = K.text(gui, "👆", { size = 34, ax = K.CENTER, sz = UDim2.new(0, 44, 0, 44), auto = K.NONE })
	finger.Visible = false
	finger.AnchorPoint = Vector2.new(0.5, 0)

	-- bulle de Mia
	local bubble = new("Frame", {
		Parent = gui, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -100),
		Size = UDim2.new(0, 440, 0, 0), AutomaticSize = K.AUTO_Y, BackgroundColor3 = C.bg2, BackgroundTransparency = 0.03,
		Visible = false,
	})
	local bscale = new("UIScale", { Parent = bubble })
	K.corner(bubble, 24)
	K.grad(K.stroke(bubble, C.white, 1.5, 0.1), T.SIGNATURE, 0)
	K.pad(bubble, 14, 16)
	K.vlist(bubble, 10)

	local cur, ctx, built = nil, {}, nil
	local finishing = false
	local setStep

	local function finish()
		cur = DONE
		finishing = true
		bubble.Visible, ring.Visible, finger.Visible = false, false, false
		A.call("tuto", { step = DONE }, function()
			finishing = false
		end)
	end
	local function advance()
		local n = cur + 1
		while STEPS[n] and STEPS[n].skipIf and STEPS[n].skipIf(A) do
			n += 1
		end
		if n > #STEPS then
			finish()
		else
			setStep(n, true)
		end
	end
	local function build()
		for _, ch in bubble:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		local st = STEPS[cur]
		local head = K.box(bubble, UDim2.new(1, 0, 0, 40))
		local av = new("TextLabel", {
			Parent = head, Size = UDim2.new(0, 40, 0, 40), BackgroundColor3 = C.white, Text = "👩‍💼", TextSize = 22, FontFace = T.font("bold"),
		})
		K.round(av)
		K.grad(av, T.SIGNATURE, 45)
		local nm = K.text(head, "<b>Mia</b>  " .. K.span("ta manageuse · " .. cur .. "/" .. #STEPS, T.HEX.mute, 12), {
			rich = true, size = 16, sz = UDim2.new(1, -140, 1, 0), auto = K.NONE, wrap = false,
		})
		nm.Position = UDim2.new(0, 50, 0, 0)
		local skip = K.button(head, "Passer", { style = "ghost", sz = UDim2.new(0, 80, 0, 32), size = 13, padX = 0 }, function()
			A.ask("Passer le tutoriel ?", "Tu pourras le relancer depuis l'onglet Joueurs, dans « Ta partie ».", "Passer", finish)
		end)
		skip.AnchorPoint, skip.Position = Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, 0)
		local _, fill = K.progress(bubble, (cur - 1) / #STEPS, { h = 4, instant = true })
		fill.Size = UDim2.new((cur - 1) / #STEPS, 0, 1, 0)
		K.text(bubble, (string.gsub(st.t, "{a}", A.state and A.state.artist or "")), { size = 16, w = "med" })
		if st.btn then
			K.button(bubble, st.btn, { style = "primary", h = 46, size = 16 }, advance)
		end
		built = cur
	end
	function setStep(i, save)
		cur = i
		ctx = { week = A.state and A.state.week or 1 }
		local st = STEPS[i]
		if st and st.enter then
			st.enter(A)
		end
		if save then
			A.call("tuto", { step = i })
		end
		built = nil
	end
	function A.restartTuto()
		A.call("tuto", { step = 1 }, function()
			cur = nil
		end)
	end

	RunService.RenderStepped:Connect(function()
		local S = A.state
		if not (A.hasGame and S) then
			bubble.Visible, ring.Visible, finger.Visible = false, false, false
			return
		end
		local srv = S.tuto or DONE
		if cur == nil or (cur == DONE and srv == 1 and not finishing) then
			if srv >= DONE then
				cur = DONE
			else
				setStep(srv, false)
				while STEPS[cur] and STEPS[cur].skipIf and STEPS[cur].skipIf(A) and not STEPS[cur].btn do
					cur += 1
				end
				if cur > #STEPS then
					finish()
				end
			end
		end
		local st = cur and STEPS[cur]
		if not st then
			bubble.Visible, ring.Visible, finger.Visible = false, false, false
			return
		end
		if st.done and st.done(A, ctx) then
			advance()
			return
		end
		local hidden = A.pending or A.recapOpen or A.cerOpen or A.qg or A.splashOpen or A.boothOpen
			or (A.wizardOpen and not st.inWizard)
		if hidden then
			bubble.Visible, ring.Visible, finger.Visible = false, false, false
			return
		end
		if built ~= cur then
			build()
		end
		local s = A.uiScale and A.uiScale() or 1
		local vs = gui.AbsoluteSize
		bscale.Scale = s
		bubble.Size = UDim2.new(0, math.min(440, vs.X / s - 24), 0, 0)
		bubble.Visible = true

		-- cible
		local tname = type(st.target) == "function" and st.target(A) or st.target
		local obj = tname and K.tags[tname]
		local ok = obj and obj.Parent and visibleChain(obj) and obj.AbsoluteSize.X > 0
		local t = os.clock()
		local below = false
		if ok then
			local p, z = obj.AbsolutePosition, obj.AbsoluteSize
			ring.Position = UDim2.fromOffset(p.X - 6, p.Y - 6)
			ring.Size = UDim2.fromOffset(z.X + 12, z.Y + 12)
			rs.Transparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(t * 5))
			ring.Visible = true
			below = p.Y + z.Y / 2 > vs.Y * 0.5
			local bounce = math.sin(t * 6) * 6
			if below then
				finger.Text = "👇"
				finger.Position = UDim2.fromOffset(p.X + z.X / 2, p.Y - 50 + bounce)
			else
				finger.Text = "👆"
				finger.Position = UDim2.fromOffset(p.X + z.X / 2, p.Y + z.Y + 6 + bounce)
			end
			finger.Visible = true
		else
			ring.Visible, finger.Visible = false, false
		end
		-- placement de la bulle : à l'opposé de la cible
		if st.center then
			bubble.AnchorPoint, bubble.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		elseif st.top or below then
			bubble.AnchorPoint, bubble.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 74 * s)
		else
			bubble.AnchorPoint, bubble.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -100 * s)
		end
	end)
end

return Tu
