-- The page in the game's options: what it says, and the way from there to the window.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

local function button()
    for _, child in ipairs(SettingsPanel.children[1].children) do if child.kind == "Button" then return child end end
end

-- Empty until the player looks at it.
local s = support.login()
equal(s.option.name, "Murloot")
equal(#s.option.page.children, 0)
assert(not s.option.page:IsShown())
s.openOptions()
equal(table.concat(support.texts(SettingsPanel), "|"),
    "Murloot|Where does this item drop?|Version 9.8.7-rc.6|Type /murloot, or click the murloc on the minimap.\n" ..
    "You can also choose a key under Keybindings, then press it over an item.")
equal(button().text, "Open Murloot")
-- Everything inside the page, one under the other.
local top = select(2, SettingsPanel.children[1]:span(2))
for _, child in ipairs(s.option.page.children) do
    local low, high = child:span(2)
    assert(high <= top)
    top = low
end
assert(top >= SettingsPanel.children[1]:span(2))

-- Looking again fills nothing twice.
local made = #s.option.page.children
SettingsPanel:Hide()
s.openOptions()
equal(#s.option.page.children, made)

-- The button opens the window and closes the options over it.
button():click()
assert(MurlootWindow:IsVisible() and not SettingsPanel:IsShown())

-- In a fight, or with changes the game would ask about, the options stay open. The window waits behind them.
for _, case in ipairs({ "fight", "asks" }) do
    s = support.login()
    s[case] = true
    s.openOptions()
    button():click()
    assert(MurlootWindow:IsVisible() and SettingsPanel:IsShown())
end

-- With a gamepad there is no button, and it comes back with the mouse.
s = support.login({ locale = "frFR" })
s.gamepad = true
s.openOptions()
assert(not button():IsShown() and support.find(s.ns.Text.ways, SettingsPanel))
SettingsPanel:Hide()
s.gamepad = nil
s.openOptions()
assert(button():IsShown())

out("ok")
