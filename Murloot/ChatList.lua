-- Search results in chat, until the window exists.
local _, ns = ...
local Text, Format, Drops, Search, Places = ns.Text, ns.Format, ns.Drops, ns.Search, ns.Places
local ChatList = {}
ns.ChatList = ChatList
local ITEMS, MOBS = 10, 5 -- lines at most

-- "Defias Pillager, 30.1% (94 of 312 corpses), level 14-15, Westfall". A "?" follows a chance with little data.
local function mobText(item, place)
    local mob = Drops.mob(item.codes[place], item.drops[place])
    local parts = { mob.name or Text.unnamed, ("%s%s (%s)"):format(Format.percent(mob.chance), mob.weak and " ?" or "",
        Text.tally:format(Format.number(mob.drops), Format.number(mob.opened))) }
    if mob.high then parts[#parts + 1] = Text.level:format(Format.levels(mob.low, mob.high)) end
    parts[#parts + 1] = Places.name(mob)
    return table.concat(parts, ", ")
end

local function sourceText(item)
    if not item then return Text.noDrop end
    local world = item.world
    if world then return Text.world:format(Format.levels(world.low, world.high), Format.oneIn(world.chance)) end
    local text = mobText(item, 1)
    return #item.codes == 1 and text or text .. ", " .. Text.others:format(Format.number(#item.codes - 1))
end

function ChatList.show(typed)
    local results = Search.find(typed)
    if not results then return print(Text.short) end
    if results.total == 0 then return print(Text.none) end
    local total, shown = Format.number(results.total), math.min(#results, ITEMS)
    print(results.total > shown and Text.first:format(total, shown) or Text.found:format(total))
    for place = 1, shown do
        local result = results[place]
        local item = Drops.item(result.code)
        local name = result.other and result.name .. " (" .. result.other .. ")" or result.name
        print(Text.pair:format(name, sourceText(item)))
        if results.total == 1 and item then -- one item only: its best mobs too
            for mob = 1, math.min(#item.codes, MOBS) do print("  " .. mobText(item, mob)) end
        end
    end
end
