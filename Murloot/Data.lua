-- Loads Murloot_Data when it is first needed: names and drops are big, so nothing of them is held from login on.
local _, ns = ...
local Data = {}
ns.Data = Data

-- True, or false and the game's reason. Loading again does nothing in the game, so no state is kept here:
-- a player who enables the data addon during the session can simply try again.
function Data.load()
    local loaded, reason = C_AddOns.LoadAddOn("Murloot_Data")
    return loaded == true, reason
end
