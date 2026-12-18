--!strict
-- ShopUIBuilder.luau : Boutique Robux AAA Comic-Candy (Sidebar 4 Catégories, Bundles rentables, Passes & Passe Stellaire)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NumberFormatter = require(ReplicatedStorage:WaitForChild("CosmicConfig"):WaitForChild("NumberFormatter"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))

local ShopUIBuilder = {}

local PRODUCT_ICONS: { [string]: string } = {
	StarterPackVoid = "rbxassetid://86303007555239",
	LimitedEclipsePack = "rbxassetid://90329892227289",
	AFKFactoryBundle = "rbxassetid://80672028679751",
	AutoCollectorPass = "rbxassetid://101751653084275",
	CrystalIntensityPass = "rbxassetid://97945183119523",
	FastAutoRoll = "rbxassetid://81211907689198",
	SuperLuckPass = "rbxassetid://114901536995216",
	MultiOpen5x = "rbxassetid://88482550331523",
	MultiOpen10x = "rbxassetid://84361637330816",
	ExtraSlots100 = "rbxassetid://125227375938662",
	UpgradeBaySlotGold = "rbxassetid://99591100615558",
	UnlockNextBay = "rbxassetid://95799358775223",
	OmegaBays = "rbxassetid://101006901091787",
	TrailTachyon = "rbxassetid://102461725200599",
	AuraEventHorizon = "rbxassetid://110059914029570",
	ServerSuperLuckTotem = "rbxassetid://82836704411193",
	ForceAnomaly = "rbxassetid://128251439823473",
	CelestialGuaranteedRoll = "rbxassetid://139258652734769",
	CrystalStormBoost = "rbxassetid://77578743706048",
	SkipPity10 = "rbxassetid://96576367335007",
	FinishCrystalGauge = "rbxassetid://123964811255949",
	RerollRankSZ = "rbxassetid://82423828806752",
	InstantAntimatter = "rbxassetid://92674119859002",
	SummonApexDirect = "rbxassetid://101006901091787",
}

export type ShopBuildContext = {
	PagesContainer: Frame,
	ApplyComicStyle: (GuiObject, number, number) -> (),
	CosmicSoundService: any,
	MonetizationConfig: any,
	ShowToast: (string, Color3) -> (),
	RefreshUI: () -> (),
	SetDrawerOpen: ((boolean) -> ())?,
	GetCurrentData: () -> any,
	ShopTickerRefs: { [string]: any },
	Remotes: {
		PromptMonetization: RemoteFunction,
		StartInGameTrial: RemoteFunction?,
		ClaimForeverPack: RemoteFunction,
		GiftPassToPlayer: RemoteFunction,
		TeleportZone: RemoteFunction,
		ClaimBattlePassReward: RemoteFunction,
	},
}

local BUTTON_PALETTES: { [string]: ColorSequence } = {
	Buy = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(175, 255, 75)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(75, 235, 75)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 185, 65)),
	}),
	Owned = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 235, 150)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(65, 195, 115)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(45, 155, 90)),
	}),
	Gift = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 70)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(245, 170, 35)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(235, 125, 20)),
	}),
	Gold = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 235, 85)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(245, 190, 40)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(235, 150, 20)),
	}),
	Cyan = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 248, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(40, 200, 248)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 140, 225)),
	}),
	Slate = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 115, 140)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(75, 80, 105)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 55, 75)),
	}),
}

function ShopUIBuilder.Build(ctx: ShopBuildContext)
	local applyComicStyle = ctx.ApplyComicStyle
	local CosmicSoundService = ctx.CosmicSoundService
	local MonetizationConfig = ctx.MonetizationConfig
	local showDrawerToast = ctx.ShowToast
	local refreshUI = ctx.RefreshUI
	local remotes = ctx.Remotes
	local LocalPlayer = Players.LocalPlayer

	local selectedGiftUserId: number? = nil

	-- Helpers visuels Comic-Candy
	local function addComicTextStroke(lbl: TextLabel | TextButton, thickness: number?)
		local st = Instance.new("UIStroke")
		st.Name = "ComicTextStroke"
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		st.Color = Color3.fromRGB(0, 0, 0)
		st.Thickness = thickness or 2.2
		st.Parent = lbl
		return st
	end

	local function createComicCandyBanner(
		parent: GuiObject,
		size: UDim2,
		pos: UDim2?,
		cTop: Color3,
		cMid: Color3,
		cBot: Color3,
		cornerPx: number?
	): (Frame, Frame)
		local r = cornerPx or 12
		local card = Instance.new("Frame")
		card.Size = size
		if pos then
			card.Position = pos
		end
		card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		card.BorderSizePixel = 0
		card.Parent = parent
		applyComicStyle(card, r, 3.5)

		local grad = Instance.new("UIGradient")
		grad.Name = "CandyGradient"
		grad.Rotation = 18
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, cTop),
			ColorSequenceKeypoint.new(0.52, cMid),
			ColorSequenceKeypoint.new(1, cBot),
		})
		grad.Parent = card

		local shineClip = Instance.new("Frame")
		shineClip.Name = "ShineOverlay"
		shineClip.Size = UDim2.new(1, -4, 1, -4)
		shineClip.Position = UDim2.new(0, 2, 0, 2)
		shineClip.BackgroundTransparency = 1
		shineClip.ClipsDescendants = true
		shineClip.Active = false
		shineClip.ZIndex = 2
		shineClip.Parent = card
		Instance.new("UICorner", shineClip).CornerRadius = UDim.new(0, math.max(4, r - 2))

		local topGloss = Instance.new("Frame")
		topGloss.Size = UDim2.new(1, 0, 0.42, 0)
		topGloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		topGloss.BackgroundTransparency = 0.85
		topGloss.BorderSizePixel = 0
		topGloss.Active = false
		topGloss.ZIndex = 2
		topGloss.Parent = shineClip

		local slash1 = Instance.new("Frame")
		slash1.Size = UDim2.new(0, 54, 2.2, 0)
		slash1.Position = UDim2.new(0.24, 0, -0.6, 0)
		slash1.Rotation = 24
		slash1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		slash1.BackgroundTransparency = 0.86
		slash1.BorderSizePixel = 0
		slash1.Active = false
		slash1.ZIndex = 2
		slash1.Parent = shineClip

		local slash2 = Instance.new("Frame")
		slash2.Size = UDim2.new(0, 24, 2.2, 0)
		slash2.Position = UDim2.new(0.32, 0, -0.6, 0)
		slash2.Rotation = 24
		slash2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		slash2.BackgroundTransparency = 0.90
		slash2.BorderSizePixel = 0
		slash2.Active = false
		slash2.ZIndex = 2
		slash2.Parent = shineClip

		local rim = Instance.new("UIStroke")
		rim.Name = "InnerWhiteRim"
		rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		rim.Color = Color3.fromRGB(255, 255, 255)
		rim.Thickness = 1.5
		rim.Transparency = 0.55
		rim.Parent = shineClip

		return card, shineClip
	end

	local function createGlossyRobuxButton(
		parent: GuiObject,
		size: UDim2,
		pos: UDim2?,
		priceText: string,
		paletteMode: string?
	): TextButton
		local btn = Instance.new("TextButton")
		btn.Size = size
		if pos then
			btn.Position = pos
		end
		btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = Enum.Font.Bangers
		btn.Text = priceText
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.TextSize = 23
		btn.ZIndex = 6
		btn.Parent = parent
		applyComicStyle(btn, 9, 3)
		addComicTextStroke(btn, 2.4)
		CosmicUIJuice.ApplyResponsiveText(btn, 11, 23)

		local grad = Instance.new("UIGradient")
		grad.Name = "BtnGradient"
		grad.Rotation = 90
		grad.Color = BUTTON_PALETTES[paletteMode or "Buy"] or BUTTON_PALETTES.Buy
		grad.Parent = btn

		local gloss = Instance.new("Frame")
		gloss.Name = "TopGloss"
		gloss.Size = UDim2.new(1, -8, 0.38, 0)
		gloss.Position = UDim2.new(0, 4, 0, 3)
		gloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		gloss.BackgroundTransparency = 0.72
		gloss.BorderSizePixel = 0
		gloss.Active = false
		gloss.ZIndex = 5
		gloss.Parent = btn
		Instance.new("UICorner", gloss).CornerRadius = UDim.new(0, 6)

		return btn
	end

	local function setButtonState(btn: TextButton, mode: "Buy" | "Owned" | "Gift" | "Gold" | "Cyan" | "Slate", text: string)
		btn.Text = text
		local grad = btn:FindFirstChild("BtnGradient") :: UIGradient?
		if grad and BUTTON_PALETTES[mode] then
			grad.Color = BUTTON_PALETTES[mode]
		end
	end

	local function createComicSticker(
		parent: GuiObject,
		text: string,
		pos: UDim2,
		anchor: Vector2,
		bgCol: Color3,
		textCol: Color3,
		rot: number?
	): TextLabel
		local tag = Instance.new("TextLabel")
		tag.AnchorPoint = anchor
		tag.Position = pos
		tag.Size = UDim2.new(0, 0, 0, 22)
		tag.AutomaticSize = Enum.AutomaticSize.X
		tag.Rotation = rot or -5
		tag.BackgroundColor3 = bgCol
		tag.Font = Enum.Font.Bangers
		tag.Text = text
		tag.TextColor3 = textCol
		tag.TextSize = 15
		tag.Active = false
		tag.ZIndex = 8
		tag.Parent = parent
		applyComicStyle(tag, 6, 2.2)
		addComicTextStroke(tag, 1.6)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.Parent = tag
		return tag
	end

	local function createMiniRewardTile(parent: GuiObject, iconPath: string, labelTxt: string, accentCol: Color3, order: number)
		local tile = Instance.new("Frame")
		tile.LayoutOrder = order
		tile.Size = UDim2.new(0, 56, 0, 64)
		tile.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		tile.Active = false
		tile.ZIndex = 5
		tile.Parent = parent
		applyComicStyle(tile, 8, 2.2)

		local tGrad = Instance.new("UIGradient")
		tGrad.Rotation = 90
		tGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, accentCol:Lerp(Color3.new(1, 1, 1), 0.25)),
			ColorSequenceKeypoint.new(1, accentCol:Lerp(Color3.new(0, 0, 0), 0.35)),
		})
		tGrad.Parent = tile

		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(0, 38, 0, 38)
		img.Position = UDim2.new(0.5, -19, 0, 4)
		img.BackgroundTransparency = 1
		img.ScaleType = Enum.ScaleType.Fit
		img.Image = iconPath
		img.Active = false
		img.ZIndex = 6
		img.Parent = tile

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -4, 0, 18)
		lbl.Position = UDim2.new(0, 2, 1, -19)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Bangers
		lbl.Text = labelTxt
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.TextSize = 12
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Active = false
		lbl.ZIndex = 7
		lbl.Parent = tile
		addComicTextStroke(lbl, 1.5)
	end

	-- Conteneur racine ShopPage (Sidebar gauche + Viewport scrollable droite)
	local shopPage = Instance.new("Frame")
	shopPage.Name = "ShopPage"
	shopPage.Size = UDim2.new(1, 0, 1, 0)
	shopPage.BackgroundTransparency = 1
	shopPage.Visible = false
	shopPage.Parent = ctx.PagesContainer

	-- Sidebar gauche verticale
	local sidebar = Instance.new("Frame")
	sidebar.Name = "ShopSidebar"
	sidebar.Size = UDim2.new(0, 168, 1, -4)
	sidebar.Position = UDim2.new(0, 0, 0, 2)
	sidebar.BackgroundColor3 = Color3.fromRGB(20, 13, 38)
	sidebar.Parent = shopPage
	applyComicStyle(sidebar, 10, 2.5)

	local sbPad = Instance.new("UIPadding")
	sbPad.PaddingTop = UDim.new(0, 8)
	sbPad.PaddingBottom = UDim.new(0, 8)
	sbPad.PaddingLeft = UDim.new(0, 8)
	sbPad.PaddingRight = UDim.new(0, 8)
	sbPad.Parent = sidebar

	local sbNavWrap = Instance.new("Frame")
	sbNavWrap.Size = UDim2.new(1, 0, 1, -54)
	sbNavWrap.BackgroundTransparency = 1
	sbNavWrap.Parent = sidebar

	local sbList = Instance.new("UIListLayout")
	sbList.Padding = UDim.new(0, 8)
	sbList.SortOrder = Enum.SortOrder.LayoutOrder
	sbList.Parent = sbNavWrap

	local giftModeBtn = Instance.new("TextButton")
	giftModeBtn.Name = "GiftSelectorBtn"
	giftModeBtn.Size = UDim2.new(1, 0, 0, 44)
	giftModeBtn.Position = UDim2.new(0, 0, 1, -44)
	giftModeBtn.BackgroundColor3 = Color3.fromRGB(58, 36, 96)
	giftModeBtn.Font = Enum.Font.Bangers
	giftModeBtn.Text = "🎁 OFFRIR PASS"
	giftModeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	giftModeBtn.TextSize = 17
	giftModeBtn.TextTruncate = Enum.TextTruncate.AtEnd
	giftModeBtn.Parent = sidebar
	applyComicStyle(giftModeBtn, 8, 2.2)
	addComicTextStroke(giftModeBtn, 1.8)
	CosmicUIJuice.ApplyResponsiveText(giftModeBtn, 11, 17)

	-- Viewport principal scrollable à droite
	local viewportScroll = Instance.new("ScrollingFrame")
	viewportScroll.Name = "ShopViewport"
	viewportScroll.Size = UDim2.new(1, -178, 1, -4)
	viewportScroll.Position = UDim2.new(0, 178, 0, 2)
	viewportScroll.BackgroundTransparency = 1
	viewportScroll.BorderSizePixel = 0
	viewportScroll.ScrollBarThickness = 6
	viewportScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	viewportScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	viewportScroll.Parent = shopPage

	local vpPad = Instance.new("UIPadding")
	vpPad.PaddingTop = UDim.new(0, 6)
	vpPad.PaddingBottom = UDim.new(0, 14)
	vpPad.PaddingLeft = UDim.new(0, 6)
	vpPad.PaddingRight = UDim.new(0, 10)
	vpPad.Parent = viewportScroll

	local subTabDefs = {
		{
			Id = "Featured",
			Label = "🔥 BUNDLES",
			Icon = "rbxassetid://139258652734769",
			TopCol = Color3.fromRGB(255, 195, 55),
			BotCol = Color3.fromRGB(245, 95, 35),
		},
		{
			Id = "Passes",
			Label = "👑 PASSES VIP",
			Icon = "rbxassetid://108425446497996",
			TopCol = Color3.fromRGB(255, 235, 80),
			BotCol = Color3.fromRGB(230, 145, 20),
		},
		{
			Id = "Boosts",
			Label = "⚡ BOOSTS",
			Icon = "rbxassetid://114901536995216",
			TopCol = Color3.fromRGB(120, 255, 95),
			BotCol = Color3.fromRGB(20, 195, 140),
		},
		{
			Id = "BattlePass",
			Label = "🎟️ PASSE",
			Icon = "rbxassetid://91671073937419",
			TopCol = Color3.fromRGB(255, 105, 230),
			BotCol = Color3.fromRGB(145, 50, 245),
		},
	}

	local subTabButtons: { [string]: { Btn: TextButton, Grad: UIGradient } } = {}
	local subTabPages: { [string]: Frame } = {}

	for idx, def in ipairs(subTabDefs) do
		local isInit = (idx == 1)
		local btn = Instance.new("TextButton")
		btn.Name = "SidebarTab_" .. def.Id
		btn.LayoutOrder = idx
		btn.Size = UDim2.new(1, 0, 0, 50)
		btn.BackgroundColor3 = isInit and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(36, 22, 64)
		btn.Text = ""
		btn.Parent = sbNavWrap
		applyComicStyle(btn, 9, 2.5)

		local bGrad = Instance.new("UIGradient")
		bGrad.Rotation = 90
		bGrad.Enabled = isInit
		bGrad.Color = ColorSequence.new(def.TopCol, def.BotCol)
		bGrad.Parent = btn

		local ico = Instance.new("ImageLabel")
		ico.Size = UDim2.new(0, 34, 0, 34)
		ico.Position = UDim2.new(0, 8, 0.5, -17)
		ico.BackgroundTransparency = 1
		ico.ScaleType = Enum.ScaleType.Fit
		ico.Image = def.Icon
		ico.Active = false
		ico.ZIndex = 3
		ico.Parent = btn

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -50, 1, 0)
		lbl.Position = UDim2.new(0, 46, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Bangers
		lbl.Text = def.Label
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.TextSize = 18
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Active = false
		lbl.ZIndex = 4
		lbl.Parent = btn
		addComicTextStroke(lbl, 1.9)

		subTabButtons[def.Id] = { Btn = btn, Grad = bGrad }

		local page = Instance.new("Frame")
		page.Name = "SubPage_" .. def.Id
		page.Size = UDim2.new(1, 0, 0, 0)
		page.AutomaticSize = Enum.AutomaticSize.Y
		page.BackgroundTransparency = 1
		page.Visible = isInit
		page.Parent = viewportScroll
		subTabPages[def.Id] = page
	end

	local function switchSubTab(tabId: string)
		for _, def in ipairs(subTabDefs) do
			local isAct = (def.Id == tabId)
			local entry = subTabButtons[def.Id]
			local pg = subTabPages[def.Id]
			if entry then
				entry.Btn.BackgroundColor3 = isAct and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(36, 22, 64)
				entry.Grad.Enabled = isAct
			end
			if pg then
				pg.Visible = isAct
			end
		end
		viewportScroll.CanvasPosition = Vector2.zero
	end

	for _, def in ipairs(subTabDefs) do
		subTabButtons[def.Id].Btn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			switchSubTab(def.Id)
		end)
	end

	-- Liste complète des références de cartes pour Gift Mode / Possession / Ticker
	local shopCardList: { { Key: string, Btn: TextButton, Desc: TextLabel?, DefaultDesc: string?, Prod: any } } = {}

	local function getDisplayRobuxPrice(pKey: string, fallback: number?): number
		local p = MonetizationConfig.GetCachedRobuxPrice(pKey)
		if p and p > 0 then
			return p
		end
		return fallback or 0
	end

	local function bindDynamicRobuxText(btn: TextButton, pKey: string, prefix: string?)
		task.spawn(function()
			local prod = MonetizationConfig.GetProduct(pKey)
			local dynPrice = MonetizationConfig.FetchDynamicPriceAsync(pKey)
			local giftPrice = (prod and prod.GiftProductId) and MonetizationConfig.FetchDynamicGiftPriceAsync(pKey) or dynPrice
			if dynPrice and dynPrice > 0 and btn.Parent then
				local curData = ctx.GetCurrentData() or {}
				local passes = curData.OwnedPasses or {}
				if prod and prod.Type == "GamePass" and passes[pKey] and selectedGiftUserId == nil then
					return
				end
				if curData.PaidRandomRestricted and prod and prod.IsPaidRandom and selectedGiftUserId == nil then
					return
				end
				if selectedGiftUserId ~= nil and prod and prod.Type == "GamePass" then
					btn.Text = string.format("🎁 R$ %d", giftPrice or dynPrice)
				elseif prod and prod.Type == "GamePass" and curData.TrialPasses and curData.TrialPasses[pKey] then
					btn.Text = string.format("⏳ R$ %d", dynPrice)
				elseif prefix then
					btn.Text = string.format("%sR$ %d", prefix, dynPrice)
				else
					btn.Text = string.format("R$ %d", dynPrice)
				end
			end
		end)
	end

	local function bindPurchaseClick(btn: TextButton, pKey: string, prod: any, customSuccessMsg: string?, customAccent: Color3?)
		btn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			local curData = ctx.GetCurrentData() or {}
			if curData.PaidRandomRestricted and prod and prod.IsPaidRandom and selectedGiftUserId == nil then
				showDrawerToast("🚫 Achats aléatoires restreints dans votre région (PolicyService).", Color3.fromRGB(255, 110, 90))
				return
			end
			if selectedGiftUserId ~= nil and prod and prod.Type == "GamePass" then
				local res = remotes.GiftPassToPlayer:InvokeServer(selectedGiftUserId, pKey)
				if res and res.Success then
					if res.Granted then
						CosmicSoundService.PlayPurchaseSuccess()
						showDrawerToast(res.Message or "🎁 Cadeau envoyé !", Color3.fromRGB(255, 200, 40))
						refreshUI()
					else
						showDrawerToast(res.Message or "🛒 Fenêtre cadeau Roblox ouverte...", Color3.fromRGB(0, 210, 255))
					end
				elseif res and res.Error then
					CosmicSoundService.PlayPurchaseFailed()
					showDrawerToast("⚠️ " .. res.Error, Color3.fromRGB(255, 110, 90))
				end
			else
				local res = remotes.PromptMonetization:InvokeServer(pKey)
				if res and res.Success then
					if res.Granted then
						CosmicSoundService.PlayPurchaseSuccess()
						showDrawerToast(res.Message or customSuccessMsg or ("✅ " .. (prod and prod.Name or pKey) .. " activé !"), customAccent or Color3.fromRGB(0, 255, 170))
						refreshUI()
					else
						showDrawerToast(res.Message or "🛒 Fenêtre d'achat Roblox ouverte...", Color3.fromRGB(0, 210, 255))
					end
				elseif res and res.Error then
					CosmicSoundService.PlayPurchaseFailed()
					showDrawerToast("⚠️ " .. res.Error, Color3.fromRGB(255, 110, 90))
				end
			end
		end)
	end

	-- Helper : carte 2 colonnes Comic-Candy unique par GamePass / Boost
	local function buildCandyGridCard(
		parentGrid: GuiObject,
		order: number,
		pKey: string,
		cTop: Color3,
		cMid: Color3,
		cBot: Color3,
		badgeTxt: string,
		badgeCol: Color3,
		shortTitle: string,
		shortPerk: string,
		cardHeight: number?
	)
		local prod = MonetizationConfig.GetProduct(pKey)
		if not prod then return end

		local wrap = Instance.new("Frame")
		wrap.Name = "Card_" .. pKey
		wrap.LayoutOrder = order
		wrap.Size = UDim2.new(1, 0, 0, cardHeight or 134)
		wrap.BackgroundTransparency = 1
		wrap.Parent = parentGrid

		local card = createComicCandyBanner(wrap, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), cTop, cMid, cBot, 12)

		-- Grand icône incliné à gauche
		local iconPath = PRODUCT_ICONS[pKey] or "rbxassetid://101006901091787"
		local ico = Instance.new("ImageLabel")
		ico.Size = UDim2.new(0, 76, 0, 76)
		ico.Position = UDim2.new(0, 12, 0.5, -34)
		ico.Rotation = -7
		ico.BackgroundTransparency = 1
		ico.ScaleType = Enum.ScaleType.Fit
		ico.Image = iconPath
		ico.Active = false
		ico.ZIndex = 4
		ico.Parent = card

		-- Sticker incliné en haut à gauche
		createComicSticker(card, badgeTxt, UDim2.new(0, 8, 0, -4), Vector2.new(0, 0), badgeCol, Color3.fromRGB(255, 255, 255), -4)

		-- Titre Comic
		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -108, 0, 28)
		title.Position = UDim2.new(0, 96, 0, 10)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.Bangers
		title.Text = shortTitle
		title.TextColor3 = Color3.fromRGB(255, 255, 255)
		title.TextSize = 23
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextTruncate = Enum.TextTruncate.AtEnd
		title.Active = false
		title.ZIndex = 5
		title.Parent = card
		addComicTextStroke(title, 2.2)
		CosmicUIJuice.ApplyResponsiveText(title, 13, 23)

		-- Résumé 2 lignes ultra-lisible
		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -108, 1, -92)
		desc.Position = UDim2.new(0, 96, 0, 38)
		desc.BackgroundTransparency = 1
		desc.Font = Enum.Font.FredokaOne
		desc.Text = shortPerk
		desc.TextColor3 = Color3.fromRGB(255, 250, 235)
		desc.TextSize = 14
		desc.TextWrapped = true
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextYAlignment = Enum.TextYAlignment.Top
		desc.Active = false
		desc.ZIndex = 5
		desc.Parent = card
		addComicTextStroke(desc, 1.5)
		CosmicUIJuice.ApplyResponsiveText(desc, 10, 14)

		local buyBtn = createGlossyRobuxButton(
			card,
			UDim2.new(0, 114, 0, 42),
			UDim2.new(1, -124, 1, -50),
			string.format("R$ %d", getDisplayRobuxPrice(pKey, prod.PriceRobux)),
			"Buy"
		)
		bindPurchaseClick(buyBtn, pKey, prod)
		bindDynamicRobuxText(buyBtn, pKey)
		if prod.OddsDisclosure then
			desc.Text = shortPerk .. "\n📊 " .. prod.OddsDisclosure
		end

		table.insert(shopCardList, { Key = pKey, Btn = buyBtn, Desc = desc, DefaultDesc = desc.Text, Prod = prod })
		return buyBtn
	end

	-- =========================================================================
	-- SOUS-ONGLET 1 : 🔥 BUNDLES & OFFRES LES PLUS RENTABLES (Vue par défaut)
	-- =========================================================================
	local featPage = subTabPages.Featured
	local featLayout = Instance.new("UIListLayout")
	featLayout.Padding = UDim.new(0, 12)
	featLayout.SortOrder = Enum.SortOrder.LayoutOrder
	featLayout.Parent = featPage

	-- Helper pour bannières pleine largeur multi-récompenses
	local function buildFullHeroBundle(
		order: number,
		pKey: string,
		heightPx: number,
		cTop: Color3,
		cMid: Color3,
		cBot: Color3,
		leftSticker: string,
		leftStickerCol: Color3,
		rightSticker: string,
		rightStickerCol: Color3,
		titleTxt: string,
		subTxt: string,
		tiles: { { Icon: string, Label: string, Color: Color3 } }
	): (TextLabel, TextLabel, TextButton, Frame)
		local prod = MonetizationConfig.GetProduct(pKey)
		local wrap = Instance.new("Frame")
		wrap.Name = "Hero_" .. pKey
		wrap.LayoutOrder = order
		wrap.Size = UDim2.new(1, 0, 0, heightPx)
		wrap.BackgroundTransparency = 1
		wrap.Parent = featPage

		local card = createComicCandyBanner(wrap, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), cTop, cMid, cBot, 14)

		createComicSticker(card, leftSticker, UDim2.new(0, 10, 0, -5), Vector2.new(0, 0), leftStickerCol, Color3.fromRGB(255, 255, 255), -4)
		createComicSticker(card, rightSticker, UDim2.new(1, -12, 0, -5), Vector2.new(1, 0), rightStickerCol, Color3.fromRGB(255, 255, 255), 3)

		-- Mini-tuiles de récompenses à gauche
		local tilesRow = Instance.new("Frame")
		tilesRow.Size = UDim2.new(0, #tiles * 62, 0, 66)
		tilesRow.Position = UDim2.new(0, 14, 0.5, -26)
		tilesRow.BackgroundTransparency = 1
		tilesRow.Active = false
		tilesRow.ZIndex = 5
		tilesRow.Parent = card

		local tList = Instance.new("UIListLayout")
		tList.FillDirection = Enum.FillDirection.Horizontal
		tList.Padding = UDim.new(0, 6)
		tList.SortOrder = Enum.SortOrder.LayoutOrder
		tList.Parent = tilesRow

		for tIdx, tInfo in ipairs(tiles) do
			createMiniRewardTile(tilesRow, tInfo.Icon, tInfo.Label, tInfo.Color, tIdx)
		end

		local leftX = 22 + (#tiles * 62)
		local titleLbl = Instance.new("TextLabel")
		titleLbl.Size = UDim2.new(1, -(leftX + 152), 0, 32)
		titleLbl.Position = UDim2.new(0, leftX, 0, 20)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.Bangers
		titleLbl.Text = titleTxt
		titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		titleLbl.TextSize = 27
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
		titleLbl.Active = false
		titleLbl.ZIndex = 5
		titleLbl.Parent = card
		addComicTextStroke(titleLbl, 2.4)
		CosmicUIJuice.ApplyResponsiveText(titleLbl, 14, 27)

		local subLbl = Instance.new("TextLabel")
		subLbl.Size = UDim2.new(1, -(leftX + 152), 1, -58)
		subLbl.Position = UDim2.new(0, leftX, 0, 52)
		subLbl.BackgroundTransparency = 1
		subLbl.Font = Enum.Font.FredokaOne
		subLbl.Text = subTxt
		subLbl.TextColor3 = Color3.fromRGB(255, 250, 235)
		subLbl.TextSize = 15
		subLbl.TextWrapped = true
		subLbl.TextXAlignment = Enum.TextXAlignment.Left
		subLbl.TextYAlignment = Enum.TextYAlignment.Top
		subLbl.Active = false
		subLbl.ZIndex = 5
		subLbl.Parent = card
		addComicTextStroke(subLbl, 1.6)
		CosmicUIJuice.ApplyResponsiveText(subLbl, 10, 15)

		local priceStr = prod and string.format("R$ %d", getDisplayRobuxPrice(pKey, prod.PriceRobux)) or "R$ --"
		local buyBtn = createGlossyRobuxButton(card, UDim2.new(0, 132, 0, 54), UDim2.new(1, -144, 0.5, -24), priceStr, "Buy")
		if prod then
			bindPurchaseClick(buyBtn, pKey, prod)
			bindDynamicRobuxText(buyBtn, pKey)
			if prod.OddsDisclosure then
				subLbl.Text = subTxt .. "\n📊 " .. prod.OddsDisclosure
			end
			table.insert(shopCardList, { Key = pKey, Btn = buyBtn, Desc = subLbl, Prod = prod })
		end

		return titleLbl, subLbl, buyBtn, card
	end

	-- 1. Mega Bundle AFK (Plus rentable en premier)
	local _, _, afkBuyBtn, afkCard = buildFullHeroBundle(
		1,
		"AFKFactoryBundle",
		122,
		Color3.fromRGB(75, 245, 255),
		Color3.fromRGB(35, 145, 245),
		Color3.fromRGB(25, 75, 195),
		"🔥 PACK RENTABLE -25%",
		Color3.fromRGB(255, 190, 20),
		"ÉCONOMISEZ -25% !",
		Color3.fromRGB(235, 45, 85),
		"🏭 USINE AFK COMPLÈTE",
		"Auto-Ramasseur + Auto-Roll 1.2s + Pluie Cristaux x2 À VIE !",
		{
			{ Icon = PRODUCT_ICONS.AutoCollectorPass, Label = "AUTO-AIMANT", Color = Color3.fromRGB(0, 210, 255) },
			{ Icon = PRODUCT_ICONS.FastAutoRoll, Label = "AUTO-ROLL", Color = Color3.fromRGB(0, 245, 160) },
			{ Icon = PRODUCT_ICONS.CrystalIntensityPass, Label = "CRISTAUX X2", Color = Color3.fromRGB(255, 165, 30) },
		}
	)

	local afkTrialBtn = createGlossyRobuxButton(afkCard, UDim2.new(0, 132, 0, 34), UDim2.new(1, -144, 0, 74), "🎁 ESSAI GRATUIT (5 MIN)", "Gold")
	afkTrialBtn.Name = "AFKTrialButton"
	do
		local trialPending = false
		afkTrialBtn.MouseButton1Click:Connect(function()
			if trialPending or not afkTrialBtn.Active then
				return
			end
			local startTrialRemote = remotes.StartInGameTrial
			if not startTrialRemote then
				return
			end
			trialPending = true
			CosmicSoundService.PlayUIClick()
			local ok, res = pcall(function()
				return startTrialRemote:InvokeServer()
			end)
			trialPending = false
			if ok and typeof(res) == "table" then
				if res.Success then
					showDrawerToast(res.Message or "🎁 Essai Gratuit (5 MIN) activé !", Color3.fromRGB(0, 255, 180))
				else
					showDrawerToast(res.Error or "Essai indisponible.", Color3.fromRGB(255, 160, 80))
				end
			else
				showDrawerToast("Erreur réseau lors de l'activation de l'essai.", Color3.fromRGB(255, 95, 95))
			end
			refreshUI()
		end)
	end

	-- 2. Starter Pack -80% OFF!! (Style Starter Pack se9k)
	local _, _, starterBuyBtn = buildFullHeroBundle(
		2,
		"StarterPackVoid",
		122,
		Color3.fromRGB(255, 115, 235),
		Color3.fromRGB(215, 55, 225),
		Color3.fromRGB(130, 35, 205),
		"-80% OFF!!",
		Color3.fromRGB(255, 215, 0),
		"OFFRE UNIQUE !",
		Color3.fromRGB(255, 65, 95),
		"🎁 STARTER PACK",
		"Mythique Rang S + 50 💎 Cristaux + Baie #1 ★Or + Trail (+50% Vitesse) !",
		{
			{ Icon = PRODUCT_ICONS.StarterPackVoid, Label = "MYTHIQUE S", Color = Color3.fromRGB(210, 65, 255) },
			{ Icon = PRODUCT_ICONS.CrystalIntensityPass, Label = "50 💎", Color = Color3.fromRGB(0, 220, 255) },
			{ Icon = PRODUCT_ICONS.UpgradeBaySlotGold, Label = "BAIE ★1.5", Color = Color3.fromRGB(255, 195, 20) },
			{ Icon = PRODUCT_ICONS.TrailTachyon, Label = "+50% SPD", Color = Color3.fromRGB(0, 255, 175) },
		}
	)

	-- 3. Server Super Luck 1x > 2x (Style Server Luck se9k)
	do
		local totemProd = MonetizationConfig.GetProduct("ServerSuperLuckTotem")
		local wrap = Instance.new("Frame")
		wrap.Name = "Hero_ServerSuperLuck"
		wrap.LayoutOrder = 3
		wrap.Size = UDim2.new(1, 0, 0, 108)
		wrap.BackgroundTransparency = 1
		wrap.Parent = featPage

		local card = createComicCandyBanner(
			wrap,
			UDim2.new(1, 0, 1, 0),
			UDim2.new(0, 0, 0, 0),
			Color3.fromRGB(180, 255, 75),
			Color3.fromRGB(75, 225, 85),
			Color3.fromRGB(20, 165, 75),
			14
		)

		local ico = Instance.new("ImageLabel")
		ico.Size = UDim2.new(0, 82, 0, 82)
		ico.Position = UDim2.new(0, 16, 0.5, -41)
		ico.Rotation = -8
		ico.BackgroundTransparency = 1
		ico.ScaleType = Enum.ScaleType.Fit
		ico.Image = PRODUCT_ICONS.ServerSuperLuckTotem
		ico.Active = false
		ico.ZIndex = 4
		ico.Parent = card

		local tLbl = Instance.new("TextLabel")
		tLbl.Size = UDim2.new(1, -260, 0, 28)
		tLbl.Position = UDim2.new(0, 112, 0, 10)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.Bangers
		tLbl.Text = "🍀 SERVER SUPER LUCK"
		tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		tLbl.TextSize = 24
		tLbl.TextXAlignment = Enum.TextXAlignment.Left
		tLbl.Active = false
		tLbl.ZIndex = 5
		tLbl.Parent = card
		addComicTextStroke(tLbl, 2.2)

		local multLbl = Instance.new("TextLabel")
		multLbl.Size = UDim2.new(1, -260, 0, 34)
		multLbl.Position = UDim2.new(0, 112, 0, 36)
		multLbl.BackgroundTransparency = 1
		multLbl.Font = Enum.Font.Bangers
		multLbl.Text = "1x  ➔  2x LUCK & CRISTAUX"
		multLbl.TextColor3 = Color3.fromRGB(255, 235, 65)
		multLbl.TextSize = 28
		multLbl.TextXAlignment = Enum.TextXAlignment.Left
		multLbl.Active = false
		multLbl.ZIndex = 5
		multLbl.Parent = card
		addComicTextStroke(multLbl, 2.4)

		local durLbl = Instance.new("TextLabel")
		durLbl.Size = UDim2.new(1, -260, 0, 22)
		durLbl.Position = UDim2.new(0, 112, 0, 72)
		durLbl.BackgroundTransparency = 1
		durLbl.Font = Enum.Font.FredokaOne
		durLbl.Text = "+10 Minutes pour TOUT le Serveur (+ Annonce Globale) !"
		durLbl.TextColor3 = Color3.fromRGB(245, 255, 240)
		durLbl.TextSize = 15
		durLbl.TextXAlignment = Enum.TextXAlignment.Left
		durLbl.Active = false
		durLbl.ZIndex = 5
		durLbl.Parent = card
		addComicTextStroke(durLbl, 1.6)

		local buyBtn = createGlossyRobuxButton(card, UDim2.new(0, 132, 0, 54), UDim2.new(1, -144, 0.5, -27), string.format("R$ %d", getDisplayRobuxPrice("ServerSuperLuckTotem", 149)), "Buy")
		if totemProd then
			bindPurchaseClick(buyBtn, "ServerSuperLuckTotem", totemProd)
			bindDynamicRobuxText(buyBtn, "ServerSuperLuckTotem")
			table.insert(shopCardList, { Key = "ServerSuperLuckTotem", Btn = buyBtn, Desc = durLbl, DefaultDesc = "+10 Minutes pour TOUT le Serveur (+ Annonce Globale) !", Prod = totemProd })
		end
	end

	-- 4. Pack Rotation 48h : Éclipse
	local limitedTitle, _, _ = buildFullHeroBundle(
		4,
		"LimitedEclipsePack",
		116,
		Color3.fromRGB(255, 175, 55),
		Color3.fromRGB(215, 50, 115),
		Color3.fromRGB(105, 30, 175),
		"⏳ ÉDITION 48H",
		Color3.fromRGB(255, 90, 200),
		"LIMITED TIME DEAL",
		Color3.fromRGB(255, 60, 60),
		"⏳ ROTATION 48H : ÉCLIPSE [48:00:00]",
		"1 Rare/Mythique MUTÉ GARANTI (Glitch / Inked / Antimatière) + 60 💎 !",
		{
			{ Icon = PRODUCT_ICONS.LimitedEclipsePack, Label = "MUTÉ GARANTI", Color = Color3.fromRGB(235, 80, 255) },
			{ Icon = PRODUCT_ICONS.RerollRankSZ, Label = "RANG S / Z", Color = Color3.fromRGB(255, 200, 30) },
			{ Icon = PRODUCT_ICONS.FinishCrystalGauge, Label = "+60 💎", Color = Color3.fromRGB(0, 225, 255) },
		}
	)

	-- 5. Forever Pack Cosmique
	local foreverWrap = Instance.new("Frame")
	foreverWrap.LayoutOrder = 5
	foreverWrap.Size = UDim2.new(1, 0, 0, 140)
	foreverWrap.BackgroundTransparency = 1
	foreverWrap.Parent = featPage

	local foreverBox = createComicCandyBanner(
		foreverWrap,
		UDim2.new(1, 0, 1, 0),
		UDim2.new(0, 0, 0, 0),
		Color3.fromRGB(68, 45, 145),
		Color3.fromRGB(40, 26, 95),
		Color3.fromRGB(24, 16, 60),
		12
	)
	foreverBox.Name = "ForeverPackBox"

	local foreverHeader = Instance.new("TextLabel")
	foreverHeader.Size = UDim2.new(1, -24, 0, 26)
	foreverHeader.Position = UDim2.new(0, 12, 0, 6)
	foreverHeader.BackgroundTransparency = 1
	foreverHeader.Font = Enum.Font.Bangers
	foreverHeader.Text = "♾️ FOREVER PACK COSMIQUE • ENCHAÎNEZ LES CADEAUX GRATUITS ! (PALIER #1)"
	foreverHeader.TextColor3 = Color3.fromRGB(110, 248, 255)
	foreverHeader.TextSize = 20
	foreverHeader.TextXAlignment = Enum.TextXAlignment.Left
	foreverHeader.Active = false
	foreverHeader.ZIndex = 5
	foreverHeader.Parent = foreverBox
	addComicTextStroke(foreverHeader, 2.0)

	local foreverRow = Instance.new("Frame")
	foreverRow.Size = UDim2.new(1, -16, 0, 96)
	foreverRow.Position = UDim2.new(0, 8, 0, 36)
	foreverRow.BackgroundTransparency = 1
	foreverRow.ZIndex = 5
	foreverRow.Parent = foreverBox

	local foreverListLayout = Instance.new("UIListLayout")
	foreverListLayout.FillDirection = Enum.FillDirection.Horizontal
	foreverListLayout.Padding = UDim.new(0.01, 0)
	foreverListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	foreverListLayout.Parent = foreverRow

	local foreverCards = {} :: { { Card: Frame, Grad: UIGradient, StepLbl: TextLabel, RewardLbl: TextLabel, ActionBtn: TextButton, Stroke: UIStroke? } }
	for i = 1, 5 do
		local fCard = Instance.new("Frame")
		fCard.LayoutOrder = i
		fCard.Size = UDim2.new(0.192, 0, 1, 0)
		fCard.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		fCard.ZIndex = 5
		fCard.Parent = foreverRow
		applyComicStyle(fCard, 9, (i == 1) and 3 or 2)

		local fGrad = Instance.new("UIGradient")
		fGrad.Rotation = 90
		fGrad.Color = ColorSequence.new(Color3.fromRGB(65, 195, 245), Color3.fromRGB(35, 95, 185))
		fGrad.Parent = fCard

		local fStep = Instance.new("TextLabel")
		fStep.Size = UDim2.new(1, -8, 0, 18)
		fStep.Position = UDim2.new(0, 4, 0, 4)
		fStep.BackgroundTransparency = 1
		fStep.Font = Enum.Font.Bangers
		fStep.Text = "#" .. i
		fStep.TextColor3 = Color3.fromRGB(255, 255, 255)
		fStep.TextSize = 15
		fStep.ZIndex = 6
		fStep.Parent = fCard
		addComicTextStroke(fStep, 1.6)

		local fRew = Instance.new("TextLabel")
		fRew.Size = UDim2.new(1, -8, 0, 36)
		fRew.Position = UDim2.new(0, 4, 0, 22)
		fRew.BackgroundTransparency = 1
		fRew.Font = Enum.Font.FredokaOne
		fRew.Text = "+12 💎 Cristaux"
		fRew.TextColor3 = Color3.fromRGB(255, 255, 255)
		fRew.TextSize = 14
		fRew.TextWrapped = true
		fRew.ZIndex = 6
		fRew.Parent = fCard
		addComicTextStroke(fRew, 1.5)

		local fBtn = createGlossyRobuxButton(
			fCard,
			UDim2.new(1, -12, 0, 28),
			UDim2.new(0, 6, 1, -33),
			(i == 1) and "🎁 GRATUIT !" or "🔒 BIENTÔT",
			(i == 1) and "Buy" or "Slate"
		)
		fBtn.TextSize = 15
		fBtn.Active = (i == 1)
		fBtn.AutoButtonColor = (i == 1)

		if i == 1 then
			local isForeverBusy = false
			fBtn.MouseButton1Click:Connect(function()
				if isForeverBusy then return end
				isForeverBusy = true
				CosmicSoundService.PlayUIClick()
				local okCall, res = pcall(function()
					return remotes.ClaimForeverPack:InvokeServer()
				end)
				isForeverBusy = false
				if okCall and res and res.Success then
					CosmicSoundService.PlayPurchaseSuccess()
					showDrawerToast(res.Message or "♾️ Palier Forever Pack récupéré !", Color3.fromRGB(0, 255, 170))
					refreshUI()
				elseif okCall and res and res.Prompted then
					showDrawerToast(res.Message or "🛒 Fenêtre d'achat Roblox ouverte...", Color3.fromRGB(0, 210, 255))
				elseif okCall and res and res.Error then
					CosmicSoundService.PlayPurchaseFailed()
					showDrawerToast("⚠️ " .. res.Error, Color3.fromRGB(255, 120, 80))
				end
			end)
		end

		table.insert(foreverCards, {
			Card = fCard,
			Grad = fGrad,
			StepLbl = fStep,
			RewardLbl = fRew,
			ActionBtn = fBtn,
			Stroke = fCard:FindFirstChildOfClass("UIStroke"),
		})
	end

	-- =========================================================================
	-- SOUS-ONGLET 2 : 👑 PASSES VIP (Grille 2 colonnes Candy-Gradient uniques)
	-- =========================================================================
	local passesPage = subTabPages.Passes
	local passesGrid = Instance.new("UIGridLayout")
	passesGrid.CellSize = UDim2.new(0.488, 0, 0, 134)
	passesGrid.CellPadding = UDim2.new(0.02, 0, 0, 12)
	passesGrid.SortOrder = Enum.SortOrder.LayoutOrder
	passesGrid.Parent = passesPage

	local passConfigs = {
		{ "SuperLuckPass", Color3.fromRGB(70, 240, 125), Color3.fromRGB(30, 185, 95), Color3.fromRGB(18, 125, 75), "🍀 WHALE LUCK", Color3.fromRGB(255, 200, 20), "SUPER LUCK 2X", "x2 Mutations Rares\nPureté 85%+ Garantie !" },
		{ "OmegaBays", Color3.fromRGB(255, 225, 75), Color3.fromRGB(240, 155, 30), Color3.fromRGB(175, 85, 15), "👑 VIP OMÉGA", Color3.fromRGB(255, 85, 180), "VIP & +2 BAIES", "Débloque Baies 7 & 8\n+25% Cash & Tag [👑 VIP] !" },
		{ "MultiOpen10x", Color3.fromRGB(255, 145, 55), Color3.fromRGB(235, 55, 85), Color3.fromRGB(165, 25, 95), "🔥 10X ROLL", Color3.fromRGB(255, 210, 0), "OUVERTURE 10X", "Ouvre 10 Coffres d'un clic\nExplosion de Pity !" },
		{ "FastAutoRoll", Color3.fromRGB(80, 245, 255), Color3.fromRGB(35, 155, 250), Color3.fromRGB(30, 85, 205), "⚡ AUTO-FARM", Color3.fromRGB(0, 220, 130), "TURBO & AUTO-ROLL", "Ouverture 3x plus rapide\nAuto-Roll 100% AFK !" },
		{ "CrystalIntensityPass", Color3.fromRGB(255, 215, 60), Color3.fromRGB(250, 120, 35), Color3.fromRGB(195, 55, 55), "☄️ x2 CRISTAUX", Color3.fromRGB(255, 130, 20), "CRISTAUX X2", "x2 Pluie & x2 Ramassage\n+5% Noyaux Prismatiques !" },
		{ "AutoCollectorPass", Color3.fromRGB(95, 220, 255), Color3.fromRGB(55, 130, 245), Color3.fromRGB(45, 65, 185), "🤖 BEST-SELLER", Color3.fromRGB(0, 200, 255), "DRONE AIMANT", "Drone 3D qui aspire\ntous les Cristaux de l'île !" },
		{ "MultiOpen5x", Color3.fromRGB(80, 245, 195), Color3.fromRGB(30, 185, 150), Color3.fromRGB(20, 120, 115), "📦 5X ROLL", Color3.fromRGB(255, 180, 0), "OUVERTURE 5X", "Ouvre 5 Coffres d'un coup\nen un seul clic !" },
		{ "ExtraSlots100", Color3.fromRGB(195, 130, 255), Color3.fromRGB(135, 65, 235), Color3.fromRGB(85, 35, 175), "🎒 +150 SLOTS", Color3.fromRGB(160, 110, 255), "+150 STOCK VAULT", "+150 Places d'inventaire\nZéro blocage Auto-Roll !" },
		{ "AuraEventHorizon", Color3.fromRGB(255, 95, 215), Color3.fromRGB(185, 45, 225), Color3.fromRGB(115, 25, 165), "✨ AURA COSMIQUE", Color3.fromRGB(255, 80, 200), "AURA HORIZON", "Anneau 3D Événement\n& +1 💎 par ramassage !" },
		{ "TrailTachyon", Color3.fromRGB(65, 235, 255), Color3.fromRGB(25, 175, 235), Color3.fromRGB(20, 105, 195), "💨 +50% VITESSE", Color3.fromRGB(0, 215, 255), "TRAIL TACHYON", "Traînée Lumière Néon\n+50% Vitesse de course !" },
	}
	for idx, cfg in ipairs(passConfigs) do
		buildCandyGridCard(passesPage, idx, cfg[1], cfg[2], cfg[3], cfg[4], cfg[5], cfg[6], cfg[7], cfg[8], 134)
	end

	-- =========================================================================
	-- SOUS-ONGLET 3 : ⚡ BOOSTS & TIRAGES (Bannière Apex + Grille 2 colonnes)
	-- =========================================================================
	local boostsPage = subTabPages.Boosts
	local boostsList = Instance.new("UIListLayout")
	boostsList.Padding = UDim.new(0, 12)
	boostsList.SortOrder = Enum.SortOrder.LayoutOrder
	boostsList.Parent = boostsPage

	-- Top Bannière Jackpot Capsule Apex
	do
		local apexProd = MonetizationConfig.GetProduct("SummonApexDirect")
		local wrap = Instance.new("Frame")
		wrap.LayoutOrder = 1
		wrap.Size = UDim2.new(1, 0, 0, 114)
		wrap.BackgroundTransparency = 1
		wrap.Parent = boostsPage

		local card = createComicCandyBanner(
			wrap,
			UDim2.new(1, 0, 1, 0),
			UDim2.new(0, 0, 0, 0),
			Color3.fromRGB(255, 75, 115),
			Color3.fromRGB(210, 40, 175),
			Color3.fromRGB(120, 25, 165),
			14
		)
		createComicSticker(card, "🌌 15% APEX !", UDim2.new(0, 10, 0, -5), Vector2.new(0, 0), Color3.fromRGB(255, 200, 20), Color3.fromRGB(255, 255, 255), -4)

		local ico = Instance.new("ImageLabel")
		ico.Size = UDim2.new(0, 82, 0, 82)
		ico.Position = UDim2.new(0, 16, 0.5, -36)
		ico.Rotation = -6
		ico.BackgroundTransparency = 1
		ico.ScaleType = Enum.ScaleType.Fit
		ico.Image = PRODUCT_ICONS.SummonApexDirect
		ico.Active = false
		ico.ZIndex = 4
		ico.Parent = card

		local tLbl = Instance.new("TextLabel")
		tLbl.Size = UDim2.new(1, -260, 0, 30)
		tLbl.Position = UDim2.new(0, 112, 0, 16)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.Bangers
		tLbl.Text = "🌌 CAPSULE FAILLE APEX"
		tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		tLbl.TextSize = 26
		tLbl.TextXAlignment = Enum.TextXAlignment.Left
		tLbl.Active = false
		tLbl.ZIndex = 5
		tLbl.Parent = card
		addComicTextStroke(tLbl, 2.3)

		local sLbl = Instance.new("TextLabel")
		sLbl.Size = UDim2.new(1, -260, 0, 48)
		sLbl.Position = UDim2.new(0, 112, 0, 48)
		sLbl.BackgroundTransparency = 1
		sLbl.Font = Enum.Font.FredokaOne
		sLbl.Text = "85% MYTHIQUE OU 15% ANOMALIE APEX (RANG S/Z GARANTI) !"
		sLbl.TextColor3 = Color3.fromRGB(255, 245, 210)
		sLbl.TextSize = 15
		sLbl.TextWrapped = true
		sLbl.TextXAlignment = Enum.TextXAlignment.Left
		sLbl.Active = false
		sLbl.ZIndex = 5
		sLbl.Parent = card
		addComicTextStroke(sLbl, 1.6)

		local buyBtn = createGlossyRobuxButton(card, UDim2.new(0, 132, 0, 54), UDim2.new(1, -144, 0.5, -27), string.format("R$ %d", getDisplayRobuxPrice("SummonApexDirect", 249)), "Buy")
		if apexProd then
			bindPurchaseClick(buyBtn, "SummonApexDirect", apexProd)
			bindDynamicRobuxText(buyBtn, "SummonApexDirect")
			if apexProd.OddsDisclosure then
				sLbl.Text = sLbl.Text .. "\n📊 " .. apexProd.OddsDisclosure
			end
			table.insert(shopCardList, { Key = "SummonApexDirect", Btn = buyBtn, Desc = sLbl, Prod = apexProd })
		end
	end

	local boostsGridWrap = Instance.new("Frame")
	boostsGridWrap.LayoutOrder = 2
	boostsGridWrap.Size = UDim2.new(1, 0, 0, 0)
	boostsGridWrap.AutomaticSize = Enum.AutomaticSize.Y
	boostsGridWrap.BackgroundTransparency = 1
	boostsGridWrap.Parent = boostsPage

	local boostsGrid = Instance.new("UIGridLayout")
	boostsGrid.CellSize = UDim2.new(0.488, 0, 0, 126)
	boostsGrid.CellPadding = UDim2.new(0.02, 0, 0, 12)
	boostsGrid.SortOrder = Enum.SortOrder.LayoutOrder
	boostsGrid.Parent = boostsGridWrap

	local boostConfigs = {
		{ "InstantAntimatter", Color3.fromRGB(220, 85, 255), Color3.fromRGB(155, 45, 225), Color3.fromRGB(95, 25, 165), "✨ MUTATION MAX", Color3.fromRGB(215, 65, 255), "ANTIMATIÈRE X2.50", "x2.50 GPM direct\nsans sacrifier de doublons !" },
		{ "ServerSuperLuckTotem", Color3.fromRGB(175, 255, 75), Color3.fromRGB(70, 220, 85), Color3.fromRGB(20, 160, 75), "🗿 SERVEUR X2", Color3.fromRGB(255, 200, 30), "TOTEM SERVEUR X2", "1x > 2x Luck & 💎\n(10 min Tout le Serveur) !" },
		{ "ForceAnomaly", Color3.fromRGB(255, 90, 125), Color3.fromRGB(220, 45, 85), Color3.fromRGB(155, 20, 60), "💥 PITY MAX", Color3.fromRGB(255, 70, 100), "PITY MYTHIQUE MAX", "250/250 : Prochain pack\n= Mythique Garanti !" },
		{ "UpgradeBaySlotGold", Color3.fromRGB(255, 220, 65), Color3.fromRGB(240, 150, 25), Color3.fromRGB(185, 90, 15), "⬆️ ★OR x1.5/x2", Color3.fromRGB(255, 185, 0), "SURCHARGE BAIE ★OR", "Slot x1.5 GPM puis\nQuantum x2.0 GPM !" },
		{ "UnlockNextBay", Color3.fromRGB(70, 245, 195), Color3.fromRGB(25, 185, 145), Color3.fromRGB(15, 125, 105), "🔓 +1 BAIE", Color3.fromRGB(0, 225, 160), "+1 BAIE IMMÉDIATE", "Débloque un slot actif\nsans attendre la Dimension !" },
		{ "RerollRankSZ", Color3.fromRGB(255, 195, 65), Color3.fromRGB(190, 75, 235), Color3.fromRGB(115, 35, 175), "🎲 RANG S/Z", Color3.fromRGB(255, 215, 0), "RANG S / Z GARANTI", "Pureté 105%–125%\n+ Halo Doré & Trait !" },
		{ "CelestialGuaranteedRoll", Color3.fromRGB(125, 115, 255), Color3.fromRGB(60, 155, 245), Color3.fromRGB(35, 85, 195), "🌌 0% COMMUNS", Color3.fromRGB(150, 80, 255), "TIRAGE CÉLESTE", "Rare, Mythique ou Apex\nen Rang S/Z garanti !" },
		{ "CrystalStormBoost", Color3.fromRGB(255, 190, 55), Color3.fromRGB(245, 115, 35), Color3.fromRGB(195, 55, 25), "☄️ TEMPÊTE 3D", Color3.fromRGB(255, 145, 20), "PLUIE DE CRISTAUX", "14 Cristaux Dorés\n+ Intensité x2 (5 min) !" },
		{ "SkipPity10", Color3.fromRGB(95, 225, 255), Color3.fromRGB(45, 150, 235), Color3.fromRGB(25, 95, 185), "⏩ +25 PITY", Color3.fromRGB(0, 205, 255), "+25 TIRAGES PITY", "Avance vos compteurs\nPity Rare & Mythique !" },
		{ "FinishCrystalGauge", Color3.fromRGB(75, 245, 245), Color3.fromRGB(25, 185, 225), Color3.fromRGB(20, 120, 175), "💎 +3 PACKS", Color3.fromRGB(0, 230, 255), "+30 CRISTAUX 💎", "+30 Cristaux immédiats\n(3 Packs prêts à ouvrir) !" },
	}
	for idx, cfg in ipairs(boostConfigs) do
		buildCandyGridCard(boostsGridWrap, idx, cfg[1], cfg[2], cfg[3], cfg[4], cfg[5], cfg[6], cfg[7], cfg[8], 126)
	end

	-- Carte utilitaire TP Chambre AFK dans Boosts
	do
		local tpWrap = Instance.new("Frame")
		tpWrap.LayoutOrder = 99
		tpWrap.Size = UDim2.new(1, 0, 0, 126)
		tpWrap.BackgroundTransparency = 1
		tpWrap.Parent = boostsGridWrap

		local tpCard = createComicCandyBanner(
			tpWrap,
			UDim2.new(1, 0, 1, 0),
			UDim2.new(0, 0, 0, 0),
			Color3.fromRGB(70, 175, 245),
			Color3.fromRGB(40, 105, 205),
			Color3.fromRGB(25, 65, 150),
			12
		)
		local tpIco = Instance.new("ImageLabel")
		tpIco.Size = UDim2.new(0, 74, 0, 74)
		tpIco.Position = UDim2.new(0, 12, 0.5, -34)
		tpIco.Rotation = -6
		tpIco.BackgroundTransparency = 1
		tpIco.ScaleType = Enum.ScaleType.Fit
		tpIco.Image = "rbxassetid://70504244983872"
		tpIco.Active = false
		tpIco.ZIndex = 4
		tpIco.Parent = tpCard

		local tpTitle = Instance.new("TextLabel")
		tpTitle.Size = UDim2.new(1, -108, 0, 28)
		tpTitle.Position = UDim2.new(0, 96, 0, 10)
		tpTitle.BackgroundTransparency = 1
		tpTitle.Font = Enum.Font.Bangers
		tpTitle.Text = "🏛️ CHAMBRE AFK STELLAIRE"
		tpTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
		tpTitle.TextSize = 21
		tpTitle.TextXAlignment = Enum.TextXAlignment.Left
		tpTitle.Active = false
		tpTitle.ZIndex = 5
		tpTitle.Parent = tpCard
		addComicTextStroke(tpTitle, 2.0)
		CosmicUIJuice.ApplyResponsiveText(tpTitle, 13, 21)

		local tpDesc = Instance.new("TextLabel")
		tpDesc.Size = UDim2.new(1, -108, 0, 38)
		tpDesc.Position = UDim2.new(0, 96, 0, 38)
		tpDesc.BackgroundTransparency = 1
		tpDesc.Font = Enum.Font.FredokaOne
		tpDesc.Text = "Téléportation vers la Chambre AFK pour farmer des Cristaux !"
		tpDesc.TextColor3 = Color3.fromRGB(235, 245, 255)
		tpDesc.TextSize = 14
		tpDesc.TextWrapped = true
		tpDesc.TextXAlignment = Enum.TextXAlignment.Left
		tpDesc.Active = false
		tpDesc.ZIndex = 5
		tpDesc.Parent = tpCard
		addComicTextStroke(tpDesc, 1.5)
		CosmicUIJuice.ApplyResponsiveText(tpDesc, 10, 14)

		local tpBtn = createGlossyRobuxButton(tpCard, UDim2.new(0, 118, 0, 40), UDim2.new(1, -128, 1, -48), "TÉLÉPORTER", "Cyan")
		CosmicUIJuice.ApplyResponsiveText(tpBtn, 11, 18)
		tpBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			if ctx.SetDrawerOpen then ctx.SetDrawerOpen(false) end
			local res = remotes.TeleportZone:InvokeServer("Plaza")
			if res and res.Success then
				showDrawerToast(res.Message or "🏛️ Téléporté à la Chambre AFK !", Color3.fromRGB(0, 240, 255))
			end
		end)
	end

	-- =========================================================================
	-- SOUS-ONGLET 4 : 🎟️ PASSE STELLAIRE (Sunburst Hero + Dual-Track Comic)
	-- =========================================================================
	local bpPage = subTabPages.BattlePass
	local bpList = Instance.new("UIListLayout")
	bpList.Padding = UDim.new(0, 10)
	bpList.SortOrder = Enum.SortOrder.LayoutOrder
	bpList.Parent = bpPage

	local bpHeroWrap = Instance.new("Frame")
	bpHeroWrap.LayoutOrder = 1
	bpHeroWrap.Size = UDim2.new(1, 0, 0, 104)
	bpHeroWrap.BackgroundTransparency = 1
	bpHeroWrap.Parent = bpPage

	local bpHero = createComicCandyBanner(
		bpHeroWrap,
		UDim2.new(1, 0, 1, 0),
		UDim2.new(0, 0, 0, 0),
		Color3.fromRGB(135, 45, 225),
		Color3.fromRGB(225, 65, 165),
		Color3.fromRGB(255, 185, 45),
		14
	)

	local bpMedallion = Instance.new("ImageLabel")
	bpMedallion.Size = UDim2.new(0, 64, 0, 64)
	bpMedallion.Position = UDim2.new(0, 12, 0.5, -32)
	bpMedallion.Rotation = -6
	bpMedallion.BackgroundTransparency = 1
	bpMedallion.ScaleType = Enum.ScaleType.Fit
	bpMedallion.Image = PRODUCT_ICONS.OmegaBays
	bpMedallion.Active = false
	bpMedallion.ZIndex = 4
	bpMedallion.Parent = bpHero

	local bpHeader = Instance.new("TextLabel")
	bpHeader.Size = UDim2.new(0.52, -86, 0, 30)
	bpHeader.Position = UDim2.new(0, 86, 0, 12)
	bpHeader.BackgroundTransparency = 1
	bpHeader.Font = Enum.Font.Bangers
	bpHeader.Text = "👑 PASSE STELLAIRE : SAISON 1 • PALIER 0/30"
	bpHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
	bpHeader.TextSize = 23
	bpHeader.TextScaled = true
	bpHeader.TextXAlignment = Enum.TextXAlignment.Left
	bpHeader.TextTruncate = Enum.TextTruncate.AtEnd
	bpHeader.Active = false
	bpHeader.ZIndex = 5
	bpHeader.Parent = bpHero
	addComicTextStroke(bpHeader, 2.2)
	local bpHeaderConstraint = Instance.new("UITextSizeConstraint")
	bpHeaderConstraint.MaxTextSize = 23
	bpHeaderConstraint.MinTextSize = 12
	bpHeaderConstraint.Parent = bpHeader

	-- Barre XP néon épaisse (proportionnelle)
	local xpBarBg = Instance.new("Frame")
	xpBarBg.Size = UDim2.new(0.52, -86, 0, 26)
	xpBarBg.Position = UDim2.new(0, 86, 0, 56)
	xpBarBg.BackgroundColor3 = Color3.fromRGB(16, 12, 34)
	xpBarBg.ZIndex = 5
	xpBarBg.Parent = bpHero
	applyComicStyle(xpBarBg, 8, 2.5)

	local xpBarFill = Instance.new("Frame")
	xpBarFill.Size = UDim2.new(0, 0, 1, 0)
	xpBarFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	xpBarFill.ZIndex = 6
	xpBarFill.Parent = xpBarBg
	Instance.new("UICorner", xpBarFill).CornerRadius = UDim.new(0, 6)
	local xpFillGrad = Instance.new("UIGradient")
	xpFillGrad.Color = BUTTON_PALETTES.Cyan
	xpFillGrad.Parent = xpBarFill

	local xpBarLbl = Instance.new("TextLabel")
	xpBarLbl.Size = UDim2.new(1, 0, 1, 0)
	xpBarLbl.BackgroundTransparency = 1
	xpBarLbl.Font = Enum.Font.Bangers
	xpBarLbl.Text = "0 / 3,000 XP"
	xpBarLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	xpBarLbl.TextSize = 16
	xpBarLbl.ZIndex = 7
	xpBarLbl.Parent = xpBarBg
	addComicTextStroke(xpBarLbl, 1.8)

	local bpPremBtn = createGlossyRobuxButton(bpHero, UDim2.new(0.275, 0, 0, 42), UDim2.new(0.535, 0, 0, 8), string.format("👑 PREMIUM • R$ %d", getDisplayRobuxPrice("BattlePassPremium", 399)), "Gold")
	bpPremBtn.TextSize = 18
	bpPremBtn.TextScaled = true
	local bpPremConstraint = Instance.new("UITextSizeConstraint")
	bpPremConstraint.MaxTextSize = 18
	bpPremConstraint.MinTextSize = 11
	bpPremConstraint.Parent = bpPremBtn
	bpPremBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local res = remotes.PromptMonetization:InvokeServer("BattlePassPremium")
		if res and res.Success then
			if res.Granted then
				CosmicSoundService.PlayPurchaseSuccess()
				showDrawerToast(res.Message or "👑 Passe Premium débloqué !", Color3.fromRGB(255, 215, 0))
				refreshUI()
			else
				showDrawerToast(res.Message or "🛒 Fenêtre d'achat Roblox ouverte...", Color3.fromRGB(0, 210, 255))
			end
		elseif res and res.Error then
			CosmicSoundService.PlayPurchaseFailed()
			showDrawerToast("⚠️ " .. res.Error, Color3.fromRGB(255, 110, 90))
		end
	end)

	local bpSkipBtn = createGlossyRobuxButton(bpHero, UDim2.new(0.165, 0, 0, 42), UDim2.new(0.82, 0, 0, 8), string.format("⏭️ +1 • R$ %d", getDisplayRobuxPrice("SkipBattlePassTier", 29)), "Cyan")
	bpSkipBtn.TextSize = 16
	bpSkipBtn.TextScaled = true
	local bpSkipConstraint = Instance.new("UITextSizeConstraint")
	bpSkipConstraint.MaxTextSize = 16
	bpSkipConstraint.MinTextSize = 10
	bpSkipConstraint.Parent = bpSkipBtn
	bpSkipBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local res = remotes.PromptMonetization:InvokeServer("SkipBattlePassTier")
		if res and res.Success then
			if res.Granted then
				CosmicSoundService.PlayPurchaseSuccess()
				showDrawerToast(res.Message or "⏭️ +1 Palier débloqué !", Color3.fromRGB(0, 240, 255))
				refreshUI()
			else
				showDrawerToast(res.Message or "🛒 Fenêtre d'achat Roblox ouverte...", Color3.fromRGB(0, 210, 255))
			end
		elseif res and res.Error then
			CosmicSoundService.PlayPurchaseFailed()
			showDrawerToast("⚠️ " .. res.Error, Color3.fromRGB(255, 110, 90))
		end
	end)

	local bpClaimAllBtn = createGlossyRobuxButton(bpHero, UDim2.new(0.45, 0, 0, 40), UDim2.new(0.535, 0, 0, 56), "🎁 TOUT RÉCUPÉRER", "Buy")
	bpClaimAllBtn.TextSize = 17
	bpClaimAllBtn.TextScaled = true
	local bpClaimAllConstraint = Instance.new("UITextSizeConstraint")
	bpClaimAllConstraint.MaxTextSize = 17
	bpClaimAllConstraint.MinTextSize = 11
	bpClaimAllConstraint.Parent = bpClaimAllBtn
	bpClaimAllBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local res = remotes.ClaimBattlePassReward:InvokeServer("All")
		if res and res.Success then
			CosmicSoundService.PlayPurchaseSuccess()
			showDrawerToast(res.Message or "🎁 Récompenses du Passe récupérées !", Color3.fromRGB(0, 255, 170))
			refreshUI()
		elseif res and res.Error then
			CosmicSoundService.PlayPurchaseFailed()
			showDrawerToast("⚠️ " .. res.Error, Color3.fromRGB(255, 180, 70))
		end
	end)

	-- Piste horizontale 30 paliers (Gratuit Ciel-Cyan vs Premium Or-Soleil)
	local bpScroll = Instance.new("ScrollingFrame")
	bpScroll.Name = "BPScroll"
	bpScroll.LayoutOrder = 2
	bpScroll.Size = UDim2.new(1, 0, 0, 286)
	bpScroll.BackgroundTransparency = 1
	bpScroll.BorderSizePixel = 0
	bpScroll.ScrollingDirection = Enum.ScrollingDirection.X
	bpScroll.ScrollBarThickness = 6
	bpScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	bpScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	bpScroll.Parent = bpPage

	local bpTrackPad = Instance.new("UIPadding")
	bpTrackPad.PaddingLeft = UDim.new(0, 2)
	bpTrackPad.PaddingRight = UDim.new(0, 8)
	bpTrackPad.PaddingTop = UDim.new(0, 4)
	bpTrackPad.Parent = bpScroll

	local bpTrackLayout = Instance.new("UIListLayout")
	bpTrackLayout.FillDirection = Enum.FillDirection.Horizontal
	bpTrackLayout.Padding = UDim.new(0, 10)
	bpTrackLayout.SortOrder = Enum.SortOrder.LayoutOrder
	bpTrackLayout.Parent = bpScroll

	local bpTierCards = {}
	for _, tDef in ipairs(MonetizationConfig.GetBattlePassTiers()) do
		local tCol = Instance.new("Frame")
		tCol.LayoutOrder = tDef.Tier
		tCol.Size = UDim2.new(0, 172, 0, 268)
		tCol.BackgroundColor3 = Color3.fromRGB(22, 14, 42)
		tCol.Parent = bpScroll
		applyComicStyle(tCol, 10, 2.5)

		local tHdr = Instance.new("TextLabel")
		tHdr.Size = UDim2.new(1, -10, 0, 28)
		tHdr.Position = UDim2.new(0, 5, 0, 5)
		tHdr.BackgroundColor3 = Color3.fromRGB(50, 35, 85)
		tHdr.Font = Enum.Font.Bangers
		tHdr.Text = string.format("★ PALIER #%d • %d XP ★", tDef.Tier, tDef.XPRequired)
		tHdr.TextColor3 = Color3.fromRGB(255, 225, 95)
		tHdr.TextSize = 16
		tHdr.TextScaled = true
		tHdr.ZIndex = 4
		tHdr.Parent = tCol
		applyComicStyle(tHdr, 6, 1.8)
		addComicTextStroke(tHdr, 1.5)
		do
			local hTc = Instance.new("UITextSizeConstraint")
			hTc.MinTextSize = 11
			hTc.MaxTextSize = 16
			hTc.Parent = tHdr
		end

		-- Tuile GRATUIT (Ciel-Cyan)
		local freeTile = createComicCandyBanner(
			tCol,
			UDim2.new(1, -10, 0, 104),
			UDim2.new(0, 5, 0, 38),
			Color3.fromRGB(70, 215, 255),
			Color3.fromRGB(45, 165, 235),
			Color3.fromRGB(30, 115, 205),
			8
		)
		local freeIco = Instance.new("ImageLabel")
		freeIco.Size = UDim2.new(0, 34, 0, 34)
		freeIco.Position = UDim2.new(0.5, -17, 0, 4)
		freeIco.BackgroundTransparency = 1
		freeIco.ScaleType = Enum.ScaleType.Fit
		freeIco.Image = "rbxassetid://96685546699925"
		freeIco.Active = false
		freeIco.ZIndex = 4
		freeIco.Parent = freeTile

		local freeLbl = Instance.new("TextLabel")
		freeLbl.Size = UDim2.new(1, -8, 0, 30)
		freeLbl.Position = UDim2.new(0, 4, 0, 38)
		freeLbl.BackgroundTransparency = 1
		freeLbl.Font = Enum.Font.FredokaOne
		freeLbl.Text = tDef.FreeLabel
		freeLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		freeLbl.TextSize = 15
		freeLbl.TextWrapped = true
		freeLbl.TextScaled = true
		freeLbl.Active = false
		freeLbl.ZIndex = 5
		freeLbl.Parent = freeTile
		addComicTextStroke(freeLbl, 1.5)
		do
			local flTc = Instance.new("UITextSizeConstraint")
			flTc.MinTextSize = 11
			flTc.MaxTextSize = 15
			flTc.Parent = freeLbl
		end

		local freeBtn = createGlossyRobuxButton(freeTile, UDim2.new(1, -12, 0, 28), UDim2.new(0, 6, 1, -33), "🔒 BLOQUÉ", "Slate")
		freeBtn.TextSize = 15
		freeBtn.TextScaled = true
		do
			local fbTc = Instance.new("UITextSizeConstraint")
			fbTc.MinTextSize = 11
			fbTc.MaxTextSize = 16
			fbTc.Parent = freeBtn
		end
		freeBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			local res = remotes.ClaimBattlePassReward:InvokeServer(tDef.Tier, false)
			if res and res.Success then
				CosmicSoundService.PlayPurchaseSuccess()
				showDrawerToast(res.Message or "🎁 Récompense récupérée !", Color3.fromRGB(0, 255, 170))
				refreshUI()
			elseif res and res.Error then
				showDrawerToast("⚠️ " .. res.Error, Color3.fromRGB(255, 120, 80))
			end
		end)

		-- Tuile PREMIUM (Or-Soleil)
		local premTile = createComicCandyBanner(
			tCol,
			UDim2.new(1, -10, 0, 114),
			UDim2.new(0, 5, 0, 148),
			Color3.fromRGB(255, 225, 70),
			Color3.fromRGB(245, 175, 35),
			Color3.fromRGB(220, 120, 15),
			8
		)
		local premIco = Instance.new("ImageLabel")
		premIco.Size = UDim2.new(0, 38, 0, 38)
		premIco.Position = UDim2.new(0.5, -19, 0, 4)
		premIco.BackgroundTransparency = 1
		premIco.ScaleType = Enum.ScaleType.Fit
		premIco.Image = (tDef.PremiumType == "ApexPack" or tDef.PremiumType == "CosmeticAura") and PRODUCT_ICONS.OmegaBays or PRODUCT_ICONS.UpgradeBaySlotGold
		premIco.Active = false
		premIco.ZIndex = 4
		premIco.Parent = premTile

		local premLbl = Instance.new("TextLabel")
		premLbl.Size = UDim2.new(1, -8, 0, 34)
		premLbl.Position = UDim2.new(0, 4, 0, 42)
		premLbl.BackgroundTransparency = 1
		premLbl.Font = Enum.Font.FredokaOne
		premLbl.Text = tDef.PremiumLabel
		premLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		premLbl.TextSize = 15
		premLbl.TextWrapped = true
		premLbl.TextScaled = true
		premLbl.Active = false
		premLbl.ZIndex = 5
		premLbl.Parent = premTile
		addComicTextStroke(premLbl, 1.6)
		do
			local plTc = Instance.new("UITextSizeConstraint")
			plTc.MinTextSize = 11
			plTc.MaxTextSize = 15
			plTc.Parent = premLbl
		end

		local premBtn = createGlossyRobuxButton(premTile, UDim2.new(1, -12, 0, 30), UDim2.new(0, 6, 1, -35), "🔒 PREMIUM", "Slate")
		premBtn.TextSize = 15
		premBtn.TextScaled = true
		do
			local pbTc = Instance.new("UITextSizeConstraint")
			pbTc.MinTextSize = 11
			pbTc.MaxTextSize = 16
			pbTc.Parent = premBtn
		end
		premBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			local res = remotes.ClaimBattlePassReward:InvokeServer(tDef.Tier, true)
			if res and res.Success then
				CosmicSoundService.PlayPurchaseSuccess()
				showDrawerToast(res.Message or "👑 Récompense Premium récupérée !", Color3.fromRGB(255, 215, 0))
				refreshUI()
			elseif res and res.NeedsPass then
				local pRes = remotes.PromptMonetization:InvokeServer("BattlePassPremium")
				if pRes and pRes.Success then
					CosmicSoundService.PlayPurchaseSuccess()
					showDrawerToast(pRes.Message or "👑 Passe Premium débloqué !", Color3.fromRGB(255, 215, 0))
					refreshUI()
				end
			elseif res and res.Error then
				showDrawerToast("⚠️ " .. res.Error, Color3.fromRGB(255, 120, 80))
			end
		end)

		bpTierCards[tDef.Tier] = {
			Def = tDef,
			Hdr = tHdr,
			FreeBtn = freeBtn,
			PremBtn = premBtn,
		}
	end

	-- Câblage Ticker (compte à rebours Éclipse & Totem sur la description, jamais sur le bouton prix)
	ctx.ShopTickerRefs.LimitedTitle = limitedTitle
	ctx.ShopTickerRefs.SetTotemText = function(text: string?, isActive: boolean?)
		for _, entry in ipairs(shopCardList) do
			if entry.Key == "ServerSuperLuckTotem" and entry.Desc then
				if isActive and text then
					entry.Desc.Text = text
					entry.Desc.TextColor3 = Color3.fromRGB(255, 235, 90)
				elseif entry.DefaultDesc then
					entry.Desc.Text = entry.DefaultDesc
					entry.Desc.TextColor3 = Color3.fromRGB(255, 250, 235)
				end
			end
		end
	end

	local function refreshShopPageImpl()
		local currentData = ctx.GetCurrentData() or {}
		local passes = currentData.OwnedPasses or {}
		local xp = currentData.BattlePassXP or 0
		local maxBpXp = MonetizationConfig.GetBattlePassMaxXP()
		local curTier = MonetizationConfig.GetBattlePassTierFromXP(xp)
		bpHeader.Text = string.format("👑 PASSE STELLAIRE : SAISON 1 • PALIER %d/30", curTier)
		xpBarFill.Size = UDim2.new(math.clamp(xp / math.max(1, maxBpXp), 0, 1), 0, 1, 0)
		xpBarLbl.Text = string.format("%s / %s XP", NumberFormatter.Format(xp), NumberFormatter.Format(maxBpXp))

		if passes.BattlePassPremium then
			bpPremBtn.Active = false
			bpPremBtn.AutoButtonColor = false
			setButtonState(bpPremBtn, "Owned", "✅ PREMIUM ACTIF")
		else
			bpPremBtn.Active = true
			bpPremBtn.AutoButtonColor = true
			setButtonState(bpPremBtn, "Gold", string.format("👑 PREMIUM • R$ %d", getDisplayRobuxPrice("BattlePassPremium", 399)))
		end

		if xp >= maxBpXp then
			bpSkipBtn.Active = false
			bpSkipBtn.AutoButtonColor = false
			setButtonState(bpSkipBtn, "Owned", "✅ PALIER 30/30")
		else
			bpSkipBtn.Active = true
			bpSkipBtn.AutoButtonColor = true
			setButtonState(bpSkipBtn, "Cyan", string.format("⏭️ +1 • R$ %d", getDisplayRobuxPrice("SkipBattlePassTier", 29)))
		end

		if currentData.StarterPackBought then
			starterBuyBtn.Active = false
			starterBuyBtn.AutoButtonColor = false
			setButtonState(starterBuyBtn, "Owned", "✅ OBTENU")
		end

		local fIdx = math.max(1, currentData.ForeverPackIndex or 1)
		foreverHeader.Text = string.format("♾️ FOREVER PACK COSMIQUE • ENCHAÎNEZ LES CADEAUX GRATUITS ! (PALIER #%d)", fIdx)
		for offset = 0, 4 do
			local slot = foreverCards[offset + 1]
			if slot then
				local step = MonetizationConfig.GetForeverPackStep(fIdx + offset)
				slot.StepLbl.Text = (offset == 0) and string.format("▶ PALIER #%d", step.Step) or string.format("#%d", step.Step)
				slot.RewardLbl.Text = step.Icon .. " " .. step.Label
				if step.IsFree then
					slot.Grad.Color = ColorSequence.new(Color3.fromRGB(70, 215, 255), Color3.fromRGB(30, 125, 210))
				else
					slot.Grad.Color = ColorSequence.new(Color3.fromRGB(255, 210, 65), Color3.fromRGB(220, 125, 20))
				end
				if offset == 0 then
					local sProd = step.ProductKey and MonetizationConfig.GetProduct(step.ProductKey) or nil
					if not step.IsFree and currentData.PaidRandomRestricted and sProd and sProd.IsPaidRandom then
						slot.ActionBtn.Active = false
						slot.ActionBtn.AutoButtonColor = false
						setButtonState(slot.ActionBtn, "Slate", "🚫 RESTREINT")
						if slot.Stroke then slot.Stroke.Color = Color3.fromRGB(0, 0, 0) end
					else
						slot.ActionBtn.Active = true
						slot.ActionBtn.AutoButtonColor = true
						if step.IsFree then
							setButtonState(slot.ActionBtn, "Buy", "🎁 GRATUIT !")
							if slot.Stroke then slot.Stroke.Color = Color3.fromRGB(0, 255, 160) end
						else
							local dynPrice = step.ProductKey and getDisplayRobuxPrice(step.ProductKey, step.PriceRobux) or step.PriceRobux
							setButtonState(slot.ActionBtn, "Gold", string.format("R$ %d", dynPrice))
							if slot.Stroke then slot.Stroke.Color = Color3.fromRGB(255, 215, 0) end
						end
					end
				else
					slot.ActionBtn.Active = false
					slot.ActionBtn.AutoButtonColor = false
					local lockedPrice = step.ProductKey and getDisplayRobuxPrice(step.ProductKey, step.PriceRobux) or step.PriceRobux
					setButtonState(slot.ActionBtn, "Slate", step.IsFree and "🔒 SUIVANT" or string.format("🔒 R$ %d", lockedPrice))
					if slot.Stroke then slot.Stroke.Color = Color3.fromRGB(0, 0, 0) end
				end
			end
		end

		local recipientPlayer: Player? = nil
		if selectedGiftUserId ~= nil then
			for _, p in ipairs(Players:GetPlayers()) do
				if p.UserId == selectedGiftUserId then
					recipientPlayer = p
					break
				end
			end
			if not recipientPlayer then
				selectedGiftUserId = nil
			end
		end
		if recipientPlayer then
			giftModeBtn.Text = "🎁 -> " .. recipientPlayer.DisplayName
			giftModeBtn.BackgroundColor3 = Color3.fromRGB(255, 175, 35)
		else
			giftModeBtn.Text = "🎁 OFFRIR PASS"
			giftModeBtn.BackgroundColor3 = Color3.fromRGB(58, 36, 96)
		end

		local cFree = currentData.ClaimedBPFree or {}
		local cPrem = currentData.ClaimedBPPremium or {}
		local claimableCount = 0
		for tier, elems in pairs(bpTierCards) do
			local k = tostring(tier)
			local unlocked = (xp >= elems.Def.XPRequired)
			elems.Hdr.BackgroundColor3 = unlocked and Color3.fromRGB(95, 55, 165) or Color3.fromRGB(45, 32, 72)

			if cFree[k] then
				setButtonState(elems.FreeBtn, "Owned", "✅ OBTENU")
			elseif unlocked then
				claimableCount += 1
				setButtonState(elems.FreeBtn, "Buy", "🎁 RÉCLAMER !")
			else
				setButtonState(elems.FreeBtn, "Slate", string.format("🔒 %d XP", elems.Def.XPRequired))
			end

			if cPrem[k] then
				setButtonState(elems.PremBtn, "Owned", "✅ OBTENU")
			elseif unlocked and passes.BattlePassPremium then
				claimableCount += 1
				setButtonState(elems.PremBtn, "Gold", "👑 RÉCLAMER !")
			else
				setButtonState(elems.PremBtn, "Slate", "🔒 PREMIUM")
			end
		end

		if claimableCount > 0 then
			bpClaimAllBtn.Active = true
			bpClaimAllBtn.AutoButtonColor = true
			setButtonState(bpClaimAllBtn, "Buy", string.format("🎁 TOUT RÉCUPÉRER (%d)", claimableCount))
		else
			bpClaimAllBtn.Active = false
			bpClaimAllBtn.AutoButtonColor = false
			setButtonState(bpClaimAllBtn, "Slate", "✅ TOUT RÉCUPÉRÉ")
		end

		for _, info in ipairs(shopCardList) do
			local pKey = info.Key
			local prod = info.Prod
			local btn = info.Btn
			local desc = info.Desc

			if pKey == "AFKFactoryBundle" and desc and not passes[pKey] then
				local ownedCount = 0
				for _, subKey in ipairs({ "AutoCollectorPass", "FastAutoRoll", "CrystalIntensityPass" }) do
					if passes[subKey] then
						ownedCount += 1
					end
				end
				if ownedCount > 0 then
					desc.Text = string.format("PRORATA ACTIF : +%d 💎 & +%d 🔮 bonus inclus !", ownedCount * 150, ownedCount * 100)
					desc.TextColor3 = Color3.fromRGB(255, 245, 140)
				else
					desc.Text = "Auto-Ramasseur + Auto-Roll 1.2s + Pluie Cristaux x2 À VIE !"
					desc.TextColor3 = Color3.fromRGB(255, 250, 235)
				end
			end

			local dispPrice = getDisplayRobuxPrice(pKey, prod.PriceRobux)
			local giftPrice = MonetizationConfig.GetCachedGiftRobuxPrice(pKey)
			local maxSlots = currentData.MaxEquippedSlots or 1
			local hasVip = currentData.HasVipBays or passes.OmegaBays
			local allBaysUnlocked = (maxSlots >= (hasVip and 8 or 6))
			local allBaysQuantum = true
			local bayLevels = currentData.BaySlotLevels or {}
			for s = 1, maxSlots do
				if (bayLevels[tostring(s)] or 0) < 2 then
					allBaysQuantum = false
					break
				end
			end

			if currentData.PaidRandomRestricted and prod.IsPaidRandom and selectedGiftUserId == nil then
				btn.Active = false
				btn.AutoButtonColor = false
				setButtonState(btn, "Slate", "🚫 RESTREINT")
			elseif selectedGiftUserId ~= nil and prod.Type == "GamePass" then
				btn.Active = true
				btn.AutoButtonColor = true
				setButtonState(btn, "Gift", string.format("🎁 R$ %d", giftPrice > 0 and giftPrice or dispPrice))
			elseif prod.Type == "GamePass" and passes[pKey] then
				btn.Active = false
				btn.AutoButtonColor = false
				setButtonState(btn, "Owned", "✅ POSSÉDÉ")
			elseif prod.Type == "GamePass" and currentData.TrialPasses and currentData.TrialPasses[pKey] then
				btn.Active = true
				btn.AutoButtonColor = true
				setButtonState(btn, "Buy", string.format("⏳ R$ %d", dispPrice))
			elseif pKey == "StarterPackVoid" and currentData.StarterPackBought then
				btn.Active = false
				btn.AutoButtonColor = false
				setButtonState(btn, "Owned", "✅ OBTENU")
			elseif pKey == "UnlockNextBay" and allBaysUnlocked then
				btn.Active = false
				btn.AutoButtonColor = false
				setButtonState(btn, "Owned", "✅ MAX")
			elseif pKey == "UpgradeBaySlotGold" and allBaysQuantum then
				btn.Active = false
				btn.AutoButtonColor = false
				setButtonState(btn, "Owned", "✅ ★★MAX")
			else
				btn.Active = true
				btn.AutoButtonColor = true
				setButtonState(btn, "Buy", string.format("R$ %d", dispPrice))
			end
		end

		local ownsAfkBundle = (passes.AFKFactoryBundle == true)
			or (passes.AutoCollectorPass == true and passes.FastAutoRoll == true and passes.CrystalIntensityPass == true)
		local trialEndClock = tonumber(currentData.AFKTrialEndClock) or 0
		local trialActive = (trialEndClock > os.clock())
			or (currentData.TrialPasses and currentData.TrialPasses.AFKFactoryBundle == true)
		if selectedGiftUserId ~= nil or ownsAfkBundle then
			afkTrialBtn.Visible = false
			afkBuyBtn.Size = UDim2.new(0, 132, 0, 54)
			afkBuyBtn.Position = UDim2.new(1, -144, 0.5, -24)
		elseif trialActive then
			afkTrialBtn.Visible = true
			afkTrialBtn.Active = false
			afkTrialBtn.AutoButtonColor = false
			if trialEndClock > os.clock() then
				local rem = math.max(0, math.ceil(trialEndClock - os.clock()))
				setButtonState(afkTrialBtn, "Cyan", string.format("⏳ ESSAI : %02d:%02d", math.floor(rem / 60), rem % 60))
			else
				setButtonState(afkTrialBtn, "Cyan", "⏳ ESSAI ACTIF")
			end
			afkBuyBtn.Size = UDim2.new(0, 132, 0, 42)
			afkBuyBtn.Position = UDim2.new(1, -144, 0, 24)
		elseif currentData.UsedAFKTrial ~= true then
			afkTrialBtn.Visible = true
			afkTrialBtn.Active = true
			afkTrialBtn.AutoButtonColor = true
			setButtonState(afkTrialBtn, "Gold", "🎁 ESSAI GRATUIT (5 MIN)")
			afkBuyBtn.Size = UDim2.new(0, 132, 0, 42)
			afkBuyBtn.Position = UDim2.new(1, -144, 0, 24)
		else
			afkTrialBtn.Visible = false
			afkBuyBtn.Size = UDim2.new(0, 132, 0, 54)
			afkBuyBtn.Position = UDim2.new(1, -144, 0.5, -24)
		end
	end

	giftModeBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local candidates: { Player } = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer then
				table.insert(candidates, p)
			end
		end
		if #candidates == 0 and MonetizationConfig.IsStudioSandbox() then
			table.insert(candidates, LocalPlayer)
		end
		if #candidates == 0 then
			selectedGiftUserId = nil
			showDrawerToast("Aucun autre joueur sur le serveur pour offrir un cadeau !", Color3.fromRGB(255, 190, 80))
		else
			local nextIdx = 1
			if selectedGiftUserId ~= nil then
				local foundIdx = nil
				for idx, c in ipairs(candidates) do
					if c.UserId == selectedGiftUserId then
						foundIdx = idx
						break
					end
				end
				if foundIdx then
					if foundIdx >= #candidates then
						selectedGiftUserId = nil
						nextIdx = 0
					else
						nextIdx = foundIdx + 1
					end
				end
			end
			if nextIdx > 0 and candidates[nextIdx] then
				selectedGiftUserId = candidates[nextIdx].UserId
			end
		end
		refreshShopPageImpl()
	end)

	CosmicUIJuice.OnViewportChanged(function()
		local m = CosmicUIJuice.GetHudLayoutMetrics()
		local narrowShop = (m.LogicalVp.X < 920)
		local sbW = narrowShop and 124 or 168
		sidebar.Size = UDim2.new(0, sbW, 1, -4)
		viewportScroll.Size = UDim2.new(1, -(sbW + 10), 1, -4)
		viewportScroll.Position = UDim2.new(0, sbW + 10, 0, 2)
		if passesGrid then
			passesGrid.CellSize = narrowShop and UDim2.new(1, 0, 0, 134) or UDim2.new(0.488, 0, 0, 134)
		end
		if boostsGrid then
			boostsGrid.CellSize = narrowShop and UDim2.new(1, 0, 0, 126) or UDim2.new(0.488, 0, 0, 126)
		end
	end)

	task.spawn(function()
		while shopPage.Parent do
			task.wait(1)
			if afkTrialBtn.Visible then
				local d = ctx.GetCurrentData()
				local endClk = d and tonumber(d.AFKTrialEndClock) or 0
				if endClk > 0 then
					local rem = math.max(0, math.ceil(endClk - os.clock()))
					if rem > 0 then
						setButtonState(afkTrialBtn, "Cyan", string.format("⏳ ESSAI : %02d:%02d", math.floor(rem / 60), rem % 60))
					else
						setButtonState(afkTrialBtn, "Slate", "⏳ FIN D'ESSAI...")
					end
				end
			end
		end
	end)

	return {
		ShopPage = shopPage,
		Refresh = refreshShopPageImpl,
		SwitchSubTab = switchSubTab,
	}
end

return ShopUIBuilder
