-- Platine : constantes et formules partagées entre le serveur et le client.
local Data = {}

Data.GENRES = { "Rap", "Drill", "R&B", "Pop", "Afro", "Électro" }
Data.THEMES = { "Ambition", "Rupture", "La nuit", "Quartier", "Fête", "Famille", "Argent", "Amour" }
Data.RK = { "EU", "NA", "LA", "AF", "AS" }
Data.RN = { EU = "Europe", NA = "Amérique du Nord", LA = "Amérique latine", AF = "Afrique", AS = "Asie" }
Data.CAP = { EU = 6e7, NA = 7e7, LA = 4e7, AF = 4e7, AS = 9e7 }

-- c = coût, z = largeur de la zone verte (mini-jeu), p = bonus de potentiel
Data.STUDIOS = {
	{ n = "Chambre", c = 0, z = 12, p = 0 },
	{ n = "Studio local", c = 600, z = 17, p = 8 },
	{ n = "Studio pro", c = 2500, z = 24, p = 16 },
	{ n = "Studio légendaire", c = 9000, z = 32, p = 26 },
}
-- s = vitesse du trait (mini-jeu)
Data.PRODS = {
	{ n = "Toi-même", c = 0, s = 110, p = 0 },
	{ n = "Beatmaker du coin", c = 800, s = 90, p = 8 },
	{ n = "Producteur reconnu", c = 4000, s = 70, p = 16 },
	{ n = "Producteur star", c = 15000, s = 55, p = 28 },
}

Data.W1 = {
	"Minuit", "Béton", "Satellite", "Rêves", "Plan B", "Sirène", "Mirage", "Vitesse", "Fumée", "Bleu nuit",
	"Diamant", "Boomerang", "Dernier métro", "Pluie d'or", "Néons", "Comète", "Vertige", "Lumière", "Rodéo",
	"Kilomètres", "Papillon", "Orage", "Sans toi", "Velours", "Ascenseur", "Clair de lune", "Feu rouge",
	"Météo", "Miroir", "Zéro",
}
Data.W2 = { "", "", "", " 2", " (Remix)", " de nuit", " sur la ville", " pour toi", " en or", " à 200" }
Data.AL = {
	"Chroniques", "Après minuit", "Monde réel", "Cicatrices", "Horizon", "Phénix", "Haute couture", "Saison 2",
	"Lumière noire", "Rêve éveillé", "Altitude", "Les années folles", "Sous pression", "Nouvelle ère",
	"Mosaïque", "Tropiques", "Cartes postales", "Indigo",
}
Data.NPCN = {
	"Lunaé", "Kavo", "Mira Sol", "Noxa", "Big Sato", "Elya B", "Dario Vell", "Sabri K", "Jade Orion", "Wavy Tom",
	"Lina Rosso", "Tekno Fils", "Coco Vega", "Raph Delta", "Inès Moon", "Zed Kai", "Yaro", "Maya Lune",
	"Ozzie Gold", "Soka", "Nilo", "Vesper", "Ayla", "Kenzo Ray", "Tiwa Lane", "Bruno Sky", "Aiko Mei",
	"Rafa Cruz", "Selin", "Omari J", "Dahlia", "Juno Park", "Leo Marquez", "Nadia Fé", "Kito", "Saya",
	"Mateo Luz", "Amani", "Ricky Volt", "Zoé Prism", "Haru", "Kimi Blu",
}
Data.VENUES = {
	{ n = "Clubs", cap = 300, d = 10, c = 3000, min = 400, p = 15 },
	{ n = "Salles", cap = 2500, d = 15, c = 30000, min = 6000, p = 35 },
	{ n = "Arènes", cap = 12000, d = 20, c = 300000, min = 80000, p = 70 },
	{ n = "Stades", cap = 50000, d = 12, c = 1500000, min = 500000, p = 110 },
}
-- m = multiplicateur du prix du billet, d = multiplicateur de la demande
Data.PRICES = { { n = "Bas", m = 0.7, d = 1.35 }, { n = "Normal", m = 1, d = 1 }, { n = "Élevé", m = 1.45, d = 0.62 } }
Data.LABELS = {
	indie = { "Nuit Blanche Records", "Orbite Music", "Maison Ventura", "Petit Bain Records" },
	mid = { "Cobalt Sound", "Rivage Music", "Hexa Records" },
	major = { "Atlas Music Group", "Sonora Global", "Empire Delta" },
}
Data.MERCH = {
	{ k = "tee", n = "T-shirt", c = 8, p = 25, r = 0.002 },
	{ k = "hood", n = "Sweat à capuche", c = 20, p = 55, r = 0.0008 },
	{ k = "post", n = "Poster", c = 2, p = 12, r = 0.0015 },
}

-- Emoji des thèmes (assistant du studio)
Data.THEME_ICON = {
	Ambition = "🚀", Rupture = "💔", ["La nuit"] = "🌙", Quartier = "🏙️", ["Fête"] = "🎉",
	Famille = "🏡", Argent = "💸", Amour = "❤️",
}
Data.GENRE_ICON = { Rap = "🎤", Drill = "🥶", ["R&B"] = "🎷", Pop = "✨", Afro = "🌍", ["Électro"] = "🎛️" }
Data.MAX_DRAFTS = 30

-- Certifications : seuils en streams cumulés (singles) ; les albums en ventes, divisés par 10.
Data.CERT_GOLD, Data.CERT_PLAT, Data.CERT_DIA = 250e3, 1e6, 10e6
function Data.cert(units, album)
	local k = album and 0.1 or 1
	if units >= Data.CERT_DIA * k then
		local n = math.floor(units / (Data.CERT_DIA * k))
		return n > 1 and (n .. "× Diamant") or "Diamant", "dia"
	elseif units >= Data.CERT_PLAT * k then
		local n = math.floor(units / (Data.CERT_PLAT * k))
		return n > 1 and (n .. "× Platine") or "Platine", "plat"
	elseif units >= Data.CERT_GOLD * k then
		return "Or", "gold"
	end
	return nil, nil
end

-- Teinte stable tirée d'un texte (pochettes générées)
function Data.hue(s)
	local h = 0
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % 1000003
	end
	return (h % 360) / 360
end

---------------------------------------------------------------- formules
function Data.year(w)
	return math.ceil(w / 52)
end
function Data.woy(w)
	return ((w - 1) % 52) + 1
end
function Data.fcost(p)
	return math.round(400 * (p / 10) ^ 2 / 100) * 100
end
-- draft = { g, st, pr } (st et pr commencent à 1), featP = popularité de l'invité ou nil
function Data.pot(skill, mainGenre, draft, featP)
	local v = 30 + skill * 0.4 + Data.STUDIOS[draft.st].p + Data.PRODS[draft.pr].p
		+ (draft.g == mainGenre and 3 or 0) + (featP and featP / 12 or 0)
	return math.min(100, math.round(v))
end
function Data.cost(draft, featP)
	return Data.STUDIOS[draft.st].c + Data.PRODS[draft.pr].c + (featP and Data.fcost(featP) or 0)
end
function Data.costs(fans, skill)
	return {
		gig = { e = 35 },
		promo = { e = 15, m = 300 + math.round(fans * 0.01) },
		train = { e = 25, m = 300 + skill * 15 },
	}
end

---------------------------------------------------------------- texte
-- Tronque une chaîne UTF-8 à n caractères.
function Data.clip(s, n)
	local len = utf8.len(s)
	if not len then
		return ""
	end
	if len <= n then
		return s
	end
	return string.sub(s, 1, utf8.offset(s, n + 1) - 1)
end

-- 1234567 -> "1 234 567"
function Data.int(n)
	n = math.round(n or 0)
	local s = string.format("%d", math.abs(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	out = out:gsub("^ ", "")
	return (n < 0 and "-" or "") .. out
end

-- 12345 -> "12,3 k"
function Data.fmt(n)
	n = math.round(n or 0)
	local a = math.abs(n)
	if a < 1000 then
		return string.format("%d", n)
	end
	local div, suf = 1e3, " k"
	if a >= 1e9 then
		div, suf = 1e9, " Md"
	elseif a >= 1e6 then
		div, suf = 1e6, " M"
	end
	local v = math.round(a / div * 10) / 10
	local s
	if v == math.floor(v) then
		s = string.format("%d", v)
	else
		s = (string.format("%.1f", v):gsub("%.", ","))
	end
	return (n < 0 and "-" or "") .. s .. suf
end

function Data.eur(n)
	n = n or 0
	local a = math.abs(n)
	return (n < 0 and "-" or "") .. (a < 10000 and Data.int(a) or Data.fmt(a)) .. " €"
end

return Data
