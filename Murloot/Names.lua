-- Names of items and mobs in the client's language, from the names text of Murloot_Data.
local _, ns = ...
local Data, Lines = ns.Data, ns.Lines
local Names = {}
ns.Names = Names
local french = GetLocale() == "frFR"

-- The usual capitals, the same rule as in tools/names.py: a name that follows it is stored only in lower case.
local small = { of = true, the = true, ["and"] = true, to = true, ["in"] = true, a = true, ["for"] = true, with = true, from = true, on = true }
local function capital(word) return word:sub(1, 1):upper() .. word:sub(2) end
local function english(folded)
    return (folded:gsub("()([^ ]+)", function(place, word) return place > 1 and small[word] and word or capital(word) end))
end

-- line: an item line without its code. The name in the client's language, then in the other one when there are two.
function Names.item(line)
    local folded, foldedFr, name, nameFr = line:match("^([^|]*)|([^|]*)|([^|]*)|(.*)$")
    if name == "" then name = english(folded) end
    if foldedFr == "" then return name end
    if nameFr == "" then nameFr = capital(foldedFr) end
    if french then return nameFr, name end
    return name, nameFr
end

-- The folded name in the client's language, from the two folded names of a line. Results are sorted by it.
function Names.folded(name, nameFr) return french and nameFr ~= "" and nameFr or name end

local ranks = { [""] = "normal", ["1"] = "elite", ["2"] = "rareElite", ["3"] = "boss", ["4"] = "rare" }

-- Name, lowest level, highest level, game area and rank of a mob; each can be nil. A mob can have a line without a name.
function Names.mob(code)
    local line = Lines.get(Data.names.mobs, code)
    if not line then return nil end
    local name, nameFr, low, high, area, rank = line:match("^([^|]*)|?([^|]*)|?(%d*)|?(%d*)|?(%d*)|?(.?)$")
    return french and nameFr ~= "" and nameFr or name ~= "" and name or nil, tonumber(low), tonumber(high), tonumber(area), ranks[rank]
end
