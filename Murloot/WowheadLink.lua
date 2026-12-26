-- The Wowhead page of an item. The game cannot open a browser, so the address is shown selected, ready to copy.
local _, ns = ...
local Text, Theme, Window = ns.Text, ns.Theme, ns.Window
local WowheadLink = {}
ns.WowheadLink = WowheadLink
local link, field, box, address

local function select()
    box:SetText(address)
    box:HighlightText()
end

function WowheadLink.show(id)
    address = "https://www.wowhead.com/forever/item=" .. id
    field:Hide()
    link:Show()
end

function WowheadLink.create(parent)
    local line = CreateFrame("Frame", nil, parent)
    line:SetSize(345, 26)
    link = CreateFrame("Button", nil, line)
    link:SetPoint("LEFT")
    local label = Theme.label(link, 13, "caption")
    label:SetPoint("LEFT")
    label:SetText(Text.link)
    link:SetSize(label:GetStringWidth(), 26)
    local underline = Theme.fill(link, "caption", 1, "ARTWORK")
    underline:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -1)
    underline:SetPoint("TOPRIGHT", label, "BOTTOMRIGHT", 0, -1)
    underline:SetHeight(1)
    link:SetScript("OnEnter", function() label:SetTextColor(Theme.rgb("text")) end)
    link:SetScript("OnLeave", function() label:SetTextColor(Theme.rgb("caption")) end)

    field = CreateFrame("Frame", nil, line)
    field:SetPoint("LEFT")
    field:SetSize(262, 24)
    Theme.box(field, "field", "line")
    box = CreateFrame("EditBox", nil, field)
    box:SetPoint("TOPLEFT", 6, 0)
    box:SetPoint("BOTTOMRIGHT", -6, 0)
    box:SetAutoFocus(false)
    Theme.font(box, 12, "text")
    box:SetScript("OnTextChanged", function(_, typed)
        if typed then select() end -- the address cannot be changed
    end)
    box:SetScript("OnEscapePressed", Window.close)
    local copy = Theme.label(field, 11, "muted")
    copy:SetPoint("LEFT", field, "RIGHT", 8, 0)
    copy:SetText(Text.copy)
    link:SetScript("OnClick", function()
        link:Hide()
        field:Show()
        select()
        box:SetFocus()
    end)
    return line
end
