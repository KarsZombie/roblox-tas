-- Config TAS

local function detectDataRoot()
    local ok, path = pcall(function()
        if type(getsafedir) == "function" then
            return getsafedir()
        end
    end)
    if ok and type(path) == "string" and path ~= "" then
        return path:gsub("/+$", "") .. "/tas_data"
    end

    local ok2, path2 = pcall(function()
        if type(get_safe_dir) == "function" then
            return get_safe_dir()
        end
    end)
    if ok2 and type(path2) == "string" and path2 ~= "" then
        return path2:gsub("/+$", "") .. "/tas_data"
    end

    local g = getgenv()
    if g and type(g.getsafedir) == "function" then
        local ok3, path3 = pcall(g.getsafedir)
        if ok3 and type(path3) == "string" and path3 ~= "" then
            return path3:gsub("/+$", "") .. "/tas_data"
        end
    end

    return "/storage/emulated/0/Delta/Workspace/tas_data"
end

local ROOT = detectDataRoot()

local Config = {
    RATE = 60,
    DT = 1 / 60,
    FPS_CAP = 60,
    PATHS = {
        root = ROOT,
        recordings = ROOT .. "/recordings",
    },
}

return Config
