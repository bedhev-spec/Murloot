-- When a text field has the keys. The game leaves them there after a click elsewhere, so the player could not walk.
local _, ns = ...
local Window = ns.Window
local KeyFocus = {}
ns.KeyFocus = KeyFocus

-- field: the frame around the box, where a click keeps the keys. changed(on) runs when the box gets or loses them.
function KeyFocus.attach(box, field, changed)
    box:SetAutoFocus(false)
    box:SetScript("OnEditFocusGained", function()
        box:RegisterEvent("GLOBAL_MOUSE_DOWN")
        changed(true)
    end)
    box:SetScript("OnEditFocusLost", function()
        box:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        changed(false)
    end)
    box:SetScript("OnEvent", function()
        if not field:IsMouseOver() then box:ClearFocus() end
    end)
    box:SetScript("OnEscapePressed", Window.close)
end
