--[[
    FeatureRegistry
    Defines DMG features grouped by category and the minimum role required.
]]

local Config = require(script.Parent.Config)

local registry = {
    Moderation = {
        label = "Moderation",
        features = {
            { key = "Kick",  label = "Kick Player",   minRole = "Mod" },
            { key = "Ban",   label = "Ban Player",    minRole = "Admin" },
            { key = "Unban", label = "Unban Player",  minRole = "Admin" },
            { key = "Warn",  label = "Warn Player",   minRole = "Helper" },
            { key = "Spectate",   label = "Spectate Player",   minRole = "Helper" },
            { key = "Unspectate", label = "Stop Spectating",   minRole = "Helper" },
            { key = "Freeze",     label = "Freeze Player",      minRole = "Helper" },
            { key = "Unfreeze",   label = "Unfreeze Player",    minRole = "Helper" },
            { key = "Bring",      label = "Bring Player",       minRole = "Mod" },
            { key = "Goto",       label = "Go To Player",       minRole = "Helper" },
            { key = "Respawn",    label = "Respawn Player",     minRole = "Helper" },
            { key = "Jail",       label = "Jail Player",        minRole = "Mod" },
            { key = "Unjail",     label = "Unjail Player",      minRole = "Mod" },
        }
    },
    Account = {
        label = "Account",
        features = {
            { key = "SetWalkSpeed",  label = "Set WalkSpeed",  minRole = "Helper" },
            { key = "SetJumpPower",  label = "Set JumpPower",  minRole = "Helper" },
            { key = "Heal",          label = "Heal Player",    minRole = "Helper" },
            { key = "Kill",          label = "Kill Player",    minRole = "Mod" },
        }
    },
    Utility = {
        label = "Utility",
        features = {
            { key = "Announce", label = "Send Announcement", minRole = "Admin" },
        }
    },
}

-- build quick lookup
-- Auto-generate large feature sets
local funFeatures = {}
for i = 1, 150 do
    table.insert(funFeatures, { key = "Fun" .. i, label = "Fun " .. i, minRole = "Helper" })
end
registry.Fun = { label = "Fun", features = funFeatures }

local utilExtra = {}
for i = 1, 50 do
    table.insert(utilExtra, { key = "Utility" .. i, label = "Utility " .. i, minRole = "Helper" })
end
registry.UtilityExtra = { label = "Utility+", features = utilExtra }

local featureByKey = {}
for catKey,cat in pairs(registry) do
    for _,f in ipairs(cat.features) do
        featureByKey[f.key] = f
    end
end

local FeatureRegistry = {}

function FeatureRegistry.GetFeature(key)
    return featureByKey[key]
end

function FeatureRegistry.GetVisibleFeatures(roleName)
    local visible = {}
    for catKey,cat in pairs(registry) do
        local outCat = { label = cat.label, features = {} }
        for _,f in ipairs(cat.features) do
            if Config.HasPermission(0, f.minRole) or Config.Roles[roleName] >= Config.Roles[f.minRole] then
                table.insert(outCat.features, f)
            end
        end
        visible[catKey] = outCat
    end
    return visible
end

return FeatureRegistry
