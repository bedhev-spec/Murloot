-- Numbers as the player reads them, in the client's language.
local _, ns = ...
local Text = ns.Text
local Format = {}
ns.Format = Format
local french = GetLocale() == "frFR"
local floor = math.floor

-- 48211 -> "48,211", in French "48 211" with a space that never breaks the line.
function Format.number(value)
    local text, more = tostring(floor(value + .5)), 1
    while more > 0 do
        text, more = text:gsub("^(%d+)(%d%d%d)", french and "%1\194\160%2" or "%1,%2")
    end
    return text
end

-- .30107 -> "30.1%", in French "30,1 %".
function Format.percent(chance)
    local value = chance * 100
    local text = value >= 99.95 and "100" or value < .1 and "<0.1" or ("%.1f"):format(value)
    if french then return (text:gsub("%.", ",")) .. "\194\160%" end
    return text .. "%"
end

-- The N of "1 in N", with two digits that count: .000489 -> "2,000".
function Format.oneIn(chance)
    local value, unit = 1 / chance, 1
    while value / unit >= 100 do unit = unit * 10 end
    return Format.number(floor(value / unit + .5) * unit)
end

function Format.levels(low, high)
    return low == high and tostring(low) or low .. "-" .. high
end

-- The chance of a world drop, which can be tiny: .000489 -> "0.05%".
function Format.small(chance)
    local value = chance * 100
    local text = value >= 1 and ("%.1f"):format(value) or value >= .01 and ("%.2f"):format(value) or "<0.01"
    if french then return (text:gsub("%.", ",")) .. "\194\160%" end
    return text .. "%"
end

-- "2026-12-26" -> "26 December 2026"
function Format.day(date)
    local year, month, day = date:match("^(%d+)-(%d+)-(%d+)$")
    local names = Text.months:gmatch("%S+")
    for _ = 2, tonumber(month) do names() end
    return (french and day == "01" and "1er" or tonumber(day)) .. " " .. names() .. " " .. year
end

-- "1 drop" or "12 drops", from the two texts for one and for more.
function Format.count(value, one, more)
    return value == 1 and one or more:format(Format.number(value))
end

function Format.mobLevels(low, high)
    return low == high and Text.worldLevel:format(low) or Text.worldLevels:format(low, high)
end

-- The chance of a mob of Drops.mob, with a "?" when little data stands behind it, and only that when there is none.
function Format.chance(mob) return mob.chance and Format.percent(mob.chance) .. (mob.weak and " ?" or "") or "?" end

-- "Sold by a vendor · Quest item", from item.ways. Not that it is a quest item when its box says so already.
function Format.ways(item)
    local parts = {}
    for _, way in ipairs(item.ways or parts) do
        if not (item.quest and way == "questItem") then parts[#parts + 1] = Text[way] end
    end
    return table.concat(parts, " · ")
end

-- A text under the mouse, with a warning when a part of what is known of the item comes from older data. text can be nil.
function Format.warned(item, text)
    if not (item and item.older) then return text end
    return (text and text .. "\n" or "") .. Text.older
end

-- The counts behind a chance, for the text under the mouse.
function Format.tally(mob)
    if not mob.chance then
        return mob.opened == 0 and Text.nobody or Text.never:format(Format.count(mob.opened, Text.corpseOne, Text.corpses))
    end
    return (mob.rough and Text.rough or mob.weak and Text.weak or Text.tally):format(Format.count(mob.drops, Text.dropOne, Text.drops),
        Format.count(mob.opened, Text.corpseOne, Text.corpses))
end
function Format.worldTally(world)
    if not world.drops then return Text.mobsUnknown end
    return Text.worldTip:format(Format.count(world.drops, Text.dropOne, Text.drops), Format.number(world.kills))
end
