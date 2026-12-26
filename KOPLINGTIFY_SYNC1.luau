-- =================================================================================
-- KOPLINGTIFY LITE v2.5 - MODULAR SYNC ENGINE + NATURAL TRANSLATOR (KOPLINGTIFY_SYNC.luau)
-- =================================================================================
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    player = Players.LocalPlayer
end

-- ======================== SISTEM AUTO-SAVE KONFIGURASI ========================
local CONFIG_FILE = "Koplingtify_Config_v25.json"
local Config = {
    safeFilterEnabled = true,
    translateEnabled = true,
    romanizeEnabled = true,
    chatLangMode = 1,
    isSubtitleEnabled = false,
    subOffsetX = 0,
    subOffsetY = 0,
    subTextSize = 20,
    subCinemaBg = false,
    subLocked = false,
    subColorIndex = 1,
    orbitDistance = 10.0,
    orbitHeight = 3.5,
    orbitSpeed = 0.55,
    orbitLookHeight = 1.0,
    orbitFOV = 70,
    orbitDirection = 1,
    isCinematicBars = false,
    isNoClipEnabled = false,
    isWallViewEnabled = false,
    isShiftLockEnabled = false,
    isShiftPinEnabled = false
}

local function loadSavedConfig()
    if type(_G.KoplingtifySavedConfig) == "table" then
        for k, v in pairs(_G.KoplingtifySavedConfig) do Config[k] = v end
    end
    pcall(function()
        if type(isfile) == "function" and type(readfile) == "function" and isfile(CONFIG_FILE) then
            local raw = readfile(CONFIG_FILE)
            local decoded = HttpService:JSONDecode(raw)
            if type(decoded) == "table" then
                for k, v in pairs(decoded) do Config[k] = v end
            end
        end
    end)
end

local function saveConfig()
    _G.KoplingtifySavedConfig = Config
    pcall(function()
        if type(writefile) == "function" then
            writefile(CONFIG_FILE, HttpService:JSONEncode(Config))
        end
    end)
end

loadSavedConfig()

local subPalette = {
    {Name = "Putih",  Color = Color3.fromRGB(255, 255, 255)},
    {Name = "Hijau",  Color = Color3.fromRGB(45, 235, 135)},
    {Name = "Kuning", Color = Color3.fromRGB(255, 220, 65)},
    {Name = "Cyan",   Color = Color3.fromRGB(80, 225, 255)},
    {Name = "Pink",   Color = Color3.fromRGB(255, 135, 195)},
    {Name = "Ungu",   Color = Color3.fromRGB(195, 145, 255)}
}

local REPO_BASE = "https://raw.githubusercontent.com/rifandiif1/KOPLINGFY/main/"
local Modules = _G.KoplingtifyModules or {}

local UIModule = Modules.UI or loadstring(game:HttpGet(REPO_BASE .. "KOPLINGTIFY_UI.luau"))()
local FilterOk, FilterModule = pcall(function()
    return Modules.Filter or loadstring(game:HttpGet(REPO_BASE .. "KOPLINGTIFY_FILTER.luau"))()
end)
local WorldOk, WorldModule = pcall(function()
    return Modules.World or loadstring(game:HttpGet(REPO_BASE .. "KOPLINGTIFY_WORLD.luau"))()
end)

-- Pastikan instance lama ditutup bersih (hentikan loop, koneksi, World/Kamera & GUI lama)
if type(_G.KoplingtifyCleanup) == "function" then
    pcall(_G.KoplingtifyCleanup)
end

local UI = UIModule.Create({SubPalette = subPalette})
local isAlive = true
local msgConn, renderConn, heartbeatConn = nil, nil, nil
local cleanupKoplingtify = nil

local gui = UI.Gui
local main = UI.Main
local mainCorner = UI.MainCorner
local FULL_SIZE = UI.FullSize
local ISLAND_SIZE = UI.IslandSize
local toastBanner = UI.ToastBanner
local toastText = UI.ToastText
local floatBtn = UI.FloatBtn
local subtitleFrame = UI.SubtitleFrame
local subBoxStroke = UI.SubBoxStroke
local subMainText = UI.SubMainText
local subTransText = UI.SubTransText
local subNextText = UI.SubNextText
local topBar = UI.TopBar
local status = UI.Status
local subToggleBtn = UI.SubToggleBtn
local muteBtn = UI.MuteBtn
local pillModeBtn = UI.PillModeBtn
local minBtn = UI.MinBtn
local closeBtn = UI.CloseBtn
local islandBar = UI.IslandBar
local islandDisc = UI.IslandDisc
local islandLyric = UI.IslandLyric
local islandTrans = UI.IslandTrans
local islandExpandBtn = UI.IslandExpandBtn
local islandPillBtn = UI.IslandPillBtn
local islandProgFill = UI.IslandProgFill
local body = UI.Body
local lyricCard = UI.LyricCard
local cardStroke = UI.CardStroke
local prevLine = UI.PrevLine
local currentLine = UI.CurrentLine
local romLine = UI.RomLine
local transLine = UI.TransLine
local nextLine = UI.NextLine
local timeCurrentLbl = UI.TimeCurrentLbl
local progBarFill = UI.ProgBarFill
local timeTotalLbl = UI.TimeTotalLbl
local chatBtn = UI.ChatBtn
local chatModeBtn = UI.ChatModeBtn
local transToggleBtn = UI.TransToggleBtn
local romToggleBtn = UI.RomToggleBtn
local filterBtn = UI.FilterBtn
local searchBox = UI.SearchBox
local clearSearchBtn = UI.ClearSearchBtn
local searchBtn = UI.SearchBtn
local resultsFrame = UI.ResultsFrame
local resultLayout = UI.ResultLayout
local syncInfo = UI.SyncInfo
local slowerBtn = UI.SlowerBtn
local speedBtn = UI.SpeedBtn
local fasterBtn = UI.FasterBtn
local offsetBackBtn = UI.OffsetBackBtn
local offsetForwardBtn = UI.OffsetForwardBtn
local resetSyncBtn = UI.ResetSyncBtn
local orbitCfgBtn = UI.OrbitCfgBtn
local subCfgCard = UI.SubCfgCard
local subBgBtn = UI.SubBgBtn
local subColorBtn = UI.SubColorBtn
local subLockBtn = UI.SubLockBtn
local subResetBtn = UI.SubResetBtn
local orbitPanel = UI.OrbitPanel

local makeLabel = UI.MakeLabel
local makeButton = UI.MakeButton
local makeHoldable = UI.MakeHoldable
local enableDrag = UI.EnableDrag

-- ======================== SMART LYRIC PACING BAR ========================
local cardPacingBg = Instance.new("Frame")
cardPacingBg.Name = "CardPacingBg"
cardPacingBg.Position = UDim2.new(0, 14, 0, 65)
cardPacingBg.Size = UDim2.new(1, -28, 0, 3)
cardPacingBg.BackgroundColor3 = Color3.fromRGB(36, 42, 54)
cardPacingBg.BorderSizePixel = 0
cardPacingBg.Parent = lyricCard
Instance.new("UICorner", cardPacingBg).CornerRadius = UDim.new(1, 0)

local cardPacingFill = Instance.new("Frame")
cardPacingFill.Name = "Fill"
cardPacingFill.Size = UDim2.new(0, 0, 1, 0)
cardPacingFill.BackgroundColor3 = Color3.fromRGB(255, 215, 75)
cardPacingFill.BorderSizePixel = 0
cardPacingFill.Parent = cardPacingBg
Instance.new("UICorner", cardPacingFill).CornerRadius = UDim.new(1, 0)

local pacingGrad = Instance.new("UIGradient", cardPacingFill)
pacingGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 235, 140)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 215, 75))
})

local subPacingBg = Instance.new("Frame")
subPacingBg.Name = "SubPacingBg"
subPacingBg.Position = UDim2.new(0.2, 0, 0, 36)
subPacingBg.Size = UDim2.new(0.6, 0, 0, 2)
subPacingBg.BackgroundColor3 = Color3.fromRGB(35, 40, 50)
subPacingBg.BackgroundTransparency = 0.4
subPacingBg.BorderSizePixel = 0
subPacingBg.Parent = subtitleFrame
Instance.new("UICorner", subPacingBg).CornerRadius = UDim.new(1, 0)

local subPacingFill = Instance.new("Frame")
subPacingFill.Name = "Fill"
subPacingFill.Size = UDim2.new(0, 0, 1, 0)
subPacingFill.BackgroundColor3 = Color3.fromRGB(45, 235, 135)
subPacingFill.BorderSizePixel = 0
subPacingFill.Parent = subPacingBg
Instance.new("UICorner", subPacingFill).CornerRadius = UDim.new(1, 0)

-- ======================== STATE UTAMA ========================
local cache, transCache = {}, {}
local activeSound, activeSoundId, activeItem = nil, nil, nil
local lyrics = {}
local currentIndex = 0
local lyricSpeed, syncOffset = 1.0, 0.0
local manualSpeedOverride, autoSpeedSynced, isAutoRatioActive = false, false, false

local autoChat = false
local safeFilterEnabled = Config.safeFilterEnabled ~= false
local translateEnabled = Config.translateEnabled ~= false
local romanizeEnabled = Config.romanizeEnabled ~= false
local chatLangMode = tonumber(Config.chatLangMode) or 1
local chatLangNames = {"Asli/Rom", "Indo", "Dual"}

local isMutedLocally, originalVolume = false, 0.5
local lastSentLine = ""
local lastRawSentText = ""
local lastSanitizedSentText = ""
local scanToken, transToken = 0, 0
local isMinimized = false

local isSubtitleEnabled = Config.isSubtitleEnabled == true
local subOffsetX = tonumber(Config.subOffsetX) or 0
local subOffsetY = tonumber(Config.subOffsetY) or 0
local subTextSize = tonumber(Config.subTextSize) or 20
local subCinemaBg = Config.subCinemaBg == true
local subLocked = Config.subLocked == true
local subColorIndex = math.clamp(tonumber(Config.subColorIndex) or 1, 1, #subPalette)

local function syncMainConfig()
    Config.safeFilterEnabled = safeFilterEnabled
    Config.translateEnabled = translateEnabled
    Config.romanizeEnabled = romanizeEnabled
    Config.chatLangMode = chatLangMode
    Config.isSubtitleEnabled = isSubtitleEnabled
    Config.subOffsetX = subOffsetX
    Config.subOffsetY = subOffsetY
    Config.subTextSize = subTextSize
    Config.subCinemaBg = subCinemaBg
    Config.subLocked = subLocked
    Config.subColorIndex = subColorIndex
    saveConfig()
end

enableDrag(subtitleFrame, subtitleFrame, function() return subLocked end)

local function safeCall(fn, ...)
    local ok, res = pcall(fn, ...)
    return ok and res or nil
end

local function httpGet(url)
    local ok, res = pcall(function() return game:HttpGet(url) end)
    return (ok and type(res) == "string" and res ~= "") and res or nil
end

-- ======================== BRIDGE KE REALTIME LYRICS OVERLAY (OBS / TIKTOK) ========================
local OVERLAY_BRIDGE_ENABLED = (_G.KOPLINGTIFY_OVERLAY_BRIDGE ~= false)
local OVERLAY_SERVER_URL = tostring(_G.LYRICS_OVERLAY_URL or "http://127.0.0.1:8765"):gsub("/+$", "")
local OVERLAY_ENDPOINT = OVERLAY_SERVER_URL .. "/api/roblox"
local overlayRequest = nil
if type(request) == "function" then
    overlayRequest = request
elseif type(http_request) == "function" then
    overlayRequest = http_request
elseif syn and type(syn.request) == "function" then
    overlayRequest = syn.request
elseif fluxus and type(fluxus.request) == "function" then
    overlayRequest = fluxus.request
elseif http and type(http.request) == "function" then
    overlayRequest = http.request
end

local overlayBackoffUntil = 0
local overlayLastPushAt = 0
local overlayLastKey = ""
local overlayWasActive = false

local function overlaySendHttp(method, bodyJson)
    if not OVERLAY_BRIDGE_ENABLED then return false end
    local ok = false
    if overlayRequest then
        ok = pcall(function()
            local res = overlayRequest({
                Url = OVERLAY_ENDPOINT,
                Method = method,
                Headers = { ["Content-Type"] = "application/json" },
                Body = bodyJson,
            })
            if res and res.StatusCode and (res.StatusCode < 200 or res.StatusCode >= 300) then
                error("HTTP " .. tostring(res.StatusCode))
            end
        end)
    else
        ok = pcall(function()
            HttpService:RequestAsync({
                Url = OVERLAY_ENDPOINT,
                Method = method,
                Headers = { ["Content-Type"] = "application/json" },
                Body = bodyJson,
            })
        end)
    end
    return ok
end

local function overlayStop()
    if not overlayWasActive then return end
    overlayWasActive = false
    overlayLastKey = ""
    task.spawn(function()
        overlaySendHttp("DELETE", "{}")
    end)
end

local function pushOverlaySnapshot(force)
    if not OVERLAY_BRIDGE_ENABLED then return end
    local now = os.clock()
    if now < overlayBackoffUntil and not force then return end
    if not activeSound or not activeSound.Parent or not activeSound.IsPlaying then
        overlayStop()
        return
    end

    local prevTxt, currTxt, nextTxt = "", "", ""
    local prevTr, currTr, nextTr, romTxt = "", "", "", ""
    if currentIndex > 0 and lyrics[currentIndex] then
        local p = 1
        while lyrics[currentIndex - p] and lyrics[currentIndex - p].Text == "" do p += 1 end
        local n = 1
        while lyrics[currentIndex + n] and lyrics[currentIndex + n].Text == "" do n += 1 end

        local prevObj = lyrics[currentIndex - p]
        local currObj = lyrics[currentIndex]
        local nextObj = lyrics[currentIndex + n]

        prevTxt = prevObj and prevObj.Text or ""
        currTxt = (currObj.Text ~= "" and currObj.Text) or "♪"
        nextTxt = nextObj and nextObj.Text or ""
        if translateEnabled then
            prevTr = (prevObj and prevObj.Trans) or ""
            currTr = currObj.Trans or ""
            nextTr = (nextObj and nextObj.Trans) or ""
        end
        if romanizeEnabled then
            romTxt = currObj.Rom or ""
        end
    end

    local title = (activeItem and activeItem.Title) or ""
    local artist = (activeItem and activeItem.Artist) or ""
    local dur = tonumber(activeSound.TimeLength) or 0
    if dur <= 0 and activeItem and tonumber(activeItem.Duration) then
        dur = tonumber(activeItem.Duration) or 0
    end

    local key = table.concat({
        tostring(activeSoundId or ""),
        title, artist,
        prevTxt, currTxt, nextTxt,
        prevTr, currTr, nextTr, romTxt,
        string.format("%.2f", tonumber(lyricSpeed) or 1.0),
        string.format("%.2f", tonumber(syncOffset) or 0.0),
    }, "\1")

    if not force and key == overlayLastKey and (now - overlayLastPushAt) < 0.40 then
        return
    end

    overlayLastKey = key
    overlayLastPushAt = now
    overlayWasActive = true

    local payload = {
        source = "koplingfy",
        direct_lyrics = true,
        title = title,
        artist = artist,
        sound_id = tostring(activeSoundId or ""),
        position = tonumber(activeSound.TimePosition) or 0,
        duration = dur,
        speed = tonumber(lyricSpeed) or 1.0,
        offset = tonumber(syncOffset) or 0.0,
        playing = true,
        has_lyrics = #lyrics > 0,
        previous = prevTxt,
        current = currTxt,
        next = nextTxt,
        previous_translation = prevTr,
        current_translation = currTr,
        next_translation = nextTr,
        romanization = romTxt,
    }

    local encodedOk, body = pcall(function()
        return HttpService:JSONEncode(payload)
    end)
    if not encodedOk or not body then return end

    task.spawn(function()
        local ok = overlaySendHttp("POST", body)
        if not ok then
            -- Backoff 5 detik jika server overlay lokal belum dinyalakan (tidak mengganggu Roblox)
            overlayBackoffUntil = os.clock() + 5.0
        else
            overlayBackoffUntil = 0
        end
    end)
end

local function formatTime(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function sanitizeLyricText(text)
    if FilterOk and type(FilterModule) == "table" and FilterModule.Sanitize then
        return FilterModule.Sanitize(text, safeFilterEnabled)
    end
    return text or ""
end

local toastId = 0
local function showToast(msg, bgColor)
    if isMinimized then return end
    toastId += 1
    local myToast = toastId
    toastText.Text = "✨ " .. tostring(msg)
    toastBanner.BackgroundColor3 = bgColor or Color3.fromRGB(28, 155, 90)
    TweenService:Create(toastBanner, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(0, 12, 0, 6)
    }):Play()
    task.delay(2.2, function()
        if toastId == myToast and toastBanner and toastBanner.Parent then
            TweenService:Create(toastBanner, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                Position = UDim2.new(0, 12, 0, -32)
            }):Play()
        end
    end)
end

local WorldController = nil
if WorldOk and type(WorldModule) == "table" and WorldModule.Init then
    WorldController = WorldModule.Init(UI, showToast, Config, saveConfig)
end

local function updateFilterButtonLabel()
    local learnedCount = 0
    if FilterOk and type(FilterModule) == "table" and FilterModule.GetLearnedStats then
        learnedCount = FilterModule.GetLearnedStats()
    end
    if learnedCount > 0 then
        filterBtn.Text = string.format("🛡 Sensor: %s (%d)", safeFilterEnabled and "ON" or "OFF", learnedCount)
    else
        filterBtn.Text = "🛡 Sensor: " .. (safeFilterEnabled and "ON" or "OFF")
    end
    filterBtn.BackgroundColor3 = safeFilterEnabled and Color3.fromRGB(30, 145, 90) or Color3.fromRGB(36, 41, 50)
end

local function applySubtitleStyle()
    subtitleFrame.Position = UDim2.new(0.5, -260 + subOffsetX, 0.80, subOffsetY)
    subtitleFrame.BackgroundTransparency = subCinemaBg and 0.35 or 1
    subBoxStroke.Transparency = subCinemaBg and 0.45 or 1
    subMainText.TextSize = subTextSize
    subMainText.TextColor3 = subPalette[subColorIndex].Color
    subPacingFill.BackgroundColor3 = subPalette[subColorIndex].Color
    subTransText.TextSize = math.max(11, subTextSize - 4)
    subNextText.TextSize = math.max(10, subTextSize - 6)
    subTransText.Visible = translateEnabled
end

subtitleFrame.Visible = isSubtitleEnabled
subToggleBtn.BackgroundColor3 = isSubtitleEnabled and Color3.fromRGB(35, 155, 95) or Color3.fromRGB(36, 42, 52)
subBgBtn.Text = "🎬 Kotak Cinema: " .. (subCinemaBg and "ON" or "OFF")
subBgBtn.BackgroundColor3 = subCinemaBg and Color3.fromRGB(30, 145, 90) or Color3.fromRGB(36, 42, 52)
subColorBtn.Text = "🎨 Warna: " .. subPalette[subColorIndex].Name
subColorBtn.TextColor3 = subPalette[subColorIndex].Color
subLockBtn.Text = subLocked and "🔒 Drag Sub: Terkunci" or "🔓 Drag Sub: Bebas"
subLockBtn.BackgroundColor3 = subLocked and Color3.fromRGB(165, 85, 45) or Color3.fromRGB(36, 42, 52)
chatModeBtn.Text = "🗣️ Chat: " .. chatLangNames[chatLangMode]
transToggleBtn.Text = "🌍 Indo: " .. (translateEnabled and "ON" or "OFF")
transToggleBtn.BackgroundColor3 = translateEnabled and Color3.fromRGB(30, 145, 90) or Color3.fromRGB(36, 41, 50)
romToggleBtn.Text = "🔤 Latin: " .. (romanizeEnabled and "ON" or "OFF")
romToggleBtn.BackgroundColor3 = romanizeEnabled and Color3.fromRGB(185, 135, 35) or Color3.fromRGB(36, 41, 50)
updateFilterButtonLabel()

local subUiUpdaters = {}
local function createSubSettingRow(yPos, labelText, formatStr, getVal, setVal, step, minVal, maxVal)
    local lbl = makeLabel(subCfgCard, labelText, UDim2.new(0, 10, 0, yPos), UDim2.new(0, 130, 0, 26), labelText, 11, Color3.fromRGB(210, 215, 225))
    lbl.TextXAlignment = Enum.TextXAlignment.Left

    local btnMinus = makeButton(subCfgCard, "−", UDim2.new(0, 146, 0, yPos), UDim2.new(0, 36, 0, 26), Color3.fromRGB(38, 44, 54))
    btnMinus.TextSize = 15

    local valLbl = makeLabel(subCfgCard, "Val", UDim2.new(0, 186, 0, yPos), UDim2.new(0, 86, 0, 26), string.format(formatStr, getVal()), 11, Color3.fromRGB(45, 235, 135))
    valLbl.Font = Enum.Font.GothamBold

    local btnPlus = makeButton(subCfgCard, "+", UDim2.new(0, 276, 0, yPos), UDim2.new(0, 36, 0, 26), Color3.fromRGB(38, 44, 54))
    btnPlus.TextSize = 15

    local function refresh()
        valLbl.Text = string.format(formatStr, getVal())
        applySubtitleStyle()
    end
    table.insert(subUiUpdaters, refresh)

    makeHoldable(btnMinus, function()
        setVal(math.clamp(getVal() - step, minVal, maxVal))
        refresh()
        syncMainConfig()
    end)
    makeHoldable(btnPlus, function()
        setVal(math.clamp(getVal() + step, minVal, maxVal))
        refresh()
        syncMainConfig()
    end)
end

createSubSettingRow(26, "Ukuran Font Sub:", "%d px", function() return subTextSize end, function(v) subTextSize = v end, 1, 12, 36)
createSubSettingRow(58, "Geser Kiri/Kanan X:", "%+d", function() return subOffsetX end, function(v) subOffsetX = v end, 10, -500, 500)
createSubSettingRow(90, "Geser Atas/Bawah Y:", "%+d", function() return subOffsetY end, function(v) subOffsetY = v end, 10, -500, 300)

subBgBtn.MouseButton1Click:Connect(function()
    subCinemaBg = not subCinemaBg
    subBgBtn.Text = "🎬 Kotak Cinema: " .. (subCinemaBg and "ON" or "OFF")
    subBgBtn.BackgroundColor3 = subCinemaBg and Color3.fromRGB(30, 145, 90) or Color3.fromRGB(36, 42, 52)
    applySubtitleStyle()
    syncMainConfig()
end)

subColorBtn.MouseButton1Click:Connect(function()
    subColorIndex = (subColorIndex % #subPalette) + 1
    subColorBtn.Text = "🎨 Warna: " .. subPalette[subColorIndex].Name
    subColorBtn.TextColor3 = subPalette[subColorIndex].Color
    applySubtitleStyle()
    syncMainConfig()
end)

subLockBtn.MouseButton1Click:Connect(function()
    subLocked = not subLocked
    subLockBtn.Text = subLocked and "🔒 Drag Sub: Terkunci" or "🔓 Drag Sub: Bebas"
    subLockBtn.BackgroundColor3 = subLocked and Color3.fromRGB(165, 85, 45) or Color3.fromRGB(36, 42, 52)
    syncMainConfig()
end)

subResetBtn.MouseButton1Click:Connect(function()
    subOffsetX, subOffsetY, subTextSize = 0, 0, 20
    subCinemaBg, subColorIndex = false, 1
    subBgBtn.Text = "🎬 Kotak Cinema: OFF"
    subBgBtn.BackgroundColor3 = Color3.fromRGB(36, 42, 52)
    subColorBtn.Text = "🎨 Warna: Putih"
    subColorBtn.TextColor3 = Color3.fromRGB(245, 245, 245)
    for _, fn in ipairs(subUiUpdaters) do fn() end
    syncMainConfig()
    showToast("Posisi & gaya Subtitle direset!")
end)

subToggleBtn.MouseButton1Click:Connect(function()
    isSubtitleEnabled = not isSubtitleEnabled
    subtitleFrame.Visible = isSubtitleEnabled
    subToggleBtn.BackgroundColor3 = isSubtitleEnabled and Color3.fromRGB(35, 155, 95) or Color3.fromRGB(36, 42, 52)
    syncMainConfig()
    showToast("Subtitle Layar " .. (isSubtitleEnabled and "ON" or "OFF"))
end)

local function setMinimizeIsland(state)
    isMinimized = state
    if isMinimized then
        topBar.Visible = false
        body.Visible = false
        toastBanner.Visible = false
        islandBar.Visible = true
        mainCorner.CornerRadius = UDim.new(1, 0)
        TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Size = ISLAND_SIZE
        }):Play()
    else
        islandBar.Visible = false
        topBar.Visible = true
        body.Visible = true
        toastBanner.Visible = true
        mainCorner.CornerRadius = UDim.new(0, 16)
        TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Size = FULL_SIZE
        }):Play()
    end
end

minBtn.MouseButton1Click:Connect(function() setMinimizeIsland(true) end)
islandExpandBtn.MouseButton1Click:Connect(function() setMinimizeIsland(false) end)

local function enterPillMode()
    main.Visible = false
    orbitPanel.Visible = false
    orbitCfgBtn.BackgroundColor3 = Color3.fromRGB(52, 44, 72)
    floatBtn.Visible = true
end

pillModeBtn.MouseButton1Click:Connect(enterPillMode)
islandPillBtn.MouseButton1Click:Connect(enterPillMode)

floatBtn.MouseButton1Click:Connect(function()
    floatBtn.Visible = false
    main.Visible = true
end)

muteBtn.MouseButton1Click:Connect(function()
    isMutedLocally = not isMutedLocally
    muteBtn.Text = isMutedLocally and "🔇" or "🔊"
    muteBtn.BackgroundColor3 = isMutedLocally and Color3.fromRGB(135, 55, 55) or Color3.fromRGB(36, 42, 52)
    if activeSound then
        if isMutedLocally then
            originalVolume = activeSound.Volume > 0 and activeSound.Volume or originalVolume
            activeSound.Volume = 0
        else
            activeSound.Volume = originalVolume
        end
    end
end)

closeBtn.MouseButton1Click:Connect(function()
    if cleanupKoplingtify then
        cleanupKoplingtify()
    else
        overlayStop()
        if isMutedLocally and activeSound then activeSound.Volume = originalVolume end
        if WorldController and WorldController.Cleanup then
            WorldController.Cleanup()
        end
        gui:Destroy()
    end
end)

-- ======================== MESIN TRANSLATE ALAMI (NATURAL LYRIC POLISHER) ========================
local function preserveCase(origWord, newWord)
    if origWord:sub(1, 1) == origWord:sub(1, 1):upper() then
        return newWord:sub(1, 1):upper() .. newWord:sub(2)
    end
    return newWord
end

local function humanizeIndonesianLyric(str)
    if not str or str == "" then return "" end
    local res = " " .. str .. " "

    -- 1. Ubah frasa baku Google Translate menjadi bahasa lirik lagu yang mengalir alami
    local phraseRules = {
        {"[Ss]aya mencintaimu", "Aku cinta kamu"},
        {"[Aa]ku mencintaimu", "Aku cinta kamu"},
        {"[Ss]aya menyayangimu", "Aku sayang kamu"},
        {"[Aa]ku menyayangimu", "Aku sayang kamu"},
        {"[Ss]aya merindukanmu", "Aku kangen kamu"},
        {"[Aa]ku merindukanmu", "Aku rindu kamu"},
        {"[Aa]pakah kamu", "Apa kamu"},
        {"[Aa]pakah kau", "Apa kau"},
        {"[Aa]pakah Anda", "Apa kamu"},
        {"[Kk]amu adalah", "Kaulah"},
        {"[Ee]ngkau adalah", "Kaulah"},
        {"[Ss]aya adalah", "Akulah"},
        {"[Tt]idak bisa", "Tak bisa"},
        {"[Tt]idak dapat", "Tak bisa"},
        {"[Tt]idak pernah", "Tak pernah"},
        {"[Tt]idak tahu", "Tak tahu"},
        {"[Tt]idak mau", "Tak mau"},
        {"[Tt]idak ingin", "Tak ingin"},
        {"[Tt]idak akan", "Takkan"},
        {"[Tt]idak ada", "Tiada"},
        {"[Tt]idak peduli", "Tak peduli"},
        {"[Tt]idak apa%-apa", "Tak apa"},
        {"[Ss]angat banyak", "Begitu banyak"},
        {"[Ss]angat jauh", "Begitu jauh"},
        {"[Ss]angat dalam", "Begitu dalam"},
        {"[Ss]angat sakit", "Begitu sakit"},
        {"[Bb]eri tahu aku", "Katakan padaku"},
        {"[Mm]emberi tahu", "Mengatakan"},
        {"[Bb]erada di sini", "Ada di sini"},
        {"[Bb]erada di sana", "Ada di sana"},
        {"[Dd]i dalam hatiku", "Di hatiku"},
        {"[Dd]i dalam pikiran", "Di pikiran"},
        {"[Ss]epanjang waktu", "Setiap waktu"},
        {"[Ss]etiap hari", "Tiap hari"},
        {"[Ss]etiap malam", "Tiap malam"},
        {"[Ss]ekali lagi", "Lagi"},
        {"[Bb]ersama denganmu", "Bersamamu"},
        {"[Uu]ntuk selamanya", "Selamanya"},
        {"[Kk]e mana pun", "Ke mana saja"},
        {"[Aa]pa pun yang", "Apa pun yang"}
    }

    for _, rule in ipairs(phraseRules) do
        res = res:gsub(rule[1], function(match)
            return preserveCase(match, rule[2])
        end)
    end

    -- 2. Ganti kata ganti formal (Saya / Anda / Engkau / Milikku) menjadi lebih santai & puitis
    local wordRules = {
        ["saya"]    = "aku",
        ["anda"]    = "kamu",
        ["engkau"]  = "kau",
        ["milikku"] = "punyaku",
        ["milikmu"] = "punyamu",
        ["mengapa"] = "kenapa",
        ["bagaimana"] = "gimana",
        ["seperti"] = "bagaikan",
        ["namun"]   = "tapi",
        ["tetapi"]  = "tapi",
        ["sungguh"] = "benar-benar",
        ["terlalu"] = "terlampau",
        ["hanya"]   = "cuma"
    }

    res = res:gsub("([%a]+)", function(w)
        local lw = w:lower()
        if wordRules[lw] then
            return preserveCase(w, wordRules[lw])
        end
        return w
    end)

    -- 3. Bersihkan spasi berlebih dan hapus tanda titik/koma kaku di ujung kalimat lirik
    res = res:gsub("^%s+", ""):gsub("%s+$", "")
    res = res:gsub("[.,]+$", "")
    res = res:gsub("%s+([!?])", "%1")
    res = res:gsub("%s+", " ")

    return res
end

local function normalizeRomanizedASCII(str)
    if not str or str == "" then return "" end
    local diacritics = {
        ["ā"]="a", ["á"]="a", ["ǎ"]="a", ["à"]="a",
        ["ē"]="e", ["é"]="e", ["ě"]="e", ["è"]="e",
        ["ī"]="i", ["í"]="i", ["ǐ"]="i", ["ì"]="i",
        ["ō"]="o", ["ó"]="o", ["ǒ"]="o", ["ò"]="o",
        ["ū"]="u", ["ú"]="u", ["ǔ"]="u", ["ù"]="u",
        ["ǖ"]="u", ["ǘ"]="u", ["ǚ"]="u", ["ǜ"]="u", ["ü"]="u",
        ["Ā"]="A", ["Á"]="A", ["Ǎ"]="A", ["À"]="A",
        ["Ē"]="E", ["É"]="E", ["Ě"]="E", ["È"]="E",
        ["Ī"]="I", ["Í"]="I", ["Ǐ"]="I", ["Ì"]="I",
        ["Ō"]="O", ["Ó"]="O", ["Ǒ"]="O", ["Ò"]="O",
        ["Ū"]="U", ["Ú"]="U", ["Ǔ"]="U", ["Ù"]="U"
    }
    for k, v in pairs(diacritics) do str = str:gsub(k, v) end
    return str
end

local function hasNonLatinScript(str)
    if not str then return false end
    for i = 1, #str do
        if string.byte(str, i) > 127 then
            return true
        end
    end
    return false
end

local function fetchTranslateAndRoman(text)
    if not text or text == "" or text == "♪" then return "", "" end
    local cleanInput = text:gsub("^%s+", ""):gsub("%s+$", "")
    local key = string.lower(cleanInput)
    if transCache[key] and (transCache[key].Trans ~= "" or transCache[key].Done) then
        return transCache[key].Trans, transCache[key].Rom
    end

    local encoded = HttpService:UrlEncode(cleanInput)
    local urls = {
        "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=id&dt=t&dt=rm&q=" .. encoded,
        "https://clients5.google.com/translate_a/single?client=dict-chrome-ex&sl=auto&tl=id&dt=t&dt=rm&q=" .. encoded
    }

    for _, url in ipairs(urls) do
        local body = httpGet(url)
        if body then
            local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
            if ok and type(data) == "table" then
                local srcLang = type(data[3]) == "string" and data[3] or ""
                local transParts, romParts = {}, {}

                if type(data[1]) == "table" then
                    for _, seg in ipairs(data[1]) do
                        if type(seg) == "table" then
                            if type(seg[1]) == "string" then
                                table.insert(transParts, seg[1])
                            end
                            if type(seg[4]) == "string" and seg[4] ~= "" then
                                table.insert(romParts, seg[4])
                            elseif type(seg[3]) == "string" and seg[3] ~= "" then
                                table.insert(romParts, seg[3])
                            end
                        end
                    end
                end

                local rawTranslated = table.concat(transParts, ""):gsub("^%s+", ""):gsub("%s+$", "")
                local romanized = normalizeRomanizedASCII(table.concat(romParts, " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", ""))

                local translated = ""
                if srcLang == "id" and string.lower(rawTranslated) == key then
                    translated = ""
                else
                    translated = humanizeIndonesianLyric(rawTranslated)
                end

                if not hasNonLatinScript(cleanInput) and string.lower(romanized) == key then
                    romanized = ""
                end

                transCache[key] = {Trans = translated, Rom = romanized, Done = true}
                return translated, romanized
            end
        end
    end

    return "", ""
end

local refreshCurrentLyricDisplay

local function prefetchTranslations(lyricList, myToken)
    task.spawn(function()
        local batchSize = 10
        local i = 1
        while i <= #lyricList and transToken == myToken do
            if not translateEnabled and not romanizeEnabled then
                task.wait(0.4)
            else
                local batchIndices = {}
                local batchTexts = {}

                while #batchIndices < batchSize and i <= #lyricList do
                    local lineObj = lyricList[i]
                    local rawTxt = lineObj and lineObj.Text and lineObj.Text:gsub("^%s+", ""):gsub("%s+$", "") or ""
                    if rawTxt ~= "" and rawTxt ~= "♪" then
                        local key = string.lower(rawTxt)
                        if transCache[key] and transCache[key].Done then
                            lineObj.Trans = transCache[key].Trans
                            lineObj.Rom = transCache[key].Rom
                        elseif hasNonLatinScript(rawTxt) then
                            local tr, rm = fetchTranslateAndRoman(rawTxt)
                            if transToken ~= myToken then return end
                            lineObj.Trans = tr
                            lineObj.Rom = rm
                            if currentIndex == i and refreshCurrentLyricDisplay then
                                refreshCurrentLyricDisplay(false)
                            end
                            task.wait(0.08)
                        else
                            table.insert(batchIndices, i)
                            table.insert(batchTexts, rawTxt)
                        end
                    end
                    i += 1
                end

                if #batchTexts > 0 and transToken == myToken then
                    local joined = table.concat(batchTexts, "\n")
                    local url = "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=id&dt=t&q=" .. HttpService:UrlEncode(joined)
                    local body = httpGet(url)
                    local batchSuccess = false

                    if body then
                        local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
                        if ok and type(data) == "table" and type(data[1]) == "table" then
                            local fullTrans = {}
                            for _, seg in ipairs(data[1]) do
                                if type(seg) == "table" and type(seg[1]) == "string" then
                                    table.insert(fullTrans, seg[1])
                                end
                            end
                            local splitLines = string.split(table.concat(fullTrans, ""), "\n")
                            if #splitLines == #batchIndices then
                                batchSuccess = true
                                local srcLang = type(data[3]) == "string" and data[3] or ""
                                for idx, lyricIdx in ipairs(batchIndices) do
                                    local origTxt = batchTexts[idx]
                                    local rawTrLine = (splitLines[idx] or ""):gsub("^%s+", ""):gsub("%s+$", "")
                                    local trLine = ""
                                    if srcLang == "id" and string.lower(rawTrLine) == string.lower(origTxt) then
                                        trLine = ""
                                    else
                                        trLine = humanizeIndonesianLyric(rawTrLine)
                                    end
                                    lyricList[lyricIdx].Trans = trLine
                                    lyricList[lyricIdx].Rom = ""
                                    transCache[string.lower(origTxt)] = {Trans = trLine, Rom = "", Done = true}
                                    if currentIndex == lyricIdx and refreshCurrentLyricDisplay then
                                        refreshCurrentLyricDisplay(false)
                                    end
                                end
                            end
                        end
                    end

                    if not batchSuccess then
                        for _, lyricIdx in ipairs(batchIndices) do
                            if transToken ~= myToken then return end
                            local origTxt = lyricList[lyricIdx].Text
                            local tr, rm = fetchTranslateAndRoman(origTxt)
                            lyricList[lyricIdx].Trans = tr
                            lyricList[lyricIdx].Rom = rm
                            if currentIndex == lyricIdx and refreshCurrentLyricDisplay then
                                refreshCurrentLyricDisplay(false)
                            end
                            task.wait(0.08)
                        end
                    end
                    task.wait(0.12)
                else
                    task.wait(0.03)
                end
            end
        end
    end)
end

local function cleanSongName(name)
    if not name then return "" end
    local clean = name:gsub("%[.-%]", ""):gsub("%(.-%)", ""):gsub("%{.-%}", "")
    local tags = {
        "audio", "full song", "sped up", "slowed", "bass boosted",
        "nightcore", "tiktok", "remix", "clean", "explicit",
        "short", "cut", "mv", "music video", "official", "lyrics", "lyric"
    }
    for _, tag in ipairs(tags) do
        clean = clean:gsub(tag, ""):gsub(tag:upper(), ""):gsub(tag:sub(1,1):upper() .. tag:sub(2), "")
    end
    clean = clean:gsub("[^%w%s%-]", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
    return (clean == "" or #clean < 2) and name or clean
end

local function getAggressiveName(name)
    if not name then return "" end
    local n = name:lower()
    local splitStr = string.split(n, "-")[1]
    if not splitStr then return "" end
    n = string.split(splitStr, "|")[1]
    n = string.split(n, "(")[1]
    n = string.split(n, "[")[1]
    return n:match("^%s*(.-)%s*$") or ""
end

local function parseLRC(raw)
    local parsed = {}
    for line in tostring(raw or ""):gmatch("[^\r\n]+") do
        local stamps = {}
        for stamp in line:gmatch("%[(%d+:%d+%.?%d*)%]") do
            local mm, ss = stamp:match("^(%d+):(%d+%.?%d*)$")
            if mm and ss then
                table.insert(stamps, tonumber(mm) * 60 + tonumber(ss))
            end
        end
        local text = line:gsub("%[%d+:%d+%.?%d*%]", ""):gsub("^%s+", ""):gsub("%s+$", "")
        for _, t in ipairs(stamps) do
            table.insert(parsed, {Time = t, Text = text, Trans = nil, Rom = nil})
        end
    end
    table.sort(parsed, function(a, b) return a.Time < b.Time end)
    return parsed
end

local function searchLyrics(query)
    query = tostring(query or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if query == "" then return {} end
    local key = string.lower(query)
    if cache[key] then return cache[key] end

    local url = "https://lrclib.net/api/search?q=" .. HttpService:UrlEncode(query)
    local body = httpGet(url)
    if not body then return {} end

    local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok or type(data) ~= "table" then return {} end

    local results = {}
    for _, item in ipairs(data) do
        local raw = item.syncedLyrics
        if type(raw) == "string" and raw ~= "" then
            local parsed = parseLRC(raw)
            if #parsed > 0 then
                local origDuration = tonumber(item.duration) or 0
                if origDuration == 0 and #parsed > 0 then
                    origDuration = parsed[#parsed].Time + 10
                end
                table.insert(results, {
                    Title = item.trackName or "Judul tidak diketahui",
                    Artist = item.artistName or "Artis tidak diketahui",
                    Album = item.albumName or "",
                    Duration = origDuration,
                    Lyrics = parsed
                })
            end
        end
        if #results >= 8 then break end
    end
    if #results > 0 then cache[key] = results end
    return results
end

-- ======================== PENGIRIMAN CHAT & DETEKTOR SENSOR OTOMATIS ========================
local function sendChat(rawMessage)
    if not rawMessage or rawMessage == "" then return end
    local safeMsg = sanitizeLyricText(rawMessage)
    lastRawSentText = rawMessage
    lastSanitizedSentText = safeMsg

    local sent = false
    pcall(function()
        if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
            local channels = TextChatService:FindFirstChild("TextChannels")
            local channel = channels and (channels:FindFirstChild("RBXGeneral") or channels:FindFirstChildWhichIsA("TextChannel"))
            if channel then
                channel:SendAsync(safeMsg)
                sent = true
            end
        end
    end)
    if not sent then
        pcall(function()
            local folder = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
            local remote = folder and folder:FindFirstChild("SayMessageRequest")
            if remote then remote:FireServer(safeMsg, "All") end
        end)
    end
end

pcall(function()
    msgConn = TextChatService.MessageReceived:Connect(function(chatMessage)
        if not isAlive or not gui.Parent then return end
        local source = chatMessage.TextSource
        if source and source.UserId == player.UserId then
            local finalText = tostring(chatMessage.Text or "")
            if finalText:find("#", 1, true) and not lastRawSentText:find("#", 1, true) then
                if FilterOk and type(FilterModule) == "table" and FilterModule.RecordCensoredMessage then
                    local songName = activeItem and (activeItem.Title .. " - " .. activeItem.Artist) or "Unknown"
                    local learnedNew = FilterModule.RecordCensoredMessage(lastRawSentText, lastSanitizedSentText, finalText, songName)
                    updateFilterButtonLabel()
                    if learnedNew > 0 then
                        showToast(string.format("📝 %d kata tersensor disimpan ke Log!", learnedNew), Color3.fromRGB(215, 130, 35))
                    else
                        showToast("📝 Kalimat tersensor dicatat ke Log!", Color3.fromRGB(215, 130, 35))
                    end
                end
            end
        end
    end)
end)

local function normalizeSoundKey(soundId)
    local s = tostring(soundId or "")
    local digits = s:match("%d+")
    return digits or s
end

local function findSound()
    local best, bestScore = nil, -1
    local roots = { workspace }
    local okSs, ss = pcall(function() return game:GetService("SoundService") end)
    if okSs and ss then table.insert(roots, ss) end
    if player then table.insert(roots, player) end
    for _, root in ipairs(roots) do
        local ok, descendants = pcall(function()
            return root:GetDescendants()
        end)
        if ok and descendants then
            for _, obj in ipairs(descendants) do
                if obj:IsA("Sound") then
                    local okObj, isValid, vol, len = pcall(function()
                        local isPlaying = obj.IsPlaying or obj.Playing
                        if not isPlaying or obj.SoundId == "" then
                            return false, 0, 0
                        end
                        local v = (obj == activeSound and isMutedLocally) and originalVolume or obj.Volume
                        if v <= 0 and not (isMutedLocally and obj == activeSound) then
                            return false, 0, 0
                        end
                        local l = tonumber(obj.TimeLength) or 0
                        if l > 0 and l <= 15 then
                            return false, 0, 0
                        end
                        return true, tonumber(v) or 0, l
                    end)
                    if okObj and isValid then
                        -- Prioritaskan Sound yang sudah termuat sebagai lagu (> 15s) agar SFX pendek tidak membajak scan
                        local score = (len > 15 and 100 or 0) + vol
                        if score > bestScore then
                            best, bestScore = obj, score
                        end
                    end
                end
            end
        end
    end
    return best
end

local function updateSyncText()
    local modeTag = isAutoRatioActive and " (Auto)" or ""
    syncInfo.Text = string.format("Kecepatan: %.2fx%s   •   Offset: %+.2fs", lyricSpeed, modeTag, syncOffset)
    speedBtn.Text = string.format("%.2fx", lyricSpeed)
    speedBtn.TextColor3 = isAutoRatioActive and Color3.fromRGB(40, 235, 140) or Color3.fromRGB(245, 245, 245)
end

local function applyDurationAutoSync()
    if manualSpeedOverride or not activeItem then return false end
    local origDur = tonumber(activeItem.Duration) or 0
    local rbxDur = (activeSound and activeSound.TimeLength) or 0

    if origDur > 0 and rbxDur > 5 then
        local autoRatio = origDur / rbxDur
        if autoRatio > 1.05 or autoRatio < 0.95 then
            lyricSpeed = math.floor(autoRatio * 100 + 0.5) / 100
            isAutoRatioActive = true
        else
            lyricSpeed = 1.00
            isAutoRatioActive = false
        end
        autoSpeedSynced = true
        updateSyncText()
        return true
    end
    return false
end

makeHoldable(slowerBtn, function()
    manualSpeedOverride = true
    isAutoRatioActive = false
    lyricSpeed = math.max(0.10, math.floor((lyricSpeed - 0.05) * 100 + 0.5) / 100)
    updateSyncText()
end)

makeHoldable(fasterBtn, function()
    manualSpeedOverride = true
    isAutoRatioActive = false
    lyricSpeed = math.floor((lyricSpeed + 0.05) * 100 + 0.5) / 100
    updateSyncText()
end)

speedBtn.MouseButton1Click:Connect(function()
    manualSpeedOverride = true
    isAutoRatioActive = false
    lyricSpeed = 1.00
    updateSyncText()
end)

makeHoldable(offsetBackBtn, function()
    syncOffset = math.floor((syncOffset - 0.25) * 100 + 0.5) / 100
    updateSyncText()
end)

makeHoldable(offsetForwardBtn, function()
    syncOffset = math.floor((syncOffset + 0.25) * 100 + 0.5) / 100
    updateSyncText()
end)

resetSyncBtn.MouseButton1Click:Connect(function()
    manualSpeedOverride, autoSpeedSynced, isAutoRatioActive = false, false, false
    lyricSpeed, syncOffset = 1.00, 0.00
    if not applyDurationAutoSync() then updateSyncText() end
    showToast("Sinkronisasi direset ke Auto-Sync!")
end)
updateSyncText()

local function buildRawChatLine(origTxt, indoTxt, romTxt)
    local baseTxt = (romanizeEnabled and romTxt and romTxt ~= "") and romTxt or (origTxt or "")
    local cleanIndo = indoTxt or ""
    if chatLangMode == 2 and cleanIndo ~= "" then
        return cleanIndo
    elseif chatLangMode == 3 and cleanIndo ~= "" then
        return baseTxt .. " (" .. cleanIndo .. ")"
    end
    return baseTxt
end

local function updateDisplayedLyric(prevTxt, currTxt, nextTxt, indoTxt, romTxt, animatePop)
    local sPrev = prevTxt or ""
    local sCurr = currTxt or ""
    local sNext = nextTxt or ""
    local sRom  = (romanizeEnabled and romTxt and romTxt ~= "") and romTxt or ""
    local sIndo = (translateEnabled and indoTxt and indoTxt ~= "") and indoTxt or ""

    prevLine.Text = sPrev
    currentLine.Text = sCurr
    romLine.Text = sRom ~= "" and ("🔤 " .. sRom) or ""
    transLine.Text = sIndo ~= "" and ("🌍 " .. sIndo) or ""
    nextLine.Text = sNext

    islandLyric.Text = sRom ~= "" and sRom or sCurr
    islandTrans.Text = sIndo

    subMainText.Text = sRom ~= "" and (sCurr .. "  [" .. sRom .. "]") or sCurr
    subTransText.Text = sIndo
    subNextText.Text = sNext

    if animatePop then
        currentLine.Position = UDim2.new(0, 10, 0, 29)
        currentLine.TextTransparency = 0.35
        TweenService:Create(currentLine, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Position = UDim2.new(0, 10, 0, 23),
            TextTransparency = 0
        }):Play()

        if sIndo ~= "" then
            transLine.Position = UDim2.new(0, 10, 0, 98)
            transLine.TextTransparency = 0.45
            TweenService:Create(transLine, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                Position = UDim2.new(0, 10, 0, 92),
                TextTransparency = 0
            }):Play()
        end
    end
end

refreshCurrentLyricDisplay = function(animatePop)
    if currentIndex > 0 and lyrics[currentIndex] then
        local p = 1
        while lyrics[currentIndex - p] and lyrics[currentIndex - p].Text == "" do p += 1 end
        local n = 1
        while lyrics[currentIndex + n] and lyrics[currentIndex + n].Text == "" do n += 1 end
        local itemCurr = lyrics[currentIndex]
        updateDisplayedLyric(
            lyrics[currentIndex - p] and lyrics[currentIndex - p].Text or "",
            itemCurr.Text ~= "" and itemCurr.Text or "♪",
            lyrics[currentIndex + n] and lyrics[currentIndex + n].Text or "",
            itemCurr.Trans or "",
            itemCurr.Rom or "",
            animatePop
        )
    end
end

lyricCard.MouseButton1Click:Connect(function()
    if currentIndex > 0 and lyrics[currentIndex] then
        local itemCurr = lyrics[currentIndex]
        if itemCurr.Text ~= "" then
            sendChat(buildRawChatLine(itemCurr.Text, itemCurr.Trans, itemCurr.Rom))
            cardStroke.Color = Color3.fromRGB(40, 235, 140)
            task.delay(0.25, function()
                if cardStroke then cardStroke.Color = Color3.fromRGB(42, 50, 64) end
            end)
        end
    end
end)

chatBtn.MouseButton1Click:Connect(function()
    autoChat = not autoChat
    lastSentLine = ""
    chatBtn.Text = "💬 Auto-Chat: " .. (autoChat and "ON" or "OFF")
    chatBtn.BackgroundColor3 = autoChat and Color3.fromRGB(35, 155, 95) or Color3.fromRGB(36, 41, 50)
    showToast("Auto-Chat " .. (autoChat and "Diaktifkan" or "Dimatikan"))
end)

chatModeBtn.MouseButton1Click:Connect(function()
    chatLangMode = (chatLangMode % 3) + 1
    chatModeBtn.Text = "🗣️ Chat: " .. chatLangNames[chatLangMode]
    syncMainConfig()
    showToast("Mode Bahasa Chat: " .. chatLangNames[chatLangMode])
end)

transToggleBtn.MouseButton1Click:Connect(function()
    translateEnabled = not translateEnabled
    transToggleBtn.Text = "🌍 Indo: " .. (translateEnabled and "ON" or "OFF")
    transToggleBtn.BackgroundColor3 = translateEnabled and Color3.fromRGB(30, 145, 90) or Color3.fromRGB(36, 41, 50)
    applySubtitleStyle()
    syncMainConfig()
    if translateEnabled and #lyrics > 0 then
        transToken += 1
        prefetchTranslations(lyrics, transToken)
    end
    refreshCurrentLyricDisplay(false)
end)

romToggleBtn.MouseButton1Click:Connect(function()
    romanizeEnabled = not romanizeEnabled
    romToggleBtn.Text = "🔤 Latin: " .. (romanizeEnabled and "ON" or "OFF")
    romToggleBtn.BackgroundColor3 = romanizeEnabled and Color3.fromRGB(185, 135, 35) or Color3.fromRGB(36, 41, 50)
    syncMainConfig()
    if romanizeEnabled and #lyrics > 0 then
        transToken += 1
        prefetchTranslations(lyrics, transToken)
    end
    refreshCurrentLyricDisplay(false)
end)

filterBtn.MouseButton1Click:Connect(function()
    safeFilterEnabled = not safeFilterEnabled
    updateFilterButtonLabel()
    syncMainConfig()
    refreshCurrentLyricDisplay(false)
end)

filterBtn.MouseButton2Click:Connect(function()
    if FilterOk and type(FilterModule) == "table" and FilterModule.ExportLearnedWordsList then
        local exported = FilterModule.ExportLearnedWordsList()
        local wCount, hCount = FilterModule.GetLearnedStats()
        if exported ~= "" and type(setclipboard) == "function" then
            setclipboard(exported)
            showToast(string.format("📋 %d kata tersensor disalin ke Clipboard!", wCount))
        else
            showToast(string.format("Log Sensor: %d kata, %d riwayat (Koplingtify_CensoredLog.json)", wCount, hCount))
        end
    end
end)

local resultButtons = {}

local function clearResults()
    for _, child in ipairs(resultsFrame:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    resultButtons = {}
end

local function activateResult(item, selectedBtn)
    activeItem = item
    lyrics = item.Lyrics or {}
    currentIndex = 0
    lastSentLine = ""
    autoSpeedSynced, isAutoRatioActive = false, false

    cardPacingFill.Size = UDim2.new(0, 0, 1, 0)
    subPacingFill.Size = UDim2.new(0, 0, 1, 0)

    for _, btn in ipairs(resultButtons) do
        btn.BackgroundColor3 = (btn == selectedBtn) and Color3.fromRGB(35, 145, 85) or Color3.fromRGB(32, 37, 46)
    end

    if not manualSpeedOverride then
        lyricSpeed = 1.00
        applyDurationAutoSync()
    end
    updateSyncText()

    status.Text = item.Title .. " — " .. item.Artist
    updateDisplayedLyric("", #lyrics > 0 and "♪ Lirik siap, menunggu sinkronisasi..." or "Lirik kosong.", "", "", "", false)
    showToast("Lirik dimuat: " .. item.Title)

    transToken += 1
    if (translateEnabled or romanizeEnabled) and #lyrics > 0 then
        prefetchTranslations(lyrics, transToken)
    end
    pushOverlaySnapshot(true)
end

local function showResults(items)
    clearResults()
    if #items == 0 then
        status.Text = "Lirik tersinkronisasi tidak ditemukan."
        updateDisplayedLyric("", "Lirik tidak tersedia.", "", "", "", false)
        return
    end
    for i, item in ipairs(items) do
        local durText = item.Duration > 0 and string.format(" (%d:%02d)", math.floor(item.Duration / 60), math.floor(item.Duration % 60)) or ""
        local b = makeButton(resultsFrame, "  " .. item.Title .. " — " .. item.Artist .. durText, UDim2.new(), UDim2.new(1, -6, 0, 28), Color3.fromRGB(32, 37, 46))
        b.LayoutOrder = i
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.TextTruncate = Enum.TextTruncate.AtEnd
        table.insert(resultButtons, b)
        b.MouseButton1Click:Connect(function() activateResult(item, b) end)
    end
    task.defer(function()
        resultsFrame.CanvasSize = UDim2.new(0, 0, 0, resultLayout.AbsoluteContentSize.Y + 6)
    end)
    activateResult(items[1], resultButtons[1])
end

local searchId = 0
local function doSearch(query, fallbackQueries)
    searchId += 1
    local thisSearch = searchId
    status.Text = "Mencari lirik..."
    clearResults()

    task.spawn(function()
        local queriesToTry = {}
        if query and query ~= "" then table.insert(queriesToTry, query) end
        if type(fallbackQueries) == "table" then
            for _, q in ipairs(fallbackQueries) do
                if q and q ~= "" and q ~= query then table.insert(queriesToTry, q) end
            end
        end

        local finalResults = {}
        local matchedQuery = query or ""

        for _, q in ipairs(queriesToTry) do
            if thisSearch ~= searchId then return end
            local res = searchLyrics(q)
            if #res > 0 then
                finalResults = res
                matchedQuery = q
                break
            end
        end

        if thisSearch ~= searchId then return end
        if matchedQuery ~= "" then searchBox.Text = matchedQuery end
        showResults(finalResults)
    end)
end

clearSearchBtn.MouseButton1Click:Connect(function()
    searchBox.Text = ""
    searchBox:CaptureFocus()
end)

searchBtn.MouseButton1Click:Connect(function()
    doSearch(searchBox.Text, {cleanSongName(searchBox.Text)})
end)
searchBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then doSearch(searchBox.Text, {cleanSongName(searchBox.Text)}) end
end)

local function getInGameMusicGuiTitle()
    local guiTitle, guiArtist = "", ""
    pcall(function()
        local pGui = player:FindFirstChild("PlayerGui")
        if pGui and pGui:FindFirstChild("MusicGUI") then
            local mName = pGui.MusicGUI:FindFirstChild("MusicName")
            if mName and mName:IsA("TextLabel") then
                guiTitle = tostring(mName.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
                local sArtist = mName:FindFirstChild("ArtistName")
                if sArtist and sArtist:IsA("TextLabel") then
                    guiArtist = tostring(sArtist.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
                end
            end
        end
    end)
    local tLow = guiTitle:lower()
    local aLow = guiArtist:lower()
    if tLow == "label" or tLow == "text" or tLow == "song_name" or tLow == "loading..." then guiTitle = "" end
    if aLow == "label" or aLow == "text" or aLow == "artistname" or aLow == "artist_name" then guiArtist = "" end
    return guiTitle, guiArtist
end

local ScanState = {
    productInfoCache = {},
    activeSoundKey = "",
    lastGuiSig = "",
    lastSoundName = "",
    lastScanFailed = false,
    lastRetryAt = 0,
    soundIdChangedConn = nil,
    scanWakeFlag = false,
    lastWarnAt = 0,
}

local function disconnectSoundWatcher()
    if ScanState.soundIdChangedConn then
        pcall(function() ScanState.soundIdChangedConn:Disconnect() end)
        ScanState.soundIdChangedConn = nil
    end
end

local function attachSoundWatcher(sound)
    disconnectSoundWatcher()
    if not sound then return end
    pcall(function()
        ScanState.soundIdChangedConn = sound:GetPropertyChangedSignal("SoundId"):Connect(function()
            ScanState.scanWakeFlag = true
        end)
    end)
end

local function getCachedAssetName(assetId)
    if not assetId then return "" end
    local cached = ScanState.productInfoCache[assetId]
    if cached ~= nil then return cached end
    local info = safeCall(function()
        return MarketplaceService:GetProductInfo(assetId, Enum.InfoType.Asset)
    end)
    local name = (info and info.Name) and tostring(info.Name) or ""
    if name ~= "" then
        ScanState.productInfoCache[assetId] = name
    end
    return name
end

local function triggerSongScan(sound, currentId, currentKey, guiTitleNow, guiArtistNow, isGuiUpdate)
    activeSound = sound
    activeSoundId = currentId
    ScanState.activeSoundKey = currentKey
    ScanState.lastGuiSig = guiTitleNow .. "\1" .. guiArtistNow
    ScanState.lastSoundName = tostring(sound.Name or "")
    ScanState.lastScanFailed = false
    overlayLastKey = ""

    attachSoundWatcher(sound)

    if not isMutedLocally then
        local okVol, v = pcall(function() return sound.Volume end)
        if okVol and v and v > 0 then
            originalVolume = v
        end
    end

    scanToken += 1
    local thisToken = scanToken

    activeItem = nil
    lyrics = {}
    currentIndex = 0
    lastSentLine = ""
    manualSpeedOverride, autoSpeedSynced, isAutoRatioActive = false, false, false
    lyricSpeed, syncOffset = 1.00, 0.00
    updateSyncText()

    progBarFill.Size = UDim2.new(0, 0, 1, 0)
    islandProgFill.Size = UDim2.new(0, 0, 1, 0)
    cardPacingFill.Size = UDim2.new(0, 0, 1, 0)
    subPacingFill.Size = UDim2.new(0, 0, 1, 0)
    timeCurrentLbl.Text = "00:00"
    timeTotalLbl.Text = "00:00"

    updateDisplayedLyric("", "Mendeteksi lagu...", "", "", "", false)
    status.Text = isGuiUpdate and "Lagu berubah, memuat ulang..." or "Membaca metadata audio..."

    task.spawn(function()
        pcall(function()
            task.wait(isGuiUpdate and 0.15 or 0.4)
            if scanToken ~= thisToken or not sound or not sound.Parent then return end

            local targetId = currentId
            local guiTitle, guiArtist = getInGameMusicGuiTitle()
            if scanToken ~= thisToken then return end
            ScanState.lastGuiSig = guiTitle .. "\1" .. guiArtist

            local rawName = (sound.Name ~= "Sound" and sound.Name ~= "Hawk909LocalAudio") and sound.Name or ""
            local assetId = tonumber(targetId and targetId:match("%d+"))
            if assetId then
                local assetName = getCachedAssetName(assetId)
                if scanToken ~= thisToken then return end
                if assetName ~= "" then
                    rawName = assetName
                end
            end

            local cleanedRaw = cleanSongName(rawName)
            local aggressiveRaw = getAggressiveName(rawName)

            local displayQuery = ""
            if guiTitle ~= "" and guiArtist ~= "" then
                displayQuery = guiTitle .. " " .. guiArtist
            elseif guiTitle ~= "" then
                displayQuery = guiTitle
            elseif cleanedRaw ~= "" then
                displayQuery = cleanedRaw
            else
                displayQuery = rawName
            end

            if displayQuery ~= "" then
                searchBox.Text = displayQuery
                doSearch(displayQuery, { guiTitle, cleanedRaw, aggressiveRaw, rawName })
            else
                ScanState.lastScanFailed = true
                ScanState.lastRetryAt = os.clock() + 2.5
                searchBox.Text = ""
                status.Text = "Audio ID: " .. tostring(assetId or "Custom") .. " (Cari manual)"
                updateDisplayedLyric("", "Judul lagu tidak terdeteksi.", "", "", "", false)
            end
        end)
    end)
end

task.spawn(function()
    while isAlive and gui.Parent do
        local okLoop, loopErr = pcall(function()
            local sound = findSound()
            local currentId = sound and tostring(sound.SoundId or "") or ""
            local currentKey = sound and normalizeSoundKey(currentId) or ""
            local guiTitle, guiArtist = getInGameMusicGuiTitle()
            local guiSig = guiTitle .. "\1" .. guiArtist

            if sound then
                local soundName = tostring(sound.Name or "")
                local isNewSound = (sound ~= activeSound)
                local isNewId = (currentKey ~= ScanState.activeSoundKey)
                -- Deteksi juga jika lagu berganti lewat MusicGUI atau nama Sound (meskipun Sound object & SoundId sama!)
                local isNewGui = (guiTitle ~= "" and guiSig ~= ScanState.lastGuiSig)
                local isNewName = (not isNewSound and soundName ~= "" and soundName ~= "Sound" and soundName ~= "Hawk909LocalAudio" and soundName ~= ScanState.lastSoundName)
                local shouldRetry = (ScanState.lastScanFailed and os.clock() >= ScanState.lastRetryAt)

                if isNewSound or isNewId or isNewGui or isNewName or shouldRetry then
                    triggerSongScan(sound, currentId, currentKey, guiTitle, guiArtist, isNewGui and not isNewSound and not isNewId)
                end
            elseif activeSound then
                -- Pastikan benar-benar berhenti (hindari kedip sesaat saat transisi lagu)
                disconnectSoundWatcher()
                overlayStop()
                scanToken += 1
                activeSound, activeSoundId = nil, nil
                ScanState.activeSoundKey = ""
                activeItem = nil
                lyrics = {}
                currentIndex = 0
                ScanState.lastGuiSig = ""
                ScanState.lastSoundName = ""
                ScanState.lastScanFailed = false
                status.Text = "Menunggu musik diputar..."
                progBarFill.Size = UDim2.new(0, 0, 1, 0)
                islandProgFill.Size = UDim2.new(0, 0, 1, 0)
                cardPacingFill.Size = UDim2.new(0, 0, 1, 0)
                subPacingFill.Size = UDim2.new(0, 0, 1, 0)
                timeCurrentLbl.Text = "00:00"
                timeTotalLbl.Text = "00:00"
            end
        end)

        -- Loop tidak akan pernah mati diam-diam walaupun terjadi error sementara di Roblox
        if not okLoop then
            if (os.clock() - ScanState.lastWarnAt) > 5 then
                ScanState.lastWarnAt = os.clock()
                warn("[Koplingtify Scan Error] " .. tostring(loopErr))
            end
            task.wait(0.5)
        elseif ScanState.scanWakeFlag then
            ScanState.scanWakeFlag = false
            task.wait(0.1)
        else
            task.wait(0.45)
        end
    end
    disconnectSoundWatcher()
end)

renderConn = RunService.RenderStepped:Connect(function(dt)
    if not isAlive or not gui.Parent then return end
    if isMinimized and activeSound and activeSound.IsPlaying then
        islandDisc.Rotation = (islandDisc.Rotation + dt * 90) % 360
    end
end)

heartbeatConn = RunService.Heartbeat:Connect(function()
    if not isAlive or not gui.Parent or not activeSound or not activeSound.IsPlaying then
        if activeSound and not activeSound.IsPlaying then
            overlayStop()
        end
        return
    end

    if isMutedLocally then activeSound.Volume = 0 end

    local curTime = activeSound.TimePosition or 0
    local totTime = activeSound.TimeLength or 0
    if totTime <= 0 and activeItem and activeItem.Duration > 0 then
        totTime = activeItem.Duration
    end

    timeCurrentLbl.Text = formatTime(curTime)
    timeTotalLbl.Text = formatTime(totTime)

    local progressRatio = totTime > 0 and math.clamp(curTime / totTime, 0, 1) or 0
    progBarFill.Size = UDim2.new(progressRatio, 0, 1, 0)
    islandProgFill.Size = UDim2.new(progressRatio, 0, 1, 0)

    if activeItem and not autoSpeedSynced and not manualSpeedOverride and activeSound.TimeLength > 5 then
        applyDurationAutoSync()
    end

    if #lyrics == 0 then return end

    local position = (curTime * lyricSpeed) + syncOffset
    local found = 0
    for i, line in ipairs(lyrics) do
        if position >= line.Time then
            found = i
        else
            break
        end
    end

    if found > 0 and lyrics[found] then
        local startT = lyrics[found].Time
        local nextT = (lyrics[found + 1] and lyrics[found + 1].Time) or math.max(startT + 4, totTime * lyricSpeed)
        local span = math.max(0.15, nextT - startT)
        local lineRatio = math.clamp((position - startT) / span, 0, 1)
        cardPacingFill.Size = UDim2.new(lineRatio, 0, 1, 0)
        subPacingFill.Size = UDim2.new(lineRatio, 0, 1, 0)
    else
        cardPacingFill.Size = UDim2.new(0, 0, 1, 0)
        subPacingFill.Size = UDim2.new(0, 0, 1, 0)
    end

    if found > 0 and found ~= currentIndex then
        currentIndex = found
        local line = lyrics[found]
        local text = line.Text

        local p = 1
        while lyrics[found - p] and lyrics[found - p].Text == "" do p += 1 end
        local n = 1
        while lyrics[found + n] and lyrics[found + n].Text == "" do n += 1 end

        local prevTxt = lyrics[found - p] and lyrics[found - p].Text or ""
        local currTxt = text ~= "" and text or "♪"
        local nextTxt = lyrics[found + n] and lyrics[found + n].Text or ""

        if (translateEnabled or romanizeEnabled) and (line.Trans == nil or line.Trans == "") and text ~= "" and text ~= "♪" then
            task.spawn(function()
                local tr, rm = fetchTranslateAndRoman(text)
                line.Trans = tr
                line.Rom = rm
                if currentIndex == found then
                    refreshCurrentLyricDisplay(false)
                    pushOverlaySnapshot(true)
                end
            end)
        end

        updateDisplayedLyric(prevTxt, currTxt, nextTxt, line.Trans or "", line.Rom or "", true)
        pushOverlaySnapshot(true)

        if autoChat and text ~= "" then
            local rawPayload = buildRawChatLine(text, line.Trans, line.Rom)
            if rawPayload ~= "" and rawPayload ~= lastSentLine then
                lastSentLine = rawPayload
                sendChat(rawPayload)
            end
        end
    else
        pushOverlaySnapshot(false)
    end
end)

cleanupKoplingtify = function()
    if not isAlive then return end
    isAlive = false
    scanToken += 1
    transToken += 1
    pcall(disconnectSoundWatcher)
    if msgConn then pcall(function() msgConn:Disconnect() end); msgConn = nil end
    if renderConn then pcall(function() renderConn:Disconnect() end); renderConn = nil end
    if heartbeatConn then pcall(function() heartbeatConn:Disconnect() end); heartbeatConn = nil end
    pcall(overlayStop)
    if isMutedLocally and activeSound then
        pcall(function() activeSound.Volume = originalVolume end)
    end
    if WorldController and WorldController.Cleanup then
        pcall(WorldController.Cleanup)
    end
    pcall(function()
        if gui and gui.Parent then gui:Destroy() end
    end)
    if _G.KoplingtifyCleanup == cleanupKoplingtify then
        _G.KoplingtifyCleanup = nil
    end
end
_G.KoplingtifyCleanup = cleanupKoplingtify

applySubtitleStyle()
showToast("Koplingtify Lite v2.5 (Natural Translate) siap!")
print("Koplingtify Lite v2.5 Modular loaded.")
