-- Every mob that drops the item, best first, less those the switches hide.
local _, ns = ...
local Text, Format, Drops, Places, Saved, MobFilter = ns.Text, ns.Format, ns.Drops, ns.Places, ns.Saved, ns.MobFilter
local Theme, Tip, ScrollList, MobSwitches = ns.Theme, ns.Tip, ns.ScrollList, ns.MobSwitches
-- LEAST: the height with three rows
local MobList = { LEAST = 183 }
ns.MobList = MobList
local WIDTH, CHANCE, LOOTED = 387, 317, 387 -- of a row; right sides of its two numbers
local item, places, area, columns, list, heading, note, message, told
local ranks = { rareElite = "silver", rare = "silver", elite = "gold", boss = "gold" }

-- "Rare elite · Level 59 · Blackrock Spire". No rank for a normal mob, nor for an elite one: its dragon says it.
local function detail(mob)
    local parts = {}
    if mob.rank ~= "normal" and mob.rank ~= "elite" then parts[1] = Text[mob.rank or "unknown"] end
    if mob.high then parts[#parts + 1] = Text.level:format(Format.levels(mob.low, mob.high)) end
    parts[#parts + 1] = Places.name(mob)
    return table.concat(parts, " · ")
end

local function build(row)
    row.gold, row.silver = MobSwitches.dragon(row, "gold"), MobSwitches.dragon(row, "silver")
    row.gold:SetPoint("LEFT")
    row.silver:SetPoint("LEFT")
    row.name, row.detail = Theme.label(row, 14, "body"), Theme.label(row, 12, "muted")
    for text, up in pairs({ [row.name] = 8, [row.detail] = -8 }) do
        text:SetPoint("LEFT", 21, up)
        text:SetWidth(222)
    end
    row.chance, row.looted = Theme.label(row, 14, "text", "RIGHT"), Theme.label(row, 14, "body", "RIGHT")
    row.chance:SetPoint("RIGHT", row, "LEFT", CHANCE, 0)
    row.looted:SetPoint("RIGHT", row, "LEFT", LOOTED, 0)
    local rule = Theme.fill(row, "rule", 1)
    rule:SetPoint("BOTTOMLEFT")
    rule:SetPoint("BOTTOMRIGHT")
    rule:SetHeight(1)
    row:SetMouseMotionEnabled(true)
    local function unknown() return not row.mob.chance and item end
    Tip.attach(row, function() return Format.warned(unknown(), Tip.whole(row.name, row.detail)) end)
    local chance = Tip.area(row, function() return Format.warned(unknown(), Format.tally(row.mob)) end)
    chance:SetPoint("LEFT", CHANCE - 66, 0)
    chance:SetSize(66, 38)
end

local function paint(row, index)
    local place = places and places[index] or index
    local mob = Drops.at(item, place)
    local metal = ranks[mob.rank]
    row.gold:SetShown(metal == "gold")
    row.silver:SetShown(metal == "silver")
    row.name:SetText(mob.name or Text.unnamed)
    row.detail:SetText(detail(mob))
    row.chance:SetText(Format.chance(mob))
    row.chance:SetTextColor(Theme.rgb(mob.weak and "muted" or "text"))
    row.looted:SetText(item.corpses and not mob.chance and "" or Format.number(mob.opened))
    row.mob = mob
end

-- Names the switched-off groups that hold mobs of this item.
local function allHidden()
    local names, all = {}, #item.codes
    for _, group in ipairs(MobFilter.groups) do
        if Saved.hides(group) and MobFilter.size(item, group) > 0 then names[#names + 1] = Text[group] end
    end
    local shown = table.concat(names, ", ")
    return (all == 1 and Text.goneOne:format(shown) or Text.gone:format(Format.number(all), shown)) .. "\n" ..
        Text.tick:format(#names > 1 and Text.boxes or Text.box, all == 1 and Text.it or Text.them)
end

-- After a click on a switch only this is drawn again, from the top of the list.
local function draw()
    places = MobFilter.places(item)
    local left = places and #places or #item.codes
    local gone = #item.codes - left
    if gone > 0 then
        local best = left > 0 and not (item.world or item.unknown) and places[1] ~= 1
        note:SetText(Format.count(gone, Text.hiddenOne, Text.hidden) .. (best and Text.bestToo or ""))
    else
        note:SetText((item.world or item.unknown or #item.codes == 1) and "" or Text.order)
    end
    note:SetTextColor(Theme.rgb(gone > 0 and "caption" or "muted"))
    message:SetText(left == 0 and allHidden() or "")
    list.show(left)
end

-- shown: from Drops.of, false when nothing is known of the item.
function MobList.show(shown)
    list.show(0) -- the game paints rows again by itself when the list changes size: never those of another item
    item = shown
    local mobs = item and #item.codes > 0
    columns:SetShown(mobs)
    list.setShown(mobs)
    message:SetPoint("TOPLEFT", 10, mobs and -90 or -58)
    if not mobs then
        local boxed = item and item.world -- told by DropKind
        told:SetShown(not boxed)
        heading:SetText(boxed and "" or item and Text.from or Text.noDrop)
        note:SetText("")
        message:SetText(boxed and "" or item and Format.ways(item) or Text.noDropHelp)
        return
    end
    told:Hide()
    heading:SetText((item.unknown or item.open) and Format.count(#item.codes, Text.mayOne, Text.may) or
        item.world and Text.recorded:format(Format.number(#item.codes)) or Format.count(#item.codes, Text.byOne, Text.by))
    MobSwitches.show(item)
    draw()
end

-- Gives the frame, which needs a place and a height.
function MobList.create(parent)
    area = CreateFrame("Frame", nil, parent)
    heading, note = Theme.label(area, 16, "title"), Theme.label(area, 12, "muted", "RIGHT")
    heading:SetPoint("TOPLEFT", 0, -16)
    note:SetPoint("BOTTOMRIGHT", area, "TOPLEFT", 396, -33)
    message = Theme.label(area, 15, "muted")
    message:SetWidth(367)
    message:SetWordWrap(true)
    message:SetSpacing(6)
    told = Tip.area(area, function() return Format.warned(item) end) -- over the ways
    told:SetPoint("TOPLEFT", 0, -10)
    told:SetSize(WIDTH, 80)

    columns = CreateFrame("Frame", nil, area)
    columns:SetPoint("TOPLEFT", 0, -40)
    columns:SetSize(WIDTH, 26)
    for text, right in pairs({ [Text.chance] = CHANCE, [Text.looted] = LOOTED }) do
        local label = Theme.label(columns, 12, "caption", "RIGHT")
        label:SetPoint("RIGHT", columns, "LEFT", right, 0)
        label:SetText(text)
    end
    local line = Theme.fill(columns, "line", 1)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(1)
    MobSwitches.create(columns, draw)
    list = ScrollList.create(area, "Frame", 39, { left = 0, top = 66, bottom = 0, width = WIDTH, gap = 6 }, build, paint)
    return area
end
