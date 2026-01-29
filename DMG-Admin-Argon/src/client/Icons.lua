--[[
    Icons
    Lightweight Lucide-like icon mapping.
    Uses Roblox image asset ids (placeholder set) and a simple fallback.
]]

local Icons = {}

-- NOTE: Replace these ids with your preferred icon assets if you have a pack.
Icons.ids = {
    shield = "rbxassetid://6031280882", -- generic shield
    wrench = "rbxassetid://6031289449", -- wrench
    sparkles = "rbxassetid://6031091002", -- sparkle
    megaphone = "rbxassetid://6031097225", -- announcement-like
    user = "rbxassetid://6031289256", -- user
    list = "rbxassetid://6031094667", -- list
    search = "rbxassetid://6031154871", -- magnifier
    terminal = "rbxassetid://6031280888", -- generic
    dot = "rbxassetid://6031091002",
}

function Icons.forCategory(catKey)
    if catKey == "Moderation" then return Icons.ids.shield end
    if catKey == "Utility" or catKey == "UtilityExtra" then return Icons.ids.wrench end
    if catKey == "Fun" then return Icons.ids.sparkles end
    return Icons.ids.list
end

function Icons.forFeatureKey(key)
    if key == "Kick" or key == "Ban" or key == "Warn" then return Icons.ids.user end
    if key == "Unban" then return Icons.ids.wrench end
    if key == "Spectate" or key == "Unspectate" then return Icons.ids.search end
    if key == "Freeze" or key == "Unfreeze" then return Icons.ids.terminal end
    if key == "Bring" or key == "Goto" then return Icons.ids.search end
    if key == "Respawn" then return Icons.ids.wrench end
    if key == "Jail" or key == "Unjail" then return Icons.ids.shield end
    if key == "Announce" then return Icons.ids.megaphone end
    return Icons.ids.dot
end

return Icons
