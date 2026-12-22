local State = {
    current = "IDLE",
    frames = {},
    frameIndex = 0,
    recording = {},
    listeners = {},
}

function State.set(new)
    local old = State.current
    if old == new then return end
    State.current = new
    for _, fn in ipairs(State.listeners) do
        pcall(fn, new, old)
    end
end

function State.onChange(fn)
    table.insert(State.listeners, fn)
    return function()
        for i, f in ipairs(State.listeners) do
            if f == fn then
                table.remove(State.listeners, i)
                break
            end
        end
    end
end

function State.reset()
    State.frames = {}
    State.recording = {}
    State.frameIndex = 0
    State.set("IDLE")
end

return State
