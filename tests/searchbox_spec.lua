-- The search field: one search per change, after a pause, never for a closed window.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

for _, late in ipairs({ false, true }) do -- the client may tell a changed text at once or on the next frame
    local s = support.login({ lateText = late })
    local searches, find = {}, s.ns.Search.find
    s.ns.Search.find = function(typed)
        searches[#searches + 1] = typed
        return find(typed)
    end
    SlashCmdList.MURLOOT("wool")
    equal(table.concat(searches, ","), "wool") -- at once, the first list is never empty
    s.wait(1)
    equal(#searches, 1)

    local box, clear, hint
    for _, frame in ipairs(s.frames) do box = box or frame.kind == "EditBox" and frame end
    for _, child in ipairs(box.children) do hint = child end
    for _, child in ipairs(box.parent.children) do clear = child.kind == "Button" and child or clear end
    equal(hint.text, "Item name, in English or French")
    assert(not hint.shown and clear.shown)

    -- Each key starts the pause again.
    box:SetFocus()
    for _, typed in ipairs({ "l", "li", "lin", "line" }) do
        box:typed(typed)
        s.wait(.06)
    end
    equal(#searches, 1)
    s.wait(.06)
    equal(table.concat(searches, ","), "wool,line")

    -- A text typed and taken back within the pause is not searched again.
    box:typed("linen")
    s.wait(.05)
    box:typed("line")
    s.wait(1)
    equal(#searches, 2)

    -- Closed within the pause: no search. The text is searched when the window opens again, once.
    box:typed("silk")
    s.wait(.05)
    MurlootWindow:Hide()
    s.wait(1)
    equal(#searches, 2)
    SlashCmdList.MURLOOT("")
    equal(table.concat(searches, ","), "wool,line,silk")
    s.wait(1)
    equal(#searches, 3)
    -- The same when the whole interface is hidden and comes back.
    box:typed("sold")
    s.wait(0)
    UIParent:Hide()
    s.wait(1)
    equal(#searches, 3)
    UIParent:Show()
    equal(table.concat(searches, ","), "wool,line,silk,sold")
    -- Opened again as it was: nothing to search.
    MurlootWindow:Hide()
    SlashCmdList.MURLOOT("")
    s.wait(1)
    equal(#searches, 4)
    -- Closed in the same frame as the last key.
    box:SetFocus()
    box:typed("wool")
    MurlootWindow:Hide()
    s.wait(1)
    equal(#searches, 4)
    SlashCmdList.MURLOOT("")
    equal(#searches, 5)

    -- The cross empties the field and leaves the player in it.
    box:ClearFocus()
    clear:enter()
    clear:click()
    assert(box.focused and box:GetText() == "")
    s.wait(1)
    equal(#searches, 6)
    assert(hint.shown and not clear.shown)
    box:press("Enter")
    assert(not box.focused)
end

-- The border is gold only while the player types.
local s = support.login()
SlashCmdList.MURLOOT("")
local box
for _, frame in ipairs(s.frames) do box = box or frame.kind == "EditBox" and frame end
local function lit()
    local count = 0
    for _, piece in ipairs(box.parent.children) do
        if piece.kind == "Texture" and piece.shown and piece.setblendmode == "ADD" then count = count + 1 end
    end
    return count
end
equal(lit(), 9)
for _, child in ipairs(box.parent.children) do assert(child.kind ~= "Button" or not child.shown, "nothing to clear yet") end
box:ClearFocus()
equal(lit(), 0)
-- A click in the field keeps the keys there. Anywhere else, also in the game world, it gives them back to the game.
for _, place in ipairs({ MurlootWindow, false }) do
    box:SetFocus()
    s.press(box)
    s.press(box.parent)
    assert(box.focused)
    s.press(place or nil)
    assert(not box.focused)
end
equal(box.events.GLOBAL_MOUSE_DOWN, nil) -- listens only while the player types

out("ok")
