local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UI = require(script.Parent.UI)
local Config = require(ReplicatedStorage.Shared.Config)
local FeatureRegistry = require(ReplicatedStorage.Shared.FeatureRegistry)
local getRemote = require(ReplicatedStorage.Shared.getRemote)
local Icons = require(script.Parent.Icons)

local rfInvokeFeature = getRemote("Function","InvokeFeature")
local reAnnouncement  = getRemote("Event","Announcement")
local reLogEvent      = getRemote("Event","LogEvent")
local rfGetBanStatus  = getRemote("Function","GetBanStatus")

local plr = Players.LocalPlayer
local cam = Workspace.CurrentCamera

local function tween(o, props, t)
    TweenService:Create(o, TweenInfo.new(t or 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function setButtonState(btn, active)
    if not btn then return end
    btn.BackgroundColor3 = active and UI.Theme.Accent or UI.Theme.Interactive
    btn.BackgroundTransparency = active and 0 or 0.18
end

local PAGES = {
    { key = "Home", label = "Home", icon = "list" },
    { key = "People", label = "People", icon = "user" },
    { key = "Bans", label = "Bans", icon = "shield" },
    { key = "Announcements", label = "Announcements", icon = "megaphone" },
    { key = "Utilities", label = "Utilities", icon = "wrench" },
    { key = "Activities", label = "Activities", icon = "terminal" },
    { key = "Settings", label = "Settings", icon = "wrench" },
}

local Glass = {}
Glass.__index = Glass

function Glass.new(rootGui, roleName)
    local self=setmetatable({},Glass)
    self.Gui=rootGui
    self.RoleName=roleName
    self.UI=UI
    self.UI:Init(rootGui)

    self.Overlay=self.UI:GlassOverlay();self.Overlay.Visible=false
    self.Blur=Instance.new("BlurEffect");self.Blur.Enabled=false;self.Blur.Size=0;self.Blur.Parent=Lighting

    self.Settings = {
        AnnounceFullscreenDefault = false,
        BlurStrength = 24,
        UIScale = 1,
    }

    self.Card=self.UI:GlassCard(UDim2.fromScale(0.86,0.84));self.Card.Visible=false
    self.CardScale = Instance.new("UIScale")
    self.CardScale.Scale = self.Settings.UIScale
    self.CardScale.Parent = self.Card
    self.UI:ApplyShadow(self.Card)

    -- header bar (brand + search + profile)
    self.Header = UI.new("Frame", { Parent = self.Card, BackgroundTransparency = 1, Size = UDim2.new(1, -28, 0, 56), Position = UDim2.new(0, 14, 0, 14), ZIndex = 61 })
    self.HeaderBar, self.HeaderTitle = self.UI:CreateHeader("DMG")
    self.HeaderBar.Parent = self.Header
    self.HeaderBar.Size = UDim2.new(1, 0, 1, 0)
    self.HeaderBar.Position = UDim2.new(0, 0, 0, 0)

    self.Search = self.UI:CreateSearchBox(self.HeaderBar)
    self.Search.AnchorPoint = Vector2.new(1, 0.5)
    self.Search.Position = UDim2.new(1, -200, 0.5, 0)

    self.Profile = UI.new("Frame", { Parent = self.HeaderBar, BackgroundTransparency = 1, Size = UDim2.new(0, 180, 0, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), ZIndex = 66 })
    local thumb = UI.new("ImageLabel", { Parent = self.Profile, BackgroundTransparency = 1, Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(0, 0, 0.5, -17), Image = "rbxthumb://type=AvatarHeadShot&id="..plr.UserId.."&w=60&h=60", ZIndex = 67 })
    UI.new("UICorner", { Parent = thumb, CornerRadius = UDim.new(1, 0) })
    UI.new("TextLabel", { Parent = self.Profile, BackgroundTransparency = 1, Position = UDim2.new(0, 40, 0, 2), Size = UDim2.new(1, -40, 0, 18), Font = UI.Theme.Font, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Text = plr.Name, ZIndex = 67 })
    UI.new("TextLabel", { Parent = self.Profile, BackgroundTransparency = 1, Position = UDim2.new(0, 40, 0, 20), Size = UDim2.new(1, -40, 0, 18), Font = UI.Theme.Font, TextSize = 12, TextColor3 = UI.Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, Text = self.RoleName, ZIndex = 67 })

    -- left navigation (pages)
    self.Sidebar = UI.new("Frame", { Parent = self.Card, BackgroundTransparency = 1, Size = UDim2.new(0, 210, 1, -98), Position = UDim2.new(0, 14, 0, 78), ZIndex = 61 })
    self.SideLayout = UI.new("UIListLayout", { Parent = self.Sidebar, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })

    self.NavButtons = {}
    self.CurrentPage = "Home"

    -- main content area
    self.ContentFrame = UI.new("Frame", { Parent = self.Card, BackgroundTransparency = 1, Size = UDim2.new(1, -522, 1, -98), Position = UDim2.new(0, 228, 0, 78), ZIndex = 61 })
    self.ContentList = UI.new("ScrollingFrame", { Parent = self.ContentFrame, BackgroundTransparency = 1, Size = UDim2.fromScale(1,1), Position = UDim2.new(0,0,0,0), ScrollBarThickness = 2, ZIndex = 61 })
    self.ContentLayout = UI.new("UIListLayout", { Parent = self.ContentList, Padding = UDim.new(0, 6) })
    self.SearchQuery = ""

    -- right details pane
    self.Details = UI.new("Frame", {
        Parent = self.Card,
        BackgroundColor3 = UI.Theme.Content,
        BackgroundTransparency = 0.06,
        Size = UDim2.new(0, 280, 1, -98),
        Position = UDim2.new(1, -294, 0, 78),
        ZIndex = 61,
    })
    UI.new("UICorner", { Parent = self.Details, CornerRadius = UDim.new(0, 12) })
    UI.new("UIStroke", { Parent = self.Details, Color = UI.Theme.Stroke, Transparency = 0.6, Thickness = 1 })

    self.DetailsTitle = UI.new("TextLabel", {
        Parent = self.Details,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 12, 0, 10),
        Size = UDim2.new(1, -24, 0, 20),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.new(1, 1, 1),
        Text = "Select a feature",
        ZIndex = 62,
    })
    self.DetailsMeta = UI.new("TextLabel", {
        Parent = self.Details,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 12, 0, 32),
        Size = UDim2.new(1, -24, 0, 40),
        Font = UI.Theme.Font,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = Color3.fromRGB(200, 200, 205),
        TextWrapped = true,
        Text = "",
        ZIndex = 62,
    })

    self.InputTarget = UI.new("TextBox", {
        Parent = self.Details,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.15,
        Position = UDim2.new(0, 12, 0, 86),
        Size = UDim2.new(1, -24, 0, 32),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1, 1, 1),
        PlaceholderText = "@username (optional)",
        PlaceholderColor3 = Color3.fromRGB(170, 170, 175),
        ClearTextOnFocus = false,
        Text = "",
        ZIndex = 62,
    })
    UI.new("UICorner", { Parent = self.InputTarget, CornerRadius = UDim.new(0, 10) })
    UI.new("UIStroke", { Parent = self.InputTarget, Color = UI.Theme.Stroke, Transparency = 0.7, Thickness = 1 })
    UI.new("UIPadding", { Parent = self.InputTarget, PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })

    self.InputText = UI.new("TextBox", {
        Parent = self.Details,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.15,
        Position = UDim2.new(0, 12, 0, 126),
        Size = UDim2.new(1, -24, 0, 72),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1, 1, 1),
        PlaceholderText = "Text / Reason (optional)",
        PlaceholderColor3 = Color3.fromRGB(170, 170, 175),
        ClearTextOnFocus = false,
        Text = "",
        TextWrapped = true,
        MultiLine = true,
        ZIndex = 62,
    })
    UI.new("UICorner", { Parent = self.InputText, CornerRadius = UDim.new(0, 10) })
    UI.new("UIStroke", { Parent = self.InputText, Color = UI.Theme.Stroke, Transparency = 0.7, Thickness = 1 })
    UI.new("UIPadding", { Parent = self.InputText, PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) })

    self.AnnounceFullscreen = false
    self.AnnounceModeBtn = UI.new("TextButton", {
        Parent = self.Details,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.1,
        Position = UDim2.new(0, 12, 0, 208),
        Size = UDim2.new(1, -24, 0, 30),
        Font = UI.Theme.Font,
        TextSize = 13,
        TextColor3 = Color3.new(1, 1, 1),
        Text = "Announcement Mode: Toast",
        AutoButtonColor = false,
        Visible = false,
        ZIndex = 62,
    })
    UI.new("UICorner", { Parent = self.AnnounceModeBtn, CornerRadius = UDim.new(0, 10) })
    UI.new("UIStroke", { Parent = self.AnnounceModeBtn, Color = UI.Theme.Stroke, Transparency = 0.75, Thickness = 1 })
    self.AnnounceModeBtn.MouseButton1Click:Connect(function()
        self.AnnounceFullscreen = not self.AnnounceFullscreen
        self.AnnounceModeBtn.Text = self.AnnounceFullscreen and "Announcement Mode: Fullscreen" or "Announcement Mode: Toast"
    end)

    self.RunBtn = UI.new("TextButton", {
        Parent = self.Details,
        BackgroundColor3 = UI.Theme.Accent,
        BackgroundTransparency = 0,
        Position = UDim2.new(0, 12, 1, -44),
        Size = UDim2.new(1, -24, 0, 34),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1, 1, 1),
        Text = "Run",
        AutoButtonColor = false,
        ZIndex = 62,
    })
    UI.new("UICorner", { Parent = self.RunBtn, CornerRadius = UDim.new(0, 10) })

    self.FullscreenAnnounce = UI.new("Frame", {
        Parent = self.Gui,
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.35,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 200,
    })
    local faCard = UI.new("Frame", {
        Parent = self.FullscreenAnnounce,
        BackgroundColor3 = UI.Theme.Content,
        BackgroundTransparency = 0.04,
        Size = UDim2.new(0, 560, 0, 220),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        ZIndex = 201,
    })
    UI.new("UICorner", { Parent = faCard, CornerRadius = UDim.new(0, 16) })
    UI.new("UIStroke", { Parent = faCard, Color = UI.Theme.Stroke, Transparency = 0.6, Thickness = 1 })
    local faAvatar = UI.new("ImageLabel", {
        Parent = faCard,
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 44, 0, 44),
        Position = UDim2.new(0, 18, 0, 18),
        ZIndex = 202,
    })
    UI.new("UICorner", { Parent = faAvatar, CornerRadius = UDim.new(1, 0) })
    local faFrom = UI.new("TextLabel", {
        Parent = faCard,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 72, 0, 18),
        Size = UDim2.new(1, -90, 0, 20),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.new(1, 1, 1),
        ZIndex = 202,
    })
    local faText = UI.new("TextLabel", {
        Parent = faCard,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 18, 0, 68),
        Size = UDim2.new(1, -36, 1, -86),
        Font = UI.Theme.Font,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = Color3.new(1, 1, 1),
        ZIndex = 202,
    })
    local faClose = UI.new("TextButton", {
        Parent = faCard,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.1,
        Size = UDim2.new(0, 90, 0, 32),
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -16, 1, -16),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1, 1, 1),
        Text = "Close",
        AutoButtonColor = false,
        ZIndex = 202,
    })
    UI.new("UICorner", { Parent = faClose, CornerRadius = UDim.new(0, 10) })
    UI.new("UIStroke", { Parent = faClose, Color = UI.Theme.Stroke, Transparency = 0.75, Thickness = 1 })
    faClose.MouseButton1Click:Connect(function()
        self.FullscreenAnnounce.Visible = false
    end)
    self._faAvatar = faAvatar
    self._faFrom = faFrom
    self._faText = faText

    self.SelectedFeature = nil
    self.SelectedRow = nil

    self.ModalOverlay = UI.new("Frame", {
        Parent = self.Card,
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.55,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 90,
    })

    self.Modal = UI.new("Frame", {
        Parent = self.ModalOverlay,
        BackgroundColor3 = UI.Theme.Content,
        BackgroundTransparency = 0.04,
        Size = UDim2.new(0, 420, 0, 210),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        ZIndex = 91,
    })
    UI.new("UICorner", { Parent = self.Modal, CornerRadius = UDim.new(0, 14) })
    UI.new("UIStroke", { Parent = self.Modal, Color = UI.Theme.Stroke, Transparency = 0.55, Thickness = 1 })

    self.ModalAvatar = UI.new("ImageLabel", {
        Parent = self.Modal,
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 56, 0, 56),
        Position = UDim2.new(0, 16, 0, 16),
        Image = "",
        ZIndex = 92,
    })
    UI.new("UICorner", { Parent = self.ModalAvatar, CornerRadius = UDim.new(1, 0) })

    self.ModalTitle = UI.new("TextLabel", {
        Parent = self.Modal,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 84, 0, 18),
        Size = UDim2.new(1, -100, 0, 20),
        Font = UI.Theme.Font,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.new(1, 1, 1),
        Text = "Confirm",
        ZIndex = 92,
    })

    self.ModalBody = UI.new("TextLabel", {
        Parent = self.Modal,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 84, 0, 42),
        Size = UDim2.new(1, -100, 0, 66),
        Font = UI.Theme.Font,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = Color3.fromRGB(205, 205, 210),
        TextWrapped = true,
        Text = "",
        ZIndex = 92,
    })

    self.ModalStatus = UI.new("TextLabel", {
        Parent = self.Modal,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 16, 0, 126),
        Size = UDim2.new(1, -32, 0, 18),
        Font = UI.Theme.Font,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.fromRGB(185, 185, 190),
        Text = "",
        ZIndex = 92,
    })

    self.ModalCancel = UI.new("TextButton", {
        Parent = self.Modal,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.08,
        Size = UDim2.new(0.5, -22, 0, 34),
        Position = UDim2.new(0, 16, 1, -50),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1, 1, 1),
        Text = "Cancel",
        AutoButtonColor = false,
        ZIndex = 92,
    })
    UI.new("UICorner", { Parent = self.ModalCancel, CornerRadius = UDim.new(0, 10) })
    UI.new("UIStroke", { Parent = self.ModalCancel, Color = UI.Theme.Stroke, Transparency = 0.7, Thickness = 1 })

    self.ModalContinue = UI.new("TextButton", {
        Parent = self.Modal,
        BackgroundColor3 = UI.Theme.Accent,
        BackgroundTransparency = 0,
        Size = UDim2.new(0.5, -22, 0, 34),
        Position = UDim2.new(0.5, 6, 1, -50),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1, 1, 1),
        Text = "Continue",
        AutoButtonColor = false,
        ZIndex = 92,
    })
    UI.new("UICorner", { Parent = self.ModalContinue, CornerRadius = UDim.new(0, 10) })

    self.ModalCancel.MouseButton1Click:Connect(function()
        self.ModalOverlay.Visible = false
    end)

    -- log drawer (bottom)
    self.LogDrawerOpen = false
    self.LogDrawer = UI.new("Frame", {
        Parent = self.Card,
        BackgroundColor3 = UI.Theme.Background,
        BackgroundTransparency = 0.15,
        Size = UDim2.new(1, -24, 0, 220),
        Position = UDim2.new(0, 12, 1, -14),
        AnchorPoint = Vector2.new(0, 1),
        Visible = false,
        ZIndex = 70,
    })
    UI.new("UICorner", { Parent = self.LogDrawer, CornerRadius = UDim.new(0, 14) })
    UI.new("UIStroke", { Parent = self.LogDrawer, Color = UI.Theme.Stroke, Transparency = 0.6, Thickness = 1 })
    self.LogTitle = UI.new("TextLabel", {
        Parent = self.LogDrawer,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 14, 0, 10),
        Size = UDim2.new(1, -28, 0, 20),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.new(1, 1, 1),
        Text = "Logs",
        ZIndex = 71,
    })
    self.LogList = UI.new("ScrollingFrame", {
        Parent = self.LogDrawer,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 12, 0, 36),
        Size = UDim2.new(1, -24, 1, -48),
        ScrollBarThickness = 3,
        ZIndex = 71,
    })
    self.LogLayout = UI.new("UIListLayout", { Parent = self.LogList, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
    self.LogEntries = {}

    self:buildNav()
    self:showPage("Home")

    self.Search:GetPropertyChangedSignal("Text"):Connect(function()
        self.SearchQuery = string.lower(tostring(self.Search.Text or ""))
        self:showPage(self.CurrentPage)
    end)

    reAnnouncement.OnClientEvent:Connect(function(payload)
        if type(payload) == "string" then
            self.UI:ShowToast(payload)
            return
        end
        if type(payload) ~= "table" then return end
        local fromName = tostring(payload.fromName or "System")
        local fromUserId = payload.fromUserId
        local text = tostring(payload.text or "")
        if payload.mode == "fullscreen" then
            if fromUserId then
                self._faAvatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. fromUserId .. "&w=100&h=100"
            else
                self._faAvatar.Image = ""
            end
            self._faFrom.Text = fromName
            self._faText.Text = text
            self.FullscreenAnnounce.Visible = true
        else
            self:ShowAnnouncementToast(fromName, fromUserId, text)
        end
    end)

    reLogEvent.OnClientEvent:Connect(function(entry)
        self:_addLog(entry)
        if self.CurrentPage == "Activities" then
            self:_refreshActivities()
        end
    end)

    self.RunBtn.MouseButton1Click:Connect(function()
        if self.SelectedFeature then
            self:RunSelected()
        else
            self.UI:ShowToast("Select a feature")
        end
    end)

    return self
end

function Glass:ShowAnnouncementToast(fromName, fromUserId, text)
    local frame=UI.new("Frame",{
        Parent=self.Gui,
        Size=UDim2.new(0,320,0,44),
        AnchorPoint=Vector2.new(1,1),
        Position=UDim2.new(1,-20,1,-20),
        BackgroundColor3=UI.Theme.Content,
        BackgroundTransparency=0.05,
        ZIndex=140,
    })
    UI.new("UICorner",{Parent=frame,CornerRadius=UDim.new(0,10)})
    UI.new("UIStroke",{Parent=frame,Color=UI.Theme.Stroke,Transparency=0.5})
    local avatar=UI.new("ImageLabel",{Parent=frame,BackgroundTransparency=1,Size=UDim2.new(0,28,0,28),Position=UDim2.new(0,10,0.5,-14),ZIndex=141})
    UI.new("UICorner",{Parent=avatar,CornerRadius=UDim.new(1,0)})
    if fromUserId then
        avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. fromUserId .. "&w=60&h=60"
    end
    UI.new("TextLabel",{Parent=frame,BackgroundTransparency=1,Position=UDim2.new(0,48,0,6),Size=UDim2.new(1,-58,0,16),Font=UI.Theme.Font,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=Color3.fromRGB(210,210,215),Text=tostring(fromName),ZIndex=141})
    UI.new("TextLabel",{Parent=frame,BackgroundTransparency=1,Position=UDim2.new(0,48,0,22),Size=UDim2.new(1,-58,0,18),Font=UI.Theme.Font,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=Color3.new(1,1,1),Text=tostring(text),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=141})
    task.delay(3,function()
        frame:Destroy()
    end)
end

function Glass:_resolveTargetUserId(rawTarget)
    rawTarget = tostring(rawTarget or "")
    rawTarget = rawTarget:gsub("^%s+", ""):gsub("%s+$", "")
    if rawTarget == "" then
        return plr.UserId, plr.Name
    end
    local name = rawTarget
    if name:sub(1, 1) == "@" then
        name = name:sub(2)
    end
    local p = Players:FindFirstChild(name)
    if p then
        return p.UserId, p.Name
    end
    local ok, userId = pcall(function()
        return Players:GetUserIdFromNameAsync(name)
    end)
    if ok and userId then
        return userId, name
    end
    return nil, nil
end

function Glass:_openConfirmModal(feature, args, targetUserId, targetName)
    self.ModalOverlay.Visible = true
    self.ModalStatus.Text = ""
    self.ModalCancel.Active = true
    self.ModalContinue.Active = true

    if targetUserId then
        self.ModalAvatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. targetUserId .. "&w=100&h=100"
    else
        self.ModalAvatar.Image = ""
    end

    self.ModalTitle.Text = tostring(feature.label)
    if feature.key == "Announce" then
        self.ModalBody.Text = "Send announcement to all players?\n\n" .. tostring(args.text or "")
    else
        self.ModalBody.Text = "Target: " .. tostring(targetName or "") .. "\n\nText/Reason: " .. tostring(args.text or "")
    end

    local running = false
    self.ModalContinue.MouseButton1Click:Once(function()
        if running then return end
        running = true
        self.ModalStatus.Text = "Processing…"
        self.ModalCancel.Active = false
        self.ModalContinue.Active = false

        local res = rfInvokeFeature:InvokeServer(feature.key, args)
        self:_applySpectate(res)
        if res and res.ok then
            self.ModalStatus.Text = "Success"
            self.UI:ShowToast(res.message or "Success")
        else
            self.ModalStatus.Text = "Failed"
            self.UI:ShowToast((res and res.message) or "Failed")
        end
        task.delay(0.45, function()
            self.ModalOverlay.Visible = false
        end)
    end)
end

-- client-side camera spectate
function Glass:_applySpectate(res)
    if self.SelectedFeature and self.SelectedFeature.key == "Spectate" and res and res.ok and res.data and res.data.targetUserId then
        local target = Players:GetPlayerByUserId(res.data.targetUserId)
        if target and target.Character then
            local hum = target.Character:FindFirstChildOfClass("Humanoid")
            if hum and cam then
                cam.CameraSubject = hum
            end
        end
    elseif self.SelectedFeature and self.SelectedFeature.key == "Unspectate" and res and res.ok then
        if plr.Character then
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if hum and cam then
                cam.CameraSubject = hum
            end
        end
    end
end

function Glass:RunSelected()
    local feature = self.SelectedFeature
    if not feature then return end

    local args = {}
    local text = tostring(self.InputText.Text or "")
    if text ~= "" then
        args.text = text
    end

    if feature.key == "Announce" then
        if not args.text or args.text == "" then
            self.UI:ShowToast("Enter announcement text")
            return
        end
        args.fromUserId = plr.UserId
        args.fromName = plr.Name
        args.fullscreen = self.AnnounceFullscreen
        self:_openConfirmModal(feature, args, nil, nil)
        return
    end

    local targetUserId, targetName = self:_resolveTargetUserId(self.InputTarget.Text)
    if not targetUserId then
        self.UI:ShowToast("Player not found")
        return
    end
    args.targetUserId = targetUserId

    self:_openConfirmModal(feature, args, targetUserId, targetName)
end

function Glass:_addLog(entry)
    if type(entry) ~= "table" then return end
    table.insert(self.LogEntries, 1, entry)
    if #self.LogEntries > 80 then
        table.remove(self.LogEntries)
    end

    if not self.LogDrawerOpen then
        return
    end

    self:clear(self.LogList)
    for i, e in ipairs(self.LogEntries) do
        local line = UI.new("TextLabel", {
            Parent = self.LogList,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Font = UI.Theme.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Color3.fromRGB(210, 210, 215),
            Text = string.format("[%s] %s: %s", tostring(e.level or "log"), tostring(e.by or "?"), tostring(e.message or "")),
            ZIndex = 72,
        })
        line.LayoutOrder = i
    end
end

function Glass:ToggleLogs()
    self.LogDrawerOpen = not self.LogDrawerOpen
    self.LogDrawer.Visible = self.LogDrawerOpen
    if self.LogDrawerOpen then
        self:clear(self.LogList)
        for i, e in ipairs(self.LogEntries) do
            local line = UI.new("TextLabel", {
                Parent = self.LogList,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 18),
                Font = UI.Theme.Font,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = Color3.fromRGB(210, 210, 215),
                Text = string.format("[%s] %s: %s", tostring(e.level or "log"), tostring(e.by or "?"), tostring(e.message or "")),
                ZIndex = 72,
            })
            line.LayoutOrder = i
        end
    end
end

function Glass:clear(list)
    for _,c in ipairs(list:GetChildren()) do
        if not c:IsA("UIListLayout") then c:Destroy() end
    end
end

function Glass:_setDetailsForFeature(f)
    self.SelectedFeature = f
    self.DetailsTitle.Text = tostring(f.label or "")
    self.DetailsMeta.Text = string.format("Key: %s\nMin Role: %s", tostring(f.key), tostring(f.minRole or "?"))

    if f.key == "Announce" then
        self.InputTarget.Visible = false
        self.InputText.PlaceholderText = "Announcement text"
        self.AnnounceModeBtn.Visible = true
    else
        self.InputTarget.Visible = true
        self.InputText.PlaceholderText = "Text / Reason (optional)"
        self.AnnounceModeBtn.Visible = false
    end
end

function Glass:buildNav()
    self:clear(self.Sidebar)
    self.NavButtons = {}

    for _, p in ipairs(PAGES) do
        local btn = UI.new("TextButton", {
            Parent = self.Sidebar,
            BackgroundColor3 = UI.Theme.Interactive,
            BackgroundTransparency = 0.18,
            Size = UDim2.new(1, -8, 0, 34),
            AutoButtonColor = false,
            Text = "",
            ZIndex = 62,
        })
        UI.new("UICorner", { Parent = btn, CornerRadius = UDim.new(0, 11) })
        UI.new("UIStroke", { Parent = btn, Color = UI.Theme.Stroke, Transparency = 0.82, Thickness = 1 })

        UI.new("ImageLabel", {
            Parent = btn,
            BackgroundTransparency = 1,
            Size = UDim2.new(0, 16, 0, 16),
            Position = UDim2.new(0, 12, 0.5, -8),
            Image = Icons.ids[p.icon] or Icons.ids.list,
            ImageColor3 = Color3.fromRGB(230, 230, 235),
            ZIndex = 63,
        })
        UI.new("TextLabel", {
            Parent = btn,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 38, 0, 0),
            Size = UDim2.new(1, -46, 1, 0),
            Font = UI.Theme.Font,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Color3.fromRGB(240, 240, 245),
            Text = tostring(p.label),
            ZIndex = 63,
        })

        btn.MouseEnter:Connect(function()
            if self.CurrentPage ~= p.key then
                tween(btn, { BackgroundTransparency = 0.1 }, 0.12)
            end
        end)
        btn.MouseLeave:Connect(function()
            if self.CurrentPage ~= p.key then
                tween(btn, { BackgroundTransparency = 0.18 }, 0.12)
            end
        end)
        btn.MouseButton1Click:Connect(function()
            self:showPage(p.key)
        end)

        self.NavButtons[p.key] = btn
    end
end

function Glass:_renderHeader(title, subtitle)
    UI.new("TextLabel", {
        Parent = self.ContentList,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -8, 0, 26),
        Font = UI.Theme.Font,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.new(1, 1, 1),
        Text = title,
        ZIndex = 62,
    })
    if subtitle and subtitle ~= "" then
        UI.new("TextLabel", {
            Parent = self.ContentList,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -8, 0, 36),
            Font = UI.Theme.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextColor3 = Color3.fromRGB(200, 200, 205),
            TextWrapped = true,
            Text = subtitle,
            ZIndex = 62,
        })
    end
end

function Glass:_renderHome()
    self:clear(self.ContentList)
    self:_renderHeader("Welcome", "Use the sidebar to manage People, Bans, Announcements and Utilities.")
end

function Glass:_renderAnnouncements()
    self:clear(self.ContentList)
    self:_renderHeader("Announcements", "Compose announcements on the right and choose Toast or Fullscreen.")
    self:_setDetailsForFeature({ key = "Announce", label = "Send Announcement", minRole = "Admin" })
end

function Glass:_renderUtilities()
    self:clear(self.ContentList)
    self:_renderHeader("Utilities", "Search to filter commands.")

    local cats = FeatureRegistry.GetVisibleFeatures(self.RoleName)
    local order = { "Moderation", "Account", "Utility", "UtilityExtra", "Fun" }
    for _, catKey in ipairs(order) do
        local cat = cats[catKey]
        if cat and cat.features and #cat.features > 0 then
            UI.new("TextLabel", {
                Parent = self.ContentList,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -8, 0, 20),
                Font = UI.Theme.Font,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = Color3.fromRGB(180, 180, 185),
                Text = tostring(cat.label),
                ZIndex = 62,
            })

            for _, f in ipairs(cat.features) do
                if self.SearchQuery ~= "" then
                    local hay = string.lower(tostring(f.label or ""))
                    if not string.find(hay, self.SearchQuery, 1, true) then
                        continue
                    end
                end

                local row = UI.new("TextButton", {
                    Parent = self.ContentList,
                    Size = UDim2.new(1, -8, 0, 40),
                    BackgroundColor3 = UI.Theme.Interactive,
                    BackgroundTransparency = 0.22,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 62,
                })
                UI.new("UICorner", { Parent = row, CornerRadius = UDim.new(0, 10) })
                UI.new("UIStroke", { Parent = row, Color = UI.Theme.Stroke, Transparency = 0.84 })
                UI.new("ImageLabel", {
                    Parent = row,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(0, 16, 0, 16),
                    Position = UDim2.new(0, 12, 0.5, -8),
                    Image = Icons.forFeatureKey(f.key),
                    ImageColor3 = Color3.fromRGB(230, 230, 235),
                    ZIndex = 63,
                })
                UI.new("TextLabel", {
                    Parent = row,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0, 40, 0, 0),
                    Size = UDim2.new(1, -52, 1, 0),
                    Font = UI.Theme.Font,
                    TextSize = 14,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = Color3.new(1, 1, 1),
                    Text = tostring(f.label),
                    ZIndex = 63,
                })

                row.MouseEnter:Connect(function()
                    tween(row, { BackgroundTransparency = 0.12 }, 0.12)
                end)
                row.MouseLeave:Connect(function()
                    tween(row, { BackgroundTransparency = 0.22 }, 0.12)
                end)
                row.MouseButton1Click:Connect(function()
                    self:_setDetailsForFeature(f)
                end)
            end
        end
    end
end

function Glass:_renderActivities()
    self:clear(self.ContentList)
    self:_renderHeader("Activities", "Live activity feed. Ctrl+L opens the drawer.")

    local btn = UI.new("TextButton", {
        Parent = self.ContentList,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.12,
        Size = UDim2.new(1, -8, 0, 36),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1,1,1),
        Text = "Open Log Drawer",
        AutoButtonColor = false,
        ZIndex = 62,
    })
    UI.new("UICorner", { Parent = btn, CornerRadius = UDim.new(0, 12) })
    UI.new("UIStroke", { Parent = btn, Color = UI.Theme.Stroke, Transparency = 0.82, Thickness = 1 })
    btn.MouseButton1Click:Connect(function()
        self:ToggleLogs()
    end)

    self.ActivitiesList = UI.new("Frame", {
        Parent = self.ContentList,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -8, 0, 0),
        ZIndex = 62,
    })
    self:_refreshActivities()
end

function Glass:_refreshActivities()
    if not self.ActivitiesList or not self.ActivitiesList.Parent then return end
    self:clear(self.ActivitiesList)
    local max = math.min(#self.LogEntries, 40)
    for i = 1, max do
        local e = self.LogEntries[i]
        local txt = string.format("[%s] %s: %s", tostring(e.level or "log"), tostring(e.by or "?"), tostring(e.message or ""))
        local line = UI.new("TextLabel", {
            Parent = self.ActivitiesList,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Font = UI.Theme.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Color3.fromRGB(210, 210, 215),
            Text = txt,
            ZIndex = 62,
        })
        line.LayoutOrder = i
    end
end

function Glass:_renderSettings()
    self:clear(self.ContentList)
    self:_renderHeader("Settings", "Customize DMG UI behavior.")

    local btnAnn = UI.new("TextButton", {
        Parent = self.ContentList,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.12,
        Size = UDim2.new(1, -8, 0, 36),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1,1,1),
        Text = self.Settings.AnnounceFullscreenDefault and "Default Announcement: Fullscreen" or "Default Announcement: Toast",
        AutoButtonColor = false,
        ZIndex = 62,
    })
    UI.new("UICorner", { Parent = btnAnn, CornerRadius = UDim.new(0, 12) })
    UI.new("UIStroke", { Parent = btnAnn, Color = UI.Theme.Stroke, Transparency = 0.82, Thickness = 1 })
    btnAnn.MouseButton1Click:Connect(function()
        self.Settings.AnnounceFullscreenDefault = not self.Settings.AnnounceFullscreenDefault
        self.AnnounceFullscreen = self.Settings.AnnounceFullscreenDefault
        self.AnnounceModeBtn.Text = self.AnnounceFullscreen and "Announcement Mode: Fullscreen" or "Announcement Mode: Toast"
        btnAnn.Text = self.Settings.AnnounceFullscreenDefault and "Default Announcement: Fullscreen" or "Default Announcement: Toast"
    end)

    local btnBlur = UI.new("TextButton", {
        Parent = self.ContentList,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.12,
        Size = UDim2.new(1, -8, 0, 36),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1,1,1),
        Text = "Blur Strength: " .. tostring(self.Settings.BlurStrength),
        AutoButtonColor = false,
        ZIndex = 62,
    })
    UI.new("UICorner", { Parent = btnBlur, CornerRadius = UDim.new(0, 12) })
    UI.new("UIStroke", { Parent = btnBlur, Color = UI.Theme.Stroke, Transparency = 0.82, Thickness = 1 })
    btnBlur.MouseButton1Click:Connect(function()
        local nextVals = { 0, 12, 18, 24, 30 }
        local idx = 1
        for i, v in ipairs(nextVals) do
            if v == self.Settings.BlurStrength then idx = i break end
        end
        idx = (idx % #nextVals) + 1
        self.Settings.BlurStrength = nextVals[idx]
        btnBlur.Text = "Blur Strength: " .. tostring(self.Settings.BlurStrength)
        if self.IsOpen then
            TweenService:Create(self.Blur, TweenInfo.new(0.2), { Size = self.Settings.BlurStrength }):Play()
        end
    end)

    local btnScale = UI.new("TextButton", {
        Parent = self.ContentList,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.12,
        Size = UDim2.new(1, -8, 0, 36),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1,1,1),
        Text = "UI Scale: " .. tostring(self.Settings.UIScale),
        AutoButtonColor = false,
        ZIndex = 62,
    })
    UI.new("UICorner", { Parent = btnScale, CornerRadius = UDim.new(0, 12) })
    UI.new("UIStroke", { Parent = btnScale, Color = UI.Theme.Stroke, Transparency = 0.82, Thickness = 1 })
    btnScale.MouseButton1Click:Connect(function()
        local nextVals = { 0.9, 1, 1.05, 1.1 }
        local idx = 1
        for i, v in ipairs(nextVals) do
            if v == self.Settings.UIScale then idx = i break end
        end
        idx = (idx % #nextVals) + 1
        self.Settings.UIScale = nextVals[idx]
        btnScale.Text = "UI Scale: " .. tostring(self.Settings.UIScale)
        if self.CardScale then
            TweenService:Create(self.CardScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = self.Settings.UIScale }):Play()
        end
    end)
end

function Glass:_renderPlaceholder(title)
    self:clear(self.ContentList)
    self:_renderHeader(title, "Coming soon.")
end

function Glass:_renderPeople()
    self:clear(self.ContentList)
    self:_renderHeader("People", "Click a player to fill @username and run actions on the right.")

    local players = Players:GetPlayers()
    table.sort(players, function(a,b) return a.Name:lower() < b.Name:lower() end)
    for _, p in ipairs(players) do
        if self.SearchQuery ~= "" then
            local hay = string.lower(p.Name)
            if not string.find(hay, self.SearchQuery, 1, true) then
                continue
            end
        end

        local row = UI.new("TextButton", {
            Parent = self.ContentList,
            Size = UDim2.new(1, -8, 0, 48),
            BackgroundColor3 = UI.Theme.Interactive,
            BackgroundTransparency = 0.22,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 62,
        })
        UI.new("UICorner", { Parent = row, CornerRadius = UDim.new(0, 12) })
        UI.new("UIStroke", { Parent = row, Color = UI.Theme.Stroke, Transparency = 0.84 })

        local avatar = UI.new("ImageLabel", {
            Parent = row,
            BackgroundTransparency = 1,
            Size = UDim2.new(0, 28, 0, 28),
            Position = UDim2.new(0, 12, 0.5, -14),
            Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=60&h=60",
            ZIndex = 63,
        })
        UI.new("UICorner", { Parent = avatar, CornerRadius = UDim.new(1, 0) })

        UI.new("TextLabel", {
            Parent = row,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 48, 0, 6),
            Size = UDim2.new(1, -60, 0, 18),
            Font = UI.Theme.Font,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Color3.new(1,1,1),
            Text = p.Name,
            ZIndex = 63,
        })

        UI.new("TextLabel", {
            Parent = row,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 48, 0, 24),
            Size = UDim2.new(1, -60, 0, 16),
            Font = UI.Theme.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Color3.fromRGB(200,200,205),
            Text = "@" .. p.Name,
            ZIndex = 63,
        })

        row.MouseEnter:Connect(function() tween(row, { BackgroundTransparency = 0.12 }, 0.12) end)
        row.MouseLeave:Connect(function() tween(row, { BackgroundTransparency = 0.22 }, 0.12) end)
        row.MouseButton1Click:Connect(function()
            self.InputTarget.Text = "@" .. p.Name
            self.UI:ShowToast("Selected @" .. p.Name)
        end)
    end
end

function Glass:_renderBans()
    self:clear(self.ContentList)
    self:_renderHeader("Bans", "Lookup ban status by username, then unban.")

    local input = UI.new("TextBox", {
        Parent = self.ContentList,
        Size = UDim2.new(1, -8, 0, 38),
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.12,
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1,1,1),
        PlaceholderText = "@username",
        PlaceholderColor3 = Color3.fromRGB(170,170,175),
        ClearTextOnFocus = false,
        Text = "",
        ZIndex = 62,
    })
    UI.new("UICorner", { Parent = input, CornerRadius = UDim.new(0, 12) })
    UI.new("UIStroke", { Parent = input, Color = UI.Theme.Stroke, Transparency = 0.82, Thickness = 1 })
    UI.new("UIPadding", { Parent = input, PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) })

    local status = UI.new("TextLabel", {
        Parent = self.ContentList,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -8, 0, 18),
        Font = UI.Theme.Font,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.fromRGB(200,200,205),
        Text = "",
        ZIndex = 62,
    })

    local row = UI.new("Frame", {
        Parent = self.ContentList,
        BackgroundColor3 = UI.Theme.Content,
        BackgroundTransparency = 0.08,
        Size = UDim2.new(1, -8, 0, 52),
        ZIndex = 62,
    })
    UI.new("UICorner", { Parent = row, CornerRadius = UDim.new(0, 12) })
    UI.new("UIStroke", { Parent = row, Color = UI.Theme.Stroke, Transparency = 0.82, Thickness = 1 })

    local btnCheck = UI.new("TextButton", {
        Parent = row,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.12,
        Size = UDim2.new(0, 120, 0, 34),
        Position = UDim2.new(0, 10, 0.5, -17),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1,1,1),
        Text = "Check",
        AutoButtonColor = false,
        ZIndex = 63,
    })
    UI.new("UICorner", { Parent = btnCheck, CornerRadius = UDim.new(0, 10) })

    local btnUnban = UI.new("TextButton", {
        Parent = row,
        BackgroundColor3 = UI.Theme.Interactive,
        BackgroundTransparency = 0.12,
        Size = UDim2.new(0, 120, 0, 34),
        Position = UDim2.new(0, 140, 0.5, -17),
        Font = UI.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1,1,1),
        Text = "Unban",
        AutoButtonColor = false,
        ZIndex = 63,
    })
    UI.new("UICorner", { Parent = btnUnban, CornerRadius = UDim.new(0, 10) })

    local lastId
    btnCheck.MouseButton1Click:Connect(function()
        local name = tostring(input.Text or "")
        name = name:gsub("^%s+", ""):gsub("%s+$", "")
        if name:sub(1,1) == "@" then name = name:sub(2) end
        if name == "" then status.Text = "Type a username" return end
        local okId, userId = pcall(function() return Players:GetUserIdFromNameAsync(name) end)
        if not okId then status.Text = "User not found" return end
        lastId = userId
        local res = rfGetBanStatus:InvokeServer(userId)
        if res and res.ok then
            status.Text = res.banned and "Status: BANNED" or "Status: not banned"
        else
            status.Text = (res and res.message) or "Error"
        end
    end)

    btnUnban.MouseButton1Click:Connect(function()
        if not lastId then status.Text = "Check a username first" return end
        local f = { key = "Unban", label = "Unban Player", minRole = "Admin" }
        local args = { targetUserId = lastId }
        self:_openConfirmModal(f, args, lastId, tostring(input.Text or ""))
    end)
end

function Glass:showPage(pageKey)
    self.CurrentPage = pageKey
    for k, b in pairs(self.NavButtons) do
        setButtonState(b, k == pageKey)
    end

    if pageKey == "Home" then
        self:_renderHome()
        self.AnnounceModeBtn.Visible = false
    elseif pageKey == "Announcements" then
        self:_renderAnnouncements()
    elseif pageKey == "Utilities" then
        self:_renderUtilities()
        self.AnnounceModeBtn.Visible = false
    elseif pageKey == "Activities" then
        self:_renderActivities()
        self.AnnounceModeBtn.Visible = false
    elseif pageKey == "People" then
        self:_renderPeople()
        self.AnnounceModeBtn.Visible = false
    elseif pageKey == "Bans" then
        self:_renderBans()
        self.AnnounceModeBtn.Visible = false
    elseif pageKey == "Settings" then
        self:_renderSettings()
        self.AnnounceModeBtn.Visible = false
    else
        self:_renderPlaceholder(pageKey)
        self.AnnounceModeBtn.Visible = false
    end
end

function Glass:_legacy_buildTabs()
    self:clear(self.Sidebar)
    local cats=FeatureRegistry.GetVisibleFeatures(self.RoleName)
    for catKey,cat in pairs(cats) do
        local btn = UI.new("TextButton", {
            Parent = self.Sidebar,
            BackgroundColor3 = UI.Theme.Interactive,
            BackgroundTransparency = 0.18,
            Size = UDim2.new(1, -8, 0, 34),
            AutoButtonColor = false,
            Text = "",
            ZIndex = 62,
        })
        UI.new("UICorner", { Parent = btn, CornerRadius = UDim.new(0, 11) })
        UI.new("UIStroke", { Parent = btn, Color = UI.Theme.Stroke, Transparency = 0.82, Thickness = 1 })

        UI.new("ImageLabel", {
            Parent = btn,
            BackgroundTransparency = 1,
            Size = UDim2.new(0, 16, 0, 16),
            Position = UDim2.new(0, 12, 0.5, -8),
            Image = Icons.forCategory(catKey),
            ImageColor3 = Color3.fromRGB(230, 230, 235),
            ZIndex = 63,
        })
        UI.new("TextLabel", {
            Parent = btn,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 38, 0, 0),
            Size = UDim2.new(1, -46, 1, 0),
            Font = UI.Theme.Font,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Color3.fromRGB(240, 240, 245),
            Text = tostring(cat.label),
            ZIndex = 63,
        })
        btn.MouseEnter:Connect(function()
            if self.CurrentCategory ~= catKey then
                tween(btn, { BackgroundTransparency = 0.1 }, 0.12)
            end
        end)
        btn.MouseLeave:Connect(function()
            if self.CurrentCategory ~= catKey then
                tween(btn, { BackgroundTransparency = 0.18 }, 0.12)
            end
        end)
        btn.MouseButton1Click:Connect(function()
            self:showCategory(catKey)
        end)
        self.TabButtons[catKey]=btn
    end
    -- auto show first
    for k,_ in pairs(self.TabButtons) do self:showCategory(k) break end
end

function Glass:_legacy_showCategory(catKey)
    self.CurrentCategory = catKey
    for k,b in pairs(self.TabButtons) do
        setButtonState(b, k == catKey)
    end
    self:clear(self.ListFrame)
    self.SelectedRow = nil
    local cat=FeatureRegistry.GetVisibleFeatures(self.RoleName)[catKey]
    if not cat or #cat.features==0 then
        UI.new("TextLabel",{Parent=self.ListFrame,BackgroundTransparency=1,Size=UDim2.new(1,0,0,30),Font=UI.Theme.Font,TextSize=14,Text="No features."})
        return
    end
    for _,f in ipairs(cat.features) do
        if self.SearchQuery ~= "" then
            local hay = string.lower(tostring(f.label or ""))
            if not string.find(hay, self.SearchQuery, 1, true) then
                continue
            end
        end

        local row=UI.new("TextButton",{Parent=self.ListFrame,Size=UDim2.new(1,-8,0,40),BackgroundColor3=UI.Theme.Interactive,BackgroundTransparency=0.22,Text="",AutoButtonColor=false})
        UI.new("UICorner",{Parent=row,CornerRadius=UDim.new(0,10)})
        UI.new("UIStroke",{Parent=row,Color=UI.Theme.Stroke,Transparency=0.84})
        UI.new("ImageLabel", {
            Parent = row,
            BackgroundTransparency = 1,
            Size = UDim2.new(0, 16, 0, 16),
            Position = UDim2.new(0, 12, 0.5, -8),
            Image = Icons.forFeatureKey(f.key),
            ImageColor3 = Color3.fromRGB(230, 230, 235),
            ZIndex = 62,
        })
        UI.new("TextLabel", {
            Parent = row,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 40, 0, 0),
            Size = UDim2.new(1, -52, 1, 0),
            Font = UI.Theme.Font,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Color3.new(1, 1, 1),
            Text = tostring(f.label),
            ZIndex = 62,
        })
        row.MouseEnter:Connect(function()
            if self.SelectedRow ~= row then
                tween(row, { BackgroundTransparency = 0.12 }, 0.12)
            end
        end)
        row.MouseLeave:Connect(function()
            if self.SelectedRow ~= row then
                tween(row, { BackgroundTransparency = 0.22 }, 0.12)
            end
        end)
        row.MouseButton1Click:Connect(function()
            if self.SelectedRow and self.SelectedRow ~= row then
                tween(self.SelectedRow, { BackgroundTransparency = 0.22 }, 0.12)
            end
            self.SelectedRow = row
            tween(row, { BackgroundTransparency = 0 }, 0.12)
            self.SelectedFeature = f
            self.DetailsTitle.Text = tostring(f.label)
            self.DetailsMeta.Text = string.format("Key: %s\nMin Role: %s", tostring(f.key), tostring(f.minRole or "?"))

            if f.key == "Announce" then
                self.InputTarget.Visible = false
                self.InputText.PlaceholderText = "Announcement text"
                self.AnnounceModeBtn.Visible = true
            else
                self.InputTarget.Visible = true
                self.InputText.PlaceholderText = "Text / Reason (optional)"
                self.AnnounceModeBtn.Visible = false
            end
        end)
    end
end

function Glass:Open()
    if self.IsOpen then return end
    self.IsOpen=true
    self.Overlay.Visible=true
    self.Card.Visible=true
    self.Blur.Enabled=true
    TweenService:Create(self.Blur,TweenInfo.new(0.3),{Size=self.Settings.BlurStrength}):Play()
    self.Card.Position=UDim2.new(0.5,0,1.2,0)
    TweenService:Create(self.Card,TweenInfo.new(0.3,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Position=UDim2.fromScale(0.5,0.5)}):Play()
end

function Glass:Close()
    if not self.IsOpen then return end
    self.IsOpen=false
    TweenService:Create(self.Blur,TweenInfo.new(0.3),{Size=0}):Play()
    TweenService:Create(self.Card,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.In),{Position=UDim2.new(0.5,0,1.2,0)}):Play()
    task.delay(0.25,function()
        if not self.IsOpen then
            self.Card.Visible=false
            self.Overlay.Visible=false
            self.Blur.Enabled=false
        end
    end)
end

function Glass:Toggle()
    if self.IsOpen then self:Close() else self:Open() end
end

return Glass
