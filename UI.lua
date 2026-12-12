repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local PathfindingService = game:GetService("PathfindingService")
local httprequest = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")


local function loadConfig()
    local function compatible(module)
        return type(module)=="table" and type(module.spin)=="table"
            and type(module.spin.divisor)=="number" and module.spin.divisor>0
            and type(module.spin.baseSpeed)=="number" and module.defaults
            and module.defaults.spinSpeedMultiplier and module.walk and module.window
            and module.EMOTE_OPTIONS and module.communityId
            and type(module.load)=="function" and type(module.save)=="function"
    end
    local sibling = script and script.Parent and script.Parent:FindFirstChild("Config")
    if sibling and sibling:IsA("ModuleScript") then
        local ok, module = pcall(require, sibling)
        if ok and compatible(module) then return module, "ModuleScript" end
        warn("Donate to Players: incompatible Config ModuleScript. Checking local config.")
    end
    if readfile and loadstring then
        local found, source = pcall(readfile, "Config.lua")
        if found and type(source)=="string" then
            local ok, module = pcall(function()
                return assert(loadstring(source, "=Config.lua"))()
            end)
            if ok and compatible(module) then return module, "Config.lua" end
            warn("Donate to Players: unreadable or outdated Config.lua. Using bundled defaults.")
        end
    end
    -- Generated from Config.lua. Edit the external module to override it.
    local function bundledConfig()
        -- Donate to Players | preferences and movement tuning
        local Config = {}
        Config.file = "donatetoplayers_settings.json"
        Config.walk = {
            radius = 55, stopDistance = 6, revisit = 60,
            timeout = 12, pause = 4, retry = 12,
        }
        Config.raisedStat = "Raised"
        Config.spin = { baseSpeed = 0.25, divisor = 3 }
        Config.window = { width = 560, height = 563 }
        Config.communityId = 36062881
        Config.HOP_PLACE_ID = 87177901578723
        
        Config.SERVER_HOP_MIN_PLAYERS = 13
        Config.SERVER_HOP_FALLBACK_MIN_PLAYERS = 17
        Config.SERVER_HOP_FALLBACK_MAX_PLAYERS = 22
        
        Config.EMOTE_OPTIONS = {
            { name = "Disabled", id = nil },
            { name = "sturdy", id = "102571052202995" },
            { name = "jumping wave", id = "10714378156" },
            { name = "wake up call-ksi", id = "10714168145" },
            { name = "twice the feels", id = "12874447851" },
            { name = "louder", id = "10714385204" },
            { name = "low cortisol", id = "77387643699357" },
            { name = "zesty sturdy", id = "132104757386824" },
            { name = "korean greeting", id = "138591721528570" },
            { name = "block party", id = "10713988674" },
        }
        
        
        Config.defaults = {
            textUpdate = true,
            dance = false,
            spinSet = false,
            spinSpeedMultiplier = 1,
            selectedEmote = "Disabled",
            textDelay = 30,
            -- server hop settings
            autoServerHop = false,
            antiNonBusyServers = false,
            serverStayDuration = "5m",
            serverStayMinutes = 5,
            serverPreferredPlayers = "0", -- 0 = disabled; exact player count or range to target
            boothPosition = "Front",
            webhookUrl = "",
            notifyRaised = true,
            notifyJoin = true,
            serverHopPlaceId = 0,
            boothText = "Any donation brightens my day! ❤️",
            -- main
            antiAfk = true,
            autoWalkAndInteract = false,
            signText = "saving up for a new skin, any amount helps!",
        }
        
        function Config.load(json)
            local state = {}
            for k,v in pairs(Config.defaults) do state[k] = v end
            if readfile then
                local ok, data = pcall(function() return json:JSONDecode(readfile(Config.file)) end)
                if ok and type(data) == "table" then
                    if data.spinSet == nil then
                        data.spinSet = data.spinOnDonation
                        if data.spinSet == nil then data.spinSet = data.spinEnabled end
                    end
                    for k,v in pairs(Config.defaults) do
                        if type(data[k]) == type(v) then state[k] = data[k] end
                    end
                end
            end
            if not (state.spinSpeedMultiplier > 0 and state.spinSpeedMultiplier < math.huge) then
                state.spinSpeedMultiplier = Config.defaults.spinSpeedMultiplier
            end
            return state
        end
        
        function Config.save(json, state)
            if not writefile then return false end
            local ok = pcall(function() writefile(Config.file, json:JSONEncode(state)) end)
            return ok
        end
        return Config
    end
    return bundledConfig(), "bundled"
end
local Config, configSourceName = loadConfig()
print("Donate to Players | Settings source: " .. configSourceName)
local COMMUNITY_ID = Config.communityId
local UI_NAME = "DonateToPlayersUI"
local function getExecutionKey()
    return tostring(LocalPlayer.UserId) .. ":" .. tostring(game.JobId)
end
local GLOBAL_ENV = (type(getgenv) == "function" and getgenv()) or shared or _G or {}

local function normalizeWebhookUrl(value)
    if value == nil then return "" end
    local url = tostring(value)
    url = string.gsub(url, "^%s+", "")
    url = string.gsub(url, "%s+$", "")
    return url
end

local function parsePreferredPlayerTarget(rawValue)
    local text = tostring(rawValue or "")
    text = string.gsub(text, "%s+", "")
    if text == "" or text == "0" then
        return { min = 0, max = 0 }
    end

    local lo, hi = string.match(text, "^(%d+)%-(%d+)$")
    if lo and hi then
        lo = tonumber(lo)
        hi = tonumber(hi)
        if lo and hi then
            if lo > hi then
                lo, hi = hi, lo
            end
            return { min = lo, max = hi }
        end
    end

    local num = tonumber(text)
    if num and num >= 0 then
        num = math.floor(num)
        return { min = num, max = num }
    end

    return { min = 0, max = 0 }
end

local function IsInOkfeanCommunity()
    if game.CreatorId == COMMUNITY_ID and game.CreatorType == Enum.CreatorType.Group then
        return true
    end

    local success, response = pcall(function()
        local data = HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/multiget-place-details?placeIds=" .. game.PlaceId))
        if data and data[1] and data[1].universeId then
            return game.CreatorId == COMMUNITY_ID
        end
    end)

    return success and game.CreatorId == COMMUNITY_ID
end

if not IsInOkfeanCommunity() then
    warn("❌ This UI is restricted to Okfean Community games only.")
    if script then
        script:Destroy()
    end
    return
end

print("✅ Okfean Community verified. Loading donation UI...")
-- notification will be created after UI helpers are defined



-- prevent duplicate UI instances and allow one run per player/session
local existingUI = PlayerGui:FindFirstChild(UI_NAME)
local executionKey = getExecutionKey()
if existingUI then
    if GLOBAL_ENV.DonateToPlayers_RanKey == executionKey then
        return
    end
    existingUI:Destroy()
    warn("Donate UI debug: destroyed stale existing UI and rebuilding")
end
GLOBAL_ENV.DonateToPlayers_RanKey = executionKey
local HOP_PLACE_ID = Config.HOP_PLACE_ID
local SERVER_HOP_MIN_PLAYERS = Config.SERVER_HOP_MIN_PLAYERS
local SERVER_HOP_FALLBACK_MIN_PLAYERS = Config.SERVER_HOP_FALLBACK_MIN_PLAYERS
local SERVER_HOP_FALLBACK_MAX_PLAYERS = Config.SERVER_HOP_FALLBACK_MAX_PLAYERS
local EMOTE_OPTIONS = Config.EMOTE_OPTIONS
local SETTINGS = Config.load(HttpService)
local function saveSettings() return Config.save(HttpService, SETTINGS) end
if not SETTINGS.selectedEmote or type(SETTINGS.selectedEmote) ~= "string" or SETTINGS.selectedEmote == "" then
    SETTINGS.selectedEmote = EMOTE_OPTIONS[1].name
end

local function parseServerStayDuration(rawValue)
    if rawValue == nil then
        return nil
    end

    if type(rawValue) == "number" then
        return math.max(1, math.floor(rawValue * 60))
    end

    local text = tostring(rawValue)
    text = string.gsub(text, "%s+", "")
    if text == "" then
        return nil
    end

    local unit = string.sub(text, -1)
    local valueText = text
    if unit == "s" or unit == "m" or unit == "h" then
        valueText = string.sub(text, 1, -2)
    end

    local value = tonumber(valueText)
    if not value then
        return nil
    end

    if unit == "s" then
        return math.max(1, math.floor(value))
    elseif unit == "m" then
        return math.max(1, math.floor(value * 60))
    elseif unit == "h" then
        return math.max(1, math.floor(value * 3600))
    end

    return math.max(1, math.floor(value * 60))
end

local function getServerStayDurationSeconds()
    local parsed = parseServerStayDuration(SETTINGS.serverStayDuration or SETTINGS.serverStayMinutes)
    if parsed then
        return parsed
    end
    return 300
end

local function formatDurationSeconds(seconds)
    local total = math.max(1, math.floor(tonumber(seconds) or 0))
    if total >= 60 then
        local mins = math.floor(total / 60)
        local secs = total % 60
        if secs == 0 then
            return tostring(mins) .. "m"
        end
        return tostring(mins) .. "m " .. tostring(secs) .. "s"
    end
    return tostring(total) .. "s"
end

-- Helpers
local function new(parent, class, props)
    local obj = Instance.new(class)
    if parent then obj.Parent = parent end
    if props then
        for k, v in pairs(props) do
            pcall(function() obj[k] = v end)
        end
    end
    return obj
end

-- Build UI
local screen = new(PlayerGui, "ScreenGui", {Name = UI_NAME, ResetOnSpawn=false, IgnoreGuiInset=true})

local accent = Color3.fromRGB(199,137,193)
local ink = Color3.fromRGB(30,19,32)
local muted = Color3.fromRGB(196,188,207)
local surface = Color3.fromRGB(46,43,56)
local function round(obj, radius)
    new(obj,"UICorner",{CornerRadius=UDim.new(0,radius or 8)})
    return obj
end
local toast = round(new(screen,"TextLabel",{
    Visible=false, ZIndex=30, AnchorPoint=Vector2.new(1,1),
    Position=UDim2.new(1,-12,1,-12), Size=UDim2.new(0,280,0,68),
    BackgroundColor3=surface, TextColor3=Color3.new(1,1,1),
    TextWrapped=true, Font=Enum.Font.BuilderSansMedium, TextSize=15
}))
new(toast,"UIStroke",{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=accent})
local serial = 0
local function showNotification(text)
    serial = serial + 1
    local id = serial
    toast.Text, toast.Visible = text, true
    task.delay(5,function() if serial == id then toast.Visible=false end end)
end
-- Window as plain Frame (no squiggle image)
local window = new(screen, "Frame", {
    Name = "Window",
    AnchorPoint = Vector2.new(0.5,0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(0,Config.window.width,0,Config.window.height),
    BackgroundColor3 = Color3.fromRGB(23,21,30),
    BorderSizePixel = 0,
})
-- rounded corners for main window
pcall(function() new(window, "UICorner", {CornerRadius = UDim.new(0,8)}) end)

-- Title bar used for drag
local titleBar = new(window, "Frame", {
    Name = "TitleBar",
    Size = UDim2.new(1,0,0,62),
    BackgroundColor3 = Color3.fromRGB(32,29,41),
})
pcall(function() new(titleBar, "UICorner", {CornerRadius = UDim.new(0, 8)}) end)
local title = new(titleBar, "TextLabel", {
    Text = "Donate to Players",
    TextColor3 = Color3.new(1,1,1),
    BackgroundTransparency = 1,
    Font = Enum.Font.BuilderSansBold,
    TextSize = 21,
    Position = UDim2.new(0, 18, 0, 9),
    Size = UDim2.new(1, -36, 0, 24),
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
    TextWrapped = false,
})
local subtitle = new(titleBar, "TextLabel", {
    Text = "Booth settings",
    BackgroundTransparency = 1,
    TextColor3 = accent,
    Font = Enum.Font.BuilderSansBold,
    TextSize = 13,
    Position = UDim2.new(0, 18, 0, 36),
    Size = UDim2.new(1, -36, 0, 18),
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
})

-- Tab buttons
local tabBar = new(window, "Frame", {
    Name = "TabBar",
    Position = UDim2.new(0,12,0,70),
    Size = UDim2.new(1,-24,0,44),
    BackgroundColor3 = Color3.fromRGB(32,29,41),
    BorderSizePixel = 0,
})
pcall(function() new(tabBar, "UICorner", {CornerRadius = UDim.new(0,6)}) end)
local tabRow = new(tabBar, "ScrollingFrame", {
    Name = "TabRow",
    Position = UDim2.new(0,6,0,4),
    Size = UDim2.new(1,-12,1,-8),
    BackgroundTransparency = 1,
    AutomaticCanvasSize = Enum.AutomaticSize.X,
    CanvasSize = UDim2.new(0,0,0,0),
    ScrollBarThickness = 4,
    ScrollBarImageTransparency = 1,
    ScrollingDirection = Enum.ScrollingDirection.X,
    ScrollingEnabled = true,
})
local tabLayout = new(tabRow, "UIListLayout", {})
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Padding = UDim.new(0,6)

local function makeTabButton(name, parent)
    local btn = new(parent, "TextButton", {
        Text = name,
        BackgroundColor3 = Color3.fromRGB(46,43,56),
        TextColor3 = Color3.new(1,1,1),
        Size = UDim2.new(0.25, -5, 1, 0),
        AutoButtonColor = false,
        Font = Enum.Font.BuilderSansMedium,
        TextSize = 14,
    })
    pcall(function() new(btn, "UICorner", {CornerRadius = UDim.new(0,5)}) end)
    return btn
end

local tabs = {}
tabs.booth = makeTabButton("Booth", tabRow)
tabs.main = makeTabButton("Main", tabRow)
tabs.server = makeTabButton("Server", tabRow)
tabs.webhook = makeTabButton("Webhook", tabRow)
-- Content area
local content = new(window, "Frame", {
    Name = "Content",
    Position = UDim2.new(0,12,0,120),
    Size = UDim2.new(1,-24,1,-132),
    BackgroundTransparency = 1,
})

local function makeContentFrame(name)
    local f = new(content, "ScrollingFrame", {
        Name = name.."Frame",
        Size = UDim2.new(1,0,1,0),
        BackgroundTransparency = 1,
        CanvasSize = UDim2.new(0,0),
        ScrollBarImageColor3 = accent,
        ScrollBarThickness = 4,
        ClipsDescendants = true,
        Visible = false,
    })
    local pad = new(f, "UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
    })
    local layout = new(f, "UIListLayout", {})
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0,10)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    -- auto-adjust canvas size when content changes
    local function updateCanvas()
        f.CanvasSize = UDim2.new(0,0,0, layout.AbsoluteContentSize.Y + 24)
    end
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
    updateCanvas()
    return f
end

local frames = {
    Booth = makeContentFrame("Booth"),
    Main = makeContentFrame("Main"),
    Server = makeContentFrame("Server"),
    Webhook = makeContentFrame("Webhook"),
}

frames.Booth.Visible = true


-- Simple control factory
local function addLabel(parent, text)
    return new(parent, "TextLabel", {
        Text=text,
        BackgroundTransparency=1,
        TextColor3=Color3.new(1,1,1),
        Font=Enum.Font.BuilderSansMedium,
        TextSize=16, AutomaticSize=Enum.AutomaticSize.Y, LineHeight=1.12,
        Size=UDim2.new(0.95,0,0,24),
        TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Center,
    })
end


local function addButton(parent,text,cb)
    local btn=round(new(parent,"TextButton",{
        Text=text, Size=UDim2.new(0.95,0,0,40), BackgroundColor3=accent,
        TextColor3=ink, Font=Enum.Font.BuilderSansBold, TextSize=15
    }))
    btn.Activated:Connect(cb)
    return btn
end
local function padInput(box)
    new(box,"UIPadding",{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12),
        PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8)})
end
local function addTextBox(parent,placeholder,onEnter)
    local box=round(new(parent,"TextBox",{
        Text="", PlaceholderText=placeholder, PlaceholderColor3=muted,
        Size=UDim2.new(0.95,0,0,42), ClearTextOnFocus=false, ClipsDescendants=true,
        BackgroundColor3=surface, TextColor3=Color3.new(1,1,1),
        Font=Enum.Font.BuilderSans, TextSize=15, TextXAlignment=Enum.TextXAlignment.Left
    }))
    padInput(box)
    box.FocusLost:Connect(function() onEnter(box.Text) end)
    return box
end
local function addToggle(parent,label,initial,callback)
    local row=round(new(parent,"TextButton",{
        Text="", Size=UDim2.new(0.95,0,0,46), BackgroundColor3=surface
    }))
    new(row,"TextLabel",{Text=label,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,
        Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-82,1,0),BackgroundTransparency=1,
        TextColor3=Color3.new(1,1,1),Font=Enum.Font.BuilderSansMedium,TextSize=15})
    local badge=round(new(row,"TextLabel",{Size=UDim2.fromOffset(48,26),
        Position=UDim2.new(1,-59,0.5,-13),Font=Enum.Font.BuilderSansBold,TextSize=13}),13)
    local enabled=initial
    local function paint()
        badge.Text=enabled and "ON" or "OFF"
        badge.BackgroundColor3=enabled and accent or Color3.fromRGB(66,62,78)
        badge.TextColor3=enabled and ink or muted
    end
    paint()
    row.Activated:Connect(function()
        enabled=not enabled
        paint()
        callback(enabled)
    end)
    return row
end
local function addDropdown(parent, labelText, options, initial, callback)
    local collapsedHeight = 42
    local expandedHeight = collapsedHeight + (#options * 32)
    local container = new(parent, "Frame", {Size = UDim2.new(0.95,0,0,collapsedHeight), BackgroundTransparency = 1})
    local label = new(container, "TextLabel", {Text = labelText, BackgroundTransparency = 1, TextColor3 = Color3.new(1,1,1), Font = Enum.Font.BuilderSans, TextSize = 14, Position = UDim2.new(0,0,0,0), Size = UDim2.new(0.25,0,1,0), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center})
    local selected = initial or options[1]
    local button = new(container, "TextButton", {Text = selected, Size = UDim2.new(0.75,0,0,38), Position = UDim2.new(0.25,0,0,2), BackgroundColor3 = Color3.fromRGB(78,78,78), TextColor3 = Color3.new(1,1,1), Font = Enum.Font.BuilderSans, TextSize = 14, AutoButtonColor = true})
    local optionFrame = new(container, "Frame", {Position = UDim2.new(0,0,0,collapsedHeight), Size = UDim2.new(1,0,0,0), BackgroundColor3 = Color3.fromRGB(24,24,24), BorderSizePixel = 0, ClipsDescendants = true})
    local optionLayout = new(optionFrame, "UIListLayout", {Padding = UDim.new(0,2), FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder})
    local expanded = false
    for _, option in ipairs(options) do
        local optBtn = new(optionFrame, "TextButton", {Text = option, Size = UDim2.new(1,0,0,30), BackgroundColor3 = Color3.fromRGB(40,40,40), TextColor3 = Color3.new(1,1,1), Font = Enum.Font.BuilderSans, TextSize = 14, AutoButtonColor = true})
        optBtn.MouseButton1Click:Connect(function()
            selected = option
            button.Text = option
            expanded = false
            optionFrame.Size = UDim2.new(1,0,0,0)
            container.Size = UDim2.new(0.95,0,0,collapsedHeight)
            pcall(callback, option)
        end)
    end
    button.MouseButton1Click:Connect(function()
        expanded = not expanded
        if expanded then
            optionFrame.Size = UDim2.new(1,0,0,#options * 32)
            container.Size = UDim2.new(0.95,0,0,expandedHeight)
        else
            optionFrame.Size = UDim2.new(1,0,0,0)
            container.Size = UDim2.new(0.95,0,0,collapsedHeight)
        end
    end)
    return function() return selected end, container
end

-- Booth tab controls: front-facing placement for reliable prompt activation
addLabel(frames.Booth, "Booth Position")
local boothInfoLabel = addLabel(frames.Booth, "Using front-facing placement for mobile and PC compatibility.")
boothInfoLabel.Size = UDim2.new(0.95,0,0,36)
boothInfoLabel.TextWrapped = true
boothInfoLabel.TextYAlignment = Enum.TextYAlignment.Top

addLabel(frames.Booth, "Booth Text Editor")
local boothTextBox = new(frames.Booth, "TextBox", {
    Text = tostring(SETTINGS.boothText or Config.defaults.boothText),
    PlaceholderText = "Type booth text here...",
    Size = UDim2.new(0.95, 0, 0, 140),
    BackgroundColor3 = Color3.fromRGB(46, 43, 56),
    TextColor3 = Color3.fromRGB(220, 220, 220),
    TextSize = 14,
    Font = Enum.Font.BuilderSans,
    MultiLine = true,
    TextWrapped = true,
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextEditable = true,
})
padInput(boothTextBox)
pcall(function() new(boothTextBox, "UICorner", {CornerRadius = UDim.new(0, 8)}) end)
pcall(function() new(boothTextBox, "UIStroke", {Color = Color3.fromRGB(80, 80, 80), Thickness = 1, Transparency = 0.35}) end)

local boothTextLineBreakBtn = addButton(frames.Booth, "New Line", function()
    local current = boothTextBox.Text or ""
    boothTextBox.Text = current .. "\n"
    pcall(function() boothTextBox:CaptureFocus() end)
end)



local boothTextSaveBtn = addButton(frames.Booth, "Save Text", function()
    local payload = boothTextBox.Text or ""
    local text = tostring(payload or "")
    SETTINGS.boothText = text
    pcall(saveSettings)
    pcall(function()
        local eventsFolder = game:GetService("ReplicatedStorage"):FindFirstChild("Events")
        if eventsFolder then
            local event = eventsFolder:FindFirstChild("SetBoothText")
            if event and event:IsA("RemoteEvent") then
                event:FireServer(text)
            end
        end
    end)
    showNotification("Booth text saved")
end)



local boothTextSyncing = false
local function fireBoothTextEvent(text)
    local payload = tostring(text or boothTextBox.Text or "")
    SETTINGS.boothText = payload
    pcall(saveSettings)
    if boothTextBox then
        boothTextSyncing = true
        boothTextBox.Text = payload
        boothTextSyncing = false
    end
    local ok, event = pcall(function()
        local eventsFolder = game:GetService("ReplicatedStorage"):FindFirstChild("Events")
        if eventsFolder then
            return eventsFolder:FindFirstChild("SetBoothText")
        end
        return nil
    end)
    if ok and event and event:IsA("RemoteEvent") then
        pcall(function()
            event:FireServer(payload)
        end)
    end
    return payload
end

local boothTextEditCooldown = false
boothTextBox:GetPropertyChangedSignal("Text"):Connect(function()
    if boothTextSyncing or boothTextEditCooldown then
        return
    end
    boothTextEditCooldown = true
    task.delay(0.25, function()
        boothTextEditCooldown = false
    end)
    pcall(function()
        fireBoothTextEvent(boothTextBox.Text)
    end)
end)
boothTextBox.FocusLost:Connect(function()
    pcall(function()
        fireBoothTextEvent(boothTextBox.Text)
    end)
end)

-- Claiming logic per user's spec
local function findAvailableBooth()
    local stands = workspace:FindFirstChild("Stands")
    if not stands then return nil end
    for _, model in ipairs(stands:GetChildren()) do
        if model:IsA("Model") and model.Name == "Basic Booth" then
            local usernameVal = model:FindFirstChild("Username") or model:FindFirstChild("username")
            if usernameVal and usernameVal:IsA("StringValue") and (usernameVal.Value == nil or usernameVal.Value == "") then
                return model
            end
        end
    end
    return nil
end

local function secureBoothOwnership(model)
    if not model then
        return false, "missing booth"
    end

    local usernameVal = model:FindFirstChild("Username") or model:FindFirstChild("username")
    if not usernameVal or not usernameVal:IsA("StringValue") then
        showNotification("Booth ownership check failed: missing Username StringValue")
        return false, "missing username value"
    end

    local expectedName = tostring(LocalPlayer.Name)
    local existingName = tostring(usernameVal.Value or "")
    if existingName == "" then
        usernameVal.Value = expectedName
        existingName = expectedName
    end

    local matches = string.lower(existingName) == string.lower(expectedName)
    local statusText = matches and ("Booth ownership confirmed: " .. existingName) or ("Booth ownership mismatch: expected " .. expectedName .. ", found " .. existingName)
    showNotification(statusText)
    return matches, existingName
end

local function teleportToBoothAndClaim(model)
    if not model then return false end

    local claimedPart = model:FindFirstChild("ClaimedPart") or model:FindFirstChildWhichIsA("BasePart")
    if not claimedPart then return false end

    local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    local anchorPart = claimedPart or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
    if not anchorPart then return false end

    local function getFacingDirection(cframe, towardPosition)
        local front = cframe.LookVector
        if towardPosition and (towardPosition - cframe.Position).Magnitude > 0 then
            local toward = (towardPosition - cframe.Position).Unit
            if front:Dot(toward) > 0 then
                return -front
            end
        end
        return front
    end

    local function setPlayerPosition(pos, lookAt)
        pcall(function()
            local human = char:FindFirstChildOfClass("Humanoid")
            if human then
                human.Sit = false
            end
            if hrp and hrp.CFrame then
                if lookAt then
                    hrp.CFrame = CFrame.new(pos, lookAt)
                else
                    hrp.CFrame = CFrame.new(pos)
                end
            end
        end)
    end

    local initialPos = Vector3.new(anchorPart.Position.X, anchorPart.Position.Y + 2, anchorPart.Position.Z)
    local initialLook = (hrp.CFrame and hrp.CFrame.LookVector) or Vector3.new(0, 0, -1)
    setPlayerPosition(initialPos, initialPos + initialLook)
    task.wait(0.12)

    -- Give the booth and prompt a short moment to settle before claiming from range
    task.wait(1.25)

    local function getClaimPromptCandidates()
        local prompts = {}
        local seen = {}
        local function add(promptObj)
            if promptObj and promptObj:IsA("ProximityPrompt") and not seen[promptObj] then
                prompts[#prompts + 1] = promptObj
                seen[promptObj] = true
            end
        end

        for _, att in ipairs(claimedPart:GetDescendants()) do
            if att:IsA("Attachment") then
                local p = att:FindFirstChild("ClaimPrompt") or att:FindFirstChildWhichIsA("ProximityPrompt")
                if p then
                    add(p)
                end
            end
        end

        for _, inst in ipairs(model:GetDescendants()) do
            if inst:IsA("ProximityPrompt") then
                add(inst)
            end
        end

        if #prompts == 0 then
            for _, inst in ipairs(workspace:GetDescendants()) do
                if inst:IsA("ProximityPrompt") then
                    local action = string.lower(inst.ActionText or "")
                    local object = string.lower(inst.ObjectText or "")
                    if action == "claim" or object == "claim" or string.find(action, "claim", 1, true) or string.find(object, "claim", 1, true) then
                        local parentPart = inst.Parent and inst.Parent:IsA("BasePart") and inst.Parent or nil
                        if parentPart then
                            local dist = (parentPart.Position - anchorPart.Position).Magnitude
                            if dist < 80 then
                                add(inst)
                            end
                        end
                    end
                end
            end
        end

        return prompts
    end

    local promptCandidates = getClaimPromptCandidates()
    local prompt = nil
    for _, candidate in ipairs(promptCandidates) do
        if candidate and candidate.Enabled ~= false then
            prompt = candidate
            break
        end
    end

    local dist = 7
    local approachCFrame = anchorPart.CFrame
    local approachOrigin = anchorPart.Position
    local promptPosition = nil
    local promptCFrame = nil
    if prompt and prompt.Parent then
        if prompt.Parent:IsA("Attachment") then
            promptCFrame = prompt.Parent.WorldCFrame
            promptPosition = prompt.Parent.WorldPosition
            approachCFrame = promptCFrame
            approachOrigin = promptPosition
        elseif prompt.Parent:IsA("BasePart") then
            promptCFrame = prompt.Parent.CFrame
            promptPosition = prompt.Parent.Position
            approachCFrame = promptCFrame
            approachOrigin = promptPosition
        end
    end
    local approachFront = getFacingDirection(approachCFrame, anchorPart.Position)
    local finalPos = approachOrigin + approachFront * dist
    finalPos = Vector3.new(finalPos.X, anchorPart.Position.Y + 2, finalPos.Z)

    local boothCFrame, boothSize = model:GetBoundingBox()
    local boothOrigin = boothCFrame.Position
    local function getBoothFrontDirection()
        local dir = Vector3.new(boothCFrame.LookVector.X, 0, boothCFrame.LookVector.Z)
        if dir.Magnitude > 0.1 then
            return dir.Unit
        end
        local anchorDir = Vector3.new(anchorPart.CFrame.LookVector.X, 0, anchorPart.CFrame.LookVector.Z)
        if anchorDir.Magnitude > 0.1 then
            return anchorDir.Unit
        end
        return Vector3.new(0, 0, -1)
    end
    local boothFront = getBoothFrontDirection()
    local boothHalfDepth = math.abs(boothFront:Dot(boothCFrame.RightVector)) * boothSize.X/2 + math.abs(boothFront:Dot(boothCFrame.LookVector)) * boothSize.Z/2
    local boothDistance = boothHalfDepth + 2.8
    local function getAfterClaimPosition()
        local yPos = anchorPart.Position.Y + 2
        local distanceFromBooth = math.max(boothHalfDepth + 2.8, 3.0)
        local finalPos = boothOrigin + boothFront * distanceFromBooth
        return Vector3.new(finalPos.X, yPos, finalPos.Z)
    end

    local function robustFirePrompt(promptObj)
        if not promptObj then
            return false
        end

        if promptObj.Enabled == false then
            pcall(function()
                promptObj.Enabled = true
            end)
        end

        local promptPosition = anchorPart.Position
        local promptCFrame = anchorPart.CFrame
        pcall(function()
            if promptObj.Parent and promptObj.Parent:IsA("Attachment") then
                promptPosition = promptObj.Parent.WorldPosition
                promptCFrame = promptObj.Parent.WorldCFrame
            elseif promptObj.Parent and promptObj.Parent:IsA("BasePart") then
                promptPosition = promptObj.Parent.Position
                promptCFrame = promptObj.Parent.CFrame
            end
        end)

        local frontDir = promptCFrame.LookVector
        local attempts = {
            {offset = frontDir * 6.5},
            {offset = frontDir * 7.5},
            {offset = frontDir * 6.5 + Vector3.new(0, 0.35, 0)},
            {offset = frontDir * 5},
        }

        for _, attempt in ipairs(attempts) do
            local tryPos = Vector3.new(promptPosition.X + attempt.offset.X, promptPosition.Y + 2 + attempt.offset.Y, promptPosition.Z + attempt.offset.Z)
            local lookAt = promptPosition + Vector3.new(0, 1.2, 0)
            setPlayerPosition(tryPos, lookAt)
            task.wait(0.06)

            local fired = false

            pcall(function()
                if typeof(fireproximityprompt) == "function" then
                    fireproximityprompt(promptObj, 1)
                    fired = true
                end
            end)
            if fired then return true end

            pcall(function()
                if promptObj.InputHoldBegin and promptObj.InputHoldEnd and promptObj.Enabled ~= false then
                    promptObj:InputHoldBegin()
                    task.wait(math.max(0.25, math.min(0.8, (promptObj.HoldDuration or 1) - 0.2)))
                    promptObj:InputHoldEnd()
                    fired = true
                end
            end)
            if fired then return true end

            pcall(function()
                if promptObj.Trigger and promptObj.Enabled ~= false then
                    promptObj:Trigger()
                    fired = true
                end
            end)
            if fired then return true end

            pcall(function()
                local part = promptObj.Parent and promptObj.Parent:IsA("BasePart") and promptObj.Parent or nil
                if part and firetouchinterest then
                    pcall(function()
                        firetouchinterest(part, hrp, 0)
                        task.wait(0.05)
                        firetouchinterest(part, hrp, 1)
                    end)
                    pcall(function()
                        firetouchinterest(hrp, part, 0)
                        task.wait(0.05)
                        firetouchinterest(hrp, part, 1)
                    end)
                    fired = true
                end
            end)
            if fired then return true end
        end

        return false
    end

    local okFire = false
    if prompt then
        okFire = robustFirePrompt(prompt)
    end

    if okFire then
        task.wait(0.08)
        local frontDir = getFacingDirection(promptCFrame or anchorPart.CFrame, anchorPart.Position)
        setPlayerPosition(finalPos, finalPos + frontDir)
        task.wait(5.5)
        local afterPos = getAfterClaimPosition()
        setPlayerPosition(afterPos, afterPos + boothFront)
        task.wait(0.35)
        setPlayerPosition(afterPos, afterPos + boothFront)
        local ownerOk = secureBoothOwnership(model)
        return ownerOk
    end

    task.wait(0.08)
    local fallbackDir = getFacingDirection(promptCFrame or anchorPart.CFrame, anchorPart.Position)
    setPlayerPosition(finalPos, finalPos + fallbackDir)
    task.wait(0.12)

    if prompt then
        okFire = robustFirePrompt(prompt)
    end

    if okFire then
        task.wait(5.5)
        local afterPos = getAfterClaimPosition()
        setPlayerPosition(afterPos, afterPos + boothFront)
        task.wait(0.35)
        setPlayerPosition(afterPos, afterPos + boothFront)
        local ownerOk = secureBoothOwnership(model)
        return ownerOk
    end

    return false
end

local function claimFirstAvailable()
    for attempt = 1, 5 do
        local b = findAvailableBooth()
        if not b then
            warn("No available Basic Booth found")
            return false
        end

        local ok, ownerName = teleportToBoothAndClaim(b)
        if ok == true then
            warn("Claim attempt finished")
            return true
        end

        showNotification("Booth ownership mismatch, trying another booth")
    end

    warn("Claim attempt failed")
    return false
end


local claiming=true
task.delay(1.5,function()
    local ok, claimed = pcall(claimFirstAvailable)
    claiming=false
    if ok and claimed then fireBoothTextEvent(SETTINGS.boothText) end
end)

local function queueLoadOnTeleport()
    local queue = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if queue and not GLOBAL_ENV.DonateToPlayers_QueuedTeleport and isfile and isfile("UI.lua") then
        GLOBAL_ENV.DonateToPlayers_QueuedTeleport = pcall(queue, 'assert(loadstring(readfile("UI.lua")))()')
    end
end
local function selectTab(name)
    for k,page in pairs(frames) do
        local active=k==name
        page.Visible=active
        local button=tabs[string.lower(k)]
        button.BackgroundColor3=active and accent or surface
        button.TextColor3=active and ink or muted
    end
    subtitle.Text=name.." settings"
end
selectTab("Booth")
tabs.booth.MouseButton1Click:Connect(function() selectTab("Booth") end)
tabs.main.MouseButton1Click:Connect(function() selectTab("Main") end)
tabs.server.MouseButton1Click:Connect(function() selectTab("Server") end)
tabs.webhook.MouseButton1Click:Connect(function() selectTab("Webhook") end)

-- Small Main and Server content placeholders
-- anti-AFK implementation automatically starts on UI execution
local antiAfkConn = nil
local function setAntiAfk(enabled)
    SETTINGS.antiAfk = enabled and true or false
    if SETTINGS.antiAfk then
        if antiAfkConn then return end
        antiAfkConn = LocalPlayer.Idled:Connect(function()
            pcall(function()
                local vu = game:GetService("VirtualUser")
                vu:Button2Down(Vector2.new(0,0))
                task.wait(1)
                vu:Button2Up(Vector2.new(0,0))
            end)
        end)
    else
        if antiAfkConn then
            antiAfkConn:Disconnect()
            antiAfkConn = nil
        end
    end
    pcall(saveSettings)
end
setAntiAfk(SETTINGS.antiAfk)


local walkStatus=addLabel(frames.Main,"Walk and interact")
walkStatus.TextSize=14
walkStatus.TextColor3=muted
local setWalking
addToggle(frames.Main,"Walk and interact with players",SETTINGS.autoWalkAndInteract,function(value)
    SETTINGS.autoWalkAndInteract=value
    saveSettings()
    setWalking(value)
end)
-- PW donation spin. Accumulate the target speed across character replacements.
local increaseSpin
do
    local spin = Config.spin
    local speed, motor = 0, nil
    local hint = addLabel(frames.Main,"")
    hint.TextSize, hint.TextColor3 = 14, muted
    local function detach()
        if motor then motor:Destroy() motor=nil end
    end
    local function apply()
        local char = LocalPlayer.Character
        local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
        if motor and (not root or motor.Parent ~= root or not SETTINGS.spinSet) then detach() end
        if not SETTINGS.spinSet then
            hint.Text = "Donation spin is off"
            return
        end
        hint.Text = ("Spin  ·  %.2f rad/s  ·  +%.3g per R$"):format(speed, SETTINGS.spinSpeedMultiplier / spin.divisor)
        if not root then return end
        if not motor then
            motor = Instance.new("BodyAngularVelocity")
            motor.Name = "Spin"
            motor.MaxTorque = Vector3.new(0,math.huge,0)
        end
        motor.AngularVelocity = Vector3.new(0,speed,0)
        motor.Parent = root
    end
    local function reset()
        speed = SETTINGS.spinSet and spin.baseSpeed * SETTINGS.spinSpeedMultiplier or 0
        apply()
    end
    increaseSpin = function(amount)
        if not SETTINGS.spinSet or amount <= 0 then return end
        speed = speed + (amount / spin.divisor) * SETTINGS.spinSpeedMultiplier
        apply()
    end
    addToggle(frames.Main,"Spin on donation",SETTINGS.spinSet,function(enabled)
        SETTINGS.spinSet = enabled
        reset()
        saveSettings()
    end)
    addLabel(frames.Main,"Spin speed multiplier")
    local box
    box = addTextBox(frames.Main,"Positive number",function(text)
        local value = tonumber(text)
        if value and value > 0 and value < math.huge then
            if value ~= SETTINGS.spinSpeedMultiplier then
                SETTINGS.spinSpeedMultiplier = value
                reset()
                saveSettings()
            end
        else
            showNotification("Enter a positive spin multiplier")
        end
        box.Text = tostring(SETTINGS.spinSpeedMultiplier)
    end)
    box.Text = tostring(SETTINGS.spinSpeedMultiplier)
    addButton(frames.Main,"Reset spin speed",reset)
    local added = LocalPlayer.CharacterAdded:Connect(function(char)
        char:WaitForChild("HumanoidRootPart",10)
        if screen.Parent and char == LocalPlayer.Character then apply() end
    end)
    local removing = LocalPlayer.CharacterRemoving:Connect(detach)
    screen.Destroying:Connect(function()
        added:Disconnect()
        removing:Disconnect()
        detach()
    end)
    reset()
end

addLabel(frames.Main, "Sign text")
local signTextBox = addTextBox(frames.Main, "Type sign text here...", function(v)
    SETTINGS.signText = tostring(v or "")
    if SETTINGS.signText == "" then
        SETTINGS.signText = Config.defaults.signText
    end
    pcall(saveSettings)
end)
signTextBox.Text = tostring(SETTINGS.signText or Config.defaults.signText)

local function getSignToolFromBackpack()
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if backpack then
        for _, child in ipairs(backpack:GetChildren()) do
            if child:IsA("Tool") and string.lower(child.Name or "") == "sign" then
                return child
            end
        end
    end

    local char = LocalPlayer.Character
    if char then
        for _, child in ipairs(char:GetChildren()) do
            if child:IsA("Tool") and string.lower(child.Name or "") == "sign" then
                return child
            end
        end
    end

    return nil
end

local function equipSignTool()
    local tool = getSignToolFromBackpack()
    if not tool then
        return nil
    end

    local char = LocalPlayer.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if char and tool.Parent ~= char then
        tool.Parent = char
        if humanoid then
            pcall(function() humanoid:EquipTool(tool) end)
        end
    elseif humanoid then
        pcall(function() humanoid:EquipTool(tool) end)
    end

    return tool
end

local signTextFired = false

local function fireSignTextUpdate(force)
    if not SETTINGS.autoWalkAndInteract then
        return
    end

    if not force and signTextFired then
        return
    end

    local signEvent = game:GetService("ReplicatedStorage"):FindFirstChild("SetSignText")
    local signTool = equipSignTool()
    if not signEvent or not signTool then
        return
    end

    local payload = tostring(SETTINGS.signText or Config.defaults.signText)
    pcall(function()
        signEvent:FireServer(payload)
    end)
    signTextFired = true
end

local saveSignTextBtn = addButton(frames.Main, "Save Sign Text", function()
    local text = tostring(signTextBox.Text or "")
    if text == "" then
        text = Config.defaults.signText
    end
    SETTINGS.signText = text
    pcall(saveSettings)
    signTextBox.Text = text
    signTextFired = false
    fireSignTextUpdate(true)
    showNotification("Sign text saved")
end)




do
    local tuning = Config.walk
    local visited, generation, moving = {}, 0, nil
    local function rig(player)
        local char=player.Character
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health>0 then return char:FindFirstChild("HumanoidRootPart"), hum end
    end
    local function nearest(root)
        local chosen,best=nil,tuning.radius
        for _,player in ipairs(Players:GetPlayers()) do
            if player~=LocalPlayer and (visited[player.UserId] or 0)<=os.clock() then
                local other=rig(player)
                if other then
                    local distance=(other.Position-root.Position).Magnitude
                    if distance<=best then chosen,best=player,distance end
                end
            end
        end
        return chosen
    end
    local function stop()
        if moving and moving.Parent then moving:Move(Vector3.zero) end
        moving=nil
    end
    local function approach(id,root,hum,player)
        local deadline=os.clock()+tuning.timeout
        local goal,points,index,refresh=nil,nil,1,0
        while id==generation and os.clock()<deadline and rig(LocalPlayer)==root do
            local other=rig(player)
            if not other or player.Parent~=Players then return false end
            local delta=other.Position-root.Position
            local flat=Vector3.new(delta.X,0,delta.Z)
            if delta.Magnitude>tuning.radius+8 then return false end
            if delta.Magnitude<=tuning.stopDistance+1 and math.abs(delta.Y)<4 then
                local params=RaycastParams.new()
                params.FilterType=Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances={root.Parent,other.Parent}
                if not workspace:Raycast(root.Position,delta,params) then
                    stop()
                    if flat.Magnitude>0.1 then root.CFrame=CFrame.lookAt(root.Position,root.Position+flat) end
                    walkStatus.Text="Greeting "..player.DisplayName
                    local ok,played=pcall(function()
                        local animate=root.Parent:FindFirstChild("Animate")
                        local play=animate and animate:FindFirstChild("PlayEmote")
                        if play and play:IsA("BindableFunction") then return play:Invoke("wave") end
                        return hum:PlayEmote("wave")
                    end)
                    if ok and played then return true end
                    if id==generation then walkStatus.Text="Reached player · Wave unavailable" end
                    return true
                end
            end
            if not goal or (other.Position-goal).Magnitude>4 or os.clock()>=refresh then
                goal=other.Position
                local dest=goal-(flat.Magnitude>0.1 and flat.Unit or Vector3.xAxis)*tuning.stopDistance
                local path=PathfindingService:CreatePath({AgentCanJump=true,WaypointSpacing=4})
                path:ComputeAsync(root.Position,dest)
                if id~=generation or rig(LocalPlayer)~=root or rig(player)~=other then return false end
                if path.Status~=Enum.PathStatus.Success then return false end
                points,index,refresh=path:GetWaypoints(),2,os.clock()+2
            end
            local point=points[index]
            if not point then return false end
            local diff=point.Position-root.Position
            if Vector3.new(diff.X,0,diff.Z).Magnitude<1.7 then
                index=index+1
            else
                if point.Action==Enum.PathWaypointAction.Jump then hum.Jump=true end
                moving=hum
                hum:MoveTo(point.Position)
            end
            task.wait(0.12)
        end
        return false
    end
    setWalking=function(enabled)
        generation=generation+1
        local id=generation
        stop()
        signTextFired=false
        if not enabled then
            walkStatus.Text="Approach nearby players and wave once per visit."
            local tool=getSignToolFromBackpack()
            local pack=LocalPlayer:FindFirstChild("Backpack")
            if tool and tool.Parent==LocalPlayer.Character and pack then tool.Parent=pack end
            return
        end
        task.spawn(function()
            while id==generation and screen.Parent do
                local root,hum=rig(LocalPlayer)
                if claiming or not root then
                    walkStatus.Text=claiming and "Waiting for booth setup…" or "Waiting for character…"
                    task.wait(0.5)
                else
                    if not signTextFired then pcall(fireSignTextUpdate) end
                    local player=nearest(root)
                    if player then
                        walkStatus.Text="Walking to "..player.DisplayName
                        local ok,reached=pcall(approach,id,root,hum,player)
                        if id~=generation then return end
                        stop()
                        local success=ok and reached
                        visited[player.UserId]=os.clock()+(success and tuning.revisit or tuning.retry)
                        if not success then walkStatus.Text="Route interrupted · Looking again" end
                        task.wait(success and tuning.pause or 0.5)
                    else
                        walkStatus.Text="Waiting for a new player within "..tuning.radius.." studs"
                        task.wait(1)
                    end
                end
            end
        end)
    end
    LocalPlayer.CharacterAdded:Connect(function()
        if SETTINGS.autoWalkAndInteract then setWalking(true) end
    end)
    screen.Destroying:Connect(function() generation=generation+1 stop() end)
    if SETTINGS.autoWalkAndInteract then setWalking(true)
    else walkStatus.Text="Approach nearby players and wave once per visit." end
end
-- Main tab: emote loop controls
local danceTrack = nil
local danceLoopThread = nil
local function getSelectedEmoteData()
    local selected = tostring(SETTINGS.selectedEmote or EMOTE_OPTIONS[1].name)
    for _, option in ipairs(EMOTE_OPTIONS) do
        if option.name == selected then
            return option
        end
    end
    return EMOTE_OPTIONS[1]
end

local function stopDanceLoop()
    SETTINGS.dance = false
    pcall(saveSettings)
    if danceTrack then
        pcall(function() danceTrack:Stop() end)
        danceTrack = nil
    end
    danceLoopThread = nil
end

local function playSelectedEmote()
    local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return nil
    end
    local emote = getSelectedEmoteData()
    if not emote or not emote.id then
        return nil
    end
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end
    if danceTrack then
        pcall(function()
            danceTrack:Stop()
        end)
        danceTrack = nil
    end
    local animation = Instance.new("Animation")
    animation.AnimationId = "rbxassetid://" .. tostring(emote.id)
    local ok, track = pcall(function()
        return animator:LoadAnimation(animation)
    end)
    animation:Destroy()
    if not ok or not track then
        return nil
    end
    track.Priority = Enum.AnimationPriority.Action
    track.Looped = true
    danceTrack = track
    pcall(function()
        track:Play()
    end)
    return track
end

local function startDanceLoop()
    if danceLoopThread then
        return
    end
    SETTINGS.dance = true
    pcall(saveSettings)
    danceLoopThread = task.spawn(function()
        if not playSelectedEmote() then
            SETTINGS.dance = false
            pcall(saveSettings)
            danceLoopThread = nil
            return
        end
        while SETTINGS.dance do
            task.wait(0.5)
        end
        if danceTrack then
            pcall(function() danceTrack:Stop() end)
            danceTrack = nil
        end
        danceLoopThread = nil
    end)
end

local function addDanceControls()
    addLabel(frames.Main, "Dance emote loop")
    local getSelectedEmote, emoteDropdown = addDropdown(frames.Main, "Emote", (function()
        local opts = {}
        for _, option in ipairs(EMOTE_OPTIONS) do
            table.insert(opts, option.name)
        end
        return opts
    end)(), tostring(SETTINGS.selectedEmote or EMOTE_OPTIONS[1].name), function(selected)
        SETTINGS.selectedEmote = tostring(selected or EMOTE_OPTIONS[1].name)
        pcall(saveSettings)
        if SETTINGS.dance then
            startDanceLoop()
        end
    end)
    local btnRow = new(frames.Main, "Frame", {Size = UDim2.new(0.95,0,0,40), BackgroundTransparency = 1})
    local startDanceBtn = new(btnRow, "TextButton", {Text = "Start Dancing", Size = UDim2.new(0.48,0,1,0), Position = UDim2.new(0,0,0,0), BackgroundColor3 = Color3.fromRGB(74,74,74), TextColor3 = Color3.new(1,1,1), Font = Enum.Font.BuilderSans, TextSize = 14, AutoButtonColor = true})
    local stopDanceBtn = new(btnRow, "TextButton", {Text = "Stop Dancing", Size = UDim2.new(0.48,0,1,0), Position = UDim2.new(0.52,0,0,0), BackgroundColor3 = Color3.fromRGB(74,74,74), TextColor3 = Color3.new(1,1,1), Font = Enum.Font.BuilderSans, TextSize = 14, AutoButtonColor = true})
    pcall(function() new(startDanceBtn, "UICorner", {CornerRadius = UDim.new(0,6)}) end)
    pcall(function() new(stopDanceBtn, "UICorner", {CornerRadius = UDim.new(0,6)}) end)
    startDanceBtn.MouseButton1Click:Connect(function()
        startDanceLoop()
        showNotification("Dance loop started")
    end)
    stopDanceBtn.MouseButton1Click:Connect(function()
        stopDanceLoop()
        showNotification("Dance loop stopped")
    end)
    if SETTINGS.dance and SETTINGS.selectedEmote and SETTINGS.selectedEmote ~= EMOTE_OPTIONS[1].name then
        startDanceLoop()
    end
end

addDanceControls()

-- Server tab: Auto server hop and immediate hop controls
local autoHopToggle, _ = addToggle(frames.Server, "Auto Server Hop", SETTINGS.autoServerHop, function(b)
    SETTINGS.autoServerHop = b
    pcall(saveSettings)
end)
local antiNonBusyToggle, _ = addToggle(frames.Server, "Anti non-busy servers", SETTINGS.antiNonBusyServers, function(b)
    SETTINGS.antiNonBusyServers = b
    pcall(saveSettings)
end)


do
    local page=frames.Webhook
    addLabel(page,"Discord notifications")
    local hint=addLabel(page,"Paste a webhook URL to replace it. Saved in plain text on this device. Keep the settings file private.")
    hint.TextSize,hint.TextColor3=14,muted
    local status=addLabel(page,"")
    status.TextSize,status.TextColor3=14,accent
    local function valid(url)
        return url:match("^https://discord%.com/api/webhooks/%d+/[%w_%.%-]+$") ~= nil
    end
    local function post(url,title,description)
        if not valid(url) then return false,"Enter a valid Discord webhook URL" end
        local ok,res=pcall(function()
            local opts={Url=url,Method="POST",Headers={["Content-Type"]="application/json"},
                Body=HttpService:JSONEncode({embeds={{title=title,description=description,color=13076929}}})}
            if httprequest then return httprequest(opts) end
            return HttpService:RequestAsync(opts)
        end)
        if not ok or type(res)~="table" then return false,"Request unavailable or blocked" end
        local code=tonumber(res.StatusCode or res.status_code or res.statusCode or res.Status or res.status)
        if not code then return false,"Missing HTTP status" end
        if code==429 then return false,"Rate limited · Try again later" end
        if code<200 or code>=300 then return false,"HTTP "..code end
        return true,"Delivered · HTTP "..code
    end
    local function send(title,description)
        local url=SETTINGS.webhookUrl
        status.Text="Sending…"
        task.spawn(function()
            local ok,reason=post(url,title,description)
            if url==SETTINGS.webhookUrl and screen.Parent then
                status.Text=title.." · "..reason
                if not ok then showNotification(reason) end
            end
        end)
    end
    local input
    local function update(text)
        local url=normalizeWebhookUrl(text)
        input.Text=""
        if url=="" then return end
        if not valid(url) then
            status.Text="Invalid URL · Saved destination unchanged"
            return
        end
        SETTINGS.webhookUrl=url
        status.Text=saveSettings() and "Webhook saved" or "Session only · Storage unavailable"
    end
    input=addTextBox(page,"Paste Discord webhook URL",update)
    status.Text=valid(SETTINGS.webhookUrl) and "Webhook configured" or "No valid webhook configured"
    addButton(page,"Send test notification",function()
        if input.Text~="" then update(input.Text) end
        if status.Text:match("^Invalid URL") then return end
        send("Donate to Players","Test notification")
    end)
    addToggle(page,"Notify on join",SETTINGS.notifyJoin,function(b) SETTINGS.notifyJoin=b saveSettings() end)
    addToggle(page,"Notify when Raised increases",SETTINGS.notifyRaised,function(b) SETTINGS.notifyRaised=b saveSettings() end)
    addButton(page,"Clear webhook",function()
        SETTINGS.webhookUrl=""
        input.Text=""
        status.Text=saveSettings() and "Webhook removed" or "Cleared in memory only · Check storage"
    end)
    if SETTINGS.notifyJoin and valid(SETTINGS.webhookUrl) then
        send("Donate to Players","Joined place "..game.PlaceId.." · "..#Players:GetPlayers().." players")
    end
    local watched,connection,previous
    local function sample()
        local raw=tostring(watched.Value):gsub("[,%s]",""):gsub("^R%$","")
        local n=tonumber(raw)
        if not n then previous=nil return end
        local before=previous
        previous=n
        if before and n>before then
            increaseSpin(n-before)
            if SETTINGS.notifyRaised and valid(SETTINGS.webhookUrl) then
                send("Raised increased","+"..(n-before).." · Total "..n)
            end
        end
    end
    task.spawn(function()
        while screen.Parent do
            local folder=LocalPlayer:FindFirstChild("leaderstats")
            local stat=folder and folder:FindFirstChild(Config.raisedStat)
            if stat~=watched then
                if connection then connection:Disconnect() connection=nil end
                watched,previous=stat,nil
                if stat and (stat:IsA("IntValue") or stat:IsA("NumberValue") or stat:IsA("StringValue")) then
                    sample()
                    connection=stat:GetPropertyChangedSignal("Value"):Connect(sample)
                end
            end
            task.wait(1)
        end
        if connection then connection:Disconnect() end
    end)
end
-- Server tab: Server stay and immediate hop button

addLabel(frames.Server, "Server stay (e.g. 20s, 20m)")
local stayBox
stayBox = addTextBox(frames.Server, tostring(SETTINGS.serverStayDuration or SETTINGS.serverStayMinutes or Config.defaults.serverStayDuration), function(v)
    local raw = tostring(v or "")
    raw = string.gsub(raw, "%s+", "")
    if raw == "" then
        raw = SETTINGS.serverStayDuration or Config.defaults.serverStayDuration
    end
    local parsedSeconds = parseServerStayDuration(raw)
    if parsedSeconds then
        SETTINGS.serverStayDuration = raw
        SETTINGS.serverStayMinutes = math.max(1, math.floor(parsedSeconds / 60))
        autoHopVersion = autoHopVersion + 1
        pcall(saveSettings)
        showNotification("Next server hop in " .. formatDurationSeconds(parsedSeconds))
    end
    stayBox.Text = tostring(SETTINGS.serverStayDuration or SETTINGS.serverStayMinutes or Config.defaults.serverStayDuration)
end)
stayBox.Text = tostring(SETTINGS.serverStayDuration or SETTINGS.serverStayMinutes or Config.defaults.serverStayDuration)

addLabel(frames.Server, "Preferred players or range (0 = any)")
local prefBox
prefBox = addTextBox(frames.Server, tostring(SETTINGS.serverPreferredPlayers), function(v)
    local sanitized = tostring(v or "")
    sanitized = string.gsub(sanitized, "%s+", "")
    if sanitized == "" then
        sanitized = "0"
    end
    if tonumber(sanitized) or string.match(sanitized, "^%d+%-%d+$") then
        SETTINGS.serverPreferredPlayers = sanitized
    end
    prefBox.Text = tostring(SETTINGS.serverPreferredPlayers)
    pcall(saveSettings)
end)
prefBox.Text = tostring(SETTINGS.serverPreferredPlayers)

local serverHopBtn = addButton(frames.Server, "Server Hop Now", function()
    showNotification("Server hop started")
    task.spawn(function()
        local ok, err = pcall(function() serverHopNow(true) end)
        if not ok then
            showNotification("Server hop failed: " .. tostring(err))
        end
    end)
end)

-- Server hop core functions
local function pickRandomCandidates(list, maxCount)
    local out = {}
    local n = math.min(#list, maxCount)
    for i=1,n do
        local idx = math.random(1, #list)
        table.insert(out, list[idx])
        table.remove(list, idx)
    end
    return out
end

local function prefersServer(playing, prefRange)
    return prefRange.max > 0 and playing >= prefRange.min and playing <= prefRange.max
end

local function preferredDistance(playing, prefRange)
    if prefRange.max <= 0 then
        return math.huge
    end
    if playing < prefRange.min then
        return prefRange.min - playing
    end
    if playing > prefRange.max then
        return playing - prefRange.max
    end
    return 0
end

local function sortCandidatesByPreferred(candidates, prefRange)
    table.sort(candidates, function(a, b)
        local aPlaying = tonumber(a.playing) or 0
        local bPlaying = tonumber(b.playing) or 0
        local aPreferred = prefersServer(aPlaying, prefRange)
        local bPreferred = prefersServer(bPlaying, prefRange)
        if aPreferred ~= bPreferred then
            return aPreferred
        end
        local aDist = preferredDistance(aPlaying, prefRange)
        local bDist = preferredDistance(bPlaying, prefRange)
        if aDist ~= bDist then
            return aDist < bDist
        end
        if aPlaying ~= bPlaying then
            return aPlaying > bPlaying
        end
        return (tonumber(a.maxPlayers) or 0) > (tonumber(b.maxPlayers) or 0)
    end)
    return candidates
end

local function sortCandidatesByPlayerCount(candidates)
    table.sort(candidates, function(a, b)
        local aPlaying = tonumber(a.playing) or 0
        local bPlaying = tonumber(b.playing) or 0
        if aPlaying ~= bPlaying then
            return aPlaying > bPlaying
        end
        return (tonumber(a.maxPlayers) or 0) > (tonumber(b.maxPlayers) or 0)
    end)
    return candidates
end

local function getCommunityPlaceIds()
    local placeIds = {}
    local seen = {}
    local function addId(id)
        local n = tonumber(id)
        if n and n > 0 and not seen[n] then
            seen[n] = true
            table.insert(placeIds, n)
        end
    end

    addId(HOP_PLACE_ID)
    addId(game.PlaceId)

    local ok, res = pcall(function()
        local url = "https://games.roblox.com/v1/groups/36062881/games?accessFilter=Public&limit=100"
        if httprequest then
            local r = httprequest({Url = url, Method = "GET", Headers = { ["User-Agent"] = "Roblox" }})
            return r and (r.Body or r.body or r.responseBody or r.text)
        else
            return HttpService:GetAsync(url)
        end
    end)

    if ok and res then
        pcall(function()
            local body = HttpService:JSONDecode(res)
            if body and body.data then
                for _, place in ipairs(body.data) do
                    if type(place) == "table" then
                        addId(place.id or place.placeId or place.place_id)
                    end
                end
            end
        end)
    end

    return placeIds
end

local function getHopPlaceIds()
    local configured = tonumber(SETTINGS.serverHopPlaceId or 0)
    local ids = {}
    local seen = {}
    local function addId(id)
        local n = tonumber(id)
        if n and n > 0 and not seen[n] then
            seen[n] = true
            table.insert(ids, n)
        end
    end

    if configured and configured > 0 then
        addId(configured)
    end
    addId(HOP_PLACE_ID)
    addId(game.PlaceId)
    return ids
end

local function isCurrentServerId(serverId)
    return tostring(serverId or "") == tostring(game.JobId or "")
end

local function getHopPlaceId()
    local ids = getHopPlaceIds()
    if ids and #ids > 0 then
        return ids[1]
    end
    return HOP_PLACE_ID or game.PlaceId
end

local function shouldUseAntiNonBusyServers()
    local currentPlayers = tonumber(Players.NumPlayers) or 0
    return SETTINGS.antiNonBusyServers and currentPlayers < SERVER_HOP_MIN_PLAYERS
end

local function fetchServerList(placeId)
    local url = "https://games.roblox.com/v1/games/" .. tostring(placeId) .. "/servers/Public?sortOrder=Desc&limit=100"
    local ok, res = pcall(function()
        if httprequest then
            local r = httprequest({Url = url, Method = "GET", Headers = { ["User-Agent"] = "Roblox" }})
            return r and (r.Body or r.body or r.responseBody or r.text)
        elseif type(HttpService.GetAsync) == "function" then
            return HttpService:GetAsync(url)
        else
            return game:HttpGet(url)
        end
    end)

    if ok and res then
        return res
    end
    return nil, res or "server list request failed"
end

local function tryTeleportToServer(placeId, instanceId)
    local success, err = pcall(function()
        pcall(queueLoadOnTeleport)
        if instanceId and instanceId ~= "" then
            TeleportService:TeleportToPlaceInstance(tonumber(placeId) or placeId, tostring(instanceId), LocalPlayer)
        else
            TeleportService:Teleport(tonumber(placeId) or placeId, LocalPlayer)
        end
    end)

    if success then
        return true
    end

    local fallbackOk, fallbackErr = pcall(function()
        TeleportService:Teleport(tonumber(placeId) or placeId, LocalPlayer)
    end)
    if fallbackOk then
        return true
    end

    return false, fallbackErr or err
end

function serverHopNow(immediate)
    local placeIds = getHopPlaceIds()
    local attempt = 0
    local lastError = nil

    while true do
        attempt = attempt + 1
        showNotification("Server hop started")

        local success = false
        for _, placeId in ipairs(placeIds) do
            local servers = {}
            local body = nil
            local bodyStr = nil
            local availableServerCount = 0

            for fetchTry = 1, 3 do
                bodyStr, lastError = fetchServerList(placeId)
                if bodyStr then
                    pcall(function() body = HttpService:JSONDecode(bodyStr) end)
                    if body and body.data then
                        local preferred = {}
                        local busy = {}
                        local available = {}
                        local other = {}
                        local highPop = {}
                        local allCandidates = {}
                        local minPlayers = shouldUseAntiNonBusyServers() and SERVER_HOP_MIN_PLAYERS or 0
                        local prefRange = parsePreferredPlayerTarget(SETTINGS.serverPreferredPlayers)
                        for _, v in ipairs(body.data) do
                            if type(v) == "table" and v.id and not isCurrentServerId(v.id) then

                                local playing = tonumber(v.playing) or 0
                                local maxP = tonumber(v.maxPlayers) or 0
                                local notFull = maxP <= 0 or playing < maxP
                                local candidate = { id = v.id, playing = playing, maxPlayers = maxP }
                                if notFull then
                                    table.insert(allCandidates, candidate)
                                end
                                if prefRange.max > 0 and notFull and prefersServer(playing, prefRange) then
                                    table.insert(preferred, candidate)
                                elseif minPlayers > 0 and playing >= minPlayers and notFull then
                                    table.insert(busy, candidate)
                                elseif playing and maxP and playing >= SERVER_HOP_FALLBACK_MIN_PLAYERS and playing <= SERVER_HOP_FALLBACK_MAX_PLAYERS and playing < maxP then
                                    table.insert(highPop, candidate)
                                elseif playing and maxP and playing < maxP then
                                    table.insert(available, candidate)
                                elseif notFull then
                                    table.insert(other, candidate)
                                end
                                if notFull then
                                    availableServerCount = availableServerCount + 1
                                end
                            end
                        end

                        if prefRange.max > 0 and #preferred > 0 then
                            preferred = sortCandidatesByPreferred(preferred, prefRange)
                            servers = { preferred[1] }
                        elseif prefRange.max > 0 and #allCandidates > 0 then
                            allCandidates = sortCandidatesByPlayerCount(allCandidates)
                            servers = { allCandidates[1] }
                        elseif minPlayers > 0 then
                            servers = busy
                            if #servers == 0 then
                                servers = highPop
                            end
                            if #servers == 0 then
                                servers = available
                            end
                            if #servers == 0 then
                                servers = other
                            end
                            if #servers > 0 then
                                servers = sortCandidatesByPlayerCount(servers)
                            end
                        elseif #highPop > 0 then
                            servers = sortCandidatesByPlayerCount(highPop)
                        elseif #available > 0 then
                            servers = sortCandidatesByPlayerCount(available)
                        else
                            servers = sortCandidatesByPlayerCount(other)
                        end

                        if prefRange.max > 0 and #servers == 0 then
                            if #allCandidates > 0 then
                                servers = { allCandidates[1] }
                            elseif #highPop > 0 then
                                servers = { highPop[1] }
                            elseif #available > 0 then
                                servers = { available[1] }
                            elseif #other > 0 then
                                servers = { other[1] }
                            end
                        end

                        if #servers > 1 then
                            servers = pickRandomCandidates(servers, 1)
                        end

                        break
                    end
                end

                task.wait(0.5)
            end

            if #servers == 0 then
                -- no matching server found
            else
                local selectedServer = servers[math.random(1, #servers)]
                local instanceId = (type(selectedServer) == "table" and selectedServer.id) or selectedServer
                local ok, err = tryTeleportToServer(placeId, instanceId)
                if ok then
                    showNotification("Teleporting to another server")
                    return true
                end

                lastError = err or lastError or "Teleport failed"
                success = false
            end
        end

        if attempt >= 6 then
            showNotification("Server hop failed: " .. tostring(lastError or "No available servers found"))
            return false
        end

        showNotification("Hop attempt failed; retrying")
        task.wait(2)
    end
end

-- Auto-hop loop (checks SETTINGS.autoServerHop)
local autoHopVersion = 0

local function enforceSuitableServerIfNeeded()
    if not SETTINGS.antiNonBusyServers then
        return
    end

    local currentPlayers = tonumber(Players.NumPlayers) or 0
    if currentPlayers >= SERVER_HOP_MIN_PLAYERS then
        return
    end

    pcall(function()
        showNotification("Anti-busy server check: hopping to a fuller server")
        serverHopNow(true)
    end)
end

task.spawn(function()
    while true do
        if SETTINGS.antiNonBusyServers then
            pcall(enforceSuitableServerIfNeeded)
        end
        task.wait(3)
    end
end)

task.spawn(function()
    while true do
        if SETTINGS.autoServerHop then
            local version = autoHopVersion
            local delaySeconds = getServerStayDurationSeconds()
            local delayText = formatDurationSeconds(delaySeconds)
            showNotification("Next server hop in " .. delayText)

            local elapsed = 0
            while elapsed < delaySeconds do
                task.wait(1)
                if autoHopVersion ~= version or not SETTINGS.autoServerHop then
                    break
                end
                elapsed = elapsed + 1
            end

            if SETTINGS.autoServerHop and autoHopVersion == version then
                pcall(function() serverHopNow(false) end)
            end
        else
            task.wait(1)
        end

        task.wait(10)
    end
end)

-- Dragging logic (drag window by titleBar)
local dragging = false
local dragStart = Vector2.new()
local startPos = window.Position

titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = window.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        local abs = {x = (startPos.X.Offset + delta.X), y = (startPos.Y.Offset + delta.Y)}
        window.Position = UDim2.new(startPos.X.Scale, abs.x, startPos.Y.Scale, abs.y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)


local function onResize()
    local size=screen.AbsoluteSize
    window.Size=UDim2.fromOffset(math.min(Config.window.width,math.max(1,size.X-20)),math.min(Config.window.height,math.max(1,size.Y-24)))
    window.Position=UDim2.fromScale(0.5,0.5)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(onResize)
onResize()
UserInputService.InputBegan:Connect(function(input,processed)
    if not processed and input.KeyCode==Enum.KeyCode.RightShift then window.Visible=not window.Visible end
end)
