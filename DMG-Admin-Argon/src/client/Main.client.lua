-- Entry client script for DMG.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent.UI)
local Config = require(ReplicatedStorage.Shared.Config)
local DMGGlass = require(script.Parent.DMGGlass)

local plr = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "DMG_Client"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.Parent = plr:WaitForChild("PlayerGui")

UI:Init(gui)

-- lazy load glass
local glass
local bootReady = false
local function splashAndPreload()
    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromScale(1,1)
    frame.BackgroundColor3 = Color3.new()
    frame.BackgroundTransparency = 1
    frame.Parent = gui

    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.fromScale(1,1)
    lbl.Font = Enum.Font.GothamBlack
    lbl.TextSize = 72
    lbl.TextColor3 = Color3.new(1,1,1)
    lbl.Text = "DMG"
    lbl.TextTransparency = 1
    lbl.Parent = frame

    TweenService:Create(frame,TweenInfo.new(0.35),{BackgroundTransparency=0.35}):Play()
    TweenService:Create(lbl,TweenInfo.new(0.35),{TextTransparency=0}):Play()

    -- preload/init
    local roleName = Config.GetRole(plr.UserId)
    local okInit, err = pcall(function()
        glass = DMGGlass.new(gui, roleName)
    end)
    if not okInit then
        warn("DMG init failed: ", err)
    end
    bootReady = true

    task.wait(0.25)
    TweenService:Create(lbl,TweenInfo.new(0.35),{TextTransparency=1}):Play()
    TweenService:Create(frame,TweenInfo.new(0.35),{BackgroundTransparency=1}):Play()
    task.delay(0.4,function() frame:Destroy() end)
end

task.spawn(splashAndPreload)
local function getGlass()
    while not bootReady do task.wait() end
    if not glass then
        local roleName = Config.GetRole(plr.UserId)
        glass = DMGGlass.new(gui, roleName)
    end
    return glass
end

-- hotkeys & chat
local UIS = game:GetService("UserInputService")
UIS.InputBegan:Connect(function(inp,gp)
    if gp then return end
    if not bootReady then return end
    if inp.KeyCode == Enum.KeyCode.L then
        local ctrl = UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
        if ctrl then
            local g = getGlass()
            g:Open()
            g:ToggleLogs()
            return
        end
    end
    if inp.KeyCode == Enum.KeyCode.F4 then
        getGlass():Toggle()
    end
end)

plr.Chatted:Connect(function(msg)
    msg = msg:lower()
    if msg == "/dmg" or msg == "/cmd" then
        while not bootReady do task.wait() end
        getGlass():Toggle()
    end
end)
