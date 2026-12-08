-- Platine : serveur. Sauvegardes, classement, filtrage du texte et actions des joueurs.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local TextService = game:GetService("TextService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Folder = ReplicatedStorage:WaitForChild("Platine")
local D = require(Folder:WaitForChild("Data"))
local Engine = require(script.Parent:WaitForChild("Engine"))

local Remote = Instance.new("RemoteFunction")
Remote.Name = "Remote"
Remote.Parent = Folder
-- Notifications serveur → client (invitations, battles, annonces)
local Push = Instance.new("RemoteEvent")
Push.Name = "Push"
Push.Parent = Folder

---------------------------------------------------------------- DataStores
local Saves, Board, BoardInfo
local dsOk = pcall(function()
	Saves = DataStoreService:GetDataStore("PlatineSaves_v1")
	Board = DataStoreService:GetOrderedDataStore("PlatineFans_v1")
	BoardInfo = DataStoreService:GetDataStore("PlatineBoard_v1")
end)
if not dsOk then
	warn("[Platine] DataStores indisponibles : publie le jeu et active « Enable Studio Access to API Services ».")
end

local function retry(n, f)
	local ok, res
	for i = 1, n do
		ok, res = pcall(f)
		if ok then
			return true, res
		end
		task.wait(i)
	end
	return false, res
end

local invites = {} -- [UserId invité] = { [UserId de l'invitant] = { k = "feat" | "battle", t = os.clock() } }
local sessions = {} -- [Player] = { S, C, loaded, dirty, busy, canSave }

local function boardEntry(S)
	return {
		artist = S.artist, genre = S.genre, week = S.week, peak = S.best or 0, peakA = S.bestA or 0,
		awards = #S.awards, fans = math.floor(Engine.fans(S)),
	}
end

local function save(player, ses)
	if not dsOk or not ses.canSave or not ses.dirty then
		return
	end
	ses.dirty = false
	local key = tostring(player.UserId)
	local S = ses.S
	local ok, err
	if S then
		ok, err = retry(3, function()
			Saves:SetAsync(key, S, { player.UserId })
		end)
		if ok then
			local e = boardEntry(S)
			pcall(function()
				Board:SetAsync(key, e.fans)
			end)
			pcall(function()
				BoardInfo:SetAsync(key, e)
			end)
		end
	else
		ok, err = retry(3, function()
			Saves:RemoveAsync(key)
		end)
		pcall(function()
			Board:RemoveAsync(key)
		end)
	end
	if not ok then
		ses.dirty = true
		warn("[Platine] Échec de sauvegarde pour", player.Name, err)
	end
end

local function setLeaderstat(player, ses)
	local ls = player:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Fans")
	if v then
		v.Value = ses.S and math.floor(Engine.fans(ses.S)) or 0
	end
end

Players.PlayerAdded:Connect(function(player)
	local ses = { loaded = false, dirty = false, busy = false, canSave = dsOk }
	sessions[player] = ses
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local fv = Instance.new("IntValue")
	fv.Name = "Fans"
	fv.Parent = ls
	ls.Parent = player

	if dsOk then
		local ok, data = retry(3, function()
			return Saves:GetAsync(tostring(player.UserId))
		end)
		if ok then
			if type(data) == "table" and type(data.fansR) == "table" then
				ses.S = Engine.fix(data)
				ses.f0 = Engine.fans(ses.S)
				ses.C = Engine.charts(ses.S, false)
			end
		else
			-- Ne jamais écraser une vraie sauvegarde qu'on n'a pas pu lire.
			ses.canSave = false
			warn("[Platine] Lecture de la sauvegarde impossible pour", player.Name)
		end
	end
	ses.loaded = true
	setLeaderstat(player, ses)
end)

Players.PlayerRemoving:Connect(function(player)
	local ses = sessions[player]
	if ses then
		save(player, ses)
	end
	sessions[player] = nil
	invites[player.UserId] = nil
end)

game:BindToClose(function()
	local n = 0
	for player, ses in sessions do
		n += 1
		task.spawn(function()
			save(player, ses)
			n -= 1
		end)
	end
	local t = os.clock()
	while n > 0 and os.clock() - t < 25 do
		task.wait(0.2)
	end
end)

task.spawn(function()
	while true do
		task.wait(60)
		for player, ses in sessions do
			if ses.dirty then
				task.spawn(save, player, ses)
			end
		end
	end
end)

---------------------------------------------------------------- classement
local boardRows, boardNote, infoCache = {}, "Classement en cours de chargement…", {}
local function refreshBoard()
	if not dsOk then
		boardNote = "Le classement en ligne n'est pas disponible ici (DataStores désactivés)."
		return
	end
	local ok, page = pcall(function()
		return Board:GetSortedAsync(false, 50):GetCurrentPage()
	end)
	if not ok then
		boardNote = "Classement injoignable pour le moment."
		return
	end
	local fetched, rows = 0, {}
	for _, entry in page do
		local id = tonumber(entry.key)
		local live = id and Players:GetPlayerByUserId(id)
		local ses = live and sessions[live]
		local info = ses and ses.S and boardEntry(ses.S) or infoCache[entry.key]
		if not info and fetched < 10 then
			fetched += 1
			local ok2, res = pcall(function()
				return BoardInfo:GetAsync(entry.key)
			end)
			if ok2 and type(res) == "table" then
				infoCache[entry.key] = res
				info = res
			end
		end
		info = info or {}
		table.insert(rows, {
			id = id, artist = info.artist or "Artiste", genre = info.genre or "", week = info.week or 1,
			peak = info.peak or 0, awards = info.awards or 0, fans = entry.value,
		})
	end
	boardRows = rows
	boardNote = "Classés par nombre de fans. Mis à jour toutes les 2 minutes."
end
task.spawn(function()
	while true do
		refreshBoard()
		task.wait(120)
	end
end)

---------------------------------------------------------------- texte
local function clean(s, maxLen)
	if type(s) ~= "string" then
		return nil
	end
	if not utf8.len(s) then
		return nil
	end
	s = s:gsub("[%c]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	s = D.clip(s, maxLen)
	if #s == 0 then
		return nil
	end
	return s
end

-- Filtre Roblox obligatoire : le texte saisi est visible des autres joueurs.
local function filterText(s, userId)
	local ok, res = pcall(function()
		return TextService:FilterStringAsync(s, userId):GetNonChatStringForBroadcastAsync()
	end)
	if ok and type(res) == "string" then
		return res
	end
	return nil
end

---------------------------------------------------------------- actions
local function num(x)
	return type(x) == "number" and x == x and x or nil
end

local handlers = {}

handlers.init = function()
	return { readonly = true }
end

handlers.create = function(player, ses, p)
	if ses.S then
		return { toast = "Tu as déjà une carrière en cours." }
	end
	local name = clean(p.name, 24)
	if not name or utf8.len(name) < 2 then
		return { toast = "Choisis un nom d'artiste (2 lettres minimum)." }
	end
	if not table.find(D.GENRES, p.genre) or not D.RN[p.home] then
		return { toast = "Choix invalide." }
	end
	local filtered = filterText(name, player.UserId)
	if not filtered then
		return { toast = "Le filtre de texte ne répond pas. Réessaie dans un instant." }
	end
	ses.S = Engine.new(filtered, p.genre, p.home)
	ses.f0 = Engine.fans(ses.S)
	ses.C = Engine.charts(ses.S, false)
	return { ok = true }
end

handlers.next = function(_, ses)
	ses.C = Engine.nextWeek(ses.S)
	return { ok = true }
end

handlers.act = function(_, ses, p)
	local msg, ok = Engine.act(ses.S, p.k)
	return { ok = ok, toast = msg }
end

handlers.record = function(player, ses, p)
	local t = clean(p.t, 30)
	if not t then
		return { toast = "Donne un titre à ton son." }
	end
	local filtered = filterText(t, player.UserId)
	if not filtered then
		return { toast = "Le filtre de texte ne répond pas. Réessaie dans un instant." }
	end
	local d = {
		t = filtered, g = p.g, th = p.th, st = num(p.st), pr = num(p.pr),
		ft = type(p.ft) == "string" and p.ft or nil, ex = p.ex == true, diss = p.diss == true,
	}
	local msg, ok = Engine.record(ses.S, d, type(p.accs) == "table" and p.accs or {})
	return { ok = ok, toast = msg }
end

handlers.release = function(_, ses, p)
	local msg, ok = Engine.release(ses.S, p.id)
	return { ok = ok, toast = msg }
end

handlers.project = function(player, ses, p)
	local t = clean(p.title, 30) or D.AL[math.random(#D.AL)]
	local filtered = filterText(t, player.UserId)
	if not filtered then
		return { toast = "Le filtre de texte ne répond pas. Réessaie dans un instant." }
	end
	local msg, ok = Engine.project(ses.S, filtered, type(p.ids) == "table" and p.ids or {})
	return { ok = ok, toast = msg }
end

handlers.sign = function(_, ses, p)
	local msg, ok = Engine.sign(ses.S, p.id)
	return { ok = ok, toast = msg }
end

handlers.breakLabel = function(_, ses)
	local msg, ok = Engine.breakLabel(ses.S)
	return { ok = ok, toast = msg }
end

handlers.tour = function(_, ses, p)
	local msg, ok = Engine.startTour(ses.S, p.r, num(p.v), num(p.p))
	return { ok = ok, toast = msg }
end

handlers.merch = function(_, ses, p)
	local msg, ok = Engine.buyMerch(ses.S, p.k, num(p.n))
	return { ok = ok, toast = msg }
end

handlers.tuto = function(_, ses, p)
	local msg, ok = Engine.tuto(ses.S, p.step)
	return { ok = ok, toast = msg }
end

handlers.cerSeen = function(_, ses)
	if ses.S.cer then
		ses.S.cer.seen = true
	end
	return { ok = true }
end

handlers.charts = function(_, ses, p)
	return { chart = Engine.chartView(ses.S, ses.C, p.tab, p.sub), readonly = true }
end

---------------------------------------------------------------- multijoueur : joueurs du serveur
local function serverRows(player)
	local rows = {}
	for pl, ses in sessions do
		if ses.S and pl.Parent then
			local F = math.floor(Engine.fans(ses.S))
			table.insert(rows, {
				id = pl.UserId, artist = ses.S.artist, genre = ses.S.genre, fans = F,
				gain = math.max(0, F - (ses.f0 or F)), me = pl == player, week = ses.S.week,
			})
		end
	end
	table.sort(rows, function(a, b)
		return a.gain > b.gain or (a.gain == b.gain and a.fans > b.fans)
	end)
	return rows
end

handlers.board = function(player)
	local rows = {}
	for _, r in boardRows do
		local c = table.clone(r)
		c.me = r.id == player.UserId
		table.insert(rows, c)
	end
	return { board = { rows = rows, note = boardNote, server = serverRows(player) }, readonly = true }
end

local INVITE_TTL = 90
local function liveSession(id)
	local pl = Players:GetPlayerByUserId(tonumber(id) or 0)
	local ses = pl and sessions[pl]
	if pl and ses and ses.S then
		return pl, ses
	end
	return nil
end

-- Écran de la scène 3D (voir World) : affiche la dernière battle
local function stageShow(text)
	local w = workspace:FindFirstChild("PlatineWorld")
	local scr = w and w:FindFirstChild("StageScreen")
	local lbl = scr and scr:FindFirstChild("Body", true)
	if lbl then
		lbl.Text = text
	end
end

-- Place les deux personnages face à face sur la scène
local function toStage(pl, x)
	pcall(function()
		local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.CFrame = CFrame.new(x, 6, -44) * CFrame.Angles(0, x < 0 and math.rad(-90) or math.rad(90), 0)
		end
	end)
end

handlers.invite = function(player, ses, p)
	local k = p.k == "battle" and "battle" or "feat"
	local to, tses = liveSession(p.to)
	if not to or to == player then
		return { toast = "Ce joueur n'est plus disponible.", readonly = true }
	end
	if k == "battle" and ses.S.energy < 20 then
		return { toast = "Il faut 20 d'énergie pour une battle.", readonly = true }
	end
	invites[to.UserId] = invites[to.UserId] or {}
	local prev = invites[to.UserId][player.UserId]
	if prev and os.clock() - prev.t < 20 then
		return { toast = "Invitation déjà envoyée, attends sa réponse.", readonly = true }
	end
	invites[to.UserId][player.UserId] = { k = k, t = os.clock() }
	Push:FireClient(to, {
		k = "invite", kind = k, from = player.UserId, artist = ses.S.artist, genre = ses.S.genre,
		fans = math.floor(Engine.fans(ses.S)),
	})
	local what = k == "battle" and "Défi de battle envoyé à " or "Invitation de featuring envoyée à "
	return { toast = what .. tses.S.artist .. ".", readonly = true }
end

handlers.answer = function(player, ses, p)
	local mine = invites[player.UserId]
	local from = tonumber(p.from)
	local inv = mine and from and mine[from]
	if not inv or os.clock() - inv.t > INVITE_TTL then
		return { toast = "Cette invitation a expiré.", readonly = true }
	end
	mine[from] = nil
	local fp, fses = liveSession(from)
	if not fp then
		return { toast = "Ce joueur a quitté le serveur.", readonly = true }
	end
	if p.ok ~= true then
		Push:FireClient(fp, { k = "toast", t = ses.S.artist .. " a décliné ton invitation." })
		return { toast = "Invitation déclinée.", readonly = true }
	end
	local A, B = fses.S, ses.S
	if inv.k == "feat" then
		Engine.addPlayerFeat(A, player.UserId, B.artist, B.genre, B.home, Engine.fans(B))
		Engine.addPlayerFeat(B, fp.UserId, A.artist, A.genre, A.home, Engine.fans(A))
		fses.dirty = true
		Push:FireClient(fp, { k = "refresh", t = "🤝 " .. B.artist .. " accepte le featuring ! Choisis-le à l'étape Featuring du Studio." })
		return { toast = "🤝 Featuring conclu avec " .. A.artist .. " : choisis-le à l'étape Featuring du Studio." }
	end
	-- battle
	if A.energy < 20 or B.energy < 20 then
		Push:FireClient(fp, { k = "toast", t = "Battle annulée : il faut 20 d'énergie chacun." })
		return { toast = "Battle annulée : il faut 20 d'énergie chacun.", readonly = true }
	end
	local pa, pb = Engine.battlePower(A), Engine.battlePower(B)
	local aWin = pa >= pb
	local FA, FB = Engine.fans(A), Engine.fans(B)
	local ma, ga = Engine.battleResult(A, aWin, B.artist, FB)
	local mb, gb = Engine.battleResult(B, not aWin, A.artist, FA)
	fses.dirty = true
	setLeaderstat(fp, fses)
	local result = {
		a = { id = fp.UserId, artist = A.artist, power = pa, gain = ga },
		b = { id = player.UserId, artist = B.artist, power = pb, gain = gb },
		win = aWin and fp.UserId or player.UserId,
	}
	toStage(fp, -12)
	toStage(player, 12)
	local winner = aWin and A.artist or B.artist
	stageShow(string.format("⚔️ %s %d — %d %s\n🏆 %s", A.artist, pa, pb, B.artist, winner))
	Push:FireClient(fp, { k = "battle", r = result, t = ma, refresh = true })
	for _, pl in Players:GetPlayers() do
		if pl ~= fp and pl ~= player then
			Push:FireClient(pl, { k = "toast", t = string.format("⚔️ Battle sur la scène : %s bat %s !", winner, aWin and B.artist or A.artist) })
		end
	end
	return { battle = result, toast = mb }
end

handlers.reset = function(_, ses)
	ses.S = nil
	ses.C = nil
	return { ok = true }
end

local NEEDS_GAME = { init = false, create = false, board = false }

-- Écran 3D « Top du serveur » (voir World) : fans gagnés depuis l'arrivée sur le serveur
task.spawn(function()
	while true do
		task.wait(5)
		local w = workspace:FindFirstChild("PlatineWorld")
		local scr = w and w:FindFirstChild("ServerBoard")
		local lbl = scr and scr:FindFirstChild("Body", true)
		if lbl then
			local lines = {}
			for i, r in serverRows(nil) do
				if i > 6 then
					break
				end
				table.insert(lines, string.format("%d. %s  +%s", i, r.artist, D.fmt(r.gain)))
			end
			lbl.Text = #lines > 0 and table.concat(lines, "\n") or "Personne en piste…\nCrée ton artiste !"
		end
	end
end)

Remote.OnServerInvoke = function(player, action, p)
	local ses = sessions[player]
	local t0 = os.clock()
	while ses and not ses.loaded and os.clock() - t0 < 20 do
		task.wait(0.1)
	end
	if not ses or not ses.loaded then
		return { toast = "Chargement de ta partie…" }
	end
	local h = type(action) == "string" and handlers[action]
	if not h then
		return { toast = "Action inconnue." }
	end
	if type(p) ~= "table" then
		p = {}
	end
	if NEEDS_GAME[action] == nil and not ses.S then
		return { hasGame = false, toast = "Crée d'abord ton artiste." }
	end
	if ses.busy then
		return { busy = true }
	end
	ses.busy = true
	local ok, res = pcall(h, player, ses, p)
	ses.busy = false
	if not ok then
		warn("[Platine]", action, res)
		res = { toast = "Oups, une erreur. Réessaie." }
	end
	if not res.readonly then
		ses.dirty = true
		setLeaderstat(player, ses)
	end
	res.hasGame = ses.S ~= nil
	res.state = ses.S and Engine.snapshot(ses.S, ses.C) or nil
	res.save = not dsOk and "off" or (ses.canSave and "online" or "error")
	return res
end
