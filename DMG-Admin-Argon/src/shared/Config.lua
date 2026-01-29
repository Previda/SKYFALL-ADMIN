local RunService = game:GetService("RunService")

local Config = {}

Config.Roles = {
    Helper = 1,
    Mod = 2,
    Admin = 3,
    Owner = 4,
}

Config.UserRoles = {
    [1896277100] = "Owner", -- TODO: replace with your UserId
}

Config.AllowAllInStudio = true
Config.StudioDefaultRole = "Owner"

function Config.GetRole(userId)
    if Config.AllowAllInStudio and RunService:IsStudio() then
        local roleName = Config.UserRoles[userId] or Config.StudioDefaultRole
        return roleName, Config.Roles[roleName] or 0
    end
    local roleName = Config.UserRoles[userId]
    return roleName, Config.Roles[roleName] or 0
end

function Config.HasPermission(userId, minRoleName)
    local roleName, lvl = Config.GetRole(userId)
    local need = Config.Roles[minRoleName] or math.huge
    return (lvl >= need), roleName or "Guest", lvl or 0
end

Config.WebBridge = {
    Enabled = false,
    BaseUrl = "",
    Secret = "",
    PollSeconds = 3,
    SendLogs = true,
}

Config.WebBridgeAllowed = {
    Kick = true,
    Warn = true,
    Ban = true,
    Unban = true,
    Announce = true,
    Spectate = true,
    Unspectate = true,
    Freeze = true,
    Unfreeze = true,
    Bring = true,
    Goto = true,
    Respawn = true,
    Jail = true,
    Unjail = true,
    SetWalkSpeed = true,
    SetJumpPower = true,
    Heal = true,
    Kill = true,
}

return Config
