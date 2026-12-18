--!strict
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ComicPopupService = {}

local ONOMATOPOEIA_WORDS = {
	"BAM!", "KABOOM!", "CRUNCH!", "SMASH!", "POW!", "ZAP!", "BOOM!"
}

-- Format compact pour les grands nombres d'argent
local function formatCash(amount: number): string
	if amount >= 1e15 then
		return string.format("$%.2fQ", amount / 1e15)
	elseif amount >= 1e12 then
		return string.format("$%.2fT", amount / 1e12)
	elseif amount >= 1e9 then
		return string.format("$%.2fB", amount / 1e9)
	elseif amount >= 1e6 then
		return string.format("$%.2fM", amount / 1e6)
	elseif amount >= 1e3 then
		return string.format("$%.1fK", amount / 1e3)
	else
		return string.format("$%d", math.floor(amount))
	end
end

-- Dictionnaire pour suivre les popups actifs (poolés par slot pour éviter Instance.new/Destroy)
type PooledPopup = {
	Part: Part,
	Billboard: BillboardGui,
	Container: Frame,
	ComicLabel: TextLabel,
	CashLabel: TextLabel,
	Token: number,
}
local pooledPopupsBySlot: { [number]: PooledPopup } = {}

local function getOrCreatePopup(targetSlot: number): PooledPopup
	local existing = pooledPopupsBySlot[targetSlot]
	if existing and existing.Part.Parent then
		return existing
	end

	local part = Instance.new("Part")
	part.Name = "CrushPopup_Slot_" .. targetSlot
	part.Transparency = 1
	part.CanCollide = false
	part.Anchored = true
	part.Size = Vector3.new(0.1, 0.1, 0.1)
	part.Parent = Workspace

	local billboard = Instance.new("BillboardGui")
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 110
	billboard.Adornee = part
	billboard.Parent = part

	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, 0, 1, 0)
	container.BackgroundTransparency = 1
	container.Parent = billboard

	local listLayout = Instance.new("UIListLayout")
	listLayout.FillDirection = Enum.FillDirection.Vertical
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, 2)
	listLayout.Parent = container

	local comicLabel = Instance.new("TextLabel")
	comicLabel.LayoutOrder = 1
	comicLabel.Size = UDim2.new(1, 0, 0.52, 0)
	comicLabel.BackgroundTransparency = 1
	comicLabel.TextScaled = true
	comicLabel.Font = Enum.Font.FredokaOne
	comicLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	comicLabel.Parent = container

	local cashLabel = Instance.new("TextLabel")
	cashLabel.LayoutOrder = 2
	cashLabel.Size = UDim2.new(1, 0, 0.48, 0)
	cashLabel.BackgroundTransparency = 1
	cashLabel.TextColor3 = Color3.fromRGB(0, 255, 170)
	cashLabel.TextScaled = true
	cashLabel.Font = Enum.Font.FredokaOne
	cashLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	cashLabel.Parent = container

	local pooled: PooledPopup = {
		Part = part,
		Billboard = billboard,
		Container = container,
		ComicLabel = comicLabel,
		CashLabel = cashLabel,
		Token = 0,
	}
	pooledPopupsBySlot[targetSlot] = pooled
	return pooled
end

function ComicPopupService.ShowCrushPopup(slotIdx: number?, position: Vector3, comicWord: string, cashAmount: number?, color: Color3, isHighTier: boolean)
	local targetSlot = slotIdx or 1
	local pooled = getOrCreatePopup(targetSlot)
	pooled.Token += 1
	local myToken = pooled.Token

	local xOffset = math.random(-15, 15) / 10
	local yOffset = 1.8

	local part = pooled.Part
	local billboard = pooled.Billboard
	local container = pooled.Container
	local comicLabel = pooled.ComicLabel
	local cashLabel = pooled.CashLabel

	part.Position = position + Vector3.new(xOffset, yOffset, 0)
	billboard.Size = UDim2.new(0, isHighTier and 190 or 150, 0, isHighTier and 75 or 55)
	billboard.Enabled = true

	comicLabel.Text = comicWord
	comicLabel.TextColor3 = color
	comicLabel.TextTransparency = 0
	comicLabel.TextStrokeTransparency = 0
	comicLabel.Rotation = math.random(-8, 8)

	local cashFormatted = (cashAmount and cashAmount > 0) and ("+" .. formatCash(cashAmount)) or "+$0"
	cashLabel.Text = cashFormatted
	cashLabel.TextTransparency = 0
	cashLabel.TextStrokeTransparency = 0

	-- Animation Pop-In avec rebond
	container.Size = UDim2.new(0.3, 0, 0.3, 0)
	container.Position = UDim2.new(0.35, 0, 0.35, 0)
	TweenService:Create(container, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
	}):Play()

	-- Flottaison ascendante et masquage (sans Destroy)
	task.delay(0.25, function()
		if pooled.Token ~= myToken or not part.Parent then return end
		local fadeInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local moveInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		TweenService:Create(comicLabel, fadeInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(cashLabel, fadeInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(part, moveInfo, { Position = part.Position + Vector3.new(0, 4.2, 0) }):Play()

		task.delay(0.36, function()
			if pooled.Token ~= myToken then return end
			billboard.Enabled = false
		end)
	end)
end

function ComicPopupService.GetRandomWord(): string
	return ONOMATOPOEIA_WORDS[math.random(1, #ONOMATOPOEIA_WORDS)]
end

return table.freeze(ComicPopupService)
