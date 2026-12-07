-- Platine : palette, typographie et animations.
local TweenService = game:GetService("TweenService")

local T = {}

local function hex(h)
	return Color3.fromHex(h)
end

T.C = {
	bg0 = hex("07080F"), bg1 = hex("0E1020"), bg2 = hex("161935"),
	glass = hex("FFFFFF"), ink = hex("F5F6FB"), mute = hex("A4A9C6"), dim = hex("6C7194"),
	coral = hex("FF5A3C"), pink = hex("FF3D8B"), violet = hex("8B5CF6"), indigo = hex("5B6CFF"),
	mint = hex("3EE6B5"), teal = hex("14B8A6"), gold = hex("FFC542"), plat = hex("D7DEE8"),
	dia = hex("7DD3FC"), red = hex("FF4D5E"), white = hex("FFFFFF"), black = hex("000000"),
	-- Bloxboard (appli « magazine » claire)
	paper = hex("F6F6F3"), paper2 = hex("ECECE7"), ink2 = hex("111114"), mute2 = hex("6B6B73"),
}
T.HEX = { mute = "#A4A9C6", dim = "#6C7194", coral = "#FF5A3C", pink = "#FF3D8B", mint = "#3EE6B5", gold = "#FFC542", violet = "#8B5CF6", mute2 = "#6B6B73", dia = "#7DD3FC" }

-- Dégradé signature (corail → rose → violet)
T.SIGNATURE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, T.C.coral),
	ColorSequenceKeypoint.new(0.5, T.C.pink),
	ColorSequenceKeypoint.new(1, T.C.violet),
})
T.MINTSEQ = ColorSequence.new(T.C.mint, T.C.teal)
T.GOLDSEQ = ColorSequence.new(hex("FFE08A"), hex("F59E0B"))
T.COOL = ColorSequence.new(T.C.indigo, T.C.violet)

local FAMILY = "rbxasset://fonts/families/BuilderSans.json"
local W = {
	reg = Enum.FontWeight.Regular, med = Enum.FontWeight.Medium, bold = Enum.FontWeight.Bold,
	heavy = Enum.FontWeight.ExtraBold,
}
local fontCache = {}
function T.font(w)
	w = w or "reg"
	if not fontCache[w] then
		fontCache[w] = Font.new(FAMILY, W[w] or Enum.FontWeight.Regular)
	end
	return fontCache[w]
end

-- Couleurs des certifications
T.CERT = { gold = T.C.gold, plat = T.C.plat, dia = T.C.dia }

function T.tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Couleur de pochette stable à partir d'un titre
function T.coverColors(h)
	local a = Color3.fromHSV(h, 0.62, 0.95)
	local b = Color3.fromHSV((h + 0.13) % 1, 0.75, 0.55)
	return a, b
end

return T
