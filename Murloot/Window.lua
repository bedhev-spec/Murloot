-- The window: its frame, its place on the screen and the grounds of its four areas. What they hold comes from other files.
local _, ns = ...
local Saved, Theme = ns.Saved, ns.Theme
local Window = {}
ns.Window = Window
local WIDTH, HEIGHT = 1100, 680
local window

function Window.close() window:Hide() end

-- Smaller when the screen is too small for it.
local function place()
    local scale = math.min(1, UIParent:GetWidth() / (WIDTH + 40), UIParent:GetHeight() / (HEIGHT + 40))
    local x, y = Saved.position()
    window:SetScale(scale)
    window:ClearAllPoints()
    window:SetPoint("CENTER", x / scale, y / scale)
end

-- Also when the window closes under the mouse.
local function stopMoving()
    if not window.moving then return end
    window.moving = false
    window:StopMovingOrSizing()
    window:SetUserPlaced(false) -- the place is saved here, not in the game's layout file
    local scale = window:GetScale()
    local x, y = window:GetCenter()
    local middleX, middleY = UIParent:GetCenter()
    Saved.setPosition(x * scale - middleX, y * scale - middleY)
end

local function area(left, top, width, height)
    local frame = CreateFrame("Frame", nil, window)
    frame:SetPoint("TOPLEFT", left, -top)
    frame:SetSize(width, height)
    return frame
end

local function drawGround()
    local stone = window:CreateTexture(nil, "BACKGROUND", nil, -8)
    Theme.stone(stone)
    stone:SetPoint("TOPLEFT", 2, -21)
    stone:SetPoint("BOTTOMRIGHT", -2, 2)
end

-- The metal frame, and above it the title, the badge, the close button and the line between list and detail.
local function drawFrame()
    local metal = CreateFrame("Frame", nil, window)
    metal:SetAllPoints()
    metal:SetFrameLevel(window:GetFrameLevel() + 20)
    NineSliceUtil.ApplyLayoutByName(metal, "PortraitFrameTemplate")
    local front = CreateFrame("Frame", nil, metal)
    front:SetAllPoints()

    local strip = Theme.fill(front, "strip", 1) -- the game's title strip shows its repeats on a wide window
    strip:SetPoint("TOPLEFT", 56, -3)
    strip:SetPoint("BOTTOMRIGHT", front, "TOPRIGHT", -5, -18)
    local title = Theme.label(front, 14, "title", "CENTER")
    title:SetPoint("CENTER", front, "TOP", 0, -12)
    title:SetText("Murloot")
    local badge = front:CreateTexture(nil, "OVERLAY")
    badge:SetTexture("Interface\\AddOns\\Murloot\\Media\\Icon")
    badge:SetSize(72, 72)
    badge:SetPoint("TOPLEFT", -9, 14)
    local divider = front:CreateTexture(nil, "BORDER")
    divider:SetAtlas("Legacy-Tree-Frame-divider-Vertical")
    divider:SetPoint("TOPLEFT", 656, -86)
    divider:SetPoint("BOTTOMLEFT", 656, 36)
    divider:SetWidth(12)

    local close = CreateFrame("Button", nil, front)
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", 1, 0)
    close:SetNormalAtlas("RedButton-Exit")
    close:SetPushedAtlas("RedButton-exit-pressed")
    close:SetHighlightAtlas("RedButton-Highlight", "ADD")
    close:SetScript("OnClick", Window.close)
end

-- Made at the first opening. shown() runs each time the window opens. Gives the window and its areas.
function Window.create(shown)
    window = CreateFrame("Frame", "MurlootWindow", UIParent)
    window:Hide()
    window:SetSize(WIDTH, HEIGHT)
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", function()
        window.moving = true
        window:StartMoving()
    end)
    window:SetScript("OnDragStop", stopMoving)
    window:SetScript("OnHide", stopMoving)
    window:SetScript("OnShow", function()
        place()
        shown()
    end)
    table.insert(UISpecialFrames, "MurlootWindow") -- Escape closes it

    drawGround()
    drawFrame()
    local head, foot = area(6, 24, 1088, 62), area(6, 644, 1088, 30)
    local list, side = area(6, 86, 656, 558), area(662, 86, 432, 558)
    Theme.fill(list, "list", .8):SetAllPoints()
    Theme.fill(side, "side", 1):SetAllPoints()
    for frame, edge in pairs({ [head] = "BOTTOM", [foot] = "TOP" }) do
        local line = Theme.fill(frame, "edge", 1)
        line:SetPoint(edge .. "LEFT")
        line:SetPoint(edge .. "RIGHT")
        line:SetHeight(2)
    end
    return window, head, list, side, foot
end
