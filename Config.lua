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
