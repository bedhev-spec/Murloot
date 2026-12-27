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

-- The button opens the window in front of the options, which stay as they are.
button():click()
assert(MurlootWindow:IsVisible() and MurlootWindow.raise and SettingsPanel:IsShown())

-- With a gamepad there is no button. It follows a change of device, also while the page is closed.
s = support.login({ locale = "frFR" })
s.gamepad = true
s.openOptions()
assert(not button():IsShown() and support.find(s.ns.Text.ways, SettingsPanel))
s.event("INPUT_DEVICE_INTERFACE_TRANSITION", 0, 1)
assert(button():IsShown())
SettingsPanel:Hide()
s.event("INPUT_DEVICE_INTERFACE_TRANSITION", 1, 0)
s.openOptions()
assert(not button():IsShown())

out("ok")
