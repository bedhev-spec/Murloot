-- The window: /murloot, the item data it needs, its place, and how it opens and closes.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal
local function open(typed) SlashCmdList.MURLOOT(typed or "") end
local function shows(text) return support.find(text) ~= nil end
local START = "Type at least 2 letters of an item name.\nEnglish and French both work."

-- Nothing at login; the first opening makes the window and loads the data. Opening it again makes and loads nothing.
local s = support.login()
equal(SLASH_MURLOOT1, "/murloot")
equal(s.loads, 0)
equal(MurlootWindow, nil)
open("   ")
equal(s.loads, 1)
assert(MurlootWindow:IsVisible() and shows(START) and shows("Choose an item to see its sheet\nand every mob that drops it."))
assert(shows("Drop chances: Forever Drop Tables contributors, CC BY-SA 4.0, and Efficient Games, CC BY 4.0 · 26 December 2026 · 6 mobs"))
for _, texture in ipairs(MurlootWindow.children) do -- the game's stone is grey and too light
    if (texture.file or ""):find("Rock") then equal(texture.setvertexcolor, .72) end
end
local made, box = #s.frames, nil
for _, frame in ipairs(s.frames) do box = box or frame.kind == "EditBox" and frame end
assert(box.focused, "without a name the player can type at once")
MurlootWindow:Hide()
assert(not box.focused)
open("wool")
s.wait(.2)
assert(shows("Wool Cloth") and shows("1 item") and not box.focused, "with a name the keys stay with the game")
equal(s.loads, 1)
local rows = 0
for place = made + 1, #s.frames do if s.frames[place].kind == "Button" then rows = rows + 1 end end
equal(rows, 1) -- the row of the one result
s.ns.Data.mobs = function() error("the mobs are counted again") end
open()

-- Escape: from the game, and from the field.
equal(#UISpecialFrames, 1)
equal(_G[UISpecialFrames[1]], MurlootWindow)
box:SetFocus()
box:press("Escape")
assert(not MurlootWindow:IsShown())
-- It opens as it was left, and the close button works.
open()
assert(shows("Wool Cloth") and box:GetText() == "wool")
for _, frame in ipairs(s.frames) do if frame.setnormalatlas then frame:click() end end
assert(not MurlootWindow:IsShown())

-- Without the data the window says why. Opening again tries again, also while it is still open.
for reason, words in pairs({ DISABLED = "Disabled", MISSING = "MISSING", [false] = "nil" }) do
    s = support.login({ answer = { false, reason or nil } })
    open("wool")
    s.wait(1)
    local text = "The item data could not be loaded (" .. words .. "). Check that the addon \"Murloot Data\" is installed and enabled, then restart the game."
    assert(shows(text))
    equal(s.loads, 1) -- not by itself
    s.options.answer = nil
    open()
    equal(s.loads, 2)
    assert(shows("Wool Cloth") and not shows(text))
end
s = support.login({ data = function() end })
open()
assert(shows("The item data is damaged or does not fit this version. Install Murloot again, then restart the game."))

-- Its place: in the middle, then where the player left it, also on a smaller screen.
s = support.login()
open()
local function place() return MurlootWindow.points.CENTER.x, MurlootWindow.points.CENTER.y end
local function inMiddle()
    local x, y = place()
    assert(x == 0 and y == 0)
end
inMiddle()
equal(MurlootWindow:GetScale(), 1)
local function drag(x, y) MurlootWindow:drag(x, y) end
drag(700, 400)
MurlootWindow.scripts.OnDragStop(MurlootWindow)
equal(MurlootDB.position.x, 700 - 1365 / 2)
equal(MurlootDB.position.y, 400 - 768 / 2)
drag(600, 300) -- closed with the mouse button still down
MurlootWindow:Hide()
equal(MurlootWindow.moves, false)
equal(MurlootWindow.setuserplaced, false) -- the game does not write the place in its own file
equal(MurlootDB.position.x, 600 - 1365 / 2)
MurlootWindow.center = { 1, 1 }
MurlootWindow.scripts.OnDragStop(MurlootWindow) -- the game may tell it after that: the place stays
equal(MurlootDB.position.x, 600 - 1365 / 2)
open() -- only the saved place counts, not the one the game gave while it moved
equal(MurlootWindow:span(1), 600 - 1100 / 2)
MurlootWindow:Hide()
UIParent:SetSize(912, 720) -- another size of the screen, chosen while the game runs
open()
equal(MurlootWindow:span(1), 912 / 2 + (600 - 1365 / 2) / .8 - 1100 / 2)

s = support.login({ saved = MurlootDB, screen = { 912, 720 } })
open()
equal(MurlootWindow:GetScale(), .8)
local x, y = place()
equal(x, (600 - 1365 / 2) / .8)
equal(y, (300 - 768 / 2) / .8)
drag(500, 450)
MurlootWindow.scripts.OnDragStop(MurlootWindow)
equal(MurlootDB.position.x, 500 * .8 - 456)
equal(MurlootDB.position.y, 450 * .8 - 360)

-- A screen that is wide but not high.
s = support.login({ screen = { 1365, 576 } })
open()
equal(MurlootWindow:GetScale(), .8)

-- An item link typed after the command finds that item.
s = support.login()
open("|cffffffff|Hitem:2592::::::::20:::::|h[Wool Cloth]|h|r")
s.wait(.2)
assert(shows("Wool Cloth") and shows("1 item"))
-- A command while the whole interface is hidden: nothing to type in, and the data that came meanwhile shows afterwards.
s = support.login({ answer = { false, "DISABLED" } })
open("wool")
UIParent:Hide()
s.options.answer = nil
open("wool")
open()
UIParent:Show()
assert(shows("Wool Cloth") and shows("1 item"))
assert(MurlootWindow.raise, "over the other windows")

-- Nothing in the saved table can stop the window.
for _, saved in ipairs({ 5, "x", { position = 7, hidden = "all" }, { position = { x = "1", y = 2 }, hidden = { elite = 1 } },
    { position = { x = 1, y = "2" } } }) do
    support.login({ saved = saved })
    open("linen")
    inMiddle()
end

out("ok")
