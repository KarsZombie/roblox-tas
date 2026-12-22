local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config, State = ...

local Recorder = {}
local active = false
local connection = nil
local accumulated = 0
local prevFpsCap = nil

local STATE_TO_ID = {
    [Enum.HumanoidStateType.Running] = 0,
    [Enum.HumanoidStateType.Jumping] = 1,
    [Enum.HumanoidStateType.Freefall] = 2,
    [Enum.HumanoidStateType.Landed] = 3,
    [Enum.HumanoidStateType.Climbing] = 4,
    [Enum.HumanoidStateType.Swimming] = 5,
    [Enum.HumanoidStateType.Seated] = 6,
    [Enum.HumanoidStateType.PlatformStanding] = 7,
    [Enum.HumanoidStateType.Ragdoll] = 8,
    [Enum.HumanoidStateType.GettingUp] = 9,
    [Enum.HumanoidStateType.Dead] = 10,
}

local function capture()
    local char = Players.LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return nil end

    local c = { hrp.CFrame:GetComponents() }
    local stateId = STATE_TO_ID[hum:GetState()] or 0

    return {
        c[1], c[2], c[3],
        c[4], c[5], c[6],
        c[7], c[8], c[9],
        c[10], c[11], c[12],
        stateId,
    }
end

function Recorder.start()
    if active then return false end
    if State.current ~= "IDLE" then return false end

    active = true
    State.recording = {}
    State.frameIndex = 0
    accumulated = 0

    local ok, cap = pcall(getfpscap)
    if ok and cap and cap > 0 then
        prevFpsCap = cap
    end
    pcall(setfpscap, Config.FPS_CAP)

    connection = RunService.Heartbeat:Connect(function(dt)
        if not active then return end

        accumulated = accumulated + dt
        while accumulated >= Config.DT do
            accumulated = accumulated - Config.DT
            local f = capture()
            if f then
                table.insert(State.recording, f)
                State.frameIndex = #State.recording
            end
        end
    end)

    State.set("RECORDING")
    return true
end

function Recorder.stop()
    if not active then return nil end

    active = false
    if connection then
        connection:Disconnect()
        connection = nil
    end

    if prevFpsCap then
        pcall(setfpscap, prevFpsCap)
        prevFpsCap = nil
    end

    local frames = State.recording
    State.recording = {}
    State.set("IDLE")
    return frames
end

function Recorder.isActive()
    return active
end

return Recorder
