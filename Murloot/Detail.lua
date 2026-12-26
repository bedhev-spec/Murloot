-- The right side: the chosen item, its sheet, its link, its kind of drop and its mobs, one under the other.
local _, ns = ...
local Text, Lines, Drops, Theme = ns.Text, ns.Lines, ns.Drops, ns.Theme
local ItemSheet, WowheadLink, DropKind, MobList = ns.ItemSheet, ns.WowheadLink, ns.DropKind, ns.MobList
local Detail = {}
ns.Detail = Detail
local content, pick, link, kind, mobs
local shown, kindHeight -- the result shown, or nil

function Detail.id() return shown and Lines.id(shown.code) end

-- Reads the item sheet again: the game often knows only a part of it at first. The rest stays as it is.
function Detail.refresh()
    if not shown then return end
    ItemSheet.show(Detail.id(), shown.name)
    -- What the other parts need comes first, so that a long sheet always leaves three mobs in view.
    ItemSheet.fit(content:GetHeight() - 12 - 33 - kindHeight - MobList.LEAST - 6)
end

-- result: one of Search.find, or nil for nothing.
function Detail.show(result)
    shown = result
    content:SetShown(result ~= nil)
    pick:SetShown(result == nil)
    if not result then return end
    local item = Drops.of(result)
    local height = DropKind.show(item)
    kindHeight = height > 0 and height + 12 or 0
    mobs:SetPoint("TOPLEFT", link, "BOTTOMLEFT", -53, -kindHeight)
    WowheadLink.show(Detail.id())
    ItemSheet.toTop()
    Detail.refresh()
    MobList.show(item)
end

-- sheetChanged() runs when the game knows more about the item shown.
function Detail.create(parent, sheetChanged)
    pick = Theme.label(parent, 15, "muted", "CENTER")
    pick:SetPoint("TOP", 0, -90)
    pick:SetWordWrap(true)
    pick:SetSpacing(6)
    pick:SetText(Text.pick)
    content = CreateFrame("Frame", nil, parent)
    content:SetAllPoints()
    content:Hide()
    local sheet = ItemSheet.create(content, sheetChanged)
    link = WowheadLink.create(content)
    link:SetPoint("TOPLEFT", sheet, "BOTTOMLEFT", 0, -7)
    kind = DropKind.create(content)
    kind:SetPoint("TOPLEFT", link, "BOTTOMLEFT", -53, -12)
    mobs = MobList.create(content)
    mobs:SetPoint("BOTTOMRIGHT", -14, 6)
end
