-- Murloot's page in the game's options, under AddOns: what it is, its version, and a button to the window. It uses the game's own look.
local _, ns = ...
local Text, Finder = ns.Text, ns.Finder
local GameOptions = {}
ns.GameOptions = GameOptions
local page

-- The game's options lie over the window. They stay when closing them is not allowed in a fight, or would ask about changes not applied.
local function closeOptions()
    if not InCombatLockdown() and SettingsPanel:IsShown() and not SettingsPanel:HasUnappliedSettings() then SettingsPanel:Close(true) end
end

-- With a gamepad a click on an addon's page can freeze the game, so the button goes; the line with /murloot stays.
local function gamepad() return C_InputInterfaceStyle.GetCurrentStyle() == Enum.InputDeviceInterfaceType.Gamepad end

local function build()
    local icon = page:CreateTexture()
    icon:SetTexture("Interface\\AddOns\\Murloot\\Media\\Icon")
    icon:SetSize(256, 256)
    icon:SetPoint("TOP", page, "CENTER", 0, 230)
    local above = icon
    local function line(font, gap, text)
        local label = page:CreateFontString(nil, "ARTWORK", font)
        label:SetPoint("TOP", above, "BOTTOM", 0, -gap)
        label:SetText(text)
        above = label
        return label
    end
    line("GameFontNormalHuge", 8, "Murloot")
    line("GameFontHighlightMedium", 6, Text.about)
    line("GameFontDisable", 6, Text.version:format(C_AddOns.GetAddOnMetadata("Murloot", "Version")))
    line("GameFontHighlight", 24, Text.ways):SetWidth(560) -- the page is a little wider
    local open = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    open:SetPoint("TOP", above, "BOTTOM", 0, -16)
    open:SetText(Text.open)
    open:SetSize(math.max(200, open:GetTextWidth() + 40), 32)
    open:SetScript("OnClick", function()
        Finder.open("")
        closeOptions()
    end)
    return open
end

-- The game gives the page its place and shows it; it is filled the first time.
function GameOptions.register()
    page = CreateFrame("Frame")
    page:Hide()
    local open
    page:SetScript("OnShow", function()
        open = open or build()
        open:SetShown(not gamepad())
    end)
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(page, "Murloot"))
end
