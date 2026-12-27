-- The button on the edge of the minimap: a click opens the window, a drag moves it along the edge.
local _, ns = ...
local Text, Saved, Tip, Finder = ns.Text, ns.Saved, ns.Tip, ns.Finder
local MinimapButton = {}
ns.MinimapButton = MinimapButton
local ICON = "Interface\\AddOns\\Murloot\\Media\\Minimap"
local button

local function place()
    local angle, radius = math.rad(Saved.angle()), Minimap:GetWidth() / 2
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

-- Under the mouse, as far as the edge lets it.
local function follow()
    local x, y = GetCursorPosition()
    local scale, middleX, middleY = Minimap:GetEffectiveScale(), Minimap:GetCenter()
    Saved.setAngle(math.deg(math.atan2(y / scale - middleY, x / scale - middleX)))
    place()
end
local function stop() button:SetScript("OnUpdate", nil) end

-- Once, when the saved choices are there.
function MinimapButton.create()
    button = CreateFrame("Button", nil, Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM") -- over the minimap's own pieces
    button:SetNormalTexture(ICON)
    button:SetHighlightTexture(ICON, "ADD")
    button:GetHighlightTexture():SetAlpha(.3)
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnClick", function() Finder.open("") end)
    button:SetScript("OnDragStart", function() button:SetScript("OnUpdate", follow) end)
    button:SetScript("OnDragStop", stop)
    button:SetScript("OnHide", stop) -- the minimap can close under the mouse
    Tip.attach(button, function() return Text.button end, nil, "ANCHOR_LEFT")
    Minimap:HookScript("OnSizeChanged", place)
    place()
end
