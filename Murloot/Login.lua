-- At login the saved choices are there, so the ways into the window can be made. The window itself waits for its first opening.
local _, ns = ...
local MinimapButton, GameOptions = ns.MinimapButton, ns.GameOptions

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    MinimapButton.create()
    GameOptions.register()
end)
