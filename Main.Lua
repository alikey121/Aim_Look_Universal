--==================================================
--              JS LIKE BETA
--==================================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local CoreGui = game:GetService("CoreGui")

local Config = {
    AimEnabled = false,
    FOVSize = 150,
    ShowFOV = false,
    Whitelist = {},
    SpyEnabled = false
}

local LookActive = false
local currentLookTarget = nil
local SpyTags = {}
local SpyConnections = {}
local SpyCreating = {}
local SpyGeneration = 0
local SpyScanTimer = 0

local RED = Color3.fromRGB(255, 35, 45)
local GREEN = Color3.fromRGB(40, 255, 100)
local BLACK = Color3.fromRGB(0, 0, 0)
local DARK = Color3.fromRGB(15, 15, 17)
local PANEL = Color3.fromRGB(23, 23, 26)

--==================================================
--              GUI PRINCIPAL
--==================================================

if CoreGui:FindFirstChild("JsLikeBetaMenu") then
    CoreGui.JsLikeBetaMenu:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "JsLikeBetaMenu"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 9999
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = CoreGui

local function corner(object, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = object
    return c
end

local function stroke(object, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness
    s.Parent = object
    return s
end

local function tween(object, properties, duration)
    TweenService:Create(
        object,
        TweenInfo.new(
            duration or 0.2,
            Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out
        ),
        properties
    ):Play()
end

--==================================================
--              ARRASTRE
--==================================================

local function makeDraggable(gui, handle)
    local dragging = false
    local dragInput
    local dragStart
    local startPosition

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            dragInput = input
            dragStart = input.Position
            startPosition = gui.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    dragInput = nil
                end
            end)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end

        local validInput =
            input == dragInput
            or (
                dragInput
                and dragInput.UserInputType == Enum.UserInputType.MouseButton1
                and input.UserInputType == Enum.UserInputType.MouseMovement
            )

        if validInput then
            local delta = input.Position - dragStart

            gui.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)
end

--==================================================
--              FOV Y PUNTO CENTRAL
--==================================================

local CenterDot = Instance.new("Frame")
CenterDot.AnchorPoint = Vector2.new(0.5, 0.5)
CenterDot.Position = UDim2.fromScale(0.5, 0.5)
CenterDot.Size = UDim2.fromOffset(4, 4)
CenterDot.BackgroundColor3 = BLACK
CenterDot.BorderSizePixel = 0
CenterDot.Visible = false
CenterDot.Parent = ScreenGui
corner(CenterDot, 10)
stroke(CenterDot, RED, 1)

local FOVCircleBlack = Instance.new("Frame")
FOVCircleBlack.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircleBlack.Position = UDim2.fromScale(0.5, 0.5)
FOVCircleBlack.BackgroundTransparency = 1
FOVCircleBlack.Visible = false
FOVCircleBlack.Parent = ScreenGui
corner(FOVCircleBlack, 1000)
stroke(FOVCircleBlack, BLACK, 3.5)

local FOVCircleRed = Instance.new("Frame")
FOVCircleRed.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircleRed.Position = UDim2.fromScale(0.5, 0.5)
FOVCircleRed.BackgroundTransparency = 1
FOVCircleRed.Visible = false
FOVCircleRed.Parent = ScreenGui
corner(FOVCircleRed, 1000)
stroke(FOVCircleRed, RED, 1.5)

local function updateFOVVisual()
    local diameter = Config.FOVSize * 2

    FOVCircleBlack.Size = UDim2.fromOffset(diameter, diameter)
    FOVCircleRed.Size = UDim2.fromOffset(diameter, diameter)

    FOVCircleBlack.Visible = Config.ShowFOV
    FOVCircleRed.Visible = Config.ShowFOV
    CenterDot.Visible = Config.ShowFOV
end

--==================================================
--              BOTONES FLOTANTES
--==================================================

local function createCircularButton(name, position, size, text)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Size = UDim2.fromOffset(size, size)
    btn.Position = position
    btn.BackgroundColor3 = DARK
    btn.Text = text
    btn.TextColor3 = RED
    btn.TextSize = 17
    btn.Font = Enum.Font.GothamBold
    btn.AutoButtonColor = false
    btn.Active = true
    btn.Parent = ScreenGui

    corner(btn, size)
    stroke(btn, RED, 1.7)

    makeDraggable(btn, btn)

    return btn
end

local MainToggleButton = createCircularButton(
    "MainButton",
    UDim2.new(0, 20, 0, 150),
    58,
    "Js"
)

local LookButton = createCircularButton(
    "LookButton",
    UDim2.new(0, 20, 0, 225),
    62,
    "Look"
)

LookButton.Visible = false

--==================================================
--              PANEL PRINCIPAL
--==================================================

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.fromOffset(300, 320)
MainFrame.Position = UDim2.new(0.5, -150, 0.5, -160)
MainFrame.BackgroundColor3 = DARK
MainFrame.BorderSizePixel = 0
MainFrame.Visible = false
MainFrame.Parent = ScreenGui

corner(MainFrame, 12)
stroke(MainFrame, RED, 2)

local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, 0, 0, 48)
TabBar.BackgroundColor3 = Color3.fromRGB(25, 12, 14)
TabBar.BorderSizePixel = 0
TabBar.Parent = MainFrame
corner(TabBar, 11)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -60, 0, 23)
TitleLabel.Position = UDim2.fromOffset(14, 4)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "Js Like Beta"
TitleLabel.TextColor3 = RED
TitleLabel.TextSize = 15
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = TabBar

local Subtitle = Instance.new("TextLabel")
Subtitle.Size = UDim2.new(1, -60, 0, 15)
Subtitle.Position = UDim2.fromOffset(15, 27)
Subtitle.BackgroundTransparency = 1
Subtitle.Text = "CONTROL PANEL"
Subtitle.TextColor3 = Color3.fromRGB(145, 145, 145)
Subtitle.TextSize = 9
Subtitle.Font = Enum.Font.GothamBold
Subtitle.TextXAlignment = Enum.TextXAlignment.Left
Subtitle.Parent = TabBar

local CloseButton = Instance.new("TextButton")
CloseButton.Size = UDim2.fromOffset(26, 26)
CloseButton.Position = UDim2.new(1, -39, 0, 11)
CloseButton.BackgroundColor3 = PANEL
CloseButton.Text = "×"
CloseButton.TextColor3 = RED
CloseButton.TextSize = 19
CloseButton.Font = Enum.Font.GothamBold
CloseButton.AutoButtonColor = false
CloseButton.Parent = TabBar
corner(CloseButton, 6)

makeDraggable(MainFrame, TabBar)

local ContentFrame = Instance.new("Frame")
ContentFrame.Size = UDim2.new(1, -20, 1, -58)
ContentFrame.Position = UDim2.fromOffset(10, 53)
ContentFrame.BackgroundTransparency = 1
ContentFrame.Parent = MainFrame

local SectionTitle = Instance.new("TextLabel")
SectionTitle.Size = UDim2.new(1, 0, 0, 18)
SectionTitle.BackgroundTransparency = 1
SectionTitle.Text = "FUNCIONES"
SectionTitle.TextColor3 = RED
SectionTitle.TextSize = 10
SectionTitle.Font = Enum.Font.GothamBold
SectionTitle.TextXAlignment = Enum.TextXAlignment.Left
SectionTitle.Parent = ContentFrame

--==================================================
--              PANEL WHITELIST LATERAL
--==================================================

local WhitelistFrame = Instance.new("Frame")
WhitelistFrame.Name = "WhitelistFrame"
WhitelistFrame.Size = UDim2.fromOffset(165, 320)
WhitelistFrame.Position = UDim2.new(1, 8, 0, 0)
WhitelistFrame.BackgroundColor3 = DARK
WhitelistFrame.BorderSizePixel = 0
WhitelistFrame.Visible = false
WhitelistFrame.Parent = MainFrame

corner(WhitelistFrame, 12)
stroke(WhitelistFrame, RED, 2)

local WhitelistTitle = Instance.new("TextLabel")
WhitelistTitle.Size = UDim2.new(1, -16, 0, 38)
WhitelistTitle.Position = UDim2.fromOffset(9, 7)
WhitelistTitle.BackgroundColor3 = PANEL
WhitelistTitle.Text = "FRIENDS / WHITELIST"
WhitelistTitle.TextColor3 = RED
WhitelistTitle.TextSize = 10
WhitelistTitle.Font = Enum.Font.GothamBold
WhitelistTitle.Parent = WhitelistFrame
corner(WhitelistTitle, 7)

local PlayerList = Instance.new("ScrollingFrame")
PlayerList.Size = UDim2.new(1, -16, 1, -55)
PlayerList.Position = UDim2.fromOffset(8, 49)
PlayerList.BackgroundTransparency = 1
PlayerList.BorderSizePixel = 0
PlayerList.ScrollBarThickness = 3
PlayerList.CanvasSize = UDim2.new(0, 0, 0, 0)
PlayerList.Parent = WhitelistFrame

local PlayerListLayout = Instance.new("UIListLayout")
PlayerListLayout.Padding = UDim.new(0, 5)
PlayerListLayout.Parent = PlayerList

PlayerListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    PlayerList.CanvasSize = UDim2.new(
        0, 0, 0, PlayerListLayout.AbsoluteContentSize.Y + 5
    )
end)

--==================================================
--              TOGGLES
--==================================================

local function createToggle(labelName, yPos, startState, callback)
    local container = Instance.new("Frame")
    container.Size = UDim2.new(1, 0, 0, 39)
    container.Position = UDim2.fromOffset(0, yPos)
    container.BackgroundColor3 = PANEL
    container.BorderSizePixel = 0
    container.Parent = ContentFrame
    corner(container, 7)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -70, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelName
    lbl.TextColor3 = Color3.fromRGB(235, 235, 235)
    lbl.TextSize = 11
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = container

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(46, 25)
    btn.Position = UDim2.new(1, -56, 0.5, -12)
    btn.BackgroundColor3 = startState and RED or Color3.fromRGB(40, 40, 43)
    btn.Text = startState and "ON" or "OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 10
    btn.Font = Enum.Font.GothamBold
    btn.AutoButtonColor = false
    btn.Parent = container
    corner(btn, 6)

    btn.MouseButton1Click:Connect(function()
        local newState = btn.Text == "OFF"

        btn.Text = newState and "ON" or "OFF"

        tween(btn, {
            BackgroundColor3 = newState and RED
                or Color3.fromRGB(40, 40, 43)
        }, 0.18)

        callback(newState)
    end)

    return btn
end

--==================================================
--              ESP
--==================================================

local function updateSpyColors()
    for player, data in pairs(SpyTags) do
        if data.label then
            data.label.TextColor3 =
                Config.Whitelist[player.Name] and GREEN or RED
        end
    end
end

local function createOutlinedText(parent, name)
    local group = Instance.new("Frame")
    group.Name = name
    group.Size = UDim2.fromOffset(190, 38)
    group.BackgroundTransparency = 1
    group.Parent = parent

    -- Capas negras para reforzar el contorno visual.

    local offsets = {
        Vector2.new(-1, -1),
        Vector2.new(0, -1),
        Vector2.new(1, -1),
        Vector2.new(-1, 0),
        Vector2.new(1, 0),
        Vector2.new(-1, 1),
        Vector2.new(0, 1),
        Vector2.new(1, 1)
    }

    local shadows = {}

    for _, offset in ipairs(offsets) do
        local shadow = Instance.new("TextLabel")
        shadow.Size = UDim2.fromScale(1, 1)
        shadow.Position = UDim2.fromOffset(offset.X, offset.Y)
        shadow.BackgroundTransparency = 1
        shadow.TextColor3 = BLACK
        shadow.TextSize = 12
        shadow.Font = Enum.Font.GothamBold
        shadow.TextWrapped = true
        shadow.Parent = group
        table.insert(shadows, shadow)
    end

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.TextColor3 = RED
    label.TextSize = 12
    label.Font = Enum.Font.GothamBold
    label.TextWrapped = true
    label.Parent = group

    return group, label, shadows
end

--==================================================
--              CREACIÓN Y DETECCIÓN SPY
--==================================================

local function createSpyTag(player)

    if player == LocalPlayer then return end
    if not Config.SpyEnabled then return end
    if player.Parent ~= Players then return end

    -- Evita conexiones duplicadas.

    if not SpyConnections[player] then

        SpyConnections[player] = player.CharacterAdded:Connect(function(char)

            if not Config.SpyEnabled then return end

            task.spawn(function()

                if player.Parent == Players then

                    local oldData = SpyTags[player]

                    if oldData then
                        if oldData.gui then
                            oldData.gui:Destroy()
                        end

                        if oldData.markerGui then
                            oldData.markerGui:Destroy()
                        end

                        SpyTags[player] = nil
                    end

                    SpyCreating[player] = nil

                    createSpyTag(player)

                end

            end)

        end)

    end

    local char = player.Character

    if not char then return end

    -- Evita reconstrucciones innecesarias.

    local existing = SpyTags[player]

    if existing
    and existing.character == char
    and existing.gui
    and existing.gui.Parent
    and existing.markerGui
    and existing.markerGui.Parent then

        return
    end

    -- Evita dos procesos simultáneos para el mismo personaje.

    if SpyCreating[player] == char then
        return
    end

    SpyCreating[player] = char

    local generation = SpyGeneration

    task.spawn(function()

        local root = char:WaitForChild("HumanoidRootPart", 5)
        local humanoid = char:WaitForChild("Humanoid", 5)

        -- Comprueba que el jugador y el personaje sigan siendo válidos.

        if not root or not humanoid then
            if SpyCreating[player] == char then
                SpyCreating[player] = nil
            end
            return
        end

        if not Config.SpyEnabled
        or generation ~= SpyGeneration
        or player.Parent ~= Players
        or player.Character ~= char then

            if SpyCreating[player] == char then
                SpyCreating[player] = nil
            end

            return
        end

        -- Elimina etiquetas anteriores si existen.

        local oldData = SpyTags[player]

        if oldData then

            if oldData.gui then
                oldData.gui:Destroy()
            end

            if oldData.markerGui then
                oldData.markerGui:Destroy()
            end

            SpyTags[player] = nil

        end

        -- TEXTO EN PANTALLA INDEPENDIENTE DEL MARCADOR

        local textGroup, textLabel, shadows =
            createOutlinedText(
                ScreenGui,
                "SpyText_" .. player.Name
            )

        textGroup.Visible = false

        -- MARCADOR SOBRE EL PERSONAJE

        local markerGui = Instance.new("BillboardGui")
        markerGui.Name = "SpyMarker"
        markerGui.Size = UDim2.fromOffset(16, 16)
        markerGui.AlwaysOnTop = true
        markerGui.Adornee = root
        markerGui.Parent = char

        local marker = Instance.new("Frame")
        marker.Size = UDim2.fromScale(1, 1)
        marker.BackgroundColor3 = RED
        marker.BorderSizePixel = 0
        marker.Parent = markerGui

        corner(marker, 100)
        stroke(marker, BLACK, 3)

        -- REGISTRO DEL JUGADOR

        SpyTags[player] = {
            gui = textGroup,
            label = textLabel,
            shadows = shadows,
            markerGui = markerGui,
            marker = marker,
            root = root,
            humanoid = humanoid,
            character = char
        }

        SpyCreating[player] = nil

    end)

end

--==================================================
--              LIMPIEZA SPY
--==================================================

local function removeSpyTags()

    SpyGeneration = SpyGeneration + 1

    for _, data in pairs(SpyTags) do

        if data.gui then
            data.gui:Destroy()
        end

        if data.markerGui then
            data.markerGui:Destroy()
        end

    end

    for _, conn in pairs(SpyConnections) do

        if conn then
            conn:Disconnect()
        end

    end

    table.clear(SpyTags)
    table.clear(SpyConnections)
    table.clear(SpyCreating)

    SpyScanTimer = 0

end

--==================================================
--              LISTA DE JUGADORES
--==================================================

local function RefreshWhitelistDropdown()

    for _, item in ipairs(PlayerList:GetChildren()) do

        if item:IsA("TextButton") then
            item:Destroy()
        end

    end

    for _, player in ipairs(Players:GetPlayers()) do

        if player ~= LocalPlayer then

            local enabled = Config.Whitelist[player.Name] == true

            local item = Instance.new("TextButton")
            item.Size = UDim2.new(1, -3, 0, 32)
            item.BackgroundColor3 = PANEL
            item.BorderSizePixel = 0
            item.Text = "  " .. player.Name

            item.TextColor3 = enabled and GREEN
                or Color3.fromRGB(210, 210, 210)

            item.TextSize = 10

            item.Font = enabled and Enum.Font.GothamBold
                or Enum.Font.Gotham

            item.TextXAlignment = Enum.TextXAlignment.Left
            item.AutoButtonColor = false
            item.Parent = PlayerList

            corner(item, 6)

            item.MouseButton1Click:Connect(function()

                if Config.Whitelist[player.Name] then
                    Config.Whitelist[player.Name] = nil
                else
                    Config.Whitelist[player.Name] = true
                end

                RefreshWhitelistDropdown()
                updateSpyColors()

            end)

        end

    end

end

--==================================================
--              CONTROLES DEL PANEL
--==================================================

createToggle("Spy / ESP", 24, false, function(state)

    Config.SpyEnabled = state

    if state then

        SpyScanTimer = 0

        for _, player in ipairs(Players:GetPlayers()) do

            if player ~= LocalPlayer then
                createSpyTag(player)
            end

        end

    else

        removeSpyTags()

    end

end)

createToggle("Habilitar Look", 69, false, function(state)

    Config.AimEnabled = state
    LookButton.Visible = state

    if not state then

        LookActive = false
        currentLookTarget = nil
        LookButton.BackgroundColor3 = DARK
        LookButton.TextColor3 = RED

    end

end)

createToggle("Mostrar FOV", 114, false, function(state)

    Config.ShowFOV = state
    updateFOVVisual()

end)

--==================================================
--              SLIDER FOV
--==================================================

local SliderLabel = Instance.new("TextLabel")
SliderLabel.Size = UDim2.new(1, 0, 0, 20)
SliderLabel.Position = UDim2.fromOffset(4, 161)
SliderLabel.BackgroundTransparency = 1
SliderLabel.Text = "RADIO FOV: 150"
SliderLabel.TextColor3 = Color3.fromRGB(210, 210, 210)
SliderLabel.TextSize = 10
SliderLabel.Font = Enum.Font.GothamBold
SliderLabel.TextXAlignment = Enum.TextXAlignment.Left
SliderLabel.Parent = ContentFrame

local SliderBG = Instance.new("Frame")
SliderBG.Size = UDim2.new(1, -10, 0, 6)
SliderBG.Position = UDim2.fromOffset(5, 188)
SliderBG.BackgroundColor3 = Color3.fromRGB(48, 48, 51)
SliderBG.Parent = ContentFrame
corner(SliderBG, 10)

local SliderFill = Instance.new("Frame")
SliderFill.Size = UDim2.new(
    (Config.FOVSize - 10) / 390, 0, 1, 0
)
SliderFill.BackgroundColor3 = RED
SliderFill.Parent = SliderBG
corner(SliderFill, 10)

local SliderBtn = Instance.new("TextButton")
SliderBtn.Size = UDim2.fromOffset(17, 17)
SliderBtn.Position = UDim2.new(
    (Config.FOVSize - 10) / 390, -8, 0.5, -8
)
SliderBtn.BackgroundColor3 = RED
SliderBtn.Text = ""
SliderBtn.AutoButtonColor = false
SliderBtn.Parent = SliderBG
corner(SliderBtn, 20)
stroke(SliderBtn, Color3.fromRGB(255, 100, 100), 1)

local sliderDragging = false
local sliderInput

local function updateSlider(positionX)

    local percentage = math.clamp(
        (positionX - SliderBG.AbsolutePosition.X)
        / SliderBG.AbsoluteSize.X,
        0, 1
    )

    SliderFill.Size = UDim2.new(percentage, 0, 1, 0)
    SliderBtn.Position = UDim2.new(percentage, -8, 0.5, -8)

    Config.FOVSize = math.round(percentage * 390) + 10
    SliderLabel.Text = "RADIO FOV: " .. Config.FOVSize

    updateFOVVisual()

end

SliderBG.InputBegan:Connect(function(input)

    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then

        sliderDragging = true
        sliderInput = input
        updateSlider(input.Position.X)

    end

end)

SliderBtn.InputBegan:Connect(function(input)

    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then

        sliderDragging = true
        sliderInput = input

    end

end)

UserInputService.InputChanged:Connect(function(input)

    if not sliderDragging then return end

    if input == sliderInput
    or (
        sliderInput
        and sliderInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement
    ) then

        updateSlider(input.Position.X)

    end

end)

UserInputService.InputEnded:Connect(function(input)

    if input == sliderInput
    or input.UserInputType == Enum.UserInputType.MouseButton1 then

        sliderDragging = false
        sliderInput = nil

    end

end)

--==================================================
--              BOTÓN WHITELIST
--==================================================
local DropdownBtn = Instance.new("TextButton")
DropdownBtn.Size = UDim2.new(1, 0, 0, 35)
DropdownBtn.Position = UDim2.fromOffset(0, 211)
DropdownBtn.BackgroundColor3 = PANEL
DropdownBtn.Text = "  FRIENDS / WHITELIST     ›"
DropdownBtn.TextColor3 = RED
DropdownBtn.TextSize = 10
DropdownBtn.Font = Enum.Font.GothamBold
DropdownBtn.TextXAlignment = Enum.TextXAlignment.Left
DropdownBtn.AutoButtonColor = false
DropdownBtn.Parent = ContentFrame

corner(DropdownBtn, 7)

DropdownBtn.MouseButton1Click:Connect(function()

    WhitelistFrame.Visible = not WhitelistFrame.Visible

    if WhitelistFrame.Visible then

        RefreshWhitelistDropdown()
        DropdownBtn.Text = "  FRIENDS / WHITELIST     ‹"

    else

        DropdownBtn.Text = "  FRIENDS / WHITELIST     ›"

    end

end)

--==================================================
--              JUGADORES
--==================================================

Players.PlayerAdded:Connect(function(player)

    if Config.SpyEnabled then
        createSpyTag(player)
    end

    if WhitelistFrame.Visible then
        RefreshWhitelistDropdown()
    end

end)

Players.PlayerRemoving:Connect(function(player)

    if SpyTags[player] then

        if SpyTags[player].gui then
            SpyTags[player].gui:Destroy()
        end

        if SpyTags[player].markerGui then
            SpyTags[player].markerGui:Destroy()
        end

        SpyTags[player] = nil

    end

    if SpyConnections[player] then

        SpyConnections[player]:Disconnect()
        SpyConnections[player] = nil

    end

    SpyCreating[player] = nil

    Config.Whitelist[player.Name] = nil

    if WhitelistFrame.Visible then
        RefreshWhitelistDropdown()
    end

end)

--==================================================
--              ACTUALIZACIÓN ESP
--==================================================
RunService.RenderStepped:Connect(function(deltaTime)

    -- DETECCIÓN AUTOMÁTICA Y CONSTANTE DE JUGADORES

    if Config.SpyEnabled then

        SpyScanTimer = SpyScanTimer + deltaTime

        if SpyScanTimer >= 0.5 then

            SpyScanTimer = 0

            for _, player in ipairs(Players:GetPlayers()) do

                if player ~= LocalPlayer then

                    local data = SpyTags[player]
                    local character = player.Character

                    local needsDetection =
                        not data
                        or not character
                        or data.character ~= character
                        or not data.gui
                        or not data.gui.Parent
                        or not data.markerGui
                        or not data.markerGui.Parent

                    if needsDetection then
                        createSpyTag(player)
                    end

                end

            end

        end

    end

    -- ACTUALIZACIÓN VISUAL ORIGINAL

    for player, data in pairs(SpyTags) do

        if data.root and data.root.Parent
        and data.humanoid and data.humanoid.Parent then

            local distance = (
                Camera.CFrame.Position - data.root.Position
            ).Magnitude

            local health = math.floor(
                (data.humanoid.Health / data.humanoid.MaxHealth) * 100
            )

            local color = Config.Whitelist[player.Name] and GREEN or RED

            data.label.Text = string.format(
                "%s\n%d%% | %d Studs",
                player.Name,
                health,
                math.floor(distance)
            )

            data.label.TextColor3 = color

            for _, shadow in ipairs(data.shadows) do
                shadow.Text = data.label.Text
            end

            data.marker.BackgroundColor3 = color

            -- Tamaño del punto según distancia.

            local markerSize = math.clamp(
                450 / math.max(distance, 1),
                5,
                16
            )

            data.markerGui.Size = UDim2.fromOffset(
                markerSize,
                markerSize
            )

            -- Posición del texto independiente del marcador.
local screenPosition, onScreen =
                Camera:WorldToViewportPoint(data.root.Position)

            if onScreen and screenPosition.Z > 0 then

                local textBottom =
                    screenPosition.Y - markerSize / 2 - 9

                data.gui.Position = UDim2.fromOffset(
                    screenPosition.X - 95,
                    textBottom - 38
                )

                data.gui.Visible = true

            else

                data.gui.Visible = false

            end

        else

            data.gui.Visible = false

        end

    end

end)

--==================================================
--              ADQUISICIÓN DE OBJETIVOS
--==================================================

local function getTargetInFOV()

    local closestPart = nil
    local shortestDistance = math.huge

    local screenCenter = Vector2.new(
        Camera.ViewportSize.X / 2,
        Camera.ViewportSize.Y / 2
    )

    for _, player in ipairs(Players:GetPlayers()) do

        if player ~= LocalPlayer
        and not Config.Whitelist[player.Name] then

            local char = player.Character

            if char then

                local humanoid = char:FindFirstChild("Humanoid")
                local targetPart = char:FindFirstChild("Head")

                if humanoid and targetPart and humanoid.Health > 0 then

                    local bodyEffects = char:FindFirstChild("BodyEffects")
                    local ko = bodyEffects and bodyEffects:FindFirstChild("K.O")

                    if not ko or ko.Value == false then

                        local vector, onScreen =
                            Camera:WorldToViewportPoint(targetPart.Position)

                        if onScreen then

                            local distance = (
                                Vector2.new(vector.X, vector.Y) - screenCenter
                            ).Magnitude

                            if distance <= Config.FOVSize
                            and distance < shortestDistance then

                                shortestDistance = distance
                                closestPart = targetPart

                            end

                        end

                    end

                end

            end

        end

    end

    return closestPart

end

--==================================================
--              SISTEMA LOOK
--==================================================
RunService.RenderStepped:Connect(function()

    if LookActive and currentLookTarget
    and currentLookTarget.Parent then

        local humanoid =
            currentLookTarget.Parent:FindFirstChild("Humanoid")

        if humanoid and humanoid.Health > 0 then

            Camera.CFrame = CFrame.new(
                Camera.CFrame.Position,
                currentLookTarget.Position
            )

        else

            LookActive = false
            currentLookTarget = nil
            LookButton.BackgroundColor3 = DARK
            LookButton.TextColor3 = RED

        end

    end

end)

LookButton.MouseButton1Click:Connect(function()

    if not Config.AimEnabled then return end

    LookActive = not LookActive

    if LookActive then

        local target = getTargetInFOV()

        if target then

            currentLookTarget = target

            tween(LookButton, {
                BackgroundColor3 = Color3.fromRGB(180, 0, 0),
                TextColor3 = Color3.fromRGB(255, 255, 255)
            }, 0.15)

        else

            LookActive = false
            currentLookTarget = nil

        end

    end

    if not LookActive then

        currentLookTarget = nil

        tween(LookButton, {
            BackgroundColor3 = DARK,
            TextColor3 = RED
        }, 0.15)

    end

end)

--==================================================
--              CONTROLES PRINCIPALES
--==================================================
MainToggleButton.MouseButton1Click:Connect(function()

    MainFrame.Visible = not MainFrame.Visible

    if not MainFrame.Visible then

        WhitelistFrame.Visible = false
        DropdownBtn.Text = "  FRIENDS / WHITELIST     ›"

    end

end)

CloseButton.MouseButton1Click:Connect(function()

    MainFrame.Visible = false
    WhitelistFrame.Visible = false
    DropdownBtn.Text = "  FRIENDS / WHITELIST     ›"

end)

--==================================================
--              INICIALIZACIÓN
--==================================================

updateFOVVisual()