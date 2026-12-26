-- Loads Murloot_Data when it is first needed: names and drops are big, so nothing of them is held from login on.
local _, ns = ...
local Data = {}
ns.Data = Data
local FORMAT = 1 -- of the files, set by tools/datafile.py

-- True once Data.names and Data.drops are there. Otherwise false and the game's reason, or no reason when the files
-- themselves are damaged or do not fit this version. Nothing tries again by itself, but the player can.
function Data.load()
    if Data.names then return true end
    local loaded, reason = C_AddOns.LoadAddOn("Murloot_Data")
    if Data.names then return true end -- another addon typed /murloot while the files were loading
    if not loaded then return false, tostring(reason) end
    local names, drops = MurlootNames, MurlootDrops
    MurlootNames, MurlootDrops = nil, nil
    -- The game says "loaded" even after an error in a file, and an update can replace files while it runs.
    if not names or not drops or names.format ~= FORMAT or drops.format ~= FORMAT then return false end
    Data.names, Data.drops = names, drops
    return true
end

-- The number of mobs with recorded drops. Their text starts with an empty line.
function Data.mobs()
    local _, breaks = Data.drops.mobs:gsub("\n", "")
    return breaks - 1
end
