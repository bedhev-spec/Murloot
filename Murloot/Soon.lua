-- Many events can come in one frame: a function made here runs once, on the next one.
local _, ns = ...
local Soon = {}
ns.Soon = Soon

function Soon.once(run)
    local waiting = false
    return function()
        if waiting then return end
        waiting = true
        C_Timer.After(0, function()
            waiting = false
            run()
        end)
    end
end
