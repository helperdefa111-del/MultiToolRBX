--[[
    Kibza Advanced Player Follower GUI
    Features: Player search (substring, case-insensitive), CFrame offsets, rotation, noclip, smooth following
    Author: Expert Roblox Luau Developer
]]

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

-- Variables
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Workspace.CurrentCamera

local GUI_NAME = "KibzaFollowerGUI"

-- OBOV'YAZKOVO: видаляємо старий GUI, якщо скрипт запускається повторно
local existingGui = PlayerGui:FindFirstChild(GUI_NAME)
if existingGui then
    existingGui:Destroy()
end

-- State variables
local isFollowing = false
local targetPlayer = nil
local followConnection = nil
local noclipConnection = nil
local cameraConnection = nil
local cameraLockEnabled = false
local currentSearchText = ""

-- Offset values
local offsetX = 0
local offsetY = 0
local offsetZ = 0
local rotX = 0
local rotY = 0
local rotZ = 0

-- Camera settings backup
local originalCameraType = nil
local originalCameraSubject = nil

-- Helper: format player display text as DisplayName(Username)
local function formatPlayerName(player)
    return player.DisplayName .. "(" .. player.Name .. ")"
end

-- GUI Creation
local function createGUI()
    -- Main ScreenGui
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = GUI_NAME
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    -- Main Frame
    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainFrame"
    mainFrame.Size = UDim2.new(0, 350, 0, 480)
    mainFrame.Position = UDim2.new(0.5, -175, 0.5, -240)
    mainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    mainFrame.BorderSizePixel = 0
    mainFrame.Active = true
    mainFrame.Draggable = true
    mainFrame.Parent = screenGui

    -- Add corner rounding
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = mainFrame

    -- Title Bar
    local titleBar = Instance.new("Frame")
    titleBar.Name = "TitleBar"
    titleBar.Size = UDim2.new(1, 0, 0, 40)
    titleBar.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
    titleBar.BorderSizePixel = 0
    titleBar.Parent = mainFrame

    local titleCorner = Instance.new("UICorner")
    titleCorner.CornerRadius = UDim.new(0, 10)
    titleCorner.Parent = titleBar

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Name = "Title"
    titleLabel.Size = UDim2.new(1, -20, 1, 0)
    titleLabel.Position = UDim2.new(0, 10, 0, 0)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = "Kibza Player Follower"
    titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLabel.TextSize = 18
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = titleBar

    -- Player Selection Label
    local playerLabel = Instance.new("TextLabel")
    playerLabel.Name = "PlayerLabel"
    playerLabel.Size = UDim2.new(1, -20, 0, 25)
    playerLabel.Position = UDim2.new(0, 10, 0, 50)
    playerLabel.BackgroundTransparency = 1
    playerLabel.Text = "Select Target Player:"
    playerLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
    playerLabel.TextSize = 14
    playerLabel.Font = Enum.Font.Gotham
    playerLabel.TextXAlignment = Enum.TextXAlignment.Left
    playerLabel.Parent = mainFrame

    -- Player Dropdown Button (shows currently selected player / toggles list)
    local playerDropdown = Instance.new("TextButton")
    playerDropdown.Name = "PlayerDropdown"
    playerDropdown.Size = UDim2.new(1, -20, 0, 35)
    playerDropdown.Position = UDim2.new(0, 10, 0, 75)
    playerDropdown.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    playerDropdown.Text = "Select Player..."
    playerDropdown.TextColor3 = Color3.fromRGB(255, 255, 255)
    playerDropdown.TextSize = 14
    playerDropdown.Font = Enum.Font.Gotham
    playerDropdown.Parent = mainFrame

    local dropdownCorner = Instance.new("UICorner")
    dropdownCorner.CornerRadius = UDim.new(0, 6)
    dropdownCorner.Parent = playerDropdown

    -- Dropdown Container (holds search box + scrolling list), shown as overlay
    local dropdownContainer = Instance.new("Frame")
    dropdownContainer.Name = "DropdownContainer"
    dropdownContainer.Size = UDim2.new(1, -20, 0, 180)
    dropdownContainer.Position = UDim2.new(0, 10, 0, 112)
    dropdownContainer.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    dropdownContainer.BorderSizePixel = 0
    dropdownContainer.Visible = false
    dropdownContainer.ZIndex = 10
    dropdownContainer.Parent = mainFrame

    local containerCorner = Instance.new("UICorner")
    containerCorner.CornerRadius = UDim.new(0, 6)
    containerCorner.Parent = dropdownContainer

    local containerStroke = Instance.new("UIStroke")
    containerStroke.Color = Color3.fromRGB(100, 100, 120)
    containerStroke.Thickness = 2
    containerStroke.Parent = dropdownContainer

    -- Search Box (substring / contains search, case-insensitive, by DisplayName or Username)
    local searchBox = Instance.new("TextBox")
    searchBox.Name = "SearchBox"
    searchBox.Size = UDim2.new(1, -10, 0, 30)
    searchBox.Position = UDim2.new(0, 5, 0, 5)
    searchBox.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    searchBox.Text = ""
    searchBox.PlaceholderText = "Search player..."
    searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    searchBox.PlaceholderColor3 = Color3.fromRGB(160, 160, 170)
    searchBox.TextSize = 13
    searchBox.Font = Enum.Font.Gotham
    searchBox.ClearTextOnFocus = false
    searchBox.ZIndex = 11
    searchBox.Parent = dropdownContainer

    local searchCorner = Instance.new("UICorner")
    searchCorner.CornerRadius = UDim.new(0, 6)
    searchCorner.Parent = searchBox

    -- Dropdown List Container (scrolling list of filtered players)
    local dropdownList = Instance.new("ScrollingFrame")
    dropdownList.Name = "DropdownList"
    dropdownList.Size = UDim2.new(1, -10, 1, -45)
    dropdownList.Position = UDim2.new(0, 5, 0, 40)
    dropdownList.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    dropdownList.BorderSizePixel = 0
    dropdownList.ScrollBarThickness = 6
    dropdownList.CanvasSize = UDim2.new(0, 0, 0, 0)
    dropdownList.ZIndex = 10
    dropdownList.Parent = dropdownContainer

    local listLayout = Instance.new("UIListLayout")
    listLayout.SortOrder = Enum.SortOrder.Name
    listLayout.Padding = UDim.new(0, 2)
    listLayout.Parent = dropdownList

    -- Helper function to create input field
    local function createInputField(name, labelText, yPos)
        local label = Instance.new("TextLabel")
        label.Name = name .. "Label"
        label.Size = UDim2.new(0.3, -5, 0, 30)
        label.Position = UDim2.new(0, 10, 0, yPos)
        label.BackgroundTransparency = 1
        label.Text = labelText
        label.TextColor3 = Color3.fromRGB(220, 220, 220)
        label.TextSize = 13
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = mainFrame

        local input = Instance.new("TextBox")
        input.Name = name
        input.Size = UDim2.new(0.7, -15, 0, 30)
        input.Position = UDim2.new(0.3, 0, 0, yPos)
        input.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
        input.Text = "0"
        input.TextColor3 = Color3.fromRGB(255, 255, 255)
        input.TextSize = 13
        input.Font = Enum.Font.Gotham
        input.PlaceholderText = "0"
        input.ClearTextOnFocus = false
        input.Parent = mainFrame

        local inputCorner = Instance.new("UICorner")
        inputCorner.CornerRadius = UDim.new(0, 6)
        inputCorner.Parent = input

        return input
    end

    -- Position Offsets Section
    local positionHeader = Instance.new("TextLabel")
    positionHeader.Name = "PositionHeader"
    positionHeader.Size = UDim2.new(1, -20, 0, 25)
    positionHeader.Position = UDim2.new(0, 10, 0, 120)
    positionHeader.BackgroundTransparency = 1
    positionHeader.Text = "Position Offsets:"
    positionHeader.TextColor3 = Color3.fromRGB(100, 180, 255)
    positionHeader.TextSize = 15
    positionHeader.Font = Enum.Font.GothamBold
    positionHeader.TextXAlignment = Enum.TextXAlignment.Left
    positionHeader.Parent = mainFrame

    local offsetXInput = createInputField("OffsetX", "X Offset:", 150)
    local offsetYInput = createInputField("OffsetY", "Y Offset:", 185)
    local offsetZInput = createInputField("OffsetZ", "Z Offset:", 220)

    -- Rotation Offsets Section
    local rotationHeader = Instance.new("TextLabel")
    rotationHeader.Name = "RotationHeader"
    rotationHeader.Size = UDim2.new(1, -20, 0, 25)
    rotationHeader.Position = UDim2.new(0, 10, 0, 255)
    rotationHeader.BackgroundTransparency = 1
    rotationHeader.Text = "Rotation Offsets (Degrees):"
    rotationHeader.TextColor3 = Color3.fromRGB(255, 180, 100)
    rotationHeader.TextSize = 15
    rotationHeader.Font = Enum.Font.GothamBold
    rotationHeader.TextXAlignment = Enum.TextXAlignment.Left
    rotationHeader.Parent = mainFrame

    local rotXInput = createInputField("RotX", "X Rotation:", 285)
    local rotYInput = createInputField("RotY", "Y Rotation:", 320)
    local rotZInput = createInputField("RotZ", "Z Rotation:", 355)

    -- Camera Lock Toggle
    local cameraLockFrame = Instance.new("Frame")
    cameraLockFrame.Name = "CameraLockFrame"
    cameraLockFrame.Size = UDim2.new(1, -20, 0, 30)
    cameraLockFrame.Position = UDim2.new(0, 10, 0, 360)
    cameraLockFrame.BackgroundTransparency = 1
    cameraLockFrame.Parent = mainFrame

    local cameraLockCheckbox = Instance.new("TextButton")
    cameraLockCheckbox.Name = "CameraLockCheckbox"
    cameraLockCheckbox.Size = UDim2.new(0, 25, 0, 25)
    cameraLockCheckbox.Position = UDim2.new(0, 0, 0, 2.5)
    cameraLockCheckbox.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    cameraLockCheckbox.Text = ""
    cameraLockCheckbox.Parent = cameraLockFrame

    local checkboxCorner = Instance.new("UICorner")
    checkboxCorner.CornerRadius = UDim.new(0, 4)
    checkboxCorner.Parent = cameraLockCheckbox

    local checkboxStroke = Instance.new("UIStroke")
    checkboxStroke.Color = Color3.fromRGB(100, 100, 120)
    checkboxStroke.Thickness = 2
    checkboxStroke.Parent = cameraLockCheckbox

    local checkmark = Instance.new("TextLabel")
    checkmark.Name = "Checkmark"
    checkmark.Size = UDim2.new(1, 0, 1, 0)
    checkmark.BackgroundTransparency = 1
    checkmark.Text = "✓"
    checkmark.TextColor3 = Color3.fromRGB(60, 180, 75)
    checkmark.TextSize = 20
    checkmark.Font = Enum.Font.GothamBold
    checkmark.Visible = false
    checkmark.Parent = cameraLockCheckbox

    local cameraLockLabel = Instance.new("TextLabel")
    cameraLockLabel.Name = "CameraLockLabel"
    cameraLockLabel.Size = UDim2.new(1, -35, 1, 0)
    cameraLockLabel.Position = UDim2.new(0, 35, 0, 0)
    cameraLockLabel.BackgroundTransparency = 1
    cameraLockLabel.Text = "Lock Camera to Self"
    cameraLockLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
    cameraLockLabel.TextSize = 13
    cameraLockLabel.Font = Enum.Font.Gotham
    cameraLockLabel.TextXAlignment = Enum.TextXAlignment.Left
    cameraLockLabel.Parent = cameraLockFrame

    -- Follow Toggle Button
    local followButton = Instance.new("TextButton")
    followButton.Name = "FollowButton"
    followButton.Size = UDim2.new(1, -20, 0, 40)
    followButton.Position = UDim2.new(0, 10, 1, -50)
    followButton.BackgroundColor3 = Color3.fromRGB(60, 180, 75)
    followButton.Text = "Start Following"
    followButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    followButton.TextSize = 15
    followButton.Font = Enum.Font.GothamBold
    followButton.Parent = mainFrame

    local followCorner = Instance.new("UICorner")
    followCorner.CornerRadius = UDim.new(0, 6)
    followCorner.Parent = followButton

    -- Reset Button
    local resetButton = Instance.new("TextButton")
    resetButton.Name = "ResetButton"
    resetButton.Size = UDim2.new(0.48, 0, 0, 35)
    resetButton.Position = UDim2.new(0, 10, 0, 395)
    resetButton.BackgroundColor3 = Color3.fromRGB(255, 140, 60)
    resetButton.Text = "Reset Values"
    resetButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    resetButton.TextSize = 13
    resetButton.Font = Enum.Font.GothamBold
    resetButton.Parent = mainFrame

    local resetCorner = Instance.new("UICorner")
    resetCorner.CornerRadius = UDim.new(0, 6)
    resetCorner.Parent = resetButton

    -- Close Button
    local closeButton = Instance.new("TextButton")
    closeButton.Name = "CloseButton"
    closeButton.Size = UDim2.new(0.48, 0, 0, 35)
    closeButton.Position = UDim2.new(0.52, 0, 0, 395)
    closeButton.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
    closeButton.Text = "Close GUI"
    closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeButton.TextSize = 13
    closeButton.Font = Enum.Font.GothamBold
    closeButton.Parent = mainFrame

    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = closeButton

    screenGui.Parent = PlayerGui

    return screenGui, {
        mainFrame = mainFrame,
        playerDropdown = playerDropdown,
        dropdownContainer = dropdownContainer,
        searchBox = searchBox,
        dropdownList = dropdownList,
        listLayout = listLayout,
        offsetXInput = offsetXInput,
        offsetYInput = offsetYInput,
        offsetZInput = offsetZInput,
        rotXInput = rotXInput,
        rotYInput = rotYInput,
        rotZInput = rotZInput,
        followButton = followButton,
        resetButton = resetButton,
        closeButton = closeButton,
        cameraLockCheckbox = cameraLockCheckbox,
        checkmark = checkmark
    }
end

-- Noclip function
local function enableNoclip()
    if noclipConnection then
        noclipConnection:Disconnect()
    end

    noclipConnection = RunService.Stepped:Connect(function()
        local character = LocalPlayer.Character
        if character then
            for _, part in pairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end
    end)
end

-- Disable noclip
local function disableNoclip()
    if noclipConnection then
        noclipConnection:Disconnect()
        noclipConnection = nil
    end

    -- Re-enable collisions
    local character = LocalPlayer.Character
    if character then
        for _, part in pairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                if part.Name ~= "HumanoidRootPart" then
                    part.CanCollide = true
                end
            end
        end
    end
end

-- Save camera settings
local function saveCameraSettings()
    originalCameraType = Camera.CameraType
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        originalCameraSubject = Camera.CameraSubject
    end
end

-- Restore camera settings
local function restoreCameraSettings()
    if originalCameraType then
        Camera.CameraType = originalCameraType
    end

    if originalCameraSubject then
        Camera.CameraSubject = originalCameraSubject
    elseif LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        Camera.CameraSubject = LocalPlayer.Character.Humanoid
    end

    -- Disconnect camera connection if exists
    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end
end

-- Manage camera during following
local function manageCameraWhileFollowing()
    if cameraConnection then
        cameraConnection:Disconnect()
    end

    -- Only lock camera if enabled
    if cameraLockEnabled then
        cameraConnection = RunService.RenderStepped:Connect(function()
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
                Camera.CameraSubject = LocalPlayer.Character.Humanoid
            end
        end)
    end
end

-- Follow function
local function startFollowing()
    if followConnection then
        followConnection:Disconnect()
    end

    followConnection = RunService.RenderStepped:Connect(function()
        -- Safety checks
        if not targetPlayer or not targetPlayer.Parent then
            isFollowing = false
            return
        end

        local targetChar = targetPlayer.Character
        local localChar = LocalPlayer.Character

        if not targetChar or not localChar then
            return
        end

        local targetHRP = targetChar:FindFirstChild("HumanoidRootPart")
        local localHRP = localChar:FindFirstChild("HumanoidRootPart")

        if not targetHRP or not localHRP then
            return
        end

        -- Apply CFrame with offsets and rotation
        local offsetCFrame = CFrame.new(offsetX, offsetY, offsetZ)
        local rotationCFrame = CFrame.Angles(math.rad(rotX), math.rad(rotY), math.rad(rotZ))

        localHRP.CFrame = targetHRP.CFrame * offsetCFrame * rotationCFrame
    end)
end

-- Stop following
local function stopFollowing()
    if followConnection then
        followConnection:Disconnect()
        followConnection = nil
    end
    disableNoclip()
    restoreCameraSettings()
end

-- Update player list (with substring, case-insensitive search across DisplayName and Username)
local function updatePlayerList(elements, filterText)
    filterText = filterText or ""
    local lowerFilter = filterText:lower()

    -- Clear existing list
    for _, child in pairs(elements.dropdownList:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    -- Build filtered player list
    local players = Players:GetPlayers()
    local ySize = 0

    for _, player in ipairs(players) do
        if player ~= LocalPlayer then
            local matchesSearch = true

            if lowerFilter ~= "" then
                local lowerDisplayName = player.DisplayName:lower()
                local lowerUsername = player.Name:lower()

                -- Substring (contains) search, case-insensitive, on DisplayName OR Username
                matchesSearch = string.find(lowerDisplayName, lowerFilter, 1, true) ~= nil
                    or string.find(lowerUsername, lowerFilter, 1, true) ~= nil
            end

            if matchesSearch then
                local playerButton = Instance.new("TextButton")
                playerButton.Name = player.Name
                playerButton.Size = UDim2.new(1, -10, 0, 30)
                playerButton.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
                playerButton.Text = formatPlayerName(player)
                playerButton.TextColor3 = Color3.fromRGB(255, 255, 255)
                playerButton.TextSize = 13
                playerButton.Font = Enum.Font.Gotham
                playerButton.ZIndex = 11
                playerButton.Parent = elements.dropdownList

                local btnCorner = Instance.new("UICorner")
                btnCorner.CornerRadius = UDim.new(0, 4)
                btnCorner.Parent = playerButton

                -- Button click event
                playerButton.MouseButton1Click:Connect(function()
                    targetPlayer = player
                    elements.playerDropdown.Text = formatPlayerName(player)
                    elements.dropdownContainer.Visible = false
                end)

                ySize = ySize + 32
            end
        end
    end

    elements.dropdownList.CanvasSize = UDim2.new(0, 0, 0, ySize)
end

-- Main execution
local function main()
    local gui, elements = createGUI()

    -- Update player list initially (empty search shows everyone as DisplayName(Username))
    updatePlayerList(elements, "")

    -- Player dropdown toggle
    elements.playerDropdown.MouseButton1Click:Connect(function()
        elements.dropdownContainer.Visible = not elements.dropdownContainer.Visible
        if elements.dropdownContainer.Visible then
            updatePlayerList(elements, elements.searchBox.Text)
        end
    end)

    -- Live search: filters as the user types (substring, case-insensitive, DisplayName + Username)
    elements.searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        currentSearchText = elements.searchBox.Text
        updatePlayerList(elements, currentSearchText)
    end)

    -- Input field handlers
    elements.offsetXInput.FocusLost:Connect(function()
        offsetX = tonumber(elements.offsetXInput.Text) or 0
        elements.offsetXInput.Text = tostring(offsetX)
    end)

    elements.offsetYInput.FocusLost:Connect(function()
        offsetY = tonumber(elements.offsetYInput.Text) or 0
        elements.offsetYInput.Text = tostring(offsetY)
    end)

    elements.offsetZInput.FocusLost:Connect(function()
        offsetZ = tonumber(elements.offsetZInput.Text) or 0
        elements.offsetZInput.Text = tostring(offsetZ)
    end)

    elements.rotXInput.FocusLost:Connect(function()
        rotX = tonumber(elements.rotXInput.Text) or 0
        elements.rotXInput.Text = tostring(rotX)
    end)

    elements.rotYInput.FocusLost:Connect(function()
        rotY = tonumber(elements.rotYInput.Text) or 0
        elements.rotYInput.Text = tostring(rotY)
    end)

    elements.rotZInput.FocusLost:Connect(function()
        rotZ = tonumber(elements.rotZInput.Text) or 0
        elements.rotZInput.Text = tostring(rotZ)
    end)

    -- Follow button
    elements.followButton.MouseButton1Click:Connect(function()
        if not targetPlayer then
            elements.followButton.Text = "Select a player first!"
            wait(1.5)
            elements.followButton.Text = "Start Following"
            return
        end

        isFollowing = not isFollowing

        if isFollowing then
            elements.followButton.Text = "Stop Following"
            elements.followButton.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
            saveCameraSettings()
            manageCameraWhileFollowing()
            enableNoclip()
            startFollowing()
        else
            elements.followButton.Text = "Start Following"
            elements.followButton.BackgroundColor3 = Color3.fromRGB(60, 180, 75)
            stopFollowing()
        end
    end)

    -- Reset button
    elements.resetButton.MouseButton1Click:Connect(function()
        offsetX, offsetY, offsetZ = 0, 0, 0
        rotX, rotY, rotZ = 0, 0, 0

        elements.offsetXInput.Text = "0"
        elements.offsetYInput.Text = "0"
        elements.offsetZInput.Text = "0"
        elements.rotXInput.Text = "0"
        elements.rotYInput.Text = "0"
        elements.rotZInput.Text = "0"
    end)

    -- Camera lock checkbox
    elements.cameraLockCheckbox.MouseButton1Click:Connect(function()
        cameraLockEnabled = not cameraLockEnabled
        elements.checkmark.Visible = cameraLockEnabled

        if cameraLockEnabled then
            elements.cameraLockCheckbox.BackgroundColor3 = Color3.fromRGB(60, 180, 75)
        else
            elements.cameraLockCheckbox.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
        end

        -- If currently following, update camera management
        if isFollowing then
            manageCameraWhileFollowing()
        end
    end)

    -- Close button
    elements.closeButton.MouseButton1Click:Connect(function()
        isFollowing = false
        stopFollowing()
        gui:Destroy()
    end)

    -- Handle target player leaving
    Players.PlayerRemoving:Connect(function(player)
        if player == targetPlayer then
            targetPlayer = nil
            elements.playerDropdown.Text = "Select Player..."
            if isFollowing then
                elements.followButton.Text = "Start Following"
                elements.followButton.BackgroundColor3 = Color3.fromRGB(60, 180, 75)
                isFollowing = false
                stopFollowing()
            end
        end
        updatePlayerList(elements, elements.searchBox.Text)
    end)

    -- Handle new players joining
    Players.PlayerAdded:Connect(function()
        wait(0.5) -- Small delay to ensure player is fully loaded
        updatePlayerList(elements, elements.searchBox.Text)
    end)

    -- Cleanup on character respawn
    LocalPlayer.CharacterAdded:Connect(function(character)
        if isFollowing then
            wait(1) -- Wait for character to fully load
            character:WaitForChild("Humanoid")
            saveCameraSettings()
            manageCameraWhileFollowing()
            enableNoclip()
            startFollowing()
        else
            restoreCameraSettings()
        end
    end)
end

-- Execute
main()

print("Kibza Advanced Player Follower GUI loaded successfully!")
