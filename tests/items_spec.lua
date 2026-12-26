-- What the game knows about an item: icon, rarity and sheet, asked once, drawn once per frame, never for a closed window.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

local s, ns
local function open(typed, options)
    s = support.login(options)
    ns = s.ns
    SlashCmdList.MURLOOT(typed)
    s.wait(.2)
end
local function row(name)
    for _, frame in ipairs(s.frames) do
        if frame.kind == "Button" and frame.result and frame:IsVisible() and frame.result.name == name then return frame end
    end
end
-- How often something ran since the last question.
local function counted(module, name)
    local count, run = 0, ns[module][name]
    ns[module][name] = function(...)
        count = count + 1
        return run(...)
    end
    return function()
        local before = count
        count = 0
        return before
    end
end

-- Asked for the rows on screen only, once per item; white with a question mark until the answer.
open("linen")
equal(table.concat(s.asked, ","), "2589,2996,2581")
local cloth = row("Linen Cloth")
equal(cloth.name.color[1], 1)
equal(cloth.icon.picture.file, "Interface\\Icons\\INV_Misc_QuestionMark")
local painted = counted("Items", "paint")
s.answer(2589, 3)
s.answer(2996, 2)
s.answer(2581) -- the game does not know it: that is an answer too
s.answer(12345, 4) -- asked by another addon
equal(painted(), 0)
s.wait(0)
equal(painted(), 3) -- three answers, one drawing of the three rows
equal(cloth.name.color[1], .3)
equal(cloth.icon.edge.color[1], .3)
equal(cloth.icon.picture.file, "icon2589")
s.wait(1)
equal(painted(), 0)
MurlootWindow:Hide()
SlashCmdList.MURLOOT("linen cloth")
s.wait(.2)
equal(#s.asked, 3)

-- An answer inside the request itself is drawn once, on the next frame.
s = support.login()
local ask = C_Item.RequestLoadItemDataByID
C_Item.RequestLoadItemDataByID = function(id)
    ask(id)
    s.answer(id, 4)
end
SlashCmdList.MURLOOT("linen")
s.wait(.2)
equal(row("Linen Cloth").name.color[1], .4)
equal(#s.asked, 3)

-- Answers for a closed window draw nothing; opening it draws what is known.
open("linen")
painted = counted("Items", "paint")
MurlootWindow:Hide()
s.answer(2589, 3)
s.wait(1)
equal(painted(), 0)
SlashCmdList.MURLOOT("")
equal(row("Linen Cloth").name.color[1], .3)
-- Closed between the answer and the next frame.
s.answer(2996, 3)
MurlootWindow:Hide()
painted()
s.wait(1)
equal(painted(), 0)

-- The sheet of the chosen item is read again for its own news only.
open("linen")
row("Linen Cloth"):click()
local read = counted("ItemSheet", "show")
assert(support.find("Linen Cloth", MurlootWindow))
s.answer(2996, 2)
s.wait(0)
equal(read(), 0)
s.sheets[2589] = { dataInstanceID = 7, lines = { { leftText = "First" }, { leftText = "Second", rightText = "Right" } } }
s.answer(2589, 1)
s.wait(0)
equal(read(), 1)
assert(support.find("First") and support.find("Right"))
s.sheets[2589] = { dataInstanceID = 8, lines = { { leftText = "Third" } } }
s.event("TOOLTIP_DATA_UPDATE", 99) -- of another tooltip
s.wait(0)
equal(read(), 0)
s.event("TOOLTIP_DATA_UPDATE", 7)
s.event("TOOLTIP_DATA_UPDATE", 7)
s.wait(0)
equal(read(), 1)
assert(support.find("Third") and not support.find("Second") and not support.find("Right"))
s.event("TOOLTIP_DATA_UPDATE") -- the game can leave out which one
s.wait(0)
equal(read(), 1)
-- Another item is chosen before the next frame: the news of the first is not drawn over it.
s.event("TOOLTIP_DATA_UPDATE", 8)
row("Heavy Linen Bandage"):click()
s.wait(0)
assert(not support.find("Third"))
s.event("TOOLTIP_DATA_UPDATE", 8)
read()
s.wait(0)
equal(read(), 0)

out("ok")
