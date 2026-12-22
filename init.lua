-- Roblox TAS — GitHub-native loader

local REPO = "KarsZombie/roblox-tas"

local SOURCES = {
    "https://cdn.jsdelivr.net/gh/" .. REPO .. "@main/",
    "https://raw.githubusercontent.com/" .. REPO .. "/main/",
}

local cache = {}

local function fetchModule(relPath)
    local errors = {}
    for i, base in ipairs(SOURCES) do
        local url = base .. relPath .. "?nc=" .. math.random(1, 999999) .. "_" .. i
        local ok, result = pcall(game.HttpGet, game, url)
        if ok and result and result ~= "" then
            return result
        end
        table.insert(errors, base .. " -> " .. tostring(result))
    end
    error("[TAS] Failed to fetch " .. relPath .. ":\n" .. table.concat(errors, "\n"))
end

local function load(relPath, ...)
    if cache[relPath] then return cache[relPath] end
    local src = fetchModule(relPath)
    local fn, err = loadstring(src, relPath)
    if not fn then
        error("[TAS] Syntax error in " .. relPath .. ": " .. tostring(err))
    end
    local ok, result = pcall(fn, ...)
    if not ok then
        error("[TAS] Runtime error in " .. relPath .. ": " .. tostring(result))
    end
    cache[relPath] = result
    return result
end

local Config     = load("config.lua")
local State      = load("state.lua")
local Serializer = load("core/serializer.lua", Config)
local Recorder   = load("core/recorder.lua", Config, State)
local Player     = load("core/player.lua", Config, State)

assert(Config and State and Serializer and Recorder and Player, "[TAS] module load failed")

if not isfolder(Config.PATHS.root) then
    makefolder(Config.PATHS.root)
end
if not isfolder(Config.PATHS.recordings) then
    makefolder(Config.PATHS.recordings)
end

local TAS = {
    config = Config,
    state = State,
    recorder = Recorder,
    player = Player,
    serializer = Serializer,

    record = function()
        local ok = Recorder.start()
        if ok then
            print("[TAS] Recording started at " .. Config.RATE .. "Hz")
        else
            warn("[TAS] Cannot start recording (state=" .. State.current .. ")")
        end
        return ok
    end,

    stop = function(name)
        local frames = Recorder.stop()
        if not frames then
            warn("[TAS] Not recording")
            return nil
        end

        name = name or ("rec_" .. os.date("%Y%m%d_%H%M%S"))
        local path, err, size = Serializer.save(name, frames)
        if not path then
            warn("[TAS] Save failed: " .. tostring(err))
            return nil
        end

        print(("[TAS] Saved '%s' - %d frames, %.1fs, %dB"):format(
            name, #frames, (#frames - 1) * Config.DT, size or 0
        ))
        return name
    end,

    play = function(name)
        local data, err = Serializer.load(name)
        if not data then
            warn("[TAS] Load failed: " .. tostring(err))
            return false
        end

        local ok = Player.play(data.frames, function()
            print("[TAS] Playback finished: " .. name)
        end)

        if ok then
            print(("[TAS] Playing '%s' (%d frames, %.1fs)"):format(
                name, data.frameCount, data.duration
            ))
        else
            warn("[TAS] Cannot play (state=" .. State.current .. ")")
        end
        return ok
    end,

    stop_play = function()
        Player.stop()
    end,

    list = function()
        local names = Serializer.list()
        if #names == 0 then
            print("[TAS] No recordings")
            return names
        end
        for i, n in ipairs(names) do
            print(("[TAS] %d. %s"):format(i, n))
        end
        return names
    end,

    delete = function(name)
        local ok = Serializer.delete(name)
        print("[TAS] " .. (ok and "Deleted" or "Not found") .. ": " .. name)
        return ok
    end,
}

getgenv().TAS = TAS
print("[TAS] Storage: " .. Config.PATHS.root)
print("[TAS] Ready. API: getgenv().TAS")
print("[TAS] TAS.record() | TAS.stop('name') | TAS.play('name') | TAS.list() | TAS.delete('name')")
