-- Main server script for DMG minimal rebuild
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local Whitelist = require(ReplicatedStorage.Shared.Whitelist)
local FeatureRegistry = require(ReplicatedStorage.Shared.FeatureRegistry)
local getRemote = require(ReplicatedStorage.Shared.getRemote)

local rfInvoke = getRemote("Function","InvokeFeature")
local reAnnounce = getRemote("Event","Announcement")
local reLog = getRemote("Event","LogEvent")
local rfGetBanStatus = getRemote("Function","GetBanStatus")

local bansStore = DataStoreService:GetDataStore("DMG_Bans_v1")

-- basic helpers
local function fail(msg)
    return { ok = false, message = msg }
end

rfGetBanStatus.OnServerInvoke = function(plr, targetUserId)
    local allowed = Config.HasPermission(plr.UserId, "Admin")
    if not allowed then
        return { ok = false, message = "No permission" }
    end
    if type(targetUserId) ~= "number" then
        return { ok = false, message = "Invalid userId" }
    end
    local okGet, data = pcall(function()
        return bansStore:GetAsync(tostring(targetUserId))
    end)
    if not okGet then
        return { ok = false, message = "Datastore error" }
    end
    return { ok = true, banned = data ~= nil, data = data }
end

local function isBanned(userId)
    local ok, data = pcall(function()
        return bansStore:GetAsync(tostring(userId))
    end)
    if not ok then
        return false
    end
    return data ~= nil
end

Players.PlayerAdded:Connect(function(p)
    if isBanned(p.UserId) then
        task.defer(function()
            p:Kick("You are banned.")
        end)
    end
end)

local function ok(msg)
    return { ok = true, message = msg }
end

local function webEnabled()
    local w = Config.WebBridge
    return w and w.Enabled and type(w.BaseUrl) == "string" and w.BaseUrl ~= "" and type(w.Secret) == "string" and w.Secret ~= ""
end

local function webPost(path, body)
    if not webEnabled() then
        return false
    end
    local w = Config.WebBridge
    local url = string.gsub(w.BaseUrl, "/+$", "") .. tostring(path)
    local payload = HttpService:JSONEncode(body or {})
    local okReq = pcall(function()
        HttpService:PostAsync(url, payload, Enum.HttpContentType.ApplicationJson, false, {
            ["x-dmg-secret"] = w.Secret,
        })
    end)
    return okReq
end

local function webPostResult(cmdId, res)
    return webPost("/api/roblox/result", {
        id = cmdId,
        ok = res and res.ok == true,
        message = res and res.message or nil,
        data = res and res.data or nil,
        ts = os.time(),
    })
end

local function log(plr, level, message, data)
    local entry = {
        ts = os.time(),
        level = level,
        by = plr and plr.Name or "server",
        message = message,
        data = data,
    }
    reLog:FireAllClients(entry)
    if webEnabled() and Config.WebBridge.SendLogs then
        task.spawn(function()
            webPost("/api/roblox/log", {
                placeId = game.PlaceId,
                jobId = game.JobId,
                entry = entry,
            })
        end)
    end
end

local actions = {}

local invokeWindow = {}
local function allowInvoke(plr)
    local now = os.clock()
    local st = invokeWindow[plr]
    if not st then
        st = { t = now, n = 0 }
        invokeWindow[plr] = st
    end
    if now - st.t > 2 then
        st.t = now
        st.n = 0
    end
    st.n += 1
    return st.n <= 10
end

local function getHumanoidByUserId(userId)
    local p = Players:GetPlayerByUserId(userId)
    if not p then return nil end
    local char = p.Character
    if not char then return nil end
    return char:FindFirstChildOfClass("Humanoid"), p
end

local function getRootPart(p)
    if not p or not p.Character then return nil end
    return p.Character:FindFirstChild("HumanoidRootPart")
end

local jailCFrame = CFrame.new(0, 20, 0)

actions.Kick = function(sender, args)
    local target = Players:GetPlayerByUserId(args.targetUserId)
    if target then target:Kick("Kicked by admin") end
    log(sender, "action", "Kick", { targetUserId = args.targetUserId })
    return ok("Kicked")
end

actions.Warn = function(_,args)
    local target = Players:GetPlayerByUserId(args.targetUserId)
    if not target then return fail("Target not found") end
    reAnnounce:FireClient(target, "[WARN] ".. tostring(args.text or ""))
    log(nil, "action", "Warn", { targetUserId = args.targetUserId, text = args.text })
    return ok("Warn sent")
end

actions.Ban = function(_,args)
    if not args.targetUserId then return fail("No target") end
    local data = {
        ts = os.time(),
        by = "server",
        reason = tostring(args.text or ""),
    }
    local okSet = pcall(function()
        bansStore:SetAsync(tostring(args.targetUserId), data)
    end)
    if not okSet then return fail("Ban datastore error") end
    local target = Players:GetPlayerByUserId(args.targetUserId)
    if target then
        target:Kick("Banned: " .. tostring(args.text or ""))
    end
    log(nil, "action", "Ban", { targetUserId = args.targetUserId, reason = data.reason })
    return ok("Banned")
end

actions.Unban = function(_, args)
    if not args.targetUserId then return fail("No target") end
    local okRemove = pcall(function()
        bansStore:RemoveAsync(tostring(args.targetUserId))
    end)
    if not okRemove then return fail("Unban datastore error") end
    log(nil, "action", "Unban", { targetUserId = args.targetUserId })
    return ok("Unbanned")
end

actions.Announce = function(_,args)
    if not args.text or args.text == "" then return fail("No text") end
    local payload = {
        text = tostring(args.text),
        fromUserId = args.fromUserId,
        fromName = args.fromName,
        mode = args.fullscreen and "fullscreen" or "toast",
    }
    reAnnounce:FireAllClients(payload)
    log(nil, "info", "Announce", payload)
    return ok("Announced")
end

actions.Spectate = function(sender, args)
    if not args.targetUserId then return fail("No target") end
    local target = Players:GetPlayerByUserId(args.targetUserId)
    if not target then return fail("Target not found") end
    log(sender, "action", "Spectate", { targetUserId = args.targetUserId })
    return { ok = true, message = "Spectating", data = { targetUserId = args.targetUserId } }
end

actions.Unspectate = function(sender, _)
    log(sender, "action", "Unspectate")
    return ok("Stopped spectating")
end

actions.Freeze = function(sender, args)
    local hum, targetPlr = getHumanoidByUserId(args.targetUserId)
    if not hum then return fail("Target not found") end
    hum.WalkSpeed = 0
    hum.JumpPower = 0
    log(sender, "action", "Freeze", { target = targetPlr.Name })
    return ok("Frozen")
end

actions.Unfreeze = function(sender, args)
    local hum, targetPlr = getHumanoidByUserId(args.targetUserId)
    if not hum then return fail("Target not found") end
    hum.WalkSpeed = 16
    hum.JumpPower = 50
    log(sender, "action", "Unfreeze", { target = targetPlr.Name })
    return ok("Unfrozen")
end

actions.Bring = function(sender, args)
    local target = Players:GetPlayerByUserId(args.targetUserId)
    if not target then return fail("Target not found") end
    local senderRoot = getRootPart(sender)
    local targetRoot = getRootPart(target)
    if not senderRoot or not targetRoot then return fail("Character not ready") end
    targetRoot.CFrame = senderRoot.CFrame * CFrame.new(2, 0, 2)
    log(sender, "action", "Bring", { target = target.Name })
    return ok("Brought")
end

actions.Goto = function(sender, args)
    local target = Players:GetPlayerByUserId(args.targetUserId)
    if not target then return fail("Target not found") end
    local senderRoot = getRootPart(sender)
    local targetRoot = getRootPart(target)
    if not senderRoot or not targetRoot then return fail("Character not ready") end
    senderRoot.CFrame = targetRoot.CFrame * CFrame.new(2, 0, 2)
    log(sender, "action", "Goto", { target = target.Name })
    return ok("Teleported")
end

actions.Respawn = function(sender, args)
    local target = Players:GetPlayerByUserId(args.targetUserId)
    if not target then return fail("Target not found") end
    target:LoadCharacter()
    log(sender, "action", "Respawn", { target = target.Name })
    return ok("Respawned")
end

actions.Jail = function(sender, args)
    local target = Players:GetPlayerByUserId(args.targetUserId)
    if not target then return fail("Target not found") end
    local targetRoot = getRootPart(target)
    if not targetRoot then return fail("Character not ready") end
    targetRoot.CFrame = jailCFrame
    log(sender, "action", "Jail", { target = target.Name })
    return ok("Jailed")
end

actions.Unjail = function(sender, args)
    local target = Players:GetPlayerByUserId(args.targetUserId)
    if not target then return fail("Target not found") end
    target:LoadCharacter()
    log(sender, "action", "Unjail", { target = target.Name })
    return ok("Unjailed")
end

actions.SetWalkSpeed = function(sender, args)
    local hum, targetPlr = getHumanoidByUserId(args.targetUserId)
    if not hum then return fail("Target not found") end
    local n = tonumber(args.text)
    if not n then return fail("Enter a number in Text/Reason") end
    hum.WalkSpeed = math.clamp(n, 0, 250)
    log(sender, "action", "SetWalkSpeed", { target = targetPlr.Name, value = hum.WalkSpeed })
    return ok("WalkSpeed set")
end

actions.SetJumpPower = function(sender, args)
    local hum, targetPlr = getHumanoidByUserId(args.targetUserId)
    if not hum then return fail("Target not found") end
    local n = tonumber(args.text)
    if not n then return fail("Enter a number in Text/Reason") end
    hum.JumpPower = math.clamp(n, 0, 300)
    log(sender, "action", "SetJumpPower", { target = targetPlr.Name, value = hum.JumpPower })
    return ok("JumpPower set")
end

actions.Heal = function(sender, args)
    local hum, targetPlr = getHumanoidByUserId(args.targetUserId)
    if not hum then return fail("Target not found") end
    hum.Health = hum.MaxHealth
    log(sender, "action", "Heal", { target = targetPlr.Name })
    return ok("Healed")
end

actions.Kill = function(sender, args)
    local hum, targetPlr = getHumanoidByUserId(args.targetUserId)
    if not hum then return fail("Target not found") end
    hum.Health = 0
    log(sender, "action", "Kill", { target = targetPlr.Name })
    return ok("Killed")
end

rfInvoke.OnServerInvoke = function(plr, featureKey, args)
    if not allowInvoke(plr) then
        log(plr, "warn", "RateLimited", { feature = featureKey })
        return fail("Rate limited")
    end
    local role = Config.GetRole(plr.UserId)
    local feat = FeatureRegistry.GetFeature(featureKey)
    if not feat then return fail("unknown feature") end
    if Config.Roles[role] < Config.Roles[feat.minRole] then
        log(plr, "warn", "Denied", { feature = featureKey })
        return fail("No permission")
    end
    local fn = actions[featureKey]
    if not fn then
        log(plr, "warn", "Not implemented", { feature = featureKey })
        return fail("Not implemented")
    end
    if type(args) ~= "table" then
        args = {}
    end
    local res = fn(plr,args)
    if res and res.ok then
        log(plr, "success", "OK", { feature = featureKey })
    else
        log(plr, "error", "Failed", { feature = featureKey, message = res and res.message })
    end
    return res
end

if webEnabled() then
    task.spawn(function()
        local w = Config.WebBridge
        local poll = tonumber(w.PollSeconds) or 3
        poll = math.clamp(poll, 1, 15)

        while true do
            task.wait(poll)
            local okReq, raw = pcall(function()
                local url = string.gsub(w.BaseUrl, "/+$", "") .. "/api/roblox/poll"
                return HttpService:PostAsync(url, HttpService:JSONEncode({
                    placeId = game.PlaceId,
                    jobId = game.JobId,
                    ts = os.time(),
                }), Enum.HttpContentType.ApplicationJson, false, {
                    ["x-dmg-secret"] = w.Secret,
                })
            end)

            if okReq and type(raw) == "string" and raw ~= "" then
                local okDecode, decoded = pcall(function()
                    return HttpService:JSONDecode(raw)
                end)

                if okDecode and type(decoded) == "table" and type(decoded.commands) == "table" then
                    for _,cmd in ipairs(decoded.commands) do
                        local cmdId = cmd and cmd.id
                        local featureKey = cmd and cmd.feature
                        local args = cmd and cmd.args

                        if type(cmdId) == "string" and cmdId ~= "" and type(featureKey) == "string" and featureKey ~= "" then
                            if Config.WebBridgeAllowed and not Config.WebBridgeAllowed[featureKey] then
                                webPostResult(cmdId, fail("Feature not allowed"))
                            else
                                if type(args) ~= "table" then
                                    args = {}
                                end

                                local sender
                                local byUserId = cmd.byUserId or args.byUserId
                                if type(byUserId) == "number" then
                                    sender = Players:GetPlayerByUserId(byUserId)
                                end

                                local fn = actions[featureKey]
                                if not fn then
                                    webPostResult(cmdId, fail("Not implemented"))
                                else
                                    local okRun, res = pcall(function()
                                        return fn(sender, args)
                                    end)
                                    if not okRun then
                                        webPostResult(cmdId, fail("Server error"))
                                    else
                                        webPostResult(cmdId, res)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end)
end
