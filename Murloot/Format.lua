-- Numbers as the player reads them, in the client's language.
local _, ns = ...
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
