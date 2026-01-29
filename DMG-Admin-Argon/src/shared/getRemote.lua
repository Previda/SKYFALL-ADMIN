--[[
    getRemote(remoteType,name)
    Ensures RemoteEvent / RemoteFunction exists under ReplicatedStorage.DMG_Remotes.
    remoteType = "Event" | "Function"
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function ensureFolder()
    local f = ReplicatedStorage:FindFirstChild("DMG_Remotes")
    if not f then
        f = Instance.new("Folder")
        f.Name = "DMG_Remotes"
        f.Parent = ReplicatedStorage
    end
    return f
end

return function(remoteType,name)
    assert(remoteType=="Event" or remoteType=="Function","remoteType must be 'Event' or 'Function'")
    local cls = remoteType=="Event" and "RemoteEvent" or "RemoteFunction"
    local folder = ensureFolder()
    local r = folder:FindFirstChild(name)
    if not r then
        r = Instance.new(cls)
        r.Name = name
        r.Parent = folder
    end
    return r
end
