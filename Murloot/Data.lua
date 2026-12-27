-- Loads Murloot_Data when it is first needed: names, sources and drops are big, so nothing of them is held from login on.
local _, ns = ...
local Data = {}
ns.Data = Data
local FORMAT = 2 -- of the files, set by tools/datafile.py

-- True once Data.names, Data.sources and Data.drops are there. Otherwise false and the game's reason, or no reason when the files
-- themselves are damaged or do not fit this version. Nothing tries again by itself, but the player can.
function Data.load()
    if Data.names then return true end
    local loaded, reason = C_AddOns.LoadAddOn("Murloot_Data")
    if Data.names then return true end -- another addon typed /murloot while the files were loading
    if not loaded then return false, tostring(reason) end
    local names, sources, drops = MurlootNames, MurlootSources, MurlootDrops
    MurlootNames, MurlootSources, MurlootDrops = nil, nil, nil
    -- The game says "loaded" even after an error in a file, and an update can replace files while it runs.
    local function fits(data) return data and data.format == FORMAT end
    if not (fits(names) and fits(sources) and fits(drops)) then return false end
    Data.names, Data.sources, Data.drops = names, sources, drops
    return true
end

-- The number of mobs with recorded drops. Their text starts with an empty line.
function Data.mobs()
    local _, breaks = Data.drops.mobs:gsub("\n", "")
    return breaks - 1
end
