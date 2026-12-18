--!strict
-- CosmicUIJuice.luau : Animations fluides, hover/clic cartoon, reflets UIGradient & scaling adaptatif
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local BlackHolesConfig = require(CosmicConfig:WaitForChild("BlackHolesConfig"))
local TrellisAssetMap = require(CosmicConfig:WaitForChild("TrellisAssetMap"))

local CosmicUIJuice = {}

export type CandyPalette = {
	Top: Color3,
	Mid: Color3,
	Bot: Color3,
}

CosmicUIJuice.CANDY_PALETTES = {
	Green = { Top = Color3.fromRGB(175, 255, 75), Mid = Color3.fromRGB(75, 235, 75), Bot = Color3.fromRGB(25, 185, 65) },
	Buy = { Top = Color3.fromRGB(175, 255, 75), Mid = Color3.fromRGB(75, 235, 75), Bot = Color3.fromRGB(25, 185, 65) },
	Emerald = { Top = Color3.fromRGB(125, 255, 120), Mid = Color3.fromRGB(35, 215, 95), Bot = Color3.fromRGB(15, 155, 65) },
	Owned = { Top = Color3.fromRGB(110, 235, 150), Mid = Color3.fromRGB(65, 195, 115), Bot = Color3.fromRGB(45, 155, 90) },
	Purple = { Top = Color3.fromRGB(235, 120, 255), Mid = Color3.fromRGB(175, 55, 240), Bot = Color3.fromRGB(115, 25, 185) },
	Antimatter = { Top = Color3.fromRGB(245, 115, 255), Mid = Color3.fromRGB(190, 45, 235), Bot = Color3.fromRGB(125, 20, 180) },
	Violet = { Top = Color3.fromRGB(195, 130, 255), Mid = Color3.fromRGB(135, 65, 245), Bot = Color3.fromRGB(85, 30, 190) },
	Cyan = { Top = Color3.fromRGB(120, 248, 255), Mid = Color3.fromRGB(40, 200, 248), Bot = Color3.fromRGB(20, 140, 225) },
	Orange = { Top = Color3.fromRGB(255, 220, 70), Mid = Color3.fromRGB(245, 165, 35), Bot = Color3.fromRGB(230, 105, 15) },
	Gift = { Top = Color3.fromRGB(255, 220, 70), Mid = Color3.fromRGB(245, 165, 35), Bot = Color3.fromRGB(230, 105, 15) },
	Gold = { Top = Color3.fromRGB(255, 240, 95), Mid = Color3.fromRGB(245, 195, 40), Bot = Color3.fromRGB(230, 140, 15) },
	Pink = { Top = Color3.fromRGB(255, 130, 205), Mid = Color3.fromRGB(245, 60, 155), Bot = Color3.fromRGB(195, 25, 110) },
	Mint = { Top = Color3.fromRGB(120, 255, 215), Mid = Color3.fromRGB(35, 220, 165), Bot = Color3.fromRGB(15, 160, 125) },
	Red = { Top = Color3.fromRGB(255, 115, 130), Mid = Color3.fromRGB(245, 45, 75), Bot = Color3.fromRGB(185, 20, 50) },
	Blue = { Top = Color3.fromRGB(115, 200, 255), Mid = Color3.fromRGB(45, 130, 245), Bot = Color3.fromRGB(25, 75, 195) },
	Indigo = { Top = Color3.fromRGB(130, 145, 255), Mid = Color3.fromRGB(70, 85, 235), Bot = Color3.fromRGB(45, 50, 175) },
	CandyShell = { Top = Color3.fromRGB(64, 44, 132), Mid = Color3.fromRGB(40, 26, 92), Bot = Color3.fromRGB(22, 14, 58) },
	Slate = { Top = Color3.fromRGB(108, 118, 148), Mid = Color3.fromRGB(68, 78, 108), Bot = Color3.fromRGB(44, 52, 76) },
	DarkCandy = { Top = Color3.fromRGB(42, 30, 80), Mid = Color3.fromRGB(26, 18, 56), Bot = Color3.fromRGB(16, 10, 38) },
} :: { [string]: CandyPalette }

local function resolveCandyColors(paletteOrTop: string | Color3, cMid: Color3?, cBot: Color3?): (Color3, Color3, Color3)
	if typeof(paletteOrTop) == "string" then
		local p = CosmicUIJuice.CANDY_PALETTES[paletteOrTop] or CosmicUIJuice.CANDY_PALETTES.Cyan
		return p.Top, p.Mid, p.Bot
	end
	local top = paletteOrTop :: Color3
	local mid = cMid or top:Lerp(Color3.new(0, 0, 0), 0.12)
	local bot = cBot or top:Lerp(Color3.new(0, 0, 0), 0.32)
	return top, mid, bot
end

local function ensureCornerAndBorder(guiObj: GuiObject, cornerPx: number, strokeThickness: number)
	local corner = guiObj:FindFirstChildOfClass("UICorner")
	if not corner then
		corner = Instance.new("UICorner")
		corner.Parent = guiObj
	end
	(corner :: UICorner).CornerRadius = UDim.new(0, cornerPx)

	local borderStroke: UIStroke? = nil
	for _, ch in ipairs(guiObj:GetChildren()) do
		if ch:IsA("UIStroke") and ch.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
			borderStroke = ch
			break
		end
	end
	if not borderStroke then
		borderStroke = Instance.new("UIStroke")
		borderStroke.Name = "CandyComicBorder"
		borderStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		borderStroke.Parent = guiObj
	end
	(borderStroke :: UIStroke).Color = Color3.fromRGB(0, 0, 0)
	;(borderStroke :: UIStroke).Thickness = strokeThickness
end

local function ensureCandyShineOverlay(card: GuiObject, cornerPx: number, zOffset: number, includeSlashes: boolean): Frame
	local old = card:FindFirstChild("ShineOverlay")
	if old and old:IsA("Frame") then
		return old
	end

	local initZ = math.max(1, card.ZIndex + zOffset)
	local shineClip = Instance.new("Frame")
	shineClip.Name = "ShineOverlay"
	shineClip.Size = UDim2.new(1, -4, 1, -4)
	shineClip.Position = UDim2.new(0, 2, 0, 2)
	shineClip.BackgroundTransparency = 1
	shineClip.ClipsDescendants = true
	shineClip.Active = false
	shineClip.ZIndex = initZ
	shineClip.Parent = card
	local scCorner = Instance.new("UICorner")
	scCorner.CornerRadius = UDim.new(0, math.max(4, cornerPx - 2))
	scCorner.Parent = shineClip

	local topGloss = Instance.new("Frame")
	topGloss.Name = "TopGloss"
	topGloss.Size = UDim2.new(1, -6, 0.40, 0)
	topGloss.Position = UDim2.new(0, 3, 0, 2)
	topGloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	topGloss.BackgroundTransparency = 0.80
	topGloss.BorderSizePixel = 0
	topGloss.Active = false
	topGloss.ZIndex = initZ
	topGloss.Parent = shineClip
	local tgCorner = Instance.new("UICorner")
	tgCorner.CornerRadius = UDim.new(0, math.max(4, cornerPx - 4))
	tgCorner.Parent = topGloss

	local slash1: Frame? = nil
	local slash2: Frame? = nil
	if includeSlashes then
		local s1 = Instance.new("Frame")
		s1.Name = "Slash1"
		s1.Size = UDim2.new(0, 54, 2.2, 0)
		s1.Position = UDim2.new(0.24, 0, -0.6, 0)
		s1.Rotation = 24
		s1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		s1.BackgroundTransparency = 0.86
		s1.BorderSizePixel = 0
		s1.Active = false
		s1.ZIndex = initZ
		s1.Parent = shineClip
		slash1 = s1

		local s2 = Instance.new("Frame")
		s2.Name = "Slash2"
		s2.Size = UDim2.new(0, 24, 2.2, 0)
		s2.Position = UDim2.new(0.32, 0, -0.6, 0)
		s2.Rotation = 24
		s2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		s2.BackgroundTransparency = 0.90
		s2.BorderSizePixel = 0
		s2.Active = false
		s2.ZIndex = initZ
		s2.Parent = shineClip
		slash2 = s2
	end

	local rim = Instance.new("UIStroke")
	rim.Name = "InnerWhiteRim"
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = Color3.fromRGB(255, 255, 255)
	rim.Thickness = 1.5
	rim.Transparency = 0.52
	rim.Parent = shineClip

	local function syncChildZ(zVal: number)
		topGloss.ZIndex = zVal
		if slash1 then slash1.ZIndex = zVal end
		if slash2 then slash2.ZIndex = zVal end
	end

	shineClip:GetPropertyChangedSignal("ZIndex"):Connect(function()
		syncChildZ(shineClip.ZIndex)
	end)

	card:GetPropertyChangedSignal("ZIndex"):Connect(function()
		shineClip.ZIndex = math.max(1, card.ZIndex + zOffset)
	end)

	return shineClip
end

function CosmicUIJuice.SetCandyBannerPalette(card: GuiObject, paletteOrTop: string | Color3, cMid: Color3?, cBot: Color3?)
	local top, mid, bot = resolveCandyColors(paletteOrTop, cMid, cBot)
	card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	local grad = card:FindFirstChild("CandyGradient") :: UIGradient?
	if not grad then
		grad = Instance.new("UIGradient")
		grad.Name = "CandyGradient"
		grad.Rotation = 18
		grad.Parent = card
	end
	(grad :: UIGradient).Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.52, mid),
		ColorSequenceKeypoint.new(1, bot),
	})
end

function CosmicUIJuice.CreateCandyBanner(
	parent: GuiObject,
	size: UDim2,
	pos: UDim2?,
	paletteOrTop: string | Color3,
	cMid: Color3?,
	cBot: Color3?,
	cornerPx: number?,
	strokeThickness: number?
): (Frame, Frame)
	local r = cornerPx or 12
	local thick = strokeThickness or 3.5
	local top, mid, bot = resolveCandyColors(paletteOrTop, cMid, cBot)

	local card = Instance.new("Frame")
	card.Size = size
	if pos then
		card.Position = pos
	end
	card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	card.BorderSizePixel = 0
	card.Parent = parent
	ensureCornerAndBorder(card, r, thick)

	local grad = Instance.new("UIGradient")
	grad.Name = "CandyGradient"
	grad.Rotation = 18
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.52, mid),
		ColorSequenceKeypoint.new(1, bot),
	})
	grad.Parent = card

	local shineClip = ensureCandyShineOverlay(card, r, 1, true)
	return card, shineClip
end

function CosmicUIJuice.SetCandyButtonPalette(btn: GuiButton, paletteOrTop: string | Color3, cMid: Color3?, cBot: Color3?)
	local top, mid, bot = resolveCandyColors(paletteOrTop, cMid, cBot)
	btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	local grad = btn:FindFirstChild("BtnGradient") :: UIGradient?
	if not grad then
		grad = Instance.new("UIGradient")
		grad.Name = "BtnGradient"
		grad.Rotation = 90
		grad.Parent = btn
	end
	(grad :: UIGradient).Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.5, mid),
		ColorSequenceKeypoint.new(1, bot),
	})
end

function CosmicUIJuice.StyleCandyButton(
	btn: GuiButton,
	paletteOrTop: string | Color3,
	cMid: Color3?,
	cBot: Color3?,
	cornerPx: number?,
	strokeThickness: number?
)
	local r = cornerPx or 12
	local thick = strokeThickness or 3.0
	ensureCornerAndBorder(btn, r, thick)
	CosmicUIJuice.SetCandyButtonPalette(btn, paletteOrTop, cMid, cBot)

	local oldGloss = btn:FindFirstChild("TopGlossStrip")
	if oldGloss then oldGloss:Destroy() end
	local oldLip = btn:FindFirstChild("BottomArcadeLip")
	if oldLip then oldLip:Destroy() end
	local oldCosmicGrad = btn:FindFirstChild("CosmicGlossGradient")
	if oldCosmicGrad then oldCosmicGrad:Destroy() end

	ensureCandyShineOverlay(btn, r, 0, false)

	if btn:IsA("TextButton") then
		local hasTextStroke = false
		for _, ch in ipairs(btn:GetChildren()) do
			if ch:IsA("UIStroke") and ch.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
				hasTextStroke = true
				break
			end
		end
		if not hasTextStroke then
			local ts = Instance.new("UIStroke")
			ts.Name = "ComicTextStroke"
			ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			ts.Color = Color3.fromRGB(0, 0, 0)
			ts.Thickness = 2.2
			ts.Parent = btn
		end
	end

	CosmicUIJuice.AttachButtonJuice(btn, 1.05, 0.94)
end

function CosmicUIJuice.StyleCandyTileButton(
	button: TextButton,
	icon: string,
	labelText: string,
	paletteName: string,
	iconSize: number?
): (TextLabel, GuiObject)
	local sz = iconSize or 40
	button.Text = ""
	CosmicUIJuice.StyleCandyButton(button, paletteName, nil, nil, 14, 3.0)

	local oldIcon = button:FindFirstChild("HudIcon")
	if oldIcon then oldIcon:Destroy() end
	local oldLbl = button:FindFirstChild("HudLabel")
	if oldLbl then oldLbl:Destroy() end

	local iconObj: GuiObject
	if string.sub(icon, 1, 13) == "rbxassetid://" or string.sub(icon, 1, 11) == "rbxasset://" then
		local img = Instance.new("ImageLabel")
		img.Name = "HudIcon"
		img.AnchorPoint = Vector2.new(0.5, 0)
		img.Size = UDim2.new(0, sz, 0, sz)
		img.Position = UDim2.new(0.5, 0, 0, 7)
		img.BackgroundTransparency = 1
		img.ScaleType = Enum.ScaleType.Fit
		img.Image = icon
		img.Active = false
		img.ZIndex = button.ZIndex + 2
		img.Parent = button
		iconObj = img
	else
		local emo = Instance.new("TextLabel")
		emo.Name = "HudIcon"
		emo.AnchorPoint = Vector2.new(0.5, 0)
		emo.Size = UDim2.new(0, sz, 0, sz)
		emo.Position = UDim2.new(0.5, 0, 0, 6)
		emo.BackgroundTransparency = 1
		emo.Font = Enum.Font.Bangers
		emo.Text = icon
		emo.TextSize = math.max(24, sz - 6)
		emo.Active = false
		emo.ZIndex = button.ZIndex + 2
		emo.Parent = button
		iconObj = emo
	end

	local lbl = Instance.new("TextLabel")
	lbl.Name = "HudLabel"
	lbl.Size = UDim2.new(1, -8, 0, 22)
	lbl.Position = UDim2.new(0, 4, 1, -24)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Bangers
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	lbl.TextStrokeTransparency = 0.05
	lbl.TextSize = 17
	lbl.TextScaled = true
	lbl.TextXAlignment = Enum.TextXAlignment.Center
	lbl.Active = false
	lbl.ZIndex = button.ZIndex + 3
	lbl.Parent = button

	local ts = Instance.new("UIStroke")
	ts.Name = "ComicTextStroke"
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	ts.Color = Color3.fromRGB(0, 0, 0)
	ts.Thickness = 2.0
	ts.Parent = lbl

	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 17
	tc.MinTextSize = 10
	tc.Parent = lbl

	return lbl, iconObj
end

local ARCHETYPE_MESHES: { [string]: string } = {
	ScrapVortex = "Industrial_Gargantua_Black_Hole",
	CyberGrid = "bh_cyber_grid",
	SolarCorona = "bh_solar_corona",
	ToxicSwarm = "bh_toxic_swarm",
	CryoCrystal = "Iced_Gargantua_Black_Hole",
	EclipseHalo = "bh_eclipse_halo",
	BloodHypernova = "bh_blood_hypernova",
	NeutronPulsar = "bh_neutron_pulsar",
	ChronoClockwork = "Chrono_Steampunk_Gyroscope",
	QuasarJet = "bh_quasar_jet",
	PrimordialGenesis = "bh_primordial_genesis",
	AbyssVoid = "bh_abyss_void",
	HorizonInfinite = "bh_horizon_infinite",
	MultiverseWeb = "bh_multiverse_web",
	OmniverseHeart = "bh_omniverse_core",
}

local CRATE_MESHES: { [string]: string } = {
	C1_Scrap = "crate_c1_scrap",
	C2_Cyber = "crate_c2_cyber",
	C3_Solar = "crate_c3_solar",
	C4_Toxic = "crate_c4_toxic",
	C5_Cryo = "crate_c5_cryo",
	C6_Eclipse = "crate_c6_eclipse",
	C7_Blood = "crate_c7_blood",
	C8_Neutron = "crate_c8_neutron",
	C9_Chrono = "crate_c9_chrono",
	C10_Quasar = "crate_c10_quasar",
	C11_Primordial = "crate_c11_primordial",
	C12_Abyss = "crate_c12_abyss",
	C13_Horizon = "crate_c13_horizon",
	C14_Multiverse = "crate_c14_multiverse",
	C15_Omniverse = "crate_c15_omniverse",
}

function CosmicUIJuice.GetBlackHoleIcon(bhIdOrTier: string | number?): string
	local arch = "ScrapVortex"
	if bhIdOrTier ~= nil and BlackHolesConfig.GetVisualArchetype then
		arch = BlackHolesConfig.GetVisualArchetype(bhIdOrTier)
	end
	local meshName = ARCHETYPE_MESHES[arch] or "bh_omniverse_core"
	return TrellisAssetMap.Resolve("icon_" .. meshName .. ".png")
end

function CosmicUIJuice.GetCrateIcon(boxId: string?): string
	local meshName = (boxId and CRATE_MESHES[boxId]) or "crate_c1_scrap"
	return TrellisAssetMap.Resolve("icon_" .. meshName .. ".png")
end

function CosmicUIJuice.GetDimensionIcon(dimId: number): string
	local id = math.clamp(math.floor(tonumber(dimId) or 1), 1, 15)
	return TrellisAssetMap.Resolve("icon_dim_" .. tostring(id) .. ".png")
end

local HOVER_INFO = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local LEAVE_INFO = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PRESS_INFO = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local MODAL_OPEN_INFO = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local MODAL_CLOSE_INFO = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local OVERLAY_INFO = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PROGRESS_INFO = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function CosmicUIJuice.ApplyGlossGradient(guiObj: GuiObject)
	if guiObj:FindFirstChild("CosmicGlossGradient") or guiObj:FindFirstChild("BtnGradient") or guiObj:FindFirstChild("CandyGradient") then
		return
	end
	if guiObj.BackgroundTransparency >= 0.95 then
		return
	end
	local grad = Instance.new("UIGradient")
	grad.Name = "CosmicGlossGradient"
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.48, Color3.fromRGB(238, 242, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 170, 208)),
	})
	grad.Parent = guiObj

	if guiObj:IsA("TextButton") then
		if not guiObj:FindFirstChildOfClass("UICorner") then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 9)
			c.Parent = guiObj
		end
		local borderStroke: UIStroke? = nil
		for _, ch in ipairs(guiObj:GetChildren()) do
			if ch:IsA("UIStroke") and ch.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
				borderStroke = ch
				break
			end
		end
		if borderStroke then
			borderStroke.Thickness = math.max(borderStroke.Thickness, 2.5)
		else
			local bs = Instance.new("UIStroke")
			bs.Name = "ComicBtnBorder"
			bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			bs.Color = Color3.fromRGB(0, 0, 0)
			bs.Thickness = 2.5
			bs.Parent = guiObj
		end

		if not guiObj:FindFirstChild("TopGlossStrip") then
			local gloss = Instance.new("Frame")
			gloss.Name = "TopGlossStrip"
			gloss.Size = UDim2.new(1, -8, 0.36, 0)
			gloss.Position = UDim2.new(0, 4, 0, 3)
			gloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			gloss.BackgroundTransparency = 0.74
			gloss.BorderSizePixel = 0
			gloss.Active = false
			gloss.ZIndex = math.max(1, guiObj.ZIndex - 1)
			gloss.Parent = guiObj
			local gc = Instance.new("UICorner")
			gc.CornerRadius = UDim.new(0, 6)
			gc.Parent = gloss
		end
		if not guiObj:FindFirstChild("BottomArcadeLip") then
			local lip = Instance.new("Frame")
			lip.Name = "BottomArcadeLip"
			lip.Size = UDim2.new(1, -6, 0, 4)
			lip.Position = UDim2.new(0, 3, 1, -5)
			lip.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
			lip.BackgroundTransparency = 0.76
			lip.BorderSizePixel = 0
			lip.Active = false
			lip.ZIndex = math.max(1, guiObj.ZIndex - 1)
			lip.Parent = guiObj
			local lc = Instance.new("UICorner")
			lc.CornerRadius = UDim.new(0, 4)
			lc.Parent = lip
		end
		if guiObj.Text ~= "" and not guiObj:FindFirstChild("ComicBtnTextStroke") then
			local hasTextStroke = false
			for _, ch in ipairs(guiObj:GetChildren()) do
				if ch:IsA("UIStroke") and ch.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
					hasTextStroke = true
					break
				end
			end
			if not hasTextStroke then
				local ts = Instance.new("UIStroke")
				ts.Name = "ComicBtnTextStroke"
				ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
				ts.Color = Color3.fromRGB(0, 0, 0)
				ts.Thickness = 2.0
				ts.Transparency = 0.1
				ts.Parent = guiObj
			end
		end
	end
end

function CosmicUIJuice.StyleModalShell(modal: Frame, accentCol: Color3?, paletteName: string?)
	if not modal or modal:FindFirstChild("CosmicModalShellStyled") then
		return
	end
	local marker = Instance.new("BoolValue")
	marker.Name = "CosmicModalShellStyled"
	marker.Parent = modal

	modal.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	modal.BackgroundTransparency = 0
	ensureCornerAndBorder(modal, 18, 4.0)

	local resolvedPalette = paletteName or "CandyShell"
	-- Évite les fonds néon trop clairs (ton sur ton ou vert sur rose) : on garde la couleur d'accent en en-tête et un fond CandyShell sombre lisible
	if resolvedPalette == "Pink" or resolvedPalette == "Mint" or resolvedPalette == "Cyan" or resolvedPalette == "Violet" then
		resolvedPalette = "CandyShell"
	end
	local top, mid, bot = resolveCandyColors(resolvedPalette)
	local grad = modal:FindFirstChildOfClass("UIGradient")
	if not grad then
		grad = Instance.new("UIGradient")
		grad.Name = "ModalCosmicGradient"
		grad.Parent = modal
	end
	(grad :: UIGradient).Rotation = 135
	;(grad :: UIGradient).Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.52, mid),
		ColorSequenceKeypoint.new(1, bot),
	})

	local oldTopBar = modal:FindFirstChild("ModalTopCandyBand")
	if oldTopBar then oldTopBar:Destroy() end

	local bandCol = accentCol or Color3.fromRGB(130, 90, 255)
	local topBar = Instance.new("Frame")
	topBar.Name = "ModalTopCandyBand"
	topBar.Size = UDim2.new(1, -10, 0, 58)
	topBar.Position = UDim2.new(0, 5, 0, 5)
	topBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	topBar.BackgroundTransparency = 0.22
	topBar.BorderSizePixel = 0
	topBar.Active = false
	topBar.ZIndex = 0
	topBar.Parent = modal
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, 14)
	tc.Parent = topBar
	local tbGrad = Instance.new("UIGradient")
	tbGrad.Rotation = 90
	tbGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, bandCol:Lerp(Color3.new(1, 1, 1), 0.28)),
		ColorSequenceKeypoint.new(0.5, bandCol),
		ColorSequenceKeypoint.new(1, bandCol:Lerp(Color3.new(0, 0, 0), 0.18)),
	})
	tbGrad.Parent = topBar

	local oldShine = modal:FindFirstChild("ShineOverlay")
	if oldShine then oldShine:Destroy() end
	local shineClip = Instance.new("Frame")
	shineClip.Name = "ShineOverlay"
	shineClip.Size = UDim2.new(1, -6, 1, -6)
	shineClip.Position = UDim2.new(0, 3, 0, 3)
	shineClip.BackgroundTransparency = 1
	shineClip.ClipsDescendants = true
	shineClip.Active = false
	shineClip.ZIndex = 0
	shineClip.Parent = modal
	local scCorner = Instance.new("UICorner")
	scCorner.CornerRadius = UDim.new(0, 15)
	scCorner.Parent = shineClip

	local topGloss = Instance.new("Frame")
	topGloss.Name = "TopGloss"
	topGloss.Size = UDim2.new(1, -8, 0.24, 0)
	topGloss.Position = UDim2.new(0, 4, 0, 3)
	topGloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	topGloss.BackgroundTransparency = 0.85
	topGloss.BorderSizePixel = 0
	topGloss.Active = false
	topGloss.ZIndex = 0
	topGloss.Parent = shineClip
	local tgCorner = Instance.new("UICorner")
	tgCorner.CornerRadius = UDim.new(0, 12)
	tgCorner.Parent = topGloss

	local rim = Instance.new("UIStroke")
	rim.Name = "InnerWhiteRim"
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = Color3.fromRGB(255, 255, 255)
	rim.Thickness = 2.0
	rim.Transparency = 0.45
	rim.Parent = shineClip
end

function CosmicUIJuice.AttachButtonJuice(btn: GuiButton, hoverScale: number?, pressScale: number?)
	if btn:GetAttribute("_JuiceAttached") == true then
		return
	end
	btn:SetAttribute("_JuiceAttached", true)

	local hScale = hoverScale or 1.05
	local pScale = pressScale or 0.94

	local uiScale = btn:FindFirstChild("JuiceScale") :: UIScale?
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Name = "JuiceScale"
		uiScale.Scale = 1.0
		uiScale.Parent = btn
	end

	local isHovering = false
	btn.MouseEnter:Connect(function()
		isHovering = true
		if uiScale and uiScale.Parent then
			TweenService:Create(uiScale, HOVER_INFO, { Scale = hScale }):Play()
		end
	end)

	btn.MouseLeave:Connect(function()
		isHovering = false
		if uiScale and uiScale.Parent then
			TweenService:Create(uiScale, LEAVE_INFO, { Scale = 1.0 }):Play()
		end
	end)

	btn.MouseButton1Down:Connect(function()
		if uiScale and uiScale.Parent then
			TweenService:Create(uiScale, PRESS_INFO, { Scale = pScale }):Play()
		end
	end)

	btn.MouseButton1Up:Connect(function()
		if uiScale and uiScale.Parent then
			TweenService:Create(uiScale, HOVER_INFO, { Scale = isHovering and hScale or 1.0 }):Play()
		end
	end)
end

function CosmicUIJuice.AutoJuiceButtons(root: Instance)
	local function process(inst: Instance)
		if inst:IsA("TextButton") or inst:IsA("ImageButton") then
			local btn = inst :: GuiButton
			-- Ne pas appliquer de scale sur les overlays transparents plein écran
			if btn.Name ~= "AdvanceOverlay" and btn.BackgroundTransparency < 0.95 then
				CosmicUIJuice.AttachButtonJuice(btn, 1.045, 0.94)
				CosmicUIJuice.ApplyGlossGradient(btn)
			end
		end
	end

	for _, desc in ipairs(root:GetDescendants()) do
		process(desc)
	end
	root.DescendantAdded:Connect(process)
end

function CosmicUIJuice.AnimateModalOpen(overlay: Frame, modal: Frame, targetOverlayTransparency: number?)
	local targetAlpha = targetOverlayTransparency or 0.35
	local uiScale = modal:FindFirstChild("ModalPopScale") :: UIScale?
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Name = "ModalPopScale"
		uiScale.Parent = modal
	end

	overlay.BackgroundTransparency = 1
	overlay.Visible = true
	uiScale.Scale = 0.84

	TweenService:Create(overlay, OVERLAY_INFO, { BackgroundTransparency = targetAlpha }):Play()
	TweenService:Create(uiScale, MODAL_OPEN_INFO, { Scale = 1.0 }):Play()
end

function CosmicUIJuice.AnimateModalClose(overlay: Frame, modal: Frame, onClosed: (() -> ())?)
	local uiScale = modal:FindFirstChild("ModalPopScale") :: UIScale?
	if not uiScale then
		overlay.Visible = false
		if onClosed then onClosed() end
		return
	end

	TweenService:Create(overlay, MODAL_CLOSE_INFO, { BackgroundTransparency = 1 }):Play()
	local tw = TweenService:Create(uiScale, MODAL_CLOSE_INFO, { Scale = 0.88 })
	tw:Play()
	tw.Completed:Once(function()
		if overlay.BackgroundTransparency >= 0.99 then
			overlay.Visible = false
			if onClosed then onClosed() end
		end
	end)
end

function CosmicUIJuice.AnimateTabSlide(page: GuiObject)
	if not page then return end
	local origPos = page:GetAttribute("_OrigPos")
	if typeof(origPos) ~= "UDim2" then
		page:SetAttribute("_OrigPos", page.Position)
		origPos = page.Position
	end
	local base = origPos :: UDim2
	page.Position = UDim2.new(base.X.Scale, base.X.Offset, base.Y.Scale, base.Y.Offset + 14)
	TweenService:Create(page, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = base,
	}):Play()
end

function CosmicUIJuice.TweenProgressFill(fillFrame: Frame, ratio: number, duration: number?)
	local clamped = math.clamp(ratio, 0, 1)
	local info = duration and TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) or PROGRESS_INFO
	TweenService:Create(fillFrame, info, {
		Size = UDim2.new(clamped, 0, 1, 0),
	}):Play()
end

function CosmicUIJuice.SetHudButtonIcon(button: GuiButton, iconPath: string, initialText: string, iconSize: number?): TextLabel
	local sz = iconSize or 26
	button.Text = ""

	local corner = button:FindFirstChildOfClass("UICorner")
	if not corner then
		corner = Instance.new("UICorner")
		corner.Parent = button
	end
	(corner :: UICorner).CornerRadius = UDim.new(0, 11)

	local borderStroke: UIStroke? = nil
	for _, ch in ipairs(button:GetChildren()) do
		if ch:IsA("UIStroke") and ch.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
			borderStroke = ch
			break
		end
	end
	if borderStroke then
		borderStroke.Thickness = 2.8
		borderStroke.Color = Color3.fromRGB(0, 0, 0)
	end

	local oldIcon = button:FindFirstChild("HudIcon")
	if oldIcon then oldIcon:Destroy() end
	local oldLbl = button:FindFirstChild("HudLabel")
	if oldLbl then oldLbl:Destroy() end

	local icon = Instance.new("ImageLabel")
	icon.Name = "HudIcon"
	icon.Size = UDim2.new(0, sz, 0, sz)
	icon.Position = UDim2.new(0, 7, 0.5, -sz / 2)
	icon.BackgroundTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Image = iconPath
	icon.ZIndex = button.ZIndex + 1
	icon.Parent = button

	local lbl = Instance.new("TextLabel")
	lbl.Name = "HudLabel"
	lbl.Size = UDim2.new(1, -(sz + 14), 1, -4)
	lbl.Position = UDim2.new(0, sz + 10, 0, 2)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Bangers
	lbl.Text = initialText
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	lbl.TextStrokeTransparency = 0.08
	lbl.TextSize = 18
	lbl.TextScaled = true
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = button.ZIndex + 1
	lbl.Parent = button

	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 18
	tc.MinTextSize = 11
	tc.Parent = lbl

	return lbl
end

function CosmicUIJuice.AttachResponsiveScale(screenGui: ScreenGui, baseHeight: number?)
	local refH = baseHeight or 900
	local refW = 1380
	local uiScale = screenGui:FindFirstChild("ResponsiveHUDScale") :: UIScale?
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Name = "ResponsiveHUDScale"
		uiScale.Parent = screenGui
	end

	local function updateScale()
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		if vp.Y > 0 and vp.X > 0 then
			-- Conserver exactement les mêmes proportions que le mobile (~1180x680 logique) sur PC et Tablette
			local ratio = math.min(vp.Y / 680, vp.X / 1180)
			uiScale.Scale = math.clamp(ratio, 0.55, 2.50)
		end
	end

	local cam = Workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		local c = Workspace.CurrentCamera
		if c then
			c:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
			updateScale()
		end
	end)
	updateScale()
end

function CosmicUIJuice.IsTouchDevice(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

function CosmicUIJuice.GetHudScale(screenGui: ScreenGui?): number
	local targetGui = screenGui
	if not targetGui then
		local lp = Players.LocalPlayer
		local pgui = lp and lp:FindFirstChild("PlayerGui")
		targetGui = pgui and (pgui:FindFirstChild("CosmicHUD") :: ScreenGui?)
	end
	if targetGui then
		local uiScale = targetGui:FindFirstChild("ResponsiveHUDScale") :: UIScale?
		if uiScale and uiScale.Scale > 0 then
			return uiScale.Scale
		end
	end
	return 1
end

function CosmicUIJuice.GetLogicalViewport(screenGui: ScreenGui?): Vector2
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local scale = CosmicUIJuice.GetHudScale(screenGui)
	if scale <= 0 then scale = 1 end
	return Vector2.new(vp.X / scale, vp.Y / scale)
end

function CosmicUIJuice.GetSafeTopInset(screenGui: ScreenGui?): number
	local topInset, _ = GuiService:GetGuiInset()
	local scale = CosmicUIJuice.GetHudScale(screenGui)
	local logicalInset = math.ceil(topInset.Y / math.max(0.5, scale))
	return math.max(8, logicalInset + 6)
end

function CosmicUIJuice.GetHudLayoutMetrics(screenGui: ScreenGui?)
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local logicalVp = CosmicUIJuice.GetLogicalViewport(screenGui)
	local safeTopY = CosmicUIJuice.GetSafeTopInset(screenGui)

	local isPhone = (vp.Y < 640) or (vp.X < 960)
	local isTablet = (not isPhone) and (CosmicUIJuice.IsTouchDevice() or vp.X < 1380 or vp.Y < 820)
	local isCompact = isPhone

	local leftX = isPhone and 14 or (isTablet and 16 or 14)
	local rightMargin = isPhone and 14 or 16
	local topEdgeY = isPhone and 8 or (isTablet and 12 or safeTopY)
	local tileSize = isPhone and 68 or 78
	local tileGap = isPhone and 8 or 10
	local gridWidth = tileSize * 2 + tileGap
	local gridHeight = tileSize * 3 + tileGap * 2
	local leftBaseY = isPhone and (safeTopY + 4) or math.max(safeTopY + 12, math.floor(logicalVp.Y * 0.5 - math.floor(gridHeight * 0.5) - 18))
	if logicalVp.X < 940 and logicalVp.Y > 900 then
		leftBaseY = math.max(leftBaseY, topEdgeY + 232)
	end

	return {
		LogicalVp = logicalVp,
		SafeTopY = safeTopY,
		IsPhone = isPhone,
		IsTablet = isTablet,
		IsCompact = isCompact,
		LeftX = leftX,
		RightMargin = rightMargin,
		TopEdgeY = topEdgeY,
		LeftBaseY = leftBaseY,
		TileSize = tileSize,
		TileGap = tileGap,
		GridWidth = gridWidth,
		GridHeight = gridHeight,
	}
end

function CosmicUIJuice.GetBannerBaseY(screenGui: ScreenGui?): number
	local m = CosmicUIJuice.GetHudLayoutMetrics(screenGui)
	return m.TopEdgeY + 128
end

function CosmicUIJuice.ApplyResponsiveText(guiText: GuiObject, minSize: number?, maxSize: number?): UITextSizeConstraint?
	if not (guiText:IsA("TextLabel") or guiText:IsA("TextButton") or guiText:IsA("TextBox")) then
		return nil
	end
	local lo = minSize or 10
	local hi = maxSize or 20
	if lo > hi then
		lo = hi
	end
	(guiText :: any).TextScaled = true
	local tc = guiText:FindFirstChildOfClass("UITextSizeConstraint")
	if not tc then
		tc = Instance.new("UITextSizeConstraint")
		tc.Name = "ResponsiveTextConstraint"
		tc.Parent = guiText
	end
	tc.MinTextSize = lo
	tc.MaxTextSize = hi
	return tc
end

function CosmicUIJuice.ClampModalSize(constraint: UISizeConstraint?, logicalVp: Vector2, targetMinW: number, targetMinH: number, marginX: number?, marginY: number?)
	if not constraint then
		return
	end
	local mx = marginX or 24
	local my = marginY or 24
	local clampedW = math.max(200, math.min(targetMinW, math.floor(logicalVp.X - mx)))
	local clampedH = math.max(180, math.min(targetMinH, math.floor(logicalVp.Y - my)))
	constraint.MinSize = Vector2.new(clampedW, clampedH)
end

function CosmicUIJuice.OnViewportChanged(callback: () -> ())
	local camConn: RBXScriptConnection? = nil
	local function bindCam()
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		local c = Workspace.CurrentCamera
		if c then
			camConn = c:GetPropertyChangedSignal("ViewportSize"):Connect(callback)
		end
	end
	bindCam()
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCam()
		callback()
	end)
	pcall(function()
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(callback)
	end)
	callback()
end

return CosmicUIJuice
