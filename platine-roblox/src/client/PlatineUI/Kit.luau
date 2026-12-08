-- Platine : composants d'interface (verre dépoli, boutons pilule, pochettes, graphiques…).
local T = require(script.Parent:WaitForChild("Theme"))
local C = T.C

local K = {}
K.T = T

local AUTO_Y, AUTO_X, NONE = Enum.AutomaticSize.Y, Enum.AutomaticSize.X, Enum.AutomaticSize.None
K.AUTO_Y, K.AUTO_X, K.NONE = AUTO_Y, AUTO_X, NONE
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
K.LEFT, K.RIGHT, K.CENTER = LEFT, RIGHT, CENTER

---------------------------------------------------------------- bases
-- Éléments repérés par le tutoriel (anneau lumineux)
K.tags = {}
function K.tag(o, name)
	K.tags[name] = o
	return o
end

local ORD = 0
function K.resetOrder()
	ORD = 0
end
function K.new(class, props)
	local o = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	local isGui = o:IsA("GuiObject")
	if isGui then
		o.BorderSizePixel = 0
		if props.LayoutOrder == nil then
			ORD += 1
			o.LayoutOrder = ORD
		end
	end
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local new = K.new

-- Majuscules qui gèrent les accents français
local ACC = { ["à"] = "À", ["â"] = "Â", ["ä"] = "Ä", ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ë"] = "Ë", ["î"] = "Î", ["ï"] = "Ï",
	["ô"] = "Ô", ["ö"] = "Ö", ["ù"] = "Ù", ["û"] = "Û", ["ü"] = "Ü", ["ç"] = "Ç", ["œ"] = "Œ", ["æ"] = "Æ" }
function K.upper(s)
	return (string.gsub(string.upper(s), "[\195\197][\128-\191]", ACC))
end

function K.esc(s)
	return (tostring(s or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end
function K.span(s, color, size, weight)
	local open = "<font"
	if color then
		open ..= ' color="' .. color .. '"'
	end
	if size then
		open ..= ' size="' .. size .. '"'
	end
	if weight then
		open ..= ' weight="' .. weight .. '"'
	end
	return open .. ">" .. s .. "</font>"
end

function K.corner(o, r)
	new("UICorner", { Parent = o, CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 16) })
	return o
end
function K.round(o)
	return K.corner(o, UDim.new(0.5, 0))
end
function K.stroke(o, color, th, transp)
	return new("UIStroke", {
		Parent = o, Color = color or C.white, Thickness = th or 1, Transparency = transp or 0.86,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end
function K.pad(o, t, r, b, l)
	r = r or t
	new("UIPadding", {
		Parent = o, PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r),
		PaddingBottom = UDim.new(0, b or t), PaddingLeft = UDim.new(0, l or r),
	})
	return o
end
function K.vlist(o, gap, halign)
	return new("UIListLayout", {
		Parent = o, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap or 10),
		HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
	})
end
function K.hlist(o, gap, valign, halign, wraps)
	return new("UIListLayout", {
		Parent = o, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap or 10),
		FillDirection = Enum.FillDirection.Horizontal, Wraps = wraps or false,
		VerticalAlignment = valign or Enum.VerticalAlignment.Center,
		HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
	})
end
function K.grad(o, seq, rot, transp)
	return new("UIGradient", { Parent = o, Color = seq or T.SIGNATURE, Rotation = rot or 0, Transparency = transp })
end
-- Frame transparente ; sans taille : pleine largeur, hauteur automatique
function K.box(parent, size, props)
	props = props or {}
	props.Parent = parent
	props.Size = size or UDim2.new(1, 0, 0, 0)
	if props.BackgroundTransparency == nil then
		props.BackgroundTransparency = 1
	end
	if props.AutomaticSize == nil and not size then
		props.AutomaticSize = AUTO_Y
	end
	return new("Frame", props)
end

-- o : size, w (reg|med|bold|heavy), color, ax, ay, rich, sz, auto, wrap, transp, lh
function K.text(parent, s, o)
	o = o or {}
	return new("TextLabel", {
		Parent = parent, BackgroundTransparency = 1, Size = o.sz or UDim2.new(1, 0, 0, 0),
		AutomaticSize = o.auto or AUTO_Y, Text = s or "", RichText = o.rich or false,
		TextWrapped = o.wrap ~= false, TextTruncate = o.wrap == false and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None,
		TextXAlignment = o.ax or LEFT, TextYAlignment = o.ay or Enum.TextYAlignment.Center,
		TextColor3 = o.color or C.ink, TextSize = o.size or 16, FontFace = T.font(o.w), LineHeight = o.lh or 1.08,
		TextTransparency = o.transp or 0,
	})
end
function K.title(parent, s, size, color)
	return K.text(parent, s, { size = size or 26, w = "heavy", color = color })
end
function K.label(parent, s, color)
	return K.text(parent, K.upper(s), { size = 12, w = "bold", color = color or C.mute })
end
function K.small(parent, s, color)
	return K.text(parent, s, { size = 14, color = color or C.mute })
end

-- Texte en dégradé (titres, logo)
function K.gradText(parent, s, size, seq, o)
	o = o or {}
	local l = K.text(parent, s, { size = size, w = "heavy", ax = o.ax, sz = o.sz, auto = o.auto, wrap = o.wrap })
	l.TextColor3 = C.white
	K.grad(l, seq or T.SIGNATURE, o.rot or 0)
	return l
end

---------------------------------------------------------------- surfaces
-- Carte en verre dépoli. o : gap, pad, tint (Color3), transp, radius, layout = false
function K.glass(parent, o)
	o = o or {}
	local f = new("Frame", {
		Parent = parent, Size = o.sz or UDim2.new(1, 0, 0, 0), AutomaticSize = o.sz and NONE or AUTO_Y,
		BackgroundColor3 = o.tint or C.glass, BackgroundTransparency = o.transp or 0.94,
	})
	K.corner(f, o.radius or 22)
	local st = K.stroke(f, C.white, 1, 0.84)
	new("UIGradient", {
		Parent = st, Rotation = 90,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.75) }),
	})
	if o.pad ~= false then
		K.pad(f, o.pad or 16)
	end
	if o.layout ~= false then
		K.vlist(f, o.gap or 10)
	end
	return f
end

-- En-tête de section : titre + action à droite
function K.header(parent, title, action, onAction)
	local r = K.box(parent, UDim2.new(1, 0, 0, 28))
	K.text(r, title, { size = 19, w = "heavy", sz = UDim2.new(1, -120, 1, 0), auto = NONE, wrap = false })
	if action then
		local b = new("TextButton", {
			Parent = r, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.new(0, 0, 0, 26), AutomaticSize = AUTO_X, BackgroundTransparency = 1,
			Text = action, TextColor3 = C.pink, TextSize = 14, FontFace = T.font("bold"),
		})
		b.Activated:Connect(onAction)
	end
	return r
end

---------------------------------------------------------------- interactions
function K.press(b)
	local sc = new("UIScale", { Parent = b })
	b.MouseButton1Down:Connect(function()
		T.tween(sc, 0.08, { Scale = 0.96 })
	end)
	local function up()
		T.tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	return b
end

local toastFn
function K.setToast(f)
	toastFn = f
end

-- Bouton. o.style : primary | glass | ghost | mint | danger | light ; sz, size, disabled, why, icon, h, radius
function K.button(parent, label, o, onClick)
	o = o or {}
	local style = o.style or "glass"
	local h = o.h or (style == "primary" and 54 or 44)
	local b = new("TextButton", {
		Parent = parent, Text = (o.icon and (o.icon .. "  ") or "") .. label, AutoButtonColor = false,
		Size = o.sz or UDim2.new(style == "primary" and 1 or 0, 0, 0, h),
		AutomaticSize = o.sz and NONE or (style == "primary" and NONE or AUTO_X),
		BackgroundColor3 = C.white, BackgroundTransparency = 0.92, TextColor3 = C.ink,
		TextSize = o.size or (style == "primary" and 18 or 15), FontFace = T.font("heavy"),
		TextWrapped = o.wrap or false, RichText = o.rich or false, TextXAlignment = o.ax or CENTER,
	})
	K.corner(b, o.radius or UDim.new(0.5, 0))
	K.pad(b, o.padY or 0, o.padX or 18)
	if style == "primary" or style == "mint" or style == "gold" then
		b.BackgroundTransparency = 0
		K.grad(b, style == "mint" and T.MINTSEQ or style == "gold" and T.GOLDSEQ or T.SIGNATURE, 0)
		b.TextColor3 = (style == "primary") and C.white or C.bg0
		if style == "primary" then
			K.stroke(b, C.white, 1, 0.75)
		end
	elseif style == "danger" then
		b.BackgroundColor3 = C.red
		b.BackgroundTransparency = 0.8
		b.TextColor3 = C.red
	elseif style == "ghost" then
		b.BackgroundTransparency = 1
		b.TextColor3 = C.mute
	elseif style == "light" then
		b.BackgroundColor3 = C.ink2
		b.BackgroundTransparency = 0
		b.TextColor3 = C.white
	else
		K.stroke(b, C.white, 1, 0.84)
	end
	if o.disabled then
		b.BackgroundTransparency = math.max(b.BackgroundTransparency, 0.5)
		b.TextTransparency = 0.55
	end
	K.press(b)
	b.Activated:Connect(function()
		if o.disabled then
			if o.why and toastFn then
				toastFn(o.why)
			end
			return
		end
		if onClick then
			onClick()
		end
	end)
	return b
end

-- Contrôle segmenté. items = { { k, label } } ; o.light pour le thème clair
function K.segmented(parent, items, cur, onPick, o)
	o = o or {}
	local f = new("Frame", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = o.light and C.paper2 or C.white,
		BackgroundTransparency = o.light and 0 or 0.94,
	})
	K.round(f)
	K.pad(f, 4)
	K.hlist(f, 4)
	for _, it in items do
		local on = it[1] == cur
		local b = new("TextButton", {
			Parent = f, Size = UDim2.new(1 / #items, -4 + 4 / #items, 1, 0), AutoButtonColor = false,
			Text = it[2], TextSize = 14, FontFace = T.font(on and "heavy" or "bold"),
			BackgroundColor3 = o.light and C.ink2 or C.white, BackgroundTransparency = on and (o.light and 0 or 0.82) or 1,
			TextColor3 = on and C.white or (o.light and C.mute2 or C.mute), TextTruncate = Enum.TextTruncate.AtEnd,
		})
		K.round(b)
		if on and not o.light then
			K.grad(b, T.SIGNATURE, 0, NumberSequence.new(0.55))
		end
		b.Activated:Connect(function()
			if not on then
				onPick(it[1])
			end
		end)
	end
	return f
end

-- Puces défilantes horizontalement. items = { { k, label } }
function K.chipScroll(parent, items, cur, onPick, o)
	o = o or {}
	local sf = new("ScrollingFrame", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0, ElasticBehavior = Enum.ElasticBehavior.Always,
	})
	K.hlist(sf, 8)
	for _, it in items do
		local on = it[1] == cur
		local b = new("TextButton", {
			Parent = sf, Size = UDim2.new(0, 0, 0, 36), AutomaticSize = AUTO_X, AutoButtonColor = false,
			Text = it[2], TextSize = 14, FontFace = T.font("bold"),
			BackgroundColor3 = o.light and (on and C.ink2 or C.white) or C.white,
			BackgroundTransparency = o.light and 0 or (on and 0 or 0.92),
			TextColor3 = o.light and (on and C.white or C.ink2) or (on and C.bg0 or C.ink),
		})
		K.round(b)
		K.pad(b, 0, 14)
		if o.light and not on then
			K.stroke(b, C.black, 1, 0.88)
		end
		b.Activated:Connect(function()
			onPick(it[1])
		end)
	end
	return sf
end

-- Puces sur plusieurs lignes (choix simples)
function K.chips(parent, list, cur, onPick, label, icon)
	local wrap = K.box(parent, nil)
	K.hlist(wrap, 8, nil, nil, true)
	for _, x in list do
		local on = x == cur
		local b = new("TextButton", {
			Parent = wrap, Size = UDim2.new(0, 0, 0, 40), AutomaticSize = AUTO_X, AutoButtonColor = false,
			Text = (icon and icon(x) and (icon(x) .. " ") or "") .. (label and label(x) or tostring(x)),
			TextSize = 15, FontFace = T.font(on and "heavy" or "bold"), BackgroundColor3 = C.white,
			BackgroundTransparency = on and 0 or 0.92, TextColor3 = on and C.bg0 or C.ink,
		})
		K.round(b)
		K.pad(b, 0, 14)
		if not on then
			K.stroke(b, C.white, 1, 0.88)
		end
		K.press(b)
		b.Activated:Connect(function()
			onPick(x)
		end)
	end
	return wrap
end

-- Carte d'option sélectionnable. o : title, sub, right, selected, disabled, icon
function K.option(parent, o, onPick)
	local b = new("TextButton", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, AutoButtonColor = false, Text = "",
		BackgroundColor3 = C.white, BackgroundTransparency = o.selected and 0.88 or 0.95,
	})
	K.corner(b, 16)
	local st = K.stroke(b, o.selected and C.pink or C.white, o.selected and 2 or 1, o.selected and 0 or 0.86)
	if o.selected then
		K.grad(st, T.SIGNATURE, 0)
	end
	K.pad(b, 12, 14)
	local x = 0
	if o.icon then
		local ic = new("TextLabel", {
			Parent = b, Size = UDim2.new(0, 40, 0, 40), BackgroundColor3 = C.white, BackgroundTransparency = 0.9,
			Text = o.icon, TextSize = 20, FontFace = T.font("bold"), TextColor3 = C.ink,
		})
		K.corner(ic, 12)
		x = 52
	end
	local body = K.text(b, "<b>" .. K.esc(o.title) .. "</b>" .. (o.sub and ("\n" .. K.span(K.esc(o.sub), T.HEX.mute, 13)) or ""), {
		rich = true, sz = UDim2.new(1, -(x + 110), 0, 0), size = 16,
	})
	body.Position = UDim2.new(0, x, 0, 0)
	if o.icon then
		new("UISizeConstraint", { Parent = body, MinSize = Vector2.new(0, 40) })
	end
	local right = K.text(b, o.right or "", { sz = UDim2.new(0, 104, 0, 0), ax = RIGHT, w = "heavy", size = 15, color = o.selected and C.white or C.mute })
	right.AnchorPoint = Vector2.new(1, 0)
	right.Position = UDim2.new(1, 0, 0, 0)
	if o.icon then
		right.Size = UDim2.new(0, 104, 0, 40)
		right.AutomaticSize = NONE
	end
	if o.disabled then
		b.BackgroundTransparency = 0.97
		body.TextTransparency = 0.55
		right.TextTransparency = 0.55
	end
	K.press(b)
	b.Activated:Connect(function()
		if not o.disabled then
			onPick()
		end
	end)
	return b
end

---------------------------------------------------------------- données
-- Barre de progression arrondie, remplissage animé
function K.progress(parent, frac, o)
	o = o or {}
	local f = new("Frame", {
		Parent = parent, Size = o.sz or UDim2.new(1, 0, 0, o.h or 8), BackgroundColor3 = o.track or C.white,
		BackgroundTransparency = o.trackT or 0.9,
	})
	K.round(f)
	local fill = new("Frame", { Parent = f, Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = C.white })
	K.round(fill)
	K.grad(fill, o.seq or T.SIGNATURE, 0)
	local target = UDim2.new(math.clamp(frac or 0, 0, 1), 0, 1, 0)
	if o.instant then
		fill.Size = target
	else
		task.defer(function()
			T.tween(fill, 0.7, { Size = target })
		end)
	end
	return f, fill
end

-- Tuile de statistique
function K.stat(parent, label, value, o)
	o = o or {}
	local f = K.glass(parent, { sz = o.sz, pad = 12, gap = 2, radius = 18 })
	f.AutomaticSize = o.sz and NONE or AUTO_Y
	if o.icon then
		K.text(f, o.icon .. "  " .. K.upper(label), { size = 12, w = "bold", color = C.mute, wrap = false })
	else
		K.label(f, label)
	end
	local v = K.text(f, value, { size = o.size or 22, w = "heavy", color = o.color, wrap = false })
	if o.seq then
		v.TextColor3 = C.white
		K.grad(v, o.seq, 0)
	end
	if o.sub then
		K.text(f, o.sub, { size = 13, w = "bold", color = o.subColor or C.mute, wrap = false, rich = true })
	end
	return f, v
end

-- Grille de n colonnes (cellules de hauteur fixe h)
function K.grid(parent, cols, h, gap)
	local f = K.box(parent, nil)
	gap = gap or 10
	new("UIGridLayout", {
		Parent = f, CellSize = UDim2.new(1 / cols, -gap + gap / cols, 0, h), CellPadding = UDim2.new(0, gap, 0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	return f
end

-- Pochette générée (dégradé + initiale)
function K.cover(parent, title, size, o)
	o = o or {}
	local D = o.D
	local h = D and D.hue(title or "?") or 0.5
	local a, b = T.coverColors(h)
	local f = new("Frame", { Parent = parent, Size = UDim2.new(0, size, 0, size), BackgroundColor3 = C.white })
	K.corner(f, o.radius or math.max(6, size * 0.18))
	K.grad(f, ColorSequence.new(a, b), 45 + (h * 90))
	local initial = utf8.char(utf8.codepoint((title and title ~= "") and title or "?", 1, 1))
	K.text(f, K.upper(initial), {
		size = math.floor(size * 0.5), w = "heavy", ax = CENTER, sz = UDim2.fromScale(1, 1), auto = NONE, color = C.white, transp = 0.1,
	})
	if size >= 56 then
		local disc = new("Frame", {
			Parent = f, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -6),
			Size = UDim2.new(0, size * 0.26, 0, size * 0.26), BackgroundColor3 = C.black, BackgroundTransparency = 0.55,
		})
		K.round(disc)
	end
	return f
end

-- Avatar Roblox (portrait)
function K.avatar(parent, userId, size, ring)
	local holder = new("Frame", { Parent = parent, Size = UDim2.new(0, size, 0, size), BackgroundColor3 = C.white })
	K.round(holder)
	if ring ~= false then
		K.grad(holder, T.SIGNATURE, 45)
	end
	local img = new("ImageLabel", {
		Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, ring == false and 0 or -6, 1, ring == false and 0 or -6), BackgroundColor3 = C.bg2,
		Image = userId and ("rbxthumb://type=AvatarHeadShot&id=" .. userId .. "&w=150&h=150") or "",
	})
	K.round(img)
	return holder
end

-- Pastille d'initiale (comptes du réseau social, artistes)
function K.initial(parent, name, size)
	local h = K.D and K.D.hue(name) or 0.6
	local f = new("TextLabel", {
		Parent = parent, Size = UDim2.new(0, size, 0, size), BackgroundColor3 = Color3.fromHSV(h, 0.55, 0.85),
		Text = K.upper(utf8.char(utf8.codepoint(string.gsub(name, "^@", "") .. "?", 1, 1))),
		TextColor3 = C.white, TextSize = math.floor(size * 0.45), FontFace = T.font("heavy"),
	})
	K.round(f)
	return f
end

-- Badge (texte court sur fond coloré)
function K.badge(parent, text, color, o)
	o = o or {}
	local b = new("TextLabel", {
		Parent = parent, Size = UDim2.new(0, 0, 0, o.h or 20), AutomaticSize = AUTO_X, Text = text,
		BackgroundColor3 = color or C.white, BackgroundTransparency = o.solid and 0 or 0.82,
		TextColor3 = o.solid and C.bg0 or (color or C.ink), TextSize = o.size or 11, FontFace = T.font("heavy"),
	})
	K.round(b)
	K.pad(b, 0, 8)
	return b
end

function K.certBadge(parent, label, kind)
	if not label then
		return nil
	end
	local icon = kind == "dia" and "💎 " or "💿 "
	return K.badge(parent, icon .. K.upper(label), T.CERT[kind] or C.gold, { solid = true })
end

-- Vinyle dessiné, à faire tourner par la boucle d'animation
K.spinning = {}
function K.vinyl(parent, size, labelSeq, glow)
	local root = new("Frame", { Parent = parent, Size = UDim2.new(0, size, 0, size), BackgroundTransparency = 1 })
	if glow then
		for i = 1, 5 do
			local g = new("Frame", {
				Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1 + i * 0.14, 1 + i * 0.14), BackgroundColor3 = glow, BackgroundTransparency = 0.9 + i * 0.016,
			})
			K.round(g)
		end
	end
	local g = new("CanvasGroup", { Parent = root, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local function disc(frac, color, transp)
		local f = new("Frame", {
			Parent = g, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(frac, frac), BackgroundColor3 = color, BackgroundTransparency = transp or 0,
		})
		K.round(f)
		return f
	end
	local base = disc(1, Color3.fromRGB(14, 14, 18))
	K.grad(base, ColorSequence.new(Color3.fromRGB(32, 32, 38), Color3.fromRGB(6, 6, 8)), 45)
	for _, fr in { 0.86, 0.72, 0.58 } do
		K.stroke(disc(fr, C.black, 1), C.white, 1, 0.93)
	end
	local lab = disc(0.34, C.white)
	K.grad(lab, labelSeq or T.SIGNATURE, 45)
	local shine = new("Frame", {
		Parent = g, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.05, 0, 0.96, 0), BackgroundColor3 = C.white, BackgroundTransparency = 0.86, Rotation = 30,
	})
	K.round(shine)
	disc(0.05, Color3.fromRGB(20, 22, 40))
	table.insert(K.spinning, g)
	return root, g
end

-- Mini graphique en barres (dégradé)
function K.bars(parent, values, h)
	local f = K.box(parent, UDim2.new(1, 0, 0, h or 70))
	K.hlist(f, 4, Enum.VerticalAlignment.Bottom)
	local mx = 1
	for _, v in values do
		mx = math.max(mx, v)
	end
	local n = math.max(#values, 1)
	for i, v in values do
		local b = new("Frame", { Parent = f, Size = UDim2.new(1 / n, -4, 0, 0), BackgroundColor3 = C.white })
		K.corner(b, 4)
		K.grad(b, i == #values and ColorSequence.new(C.mint, C.teal) or ColorSequence.new(C.pink, C.violet), 90)
		task.delay(i * 0.02, function()
			T.tween(b, 0.6, { Size = UDim2.new(1 / n, -4, math.max(0.04, v / mx), 0) })
		end)
	end
	return f
end

function K.line(parent, color, transp)
	return new("Frame", { Parent = parent, Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = color or C.white, BackgroundTransparency = transp or 0.9 })
end

-- Ligne de liste générique : [gauche] [titre / sous-titre riche] [droite de largeur rw]
function K.row(parent, o)
	local r = new("Frame", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y,
		BackgroundColor3 = o.bg or C.white, BackgroundTransparency = o.bgT or 1,
	})
	if o.bgT then
		K.corner(r, 14)
		K.pad(r, 8, 10)
	end
	K.hlist(r, 12)
	local used = 0
	if o.left then
		o.left(r)
		used += (o.lw or 48) + 12
	end
	local rw = o.rw or 0
	local mid = K.text(r, o.text, {
		rich = true, size = o.size or 15, sz = UDim2.new(1, -(used + rw + (rw > 0 and 12 or 0)), 0, 0), color = o.color,
	})
	if o.right then
		o.right(r)
	end
	return r, mid
end

-- Champ texte en verre
function K.input(parent, value, placeholder, maxLen, onChange, o)
	o = o or {}
	local b = new("TextBox", {
		Parent = parent, Text = value or "", PlaceholderText = placeholder or "", ClearTextOnFocus = false,
		Size = o.sz or UDim2.new(1, 0, 0, 52), BackgroundColor3 = C.white, BackgroundTransparency = 0.93,
		TextColor3 = C.ink, PlaceholderColor3 = C.dim, TextSize = 18, FontFace = T.font("bold"), TextXAlignment = LEFT,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	K.corner(b, 16)
	local st = K.stroke(b, C.white, 1, 0.85)
	K.pad(b, 0, 16)
	b.Focused:Connect(function()
		st.Color, st.Transparency = C.pink, 0.2
	end)
	b.FocusLost:Connect(function()
		st.Color, st.Transparency = C.white, 0.85
	end)
	b:GetPropertyChangedSignal("Text"):Connect(function()
		local c = K.D and K.D.clip(b.Text, maxLen) or b.Text
		if c ~= b.Text then
			b.Text = c
		end
		if onChange then
			onChange(c)
		end
	end)
	return b
end

return K
