-- The box that says an item is a world drop, and how rare it is.
local _, ns = ...
local Text, Format, Theme = ns.Text, ns.Format, ns.Theme
local DropKind = {}
ns.DropKind = DropKind
local box, levels, body

-- item: from Drops.item. Gives the height of the box, 0 when the item is not a world drop.
function DropKind.show(item)
    local world = item and item.world
    box:SetShown(world and true or false)
    if not world then return 0 end
    levels:SetText("· " .. Format.mobLevels(world.low, world.high))
    body:SetText(Text.worldText:format(Format.oneIn(world.chance)))
    box:SetHeight(35 + body:GetStringHeight() + 10)
    return box:GetHeight()
end

function DropKind.create(parent)
    box = CreateFrame("Frame", nil, parent)
    box:SetWidth(398)
    Theme.box(box, "side", "world")
    local title = Theme.label(box, 16, "title")
    title:SetPoint("TOPLEFT", 14, -10)
    title:SetText(Text.world)
    levels = Theme.label(box, 14, "caption")
    levels:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 5, 0)
    body = Theme.label(box, 14, "caption")
    body:SetPoint("TOPLEFT", 14, -35)
    body:SetWidth(370)
    body:SetWordWrap(true)
    body:SetSpacing(4)
    return box
end
