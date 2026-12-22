local HttpService = game:GetService("HttpService")
local Config = ...

local Serializer = {}

local function try_encode(data)
    local json = HttpService:JSONEncode(data)

    local okC, compressed = pcall(lz4compress, json)
    if okC and compressed then
        local okE, encoded = pcall(base64_encode, compressed)
        if okE and encoded then
            return "LZ4:" .. encoded .. ":" .. tostring(#json)
        end
    end

    local okB, encoded = pcall(base64_encode, json)
    if okB and encoded then
        return "JSON:" .. encoded .. ":"
    end

    return nil
end

local function try_decode(payload)
    local tag, body, meta = payload:match("^(%u+):(.-):(.*)$")
    if not tag then return nil end

    if tag == "LZ4" then
        local origSize = tonumber(meta)
        if not origSize then return nil end
        local ok, result = pcall(function()
            local raw = base64_decode(body)
            return lz4decompress(raw, origSize)
        end)
        if ok and result then
            local okJ, data = pcall(function()
                return HttpService:JSONDecode(result)
            end)
            if okJ then return data end
        end
    elseif tag == "JSON" then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(base64_decode(body))
        end)
        if ok then return data end
    end

    return nil
end

function Serializer.save(name, frames, meta)
    if not frames or #frames < 1 then
        return nil, "empty frames"
    end

    local data = {
        version = 1,
        fps = Config.RATE,
        frameCount = #frames,
        duration = (#frames - 1) * Config.DT,
        meta = meta or {},
        frames = frames,
    }

    local encoded = try_encode(data)
    if not encoded then
        return nil, "encode failed"
    end

    local path = Config.PATHS.recordings .. "/" .. name .. ".tas"
    local ok, err = pcall(writefile, path, encoded)
    if not ok then
        return nil, "writefile: " .. tostring(err)
    end

    return path, nil, #encoded
end

function Serializer.load(name)
    local path = Config.PATHS.recordings .. "/" .. name .. ".tas"
    if not isfile(path) then
        return nil, "not found"
    end

    local encoded = readfile(path)
    if not encoded then
        return nil, "readfile failed"
    end

    local data = try_decode(encoded)
    if not data then
        return nil, "decode failed"
    end

    return data, nil
end

function Serializer.list()
    local result = {}
    local ok, files = pcall(listfiles, Config.PATHS.recordings)
    if not ok or not files then return result end

    for _, f in ipairs(files) do
        if f:sub(-4) == ".tas" then
            local name = f:match("([^/]+)%.tas$")
            if name then table.insert(result, name) end
        end
    end

    table.sort(result)
    return result
end

function Serializer.delete(name)
    local path = Config.PATHS.recordings .. "/" .. name .. ".tas"
    if isfile(path) then
        pcall(delfile, path)
        return true
    end
    return false
end

return Serializer
