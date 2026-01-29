--[[
    UI helper library (minimal) for DMG admin.
]]
local TweenService = game:GetService("TweenService")

local UI = {}
UI.__index = UI

UI.Theme = {
    Background = Color3.fromRGB(22,22,24),
    Content    = Color3.fromRGB(30,30,32),
    Interactive= Color3.fromRGB(40,40,42),
    Stroke     = Color3.fromRGB(60,60,60),
    Accent     = Color3.fromRGB(10,132,255),
    Font       = Enum.Font.Gotham,
}

function UI:ApplyShadow(frame)
    local s = UI.new("ImageLabel", {
        Parent = frame,
        Name = "Shadow",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 6),
        Size = UDim2.new(1, 36, 1, 36),
        ZIndex = (frame.ZIndex or 1) - 1,
        Image = "rbxassetid://1316045217", -- soft shadow
        ImageTransparency = 0.72,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(10, 10, 118, 118),
    })
    return s
end

function UI.new(cls,props)
    local o = Instance.new(cls)
    for k,v in pairs(props) do o[k]=v end
    return o
end

function UI:Init(gui)
    self.Gui = gui
end

function UI:GlassOverlay()
    return UI.new("Frame",{
        Parent=self.Gui,
        BackgroundColor3=Color3.new(),
        BackgroundTransparency=0.4,
        Size=UDim2.fromScale(1,1),
        ZIndex=50,
    })
end

function UI:GlassCard(size)
    local f = UI.new("Frame",{
        Parent=self.Gui,
        Size=size,
        AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5),
        BackgroundColor3=self.Theme.Content,
        BackgroundTransparency=0.05,
        ZIndex=60,
    })
    UI.new("UICorner",{Parent=f,CornerRadius=UDim.new(0,14)})
    UI.new("UIStroke",{Parent=f,Color=self.Theme.Stroke,Transparency=0.78,Thickness=1})
    return f
end

function UI:SidebarButton(text)
    local b = UI.new("TextButton",{
        Size=UDim2.new(1,-12,0,32),
        BackgroundColor3=self.Theme.Interactive,
        Text=text,
        Font=self.Theme.Font,
        TextSize=14,
        TextColor3=Color3.new(1,1,1),
        AutoButtonColor=false,
    })
    UI.new("UICorner",{Parent=b,CornerRadius=UDim.new(0,6)})
    UI.new("UIStroke",{Parent=b,Color=self.Theme.Stroke,Transparency=0.5,Thickness=1})
    local orig=b.BackgroundColor3
    b.MouseEnter:Connect(function()
        TweenService:Create(b,TweenInfo.new(0.15),{BackgroundColor3=orig:lerp(Color3.new(),0.2)}):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b,TweenInfo.new(0.15),{BackgroundColor3=orig}):Play()
    end)
    return b
end

function UI:CreateHeader(titleText)
    local bar = UI.new("Frame", {
        Parent = self.Gui,
        BackgroundColor3 = self.Theme.Background,
        BackgroundTransparency = 0.08,
        Size = UDim2.new(1, 0, 0, 54),
        Position = UDim2.new(0, 0, 0, 0),
        ZIndex = 65,
    })
    UI.new("UICorner", { Parent = bar, CornerRadius = UDim.new(0, 14) })
    UI.new("UIStroke", { Parent = bar, Color = self.Theme.Stroke, Transparency = 0.7, Thickness = 1 })

    local title = UI.new("TextLabel", {
        Parent = bar,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -24, 1, 0),
        Position = UDim2.new(0, 14, 0, 0),
        Font = self.Theme.Font,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.new(1, 1, 1),
        Text = titleText or "DMG",
        ZIndex = 66,
    })

    return bar, title
end

function UI:CreateSearchBox(parent)
    local box = UI.new("TextBox", {
        Parent = parent,
        Size = UDim2.new(0, 220, 0, 32),
        BackgroundColor3 = self.Theme.Interactive,
        BackgroundTransparency = 0.08,
        Text = "",
        PlaceholderText = "Search…",
        ClearTextOnFocus = false,
        Font = self.Theme.Font,
        TextSize = 14,
        TextColor3 = Color3.new(1, 1, 1),
        PlaceholderColor3 = Color3.fromRGB(170, 170, 175),
        ZIndex = 66,
    })
    UI.new("UICorner", { Parent = box, CornerRadius = UDim.new(0, 10) })
    UI.new("UIStroke", { Parent = box, Color = self.Theme.Stroke, Transparency = 0.75, Thickness = 1 })
    UI.new("UIPadding", { Parent = box, PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
    return box
end

-- simple toast bottom-right
local active=0
function UI:ShowToast(msg)
    active+=1;local idx=active
    local frame=UI.new("Frame",{
        Parent=self.Gui,
        Size=UDim2.new(0,260,0,38),
        AnchorPoint=Vector2.new(1,1),
        Position=UDim2.new(1,-20,1,-20-(idx-1)*46),
        BackgroundColor3=self.Theme.Content,
        BackgroundTransparency=0.05,
        ZIndex=100,
    })
    UI.new("UICorner",{Parent=frame,CornerRadius=UDim.new(0,8)})
    UI.new("UIStroke",{Parent=frame,Color=self.Theme.Stroke,Transparency=0.3})
    local lbl=UI.new("TextLabel",{
        Parent=frame,Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        Font=self.Theme.Font,TextSize=14,TextColor3=Color3.new(1,1,1),Text=msg,TextWrapped=true,
    })
    task.delay(3,function()
        TweenService:Create(lbl,TweenInfo.new(0.25),{TextTransparency=1}):Play()
        TweenService:Create(frame,TweenInfo.new(0.25),{BackgroundTransparency=1}):Play()
        task.wait(0.3);frame:Destroy()
    end)
end

return setmetatable({},UI)
