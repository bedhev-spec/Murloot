-- The key that opens the window on the item under the mouse. Bindings.xml declares it; the player chooses the key in the game's options.
local _, ns = ...
local Text, Finder = ns.Text, ns.Finder
local HoverKey = {}
ns.HoverKey = HoverKey

-- The item this tooltip shows, as a link for the search, or nil. The game refuses the question for some buffs in a fight.
local function item(tip)
    local _, name, _, id = pcall(TooltipUtil.GetDisplayedItem, tip)
    return tip:IsVisible() and id and ("|Hitem:%d|h[%s]|h"):format(id, name or id) or nil
end

-- The tooltip at the mouse first, then the one a click on a chat link leaves open. Without an item the window just opens.
function HoverKey.press()
    local found = item(GameTooltip) or item(ItemRefTooltip) or ""
    C_Timer.After(0, function() Finder.open(found) end) -- on the next frame, or the key would also type its letter in the search field
end

BINDING_NAME_MURLOOT_ITEM = Text.key
MurlootItemKey = HoverKey.press
