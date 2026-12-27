-- The items found: icon, name, best source, its chance and how many other mobs drop the item.
local _, ns = ...
local Text, Format, Lines, Drops, Places = ns.Text, ns.Format, ns.Lines, ns.Drops, ns.Places
local Items, Theme, Tip, ScrollList = ns.Items, ns.Theme, ns.Tip, ns.ScrollList
local ResultList = {}
ns.ResultList = ResultList
local ROW, SELECTED = "Legacy-Challenge-Left-Sub-Tab", "Legacy-Challenge-Left-Sub-Tab-selected"
local NAME, BEST, CHANCE, OTHERS = 58, 260, 476, 552 -- where the columns start in a row
local found, selected, choose, list, head, message = {}, nil, nil, nil, nil, nil

-- The art has 3 empty units around its line.
local function plate(row, layer, level, atlas)
    local texture = row:CreateTexture(nil, layer, nil, level)
    texture:SetPoint("TOPLEFT", -3, 3)
    texture:SetPoint("BOTTOMRIGHT", 3, -2)
    Theme.stretch(texture, atlas, 14, 10, 14, 10)
    return texture
end

-- A text over a smaller one. Without the smaller one it stands in the middle of the row.
local function double(row, left, width, size, color)
    local top, below = Theme.label(row, size, color), Theme.label(row, 12, "muted")
    top:SetWidth(width)
    below:SetWidth(width)
    below:SetPoint("LEFT", row, left, -9)
    return function(text, small)
        top:SetPoint("LEFT", row, left, small and 7 or 0)
        top:SetText(text)
        below:SetText(small or "")
    end, top, below
end

local function build(row)
    row.plate = plate(row, "BACKGROUND", 0, ROW)
    row.chosen = plate(row, "BACKGROUND", 1, SELECTED)
    local glow = plate(row, "HIGHLIGHT", 0, SELECTED)
    glow:SetBlendMode("ADD")
    glow:SetAlpha(.35)
    row.icon = Theme.icon(row, 32)
    row.icon.edge:SetPoint("LEFT", 12, 0)
    row.setName, row.name, row.other = double(row, NAME, 192, 16, "text")
    row.setBest, row.best, row.place = double(row, BEST, 206, 14, "body")
    Tip.attach(row, function()
        return Format.warned(row.unknown, Tip.whole(row.name, row.other, row.best, row.place))
    end)
    row.chance = Theme.label(row, 14, "text", "RIGHT")
    row.chance:SetPoint("RIGHT", row, "LEFT", CHANCE + 66, 0)
    row.others = Theme.label(row, 14, "caption", "RIGHT")
    row.others:SetPoint("RIGHT", row, "LEFT", OTHERS + 54, 0)
    local area = Tip.area(row, function()
        return Format.warned(row.unknown, row.world and Format.worldTally(row.world) or row.mob and Format.tally(row.mob) or nil)
    end)
    area:SetPoint("LEFT", CHANCE, 0)
    area:SetSize(66, 46)
    row:SetScript("OnClick", function() choose(row.result) end)
end

local function paint(row, index)
    local result = found[index]
    row.result = result
    row.plate:SetShown(result.code ~= selected)
    row.chosen:SetShown(result.code == selected)
    row.setName(result.name, result.other)
    Items.paint(Lines.id(result.code), row.icon, row.name)

    local item = Drops.of(result)
    local way = item and item.way
    local world = item and not way and item.world
    local mob = item and not way and not world and Drops.at(item, 1)
    row.world, row.mob, row.unknown = world, mob, item and item.unknown and item -- for the text under the mouse
    local chance, others = "", ""
    row.best:SetTextColor(Theme.rgb(world and world.chance and "title" or item and "body" or "faint"))
    row.chance:SetTextColor(Theme.rgb((mob and mob.weak or world and not world.chance) and "muted" or "text"))
    if world then
        row.setBest(world.chance and Text.world or Text.manyMobs, Format.mobLevels(world.low, world.high))
        chance = world.chance and Format.small(world.chance) or "?"
    elseif mob then
        row.setBest(mob.name or Text.unnamed, Places.name(mob))
        chance = Format.chance(mob)
        if #item.codes > 1 then others = "+" .. Format.number(#item.codes - 1) end
    else
        row.setBest(way and Text[way] or Text.noDrop)
    end
    row.chance:SetText(chance)
    row.others:SetText(others)
end

-- results: from Search.find, or nil. reason: what to say when nothing is listed.
function ResultList.show(results, reason)
    found = results or {}
    head:SetShown(#found > 0)
    message:SetText(#found == 0 and reason or "")
    list.show(#found)
end

function ResultList.repaint() list.repaint() end

function ResultList.select(code)
    selected = code
    list.repaint()
end

-- onChoose(result) runs when the player clicks an item.
function ResultList.create(parent, onChoose)
    choose = onChoose
    head = CreateFrame("Frame", nil, parent)
    head:SetPoint("TOPLEFT", 14, -3)
    head:SetSize(618, 30)
    for _, column in ipairs({ { "item", NAME, 192, "LEFT" }, { "best", BEST, 206, "LEFT" }, { "chance", CHANCE, 66, "RIGHT" },
        { "others", OTHERS, 54, "RIGHT" } }) do
        local label = Theme.label(head, 13, "caption", column[4])
        label:SetPoint("LEFT", column[2], 0)
        label:SetWidth(column[3])
        label:SetText(Text[column[1]])
    end
    message = Theme.label(parent, 15, "muted", "CENTER")
    message:SetPoint("TOP", 0, -90)
    message:SetWidth(556)
    message:SetWordWrap(true)
    message:SetSpacing(6)
    list = ScrollList.create(parent, "Button", 47, { left = 14, top = 35, bottom = 4, width = 618, gap = 5 }, build, paint)
end
