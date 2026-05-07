-- ╔══════════════════════════════════════╗
-- ║        LITTLE FOUU v1.2             ║
-- ║   LocalScript – StarterPlayerScripts ║
-- ╚══════════════════════════════════════╝

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")
local LocalPlayer      = Players.LocalPlayer
local Character        = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local Humanoid         = Character:WaitForChild("Humanoid")
local HRP              = Character:WaitForChild("HumanoidRootPart")

-- CONFIG
local Config = {
    SpeedNormal   = 16,
    StealSpeed    = 50,
    InfiniteJump  = false,
    FPSBoost      = false,
    InstantGrab   = false,
    AntiRagdoll   = false,
    AutoSpeed     = false,  -- master toggle for auto speed switching
    MenuLocked    = false,
    ButtonsLocked = false,
}

local function SaveConfig()
    _G.LittleFouuConfig = {
        SpeedNormal   = Config.SpeedNormal,
        StealSpeed    = Config.StealSpeed,
        InfiniteJump  = Config.InfiniteJump,
        FPSBoost      = Config.FPSBoost,
        InstantGrab   = Config.InstantGrab,
        AntiRagdoll   = Config.AntiRagdoll,
        AutoSpeed     = Config.AutoSpeed,
        MenuLocked    = Config.MenuLocked,
        ButtonsLocked = Config.ButtonsLocked,
    }
end

local function LoadConfig()
    if _G.LittleFouuConfig then
        for k,v in pairs(_G.LittleFouuConfig) do Config[k] = v end
    end
end
LoadConfig()

-- GUI ROOT
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name           = "LittleFouu"
ScreenGui.ResetOnSpawn   = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent         = LocalPlayer:WaitForChild("PlayerGui")

-- COLORS
local ACCENT    = Color3.fromRGB(255, 160, 30)
local ACCENT2   = Color3.fromRGB(255, 80,  0)
local BG_CARD   = Color3.fromRGB(22, 22, 32)
local TEXT_MAIN = Color3.fromRGB(240, 240, 240)
local TEXT_DIM  = Color3.fromRGB(140, 140, 160)

local function makeCorner(p, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = p
end
local function makePadding(p, px)
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft   = UDim.new(0, px)
    pad.PaddingRight  = UDim.new(0, px)
    pad.PaddingTop    = UDim.new(0, px)
    pad.PaddingBottom = UDim.new(0, px)
    pad.Parent = p
end

-- ══════════════════════════════════════
--  DRAGGABLE HELPER
-- ══════════════════════════════════════
local function makeDraggable(frame, handle)
    handle = handle or frame
    local dragging, dragInput, dragStart, startPos
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging  = true
            dragStart = input.Position
            startPos  = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- ══════════════════════════════════════
--  AUTO SPEED LOGIC
--  Detects if player is holding something
--  by checking for Tool or carried parts
-- ══════════════════════════════════════
local function isHoldingSomething()
    -- Check for equipped Tool
    if Character:FindFirstChildOfClass("Tool") then return true end
    -- Check for WeldConstraint attaching a part to HRP (common carry mechanic)
    for _, w in ipairs(HRP:GetChildren()) do
        if w:IsA("WeldConstraint") or w:IsA("Weld") then
            return true
        end
    end
    -- Check for parts welded to character root
    for _, obj in ipairs(Character:GetDescendants()) do
        if (obj:IsA("WeldConstraint") or obj:IsA("Weld")) then
            local p0 = obj:IsA("WeldConstraint") and obj.Part0 or obj.Part0
            local p1 = obj:IsA("WeldConstraint") and obj.Part1 or obj.Part1
            if p0 and p1 then
                local inChar0 = p0:IsDescendantOf(Character)
                local inChar1 = p1:IsDescendantOf(Character)
                if (inChar0 and not inChar1) or (not inChar0 and inChar1) then
                    return true
                end
            end
        end
    end
    return false
end

local autoSpeedConn = nil
local function startAutoSpeed()
    if autoSpeedConn then autoSpeedConn:Disconnect() end
    autoSpeedConn = RunService.Heartbeat:Connect(function()
        if not Config.AutoSpeed then
            autoSpeedConn:Disconnect()
            autoSpeedConn = nil
            return
        end
        if Humanoid then
            if isHoldingSomething() then
                if Humanoid.WalkSpeed ~= Config.StealSpeed then
                    Humanoid.WalkSpeed = Config.StealSpeed
                end
            else
                if Humanoid.WalkSpeed ~= Config.SpeedNormal then
                    Humanoid.WalkSpeed = Config.SpeedNormal
                end
            end
        end
    end)
end

-- ══════════════════════════════════════
--  FLOATING BUTTON
-- ══════════════════════════════════════
local floatIndex = 0

local function createFloatingButton(label, icon, isToggle, callback)
    floatIndex = floatIndex + 1
    local yOffset = (floatIndex - 1) * 52 + 120

    local wrapper = Instance.new("Frame")
    wrapper.Name             = "FloatWrap_" .. label
    wrapper.Size             = UDim2.new(0, 148, 0, 44)
    wrapper.Position         = UDim2.new(0, 8, 0, yOffset)
    wrapper.BackgroundColor3 = Color3.fromRGB(12, 12, 20)
    wrapper.BorderSizePixel  = 0
    wrapper.ZIndex           = 5
    wrapper.Visible          = false
    wrapper.Active           = true
    wrapper.Parent           = ScreenGui
    makeCorner(wrapper, 10)

    local handle = Instance.new("Frame")
    handle.Size            = UDim2.new(1, 0, 0, 12)
    handle.BackgroundColor3 = Color3.fromRGB(30,30,45)
    handle.BorderSizePixel = 0
    handle.ZIndex          = 6
    handle.Parent          = wrapper
    makeCorner(handle, 6)

    local handleLbl = Instance.new("TextLabel")
    handleLbl.Size               = UDim2.new(1,0,1,0)
    handleLbl.BackgroundTransparency = 1
    handleLbl.Text               = "· · ·"
    handleLbl.TextColor3         = Color3.fromRGB(100,100,120)
    handleLbl.TextSize           = 9
    handleLbl.Font               = Enum.Font.GothamBold
    handleLbl.ZIndex             = 7
    handleLbl.Parent             = handle

    local strip = Instance.new("Frame")
    strip.Size            = UDim2.new(0, 4, 1, -12)
    strip.Position        = UDim2.new(0, 0, 0, 12)
    strip.BackgroundColor3 = ACCENT2
    strip.BorderSizePixel = 0
    strip.ZIndex          = 6
    strip.Parent          = wrapper

    -- dot only for toggles
    local dot
    if isToggle then
        dot = Instance.new("Frame")
        dot.Size            = UDim2.new(0, 8, 0, 8)
        dot.Position        = UDim2.new(1, -12, 0.5, 4)
        dot.BackgroundColor3 = Color3.fromRGB(80,80,100)
        dot.BorderSizePixel = 0
        dot.ZIndex          = 7
        dot.Parent          = wrapper
        makeCorner(dot, 4)
    end

    local btn = Instance.new("TextButton")
    btn.Size              = UDim2.new(1,-4,1,-12)
    btn.Position          = UDim2.new(0,4,0,12)
    btn.BackgroundTransparency = 1
    btn.Text              = icon .. "  " .. label
    btn.TextColor3        = TEXT_MAIN
    btn.TextSize          = 12
    btn.Font              = Enum.Font.GothamBold
    btn.TextXAlignment    = Enum.TextXAlignment.Center
    btn.ZIndex            = 7
    btn.Parent            = wrapper

    makeDraggable(wrapper, handle)

    local active = false

    if isToggle then
        btn.MouseButton1Click:Connect(function()
            if Config.ButtonsLocked then return end
            active = not active
            dot.BackgroundColor3 = active
                and Color3.fromRGB(80,220,80)
                or  Color3.fromRGB(80,80,100)
            wrapper.BackgroundColor3 = active
                and Color3.fromRGB(22,22,38)
                or  Color3.fromRGB(12,12,20)
            if callback then callback(active) end
        end)
    else
        -- one-shot button: fires once per tap, no toggle state
        btn.MouseButton1Click:Connect(function()
            if Config.ButtonsLocked then return end
            if callback then callback() end
            -- brief flash feedback
            wrapper.BackgroundColor3 = Color3.fromRGB(40,40,60)
            task.delay(0.15, function()
                wrapper.BackgroundColor3 = Color3.fromRGB(12,12,20)
            end)
        end)
    end

    return {
        Show     = function() wrapper.Visible = true  end,
        Hide     = function() wrapper.Visible = false end,
        Reset    = function()
            active = false
            if dot then dot.BackgroundColor3 = Color3.fromRGB(80,80,100) end
            wrapper.BackgroundColor3 = Color3.fromRGB(12,12,20)
        end,
        IsVisible = function() return wrapper.Visible end,
    }
end

-- ══════════════════════════════════════
--  MAIN MENU
-- ══════════════════════════════════════
local Main = Instance.new("Frame")
Main.Name             = "Main"
Main.Size             = UDim2.new(0, 340, 0, 520)
Main.Position         = UDim2.new(0.5, -170, 0.5, -260)
Main.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
Main.BorderSizePixel  = 0
Main.ClipsDescendants = true
Main.Parent           = ScreenGui
makeCorner(Main, 12)

local TopAccent = Instance.new("Frame")
TopAccent.Size            = UDim2.new(1,0,0,3)
TopAccent.BackgroundColor3 = ACCENT2
TopAccent.BorderSizePixel = 0
TopAccent.Parent          = Main
local AG = Instance.new("UIGradient")
AG.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,   Color3.fromRGB(255,80,0)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255,200,0)),
    ColorSequenceKeypoint.new(1,   Color3.fromRGB(255,80,0)),
})
AG.Parent = TopAccent

local TitleBar = Instance.new("Frame")
TitleBar.Size            = UDim2.new(1,0,0,40)
TitleBar.Position        = UDim2.new(0,0,0,3)
TitleBar.BackgroundColor3 = Color3.fromRGB(18,18,25)
TitleBar.BorderSizePixel = 0
TitleBar.Parent          = Main

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size               = UDim2.new(1,-80,1,0)
TitleLabel.Position           = UDim2.new(0,12,0,0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text               = "🔥 LITTLE FOUU"
TitleLabel.TextColor3         = Color3.fromRGB(255,200,80)
TitleLabel.TextSize           = 16
TitleLabel.Font               = Enum.Font.GothamBold
TitleLabel.TextXAlignment     = Enum.TextXAlignment.Left
TitleLabel.Parent             = TitleBar

local MinBtn = Instance.new("TextButton")
MinBtn.Size            = UDim2.new(0,28,0,28)
MinBtn.Position        = UDim2.new(1,-36,0.5,-14)
MinBtn.BackgroundColor3 = Color3.fromRGB(50,50,60)
MinBtn.Text            = "–"
MinBtn.TextColor3      = Color3.fromRGB(255,255,255)
MinBtn.TextSize        = 18
MinBtn.Font            = Enum.Font.GothamBold
MinBtn.BorderSizePixel = 0
MinBtn.Parent          = TitleBar
makeCorner(MinBtn, 6)

makeDraggable(Main, TitleBar)

local TabBar = Instance.new("Frame")
TabBar.Size            = UDim2.new(1,0,0,34)
TabBar.Position        = UDim2.new(0,0,0,43)
TabBar.BackgroundColor3 = Color3.fromRGB(14,14,20)
TabBar.BorderSizePixel = 0
TabBar.Parent          = Main
local TL = Instance.new("UIListLayout")
TL.FillDirection = Enum.FillDirection.Horizontal
TL.SortOrder     = Enum.SortOrder.LayoutOrder
TL.Padding       = UDim.new(0,2)
TL.Parent        = TabBar

local Content = Instance.new("Frame")
Content.Size                = UDim2.new(1,0,1,-77)
Content.Position            = UDim2.new(0,0,0,77)
Content.BackgroundTransparency = 1
Content.Parent              = Main

-- ══════════════════════════════════════
--  SCROLL + SECTION + TOGGLE + SLIDER
-- ══════════════════════════════════════
local function makeScrollPage()
    local sf = Instance.new("ScrollingFrame")
    sf.Size                = UDim2.new(1,0,1,0)
    sf.BackgroundTransparency = 1
    sf.ScrollBarThickness  = 3
    sf.ScrollBarImageColor3 = ACCENT
    sf.CanvasSize          = UDim2.new(0,0,0,0)
    sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sf.Visible             = false
    sf.Parent              = Content
    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding   = UDim.new(0,8)
    layout.Parent    = sf
    makePadding(sf, 10)
    return sf
end

local function makeSection(parent, text, order)
    local lbl = Instance.new("TextLabel")
    lbl.Size               = UDim2.new(1,0,0,22)
    lbl.BackgroundTransparency = 1
    lbl.Text               = "── " .. text .. " ──"
    lbl.TextColor3         = ACCENT
    lbl.TextSize           = 11
    lbl.Font               = Enum.Font.GothamBold
    lbl.TextXAlignment     = Enum.TextXAlignment.Left
    lbl.LayoutOrder        = order or 0
    lbl.Parent             = parent
end

local function makeToggle(parent, labelText, defaultState, order, callback)
    local row = Instance.new("Frame")
    row.Size            = UDim2.new(1,0,0,38)
    row.BackgroundColor3 = BG_CARD
    row.BorderSizePixel = 0
    row.LayoutOrder     = order
    row.Parent          = parent
    makeCorner(row, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size               = UDim2.new(1,-70,1,0)
    lbl.Position           = UDim2.new(0,12,0,0)
    lbl.BackgroundTransparency = 1
    lbl.Text               = labelText
    lbl.TextColor3         = TEXT_MAIN
    lbl.TextSize           = 13
    lbl.Font               = Enum.Font.Gotham
    lbl.TextXAlignment     = Enum.TextXAlignment.Left
    lbl.Parent             = row

    local pill = Instance.new("TextButton")
    pill.Size            = UDim2.new(0,52,0,24)
    pill.Position        = UDim2.new(1,-62,0.5,-12)
    pill.BorderSizePixel = 0
    pill.Text            = defaultState and "ON" or "OFF"
    pill.TextSize        = 11
    pill.Font            = Enum.Font.GothamBold
    pill.TextColor3      = Color3.fromRGB(255,255,255)
    pill.BackgroundColor3 = defaultState and ACCENT2 or Color3.fromRGB(50,50,65)
    pill.Parent          = row
    makeCorner(pill, 12)

    local state = defaultState
    pill.MouseButton1Click:Connect(function()
        state = not state
        pill.Text = state and "ON" or "OFF"
        pill.BackgroundColor3 = state and ACCENT2 or Color3.fromRGB(50,50,65)
        if callback then callback(state) end
    end)

    return {
        SetState = function(s)
            state = s
            pill.Text = s and "ON" or "OFF"
            pill.BackgroundColor3 = s and ACCENT2 or Color3.fromRGB(50,50,65)
        end,
        GetState = function() return state end
    }
end

local function makeSlider(parent, labelText, minVal, maxVal, currentVal, order, callback)
    local row = Instance.new("Frame")
    row.Size            = UDim2.new(1,0,0,54)
    row.BackgroundColor3 = BG_CARD
    row.BorderSizePixel = 0
    row.LayoutOrder     = order
    row.Parent          = parent
    makeCorner(row, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size               = UDim2.new(1,-10,0,22)
    lbl.Position           = UDim2.new(0,12,0,4)
    lbl.BackgroundTransparency = 1
    lbl.Text               = labelText
    lbl.TextColor3         = TEXT_DIM
    lbl.TextSize           = 11
    lbl.Font               = Enum.Font.Gotham
    lbl.TextXAlignment     = Enum.TextXAlignment.Left
    lbl.Parent             = row

    local val = currentVal

    local minusBtn = Instance.new("TextButton")
    minusBtn.Size            = UDim2.new(0,28,0,24)
    minusBtn.Position        = UDim2.new(0,10,1,-30)
    minusBtn.BackgroundColor3 = Color3.fromRGB(40,40,55)
    minusBtn.Text            = "−"
    minusBtn.TextColor3      = TEXT_MAIN
    minusBtn.TextSize        = 16
    minusBtn.Font            = Enum.Font.GothamBold
    minusBtn.BorderSizePixel = 0
    minusBtn.Parent          = row
    makeCorner(minusBtn, 6)

    local valLabel = Instance.new("TextLabel")
    valLabel.Size               = UDim2.new(0,60,0,24)
    valLabel.Position           = UDim2.new(0,44,1,-30)
    valLabel.BackgroundTransparency = 1
    valLabel.Text               = tostring(val)
    valLabel.TextColor3         = ACCENT
    valLabel.TextSize           = 14
    valLabel.Font               = Enum.Font.GothamBold
    valLabel.TextXAlignment     = Enum.TextXAlignment.Center
    valLabel.Parent             = row

    local plusBtn = Instance.new("TextButton")
    plusBtn.Size            = UDim2.new(0,28,0,24)
    plusBtn.Position        = UDim2.new(0,110,1,-30)
    plusBtn.BackgroundColor3 = ACCENT2
    plusBtn.Text            = "+"
    plusBtn.TextColor3      = Color3.fromRGB(255,255,255)
    plusBtn.TextSize        = 16
    plusBtn.Font            = Enum.Font.GothamBold
    plusBtn.BorderSizePixel = 0
    plusBtn.Parent          = row
    makeCorner(plusBtn, 6)

    local function update(newVal)
        val = math.clamp(newVal, minVal, maxVal)
        valLabel.Text = tostring(val)
        if callback then callback(val) end
    end
    minusBtn.MouseButton1Click:Connect(function() update(val - 1) end)
    plusBtn.MouseButton1Click:Connect(function()  update(val + 1) end)

    return { GetValue = function() return val end }
end

-- ══════════════════════════════════════
--  TABS
-- ══════════════════════════════════════
local tabs  = {}
local pages = {}

local function makeTab(name, icon, order)
    local tabBtn = Instance.new("TextButton")
    tabBtn.Size            = UDim2.new(0,90,1,0)
    tabBtn.BackgroundColor3 = Color3.fromRGB(14,14,20)
    tabBtn.BorderSizePixel = 0
    tabBtn.Text            = icon .. " " .. name
    tabBtn.TextColor3      = TEXT_DIM
    tabBtn.TextSize        = 11
    tabBtn.Font            = Enum.Font.GothamBold
    tabBtn.LayoutOrder     = order
    tabBtn.Parent          = TabBar

    local page = makeScrollPage()
    tabs[name]  = tabBtn
    pages[name] = page

    tabBtn.MouseButton1Click:Connect(function()
        for n,p in pairs(pages) do
            p.Visible = false
            tabs[n].TextColor3      = TEXT_DIM
            tabs[n].BackgroundColor3 = Color3.fromRGB(14,14,20)
        end
        page.Visible = true
        tabBtn.TextColor3      = ACCENT
        tabBtn.BackgroundColor3 = Color3.fromRGB(22,22,32)
    end)

    return page
end

local optionsPage = makeTab("Options", "⚙",  1)
local buttonsPage = makeTab("Buttons", "🎮", 2)
pages["Options"].Visible       = true
tabs["Options"].TextColor3      = ACCENT
tabs["Options"].BackgroundColor3 = Color3.fromRGB(22,22,32)

-- ══════════════════════════════════════
--  OPTIONS TAB
-- ══════════════════════════════════════
makeSection(optionsPage, "SPEED", 1)

local speedNormalSlider = makeSlider(
    optionsPage, "Speed Normal", 8, 100, Config.SpeedNormal, 2,
    function(v) Config.SpeedNormal = v end
)
local stealSpeedSlider = makeSlider(
    optionsPage, "Steal Speed", 8, 500, Config.StealSpeed, 3,
    function(v) Config.StealSpeed = v end
)

makeSection(optionsPage, "AUTO SPEED", 4)

local autoSpeedToggle = makeToggle(
    optionsPage, "Auto Speed Switch", Config.AutoSpeed, 5,
    function(state)
        Config.AutoSpeed = state
        if state then
            startAutoSpeed()
        else
            if autoSpeedConn then
                autoSpeedConn:Disconnect()
                autoSpeedConn = nil
            end
            Humanoid.WalkSpeed = 16
        end
    end
)

makeSection(optionsPage, "GAMEPLAY", 6)

local infJumpToggle = makeToggle(
    optionsPage, "Infinite Jump", Config.InfiniteJump, 7,
    function(state) Config.InfiniteJump = state end
)

local instantGrabToggle = makeToggle(
    optionsPage, "Instant Grab", Config.InstantGrab, 8,
    function(state)
        Config.InstantGrab = state
        if state then
            _G.IGConn = RunService.Heartbeat:Connect(function()
                if not Config.InstantGrab then _G.IGConn:Disconnect() return end
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("BasePart") and
                      (obj.Name:lower():find("brainrot") or obj.Name:lower():find("grab")) then
                        if (HRP.Position - obj.Position).Magnitude < 40 then
                            HRP.CFrame = CFrame.new(obj.Position + Vector3.new(0,2,0))
                        end
                    end
                end
            end)
        elseif _G.IGConn then
            _G.IGConn:Disconnect()
        end
    end
)

local antiRagdollToggle = makeToggle(
    optionsPage, "Anti Ragdoll", Config.AntiRagdoll, 9,
    function(state)
        Config.AntiRagdoll = state
        if state then
            _G.ARConn = RunService.Heartbeat:Connect(function()
                if not Config.AntiRagdoll then _G.ARConn:Disconnect() return end
                if Humanoid then
                    local s = Humanoid:GetState()
                    if s == Enum.HumanoidStateType.Ragdoll
                    or s == Enum.HumanoidStateType.FallingDown then
                        Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
                    end
                end
            end)
        elseif _G.ARConn then
            _G.ARConn:Disconnect()
        end
    end
)

makeSection(optionsPage, "PERFORMANCE", 10)

local fpsBoostToggle = makeToggle(
    optionsPage, "FPS Boost", Config.FPSBoost, 11,
    function(state)
        Config.FPSBoost = state
        if state then
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("ParticleEmitter") or obj:IsA("Smoke")
                or obj:IsA("Fire") or obj:IsA("Sparkles") then
                    obj.Enabled = false
                end
            end
        end
    end
)

makeSection(optionsPage, "MENU", 12)

local lockMenuToggle = makeToggle(
    optionsPage, "Lock Menu Position", Config.MenuLocked, 13,
    function(state) Config.MenuLocked = state end
)
local lockBtnsToggle = makeToggle(
    optionsPage, "Lock Buttons", Config.ButtonsLocked, 14,
    function(state) Config.ButtonsLocked = state end
)

-- SAVE BUTTON
local saveBtnFrame = Instance.new("Frame")
saveBtnFrame.Size            = UDim2.new(1,0,0,40)
saveBtnFrame.BackgroundColor3 = Color3.fromRGB(30,140,80)
saveBtnFrame.BorderSizePixel = 0
saveBtnFrame.LayoutOrder     = 15
saveBtnFrame.Parent          = optionsPage
makeCorner(saveBtnFrame, 8)
local sg = Instance.new("UIGradient")
sg.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(40,180,90)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(20,110,60)),
})
sg.Rotation = 90
sg.Parent = saveBtnFrame

local saveBtn = Instance.new("TextButton")
saveBtn.Size               = UDim2.new(1,0,1,0)
saveBtn.BackgroundTransparency = 1
saveBtn.Text               = "💾  SAVE CONFIG"
saveBtn.TextColor3         = Color3.fromRGB(255,255,255)
saveBtn.TextSize           = 13
saveBtn.Font               = Enum.Font.GothamBold
saveBtn.BorderSizePixel    = 0
saveBtn.Parent             = saveBtnFrame

saveBtn.MouseButton1Click:Connect(function()
    Config.SpeedNormal   = speedNormalSlider.GetValue()
    Config.StealSpeed    = stealSpeedSlider.GetValue()
    Config.InfiniteJump  = infJumpToggle.GetState()
    Config.InstantGrab   = instantGrabToggle.GetState()
    Config.AntiRagdoll   = antiRagdollToggle.GetState()
    Config.AutoSpeed     = autoSpeedToggle.GetState()
    Config.FPSBoost      = fpsBoostToggle.GetState()
    Config.MenuLocked    = lockMenuToggle.GetState()
    Config.ButtonsLocked = lockBtnsToggle.GetState()
    SaveConfig()
    saveBtn.Text = "✅  Saved!"
    saveBtnFrame.BackgroundColor3 = Color3.fromRGB(20,180,80)
    task.delay(1.5, function()
        saveBtn.Text = "💾  SAVE CONFIG"
        saveBtnFrame.BackgroundColor3 = Color3.fromRGB(30,140,80)
    end)
end)

-- ══════════════════════════════════════
--  BUTTONS TAB
-- ══════════════════════════════════════
makeSection(buttonsPage, "ACTIONS", 1)

local function makeMenuButton(parent, label, order, callback)
    local btn = Instance.new("TextButton")
    btn.Size            = UDim2.new(1,0,0,44)
    btn.BackgroundColor3 = Color3.fromRGB(30,30,45)
    btn.Text            = label
    btn.TextColor3      = TEXT_MAIN
    btn.TextSize        = 13
    btn.Font            = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.LayoutOrder     = order
    btn.Parent          = parent
    makeCorner(btn, 8)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255,100,20)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(180,50,0)),
    })
    g.Rotation = 90
    g.Parent = btn
    btn.MouseButton1Click:Connect(function()
        if Config.ButtonsLocked then return end
        if callback then callback() end
    end)
    return btn
end

-- Speed Normal floating (toggle)
local fbSN = createFloatingButton("Speed Normal", "🚶", true, function(active)
    if not Config.AutoSpeed then
        Humanoid.WalkSpeed = active and Config.SpeedNormal or 16
    end
end)
makeMenuButton(buttonsPage, "🚶  Speed Normal", 2, function()
    if fbSN.IsVisible() then fbSN.Hide() fbSN.Reset()
    else fbSN.Show() end
end)

-- Steal Speed floating (toggle)
local fbSS = createFloatingButton("Steal Speed", "🏃", true, function(active)
    if not Config.AutoSpeed then
        Humanoid.WalkSpeed = active and Config.StealSpeed or 16
    end
end)
makeMenuButton(buttonsPage, "🏃  Steal Speed", 3, function()
    if fbSS.IsVisible() then fbSS.Hide() fbSS.Reset()
    else fbSS.Show() end
end)

-- TP Down floating (one-shot, no toggle)
local fbTP = createFloatingButton("TP Down", "⬇", false, function()
    local ray = Ray.new(HRP.Position, Vector3.new(0,-500,0))
    local hit, pos = workspace:FindPartOnRayWithIgnoreList(ray, {Character})
    if hit then
        HRP.CFrame = CFrame.new(pos + Vector3.new(0,3,0))
    else
        HRP.CFrame = HRP.CFrame * CFrame.new(0,-50,0)
    end
end)
makeMenuButton(buttonsPage, "⬇  TP Down", 4, function()
    if fbTP.IsVisible() then fbTP.Hide()
    else fbTP.Show() end
end)

-- ══════════════════════════════════════
--  MINIMIZE
-- ══════════════════════════════════════
local minimized = false
MinBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    if minimized then
        TweenService:Create(Main, TweenInfo.new(0.25), {Size = UDim2.new(0,340,0,43)}):Play()
        MinBtn.Text = "□"
    else
        TweenService:Create(Main, TweenInfo.new(0.25), {Size = UDim2.new(0,340,0,520)}):Play()
        MinBtn.Text = "–"
    end
end)

-- ══════════════════════════════════════
--  INFINITE JUMP
-- ══════════════════════════════════════
UserInputService.JumpRequest:Connect(function()
    if Config.InfiniteJump then
        Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- ══════════════════════════════════════
--  RESPAWN
-- ══════════════════════════════════════
LocalPlayer.CharacterAdded:Connect(function(char)
    Character = char
    Humanoid  = char:WaitForChild("Humanoid")
    HRP       = char:WaitForChild("HumanoidRootPart")
    if Config.AutoSpeed then startAutoSpeed() end
end)

-- Start auto speed if was saved ON
if Config.AutoSpeed then startAutoSpeed() end

print("✅ Little Fouu v1.2 loaded.")
