-- Loads Murloot_Data when it is first needed: names and drops are big, so nothing of them is held from login on.
local _, ns = ...
local Data = {}
ns.Data = Data
local loaded, reason

-- True, or false and the game's reason. The answer is final until /reload: the game cannot enable an addon before that.
function Data.load()
    if loaded == nil then
        loaded, reason = C_AddOns.LoadAddOn("Murloot_Data")
        loaded = loaded == true
    end
    return loaded, reason
end
