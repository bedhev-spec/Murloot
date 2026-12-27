-- The minimap button: its place on the edge, moving it, and opening the window.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

local function login(options)
    local session = support.login(options)
    return Minimap.children[1], session
end
-- Its middle, from the middle of the minimap.
local function at(button)
    local point = button.points.CENTER
    equal(point.target, Minimap)
    return point.x, point.y
end
local function near(got, expected) assert(math.abs(got - expected) < .001, ("expected %s, got %s"):format(expected, got)) end
local function degrees(button)
    local x, y = at(button)
    near(math.sqrt(x * x + y * y), Minimap:GetWidth() / 2)
    return math.deg(math.atan(y, x)) % 360
end

-- It starts beside the buttons of WhoWho and Murgold, 25 degrees from the nearest, and saves nothing by itself.
local button, s = login()
near(degrees(button), 175)
equal(MurlootDB.minimap.angle, nil)
assert(button:GetWidth() == 32 and button:GetHeight() == 32)
equal(button.normal, "Interface\\AddOns\\Murloot\\Media\\Minimap")
equal(button.light.file, button.normal)

-- A click opens the window; the text under the mouse says what it does.
button:enter()
equal(GameTooltip.text, "Murloot\nClick to open. Drag to move.")
equal(GameTooltip.side, "ANCHOR_LEFT") -- the minimap is on the right of the screen
button:leave()
equal(GameTooltip.text, nil)
equal(MurlootWindow, nil)
button:click()
assert(MurlootWindow:IsVisible() and support.find("Type at least 2 letters of an item name.\nEnglish and French both work."))
button:click()
assert(MurlootWindow:IsVisible())
equal(#UISpecialFrames, 1)

-- It follows the mouse around the edge while it is dragged, and only then.
local function drag(x, y)
    s.cursor = { x, y }
    button.scripts.OnDragStart(button)
    s.draw()
end
equal(button.registerfordrag, "LeftButton")
drag(1200, 650)
near(degrees(button), 90)
s.cursor = { 1100, 600 }
s.draw()
near(degrees(button), 180)
button.scripts.OnDragStop(button)
s.cursor = { 1200, 0 }
s.draw()
near(degrees(button), 180)
equal(button.scripts.OnUpdate, nil)

-- The minimap closes during a drag, so the game may never tell the end of it.
drag(1250, 600)
Minimap:Hide()
Minimap:Show()
s.cursor = { 1200, 0 }
s.draw()
near(degrees(button), 0)

-- The place stays after a restart, and follows another size of the minimap.
drag(1250, 550)
button.scripts.OnDragStop(button)
MurlootDB.hidden = { elite = true }
button, s = login({ saved = MurlootDB })
near(degrees(button), 315)
drag(1250, 550)
equal(MurlootDB.hidden.elite, true)
Minimap:SetSize(300, 300)
Minimap.scripts.OnSizeChanged(Minimap)
near(degrees(button), 315)

-- A minimap with its own scale, in an interface with another one. The cursor is told in pixels of the screen.
button, s = login({ mapScale = 3 })
UIParent:SetScale(.5)
drag(1.5 * 1250, 1.5 * 650)
near(degrees(button), 45)

-- A damaged saved table cannot stop it.
for _, saved in ipairs({ 5, { minimap = 7 }, { minimap = { angle = "x" } } }) do near(degrees(login({ saved = saved })), 175) end

out("ok")
