-- The field for the item name, and the number of items found. Searches once the player stops typing.
local _, ns = ...
local Text, FieldArt, Theme, Window = ns.Text, ns.FieldArt, ns.Theme, ns.Window
local SearchBox = {}
ns.SearchBox = SearchBox
local PAUSE = .1 -- seconds after the last key
local box, count, timer, search
local searched -- the text of the last search

local function stop()
    if timer then timer:Cancel() end
    timer = nil
end

-- Searches the text of the field, unless that was the last search. again: the same text gives something else now.
function SearchBox.refresh(again)
    stop()
    local text = box:GetText()
    if not box:IsVisible() or text == searched and not again then return end
    searched = text
    search(text)
end

function SearchBox.type(text) box:SetText(text) end
function SearchBox.focus() box:SetFocus() end
function SearchBox.showCount(text) count:SetText(text) end

local function icon(parent, atlas)
    local texture = parent:CreateTexture(nil, "ARTWORK")
    texture:SetAtlas(atlas)
    texture:SetSize(16, 16)
    return texture
end

-- onSearch(text) runs after a pause in the typing, and when the window opens with a text not searched yet.
function SearchBox.create(parent, onSearch)
    search = onSearch
    local field = CreateFrame("Frame", nil, parent)
    field:SetPoint("LEFT", 78, 0)
    field:SetSize(470, 34)
    local light = FieldArt.draw(field)
    icon(field, "common-search-magnifyingglass"):SetPoint("LEFT", 11, 0)

    box = CreateFrame("EditBox", nil, field)
    box:SetPoint("LEFT", 35, 0)
    box:SetSize(405, 26)
    box:SetAutoFocus(false)
    Theme.font(box, 16, "text")
    local hint = Theme.label(box, 16, "faint")
    hint:SetPoint("LEFT")
    hint:SetText(Text.hint)

    local clear = CreateFrame("Button", nil, field)
    clear:SetPoint("RIGHT", -4, 0)
    clear:SetSize(24, 26)
    local cross = icon(clear, "common-search-clearbutton")
    cross:SetPoint("CENTER")
    cross:SetAlpha(.6)
    clear:SetScript("OnEnter", function() cross:SetAlpha(1) end)
    clear:SetScript("OnLeave", function() cross:SetAlpha(.6) end)
    clear:SetScript("OnClick", function()
        box:SetText("")
        box:SetFocus()
    end)
    clear:Hide()

    box:SetScript("OnTextChanged", function()
        local empty = box:GetText() == ""
        hint:SetShown(empty)
        clear:SetShown(not empty)
        stop()
        timer = C_Timer.NewTimer(PAUSE, function() SearchBox.refresh() end)
    end)
    box:SetScript("OnShow", function() SearchBox.refresh() end)
    box:SetScript("OnHide", stop)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    box:SetScript("OnEscapePressed", Window.close)
    box:SetScript("OnEditFocusGained", function() light(true) end)
    box:SetScript("OnEditFocusLost", function() light(false) end)

    count = Theme.label(parent, 14, "caption")
    count:SetPoint("LEFT", field, "RIGHT", 16, 0)
end
