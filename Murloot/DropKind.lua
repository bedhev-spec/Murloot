-- The box that says an item is a world drop, and how rare it is, or a quest item, or that nobody knows its chance yet.
local _, ns = ...
local Text, Format, Theme = ns.Text, ns.Format, ns.Theme
local Tip = ns.Tip
local DropKind = {}
ns.DropKind = DropKind
local box, title, levels, body, shownItem

-- item: from Drops.of. Gives the height of the box, 0 when nothing is to be said.
function DropKind.show(item)
    local world = item and item.world
    local shown = world or item and (item.quest or item.unknown and #item.codes > 0)
    shownItem = item
    box:SetShown(shown and true or false)
    if not shown then return 0 end
    title:SetText(item.unknown and Text.noChance or item.quest and Text.questItem or Text.world)
    levels:SetText(world and "· " .. Format.mobLevels(world.low, world.high) or "")
    if item.unknown then
        body:SetText(Text.mobsUnknown .. (#item.ways > 0 and "\n" .. Format.ways(item) or ""))
    elseif item.quest then
        body:SetText(Text.onQuest)
    else
        body:SetText(Text.worldText:format(Format.oneIn(world.chance)))
    end
    box:SetHeight(35 + body:GetStringHeight() + 10)
    return box:GetHeight()
end

function DropKind.create(parent)
    box = CreateFrame("Frame", nil, parent)
    box:SetWidth(398)
    Theme.box(box, "side", "world")
    box:SetMouseMotionEnabled(true)
    Tip.attach(box, function() return Format.warned(shownItem) end)
    title = Theme.label(box, 16, "title")
    title:SetPoint("TOPLEFT", 14, -10)
    levels = Theme.label(box, 14, "caption")
    levels:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 5, 0)
    body = Theme.label(box, 14, "caption")
    body:SetPoint("TOPLEFT", 14, -35)
    body:SetWidth(370)
    body:SetWordWrap(true)
    body:SetSpacing(4)
    return box
end
