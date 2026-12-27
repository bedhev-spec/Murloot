-- The key for the item under the mouse. The game calls MurlootItemKey, as modules_test.py checks in Bindings.xml.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal
local function key() MurlootItemKey() end
local function field(session)
    for _, frame in ipairs(session.frames) do if frame.kind == "EditBox" then return frame end end
end
local function shows(words) return support.find(words) ~= nil end
local function point(session, item)
    GameTooltip:SetOwner(UIParent)
    GameTooltip.item = item
    key()
    session.wait(.2)
end

-- The game shows this name in its list of keys. Murloot sets no key by itself.
local s = support.login()
equal(BINDING_NAME_MURLOOT_ITEM, "Find the item under the mouse")

-- Without an item it opens the window, ready to type. The letter of the key itself comes first and must not land in the field.
key()
equal(MurlootWindow, nil)
s.wait(0)
assert(MurlootWindow:IsVisible() and field(s).focused and field(s):GetText() == "")
MurlootWindow:Hide()

-- An item under the mouse. The keys stay with the game.
point(s, { "Wool Cloth", 2592 })
assert(shows("Wool Cloth") and shows("1 item") and not field(s).focused)
-- Its sheet and mobs are there without a click.
equal(s.ns.Detail.id(), 2592)
assert(not shows(s.ns.Text.pick))
-- Another one while the window is open, and one that Murloot has no name for, also when the game has not told its name yet.
point(s, { "Linen Cloth", 2589 })
assert(shows("Linen Cloth") and not shows("Wool Cloth"))
equal(s.ns.Detail.id(), 2589)
-- The player then types beside the link: that name counts, and the item leaves the right side.
field(s):SetText(field(s):GetText() .. "wool")
s.wait(.2)
assert(shows("Wool Cloth") and not shows("Linen Cloth") and shows(s.ns.Text.pick))
point(s, { "Strange Thing", 99999 })
assert(shows("Strange Thing") and shows("1 item"))
point(s, { nil, 99998 })
assert(shows("99998"))

-- The item is the one at the time of the press.
GameTooltip.item = { "Wool Cloth", 2592 }
key()
GameTooltip:Hide()
GameTooltip.item = nil
s.wait(.2)
assert(shows("Wool Cloth"))

-- A chat link left open counts when the mouse is on nothing, or on something that is no item. A closed one does not.
s = support.login()
ItemRefTooltip.item = { "Linen Cloth", 2589 }
key()
s.wait(.2)
equal(field(s):GetText(), "")
MurlootWindow:Hide()
ItemRefTooltip:Show()
point(s, nil)
assert(shows("Linen Cloth"))
point(s, { "Wool Cloth", 2592 })
assert(shows("Wool Cloth") and not shows("Linen Cloth"))
-- What a hidden tooltip showed last is no item under the mouse.
GameTooltip:Hide()
key()
s.wait(.2)
assert(shows("Linen Cloth"))

-- In a fight the game can refuse to tell what a tooltip shows.
s = support.login()
point(s, "refused")
assert(MurlootWindow:IsVisible() and field(s):GetText() == "")

out("ok")
