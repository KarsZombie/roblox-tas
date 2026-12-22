local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config, State = ...

local Player = {}
local active = false
local connection = nil
local prevFpsCap = nil

local ID_TO_STATE = {
    [0] = Enum.HumanoidStateType.Running,
    [1] = Enum.HumanoidStateType.Jumping,
    [2] = Enum.HumanoidStateType.Freefall,
    [3] = Enum.HumanoidStateType.Landed,
    [4] = Enum.HumanoidStateType.Climbing,
    [5] = Enum.HumanoidStateType.Swimming,
    [6] = Enum.HumanoidStateType.Seated,
    [7] = Enum.HumanoidStateType.PlatformStanding,
    [8] = Enum.HumanoidStateType.Ragdoll,
    [9] = Enum.HumanoidStateType.GettingUp,
    [10] = Enum.HumanoidStateType.Dead,
}

local function unpack_cframe(f)
    return CFrame.new(
        f[1], f[2], f[3],
        f[4], f[5], f[6],
        f[7], f[8], f[9],
        f[10], f[11], f[12]
    )
end

local function adjust_animations(hum, speed)
    if not hum.Animator then return end
    local tracks = hum.Animator:GetPlayingAnimationTracks()
    for _, track in ipairs(tracks) do
        local lower = track.Name:lower()
        if lower:find("walk") or lower:find("run") then
            local factor = math.clamp(speed / 16, 0.1, 5)
            track:AdjustSpeed(factor)
        end
    end
end

function Player.play(frames, onFinish)
    if active then return false end
    if State.current ~= "IDLE" then return false end
    if not frames or #frames < 2 then return false end

    local char = Players.LocalPlayer.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return false end

    local orig = {
        anchored = hrp.Anchored,
        autoRotate = hum.AutoRotate,
        walkSpeed = hum.WalkSpeed,
        jumpPower = hum.JumpPower,
        jumpHeight = hum.JumpHeight,
    }

    hrp.Anchored = true
    hum.AutoRotate = false
    hum.WalkSpeed = 0
    hum.JumpPower = 0
    hum.JumpHeight = 0

    local ok, cap = pcall(getfpscap)
    if ok and cap and cap > 0 then
        prevFpsCap = cap
    end
    pcall(setfpscap, Config.FPS_CAP)

    active = true
    State.frames = frames
    State.frameIndex = 1
    State.set("PLAYBACK")

    local startTime = os.clock()
    local duration = (#frames - 1) * Config.DT
    local lastPos = unpack_cframe(frames[1]).Position
    local finished = false

    local function finish()
        if finished then return end
        finished = true

        if connection then
            connection:Disconnect()
            connection = nil
        end
        active = false

        hrp.Anchored = orig.anchored
        hum.AutoRotate = orig.autoRotate
        hum.WalkSpeed = orig.walkSpeed
        hum.JumpPower = orig.jumpPower
        hum.JumpHeight = orig.jumpHeight

        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero

        if prevFpsCap then
            pcall(setfpscap, prevFpsCap)
            prevFpsCap = nil
        end

        State.reset()
        if onFinish then pcall(onFinish) end
    end

    connection = RunService.Heartbeat:Connect(function()
        if not active then finish() return end
        if not hrp.Parent or not hum.Parent then finish() return end

        local elapsed = os.clock() - startTime
        if elapsed >= duration then
            hrp.CFrame = unpack_cframe(frames[#frames])
            finish()
            return
        end

        local realIdx = elapsed / Config.DT + 1
        local idx = math.clamp(math.floor(realIdx), 1, #frames - 1)
        local alpha = realIdx - idx
        local f1 = frames[idx]
        local f2 = frames[idx + 1]

        local cf1 = unpack_cframe(f1)
        local cf2 = unpack_cframe(f2)
        local newCF = cf1:Lerp(cf2, alpha)
        hrp.CFrame = newCF

        local speed = (newCF.Position - lastPos).Magnitude / Config.DT
        lastPos = newCF.Position

        local stateEnum = ID_TO_STATE[f1[13]]
        if stateEnum then
            pcall(function() hum:ChangeState(stateEnum) end)
        end

        adjust_animations(hum, speed)
        State.frameIndex = idx
    end)

    return true
end

function Player.stop()
    if not active then return end
    active = false
    if connection then
        connection:Disconnect()
        connection = nil
    end
    if prevFpsCap then
        pcall(setfpscap, prevFpsCap)
        prevFpsCap = nil
    end
    State.reset()
end

function Player.isActive()
    return active
end

return Player
