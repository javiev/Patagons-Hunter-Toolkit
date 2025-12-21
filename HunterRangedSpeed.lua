-- Hunter Ranged Speed Addon
-- Displays ranged weapon attack speed for hunters
-- Version: 0.2.0
-- Author: javiev/Patagón - Nightslayer

local addonName = "HunterRangedSpeed"
local frame = nil
local configFrame = nil
local buffIconsFrame = nil
local buffIcons = {}
local updateInterval = 0.5
local timeSinceLastUpdate = 0
local cachedSpeed = 0
local activeBuffs = {}

-- Default configuration values
local defaults = {
    bgColor = {r = 0, g = 0, b = 0, a = 0.7},
    textColor = {r = 1, g = 1, b = 1, a = 1},
    showLabel = true,
    locked = false,
    transparentBg = false,
    fontSize = 18,
    position = nil,
    debug = false,
    showBuffIcons = true,
    buffIconSize = 30,
    buffIconsLocked = false,
    buffIconsPosition = nil,
}

-- Localization strings
local L = {
    SPEED = "Speed",
    NO_RANGED = "No ranged weapon",
    LOADED = "loaded. Type /hrs for options.",
    HIDDEN = "Hidden",
    VISIBLE = "Visible",
    HUNTER_ONLY = "This addon only works for hunters.",
    CONFIG_TITLE = "Hunter Ranged Speed - Configuration",
    CONFIG_BG_COLOR = "Background Color",
    CONFIG_TEXT_COLOR = "Text Color",
    CONFIG_SHOW_LABEL = "Show 'Speed:' label",
    CONFIG_LOCK = "Lock position",
    CONFIG_TRANSPARENT = "Transparent background",
    CONFIG_FONT_SIZE = "Number Size",
    CONFIG_RESET = "Reset to Defaults",
    CONFIG_CLOSE = "Close",
    CONFIG_OPACITY = "Opacity",
    CONFIG_DEBUG = "Debug mode (shows addon messages)",
    CONFIG_SHOW_BUFF_ICONS = "Show buff icons",
    CONFIG_BUFF_ICON_SIZE = "Buff Icon Size",
    CONFIG_BUFF_ICONS_LOCK = "Lock buff icons position",
}

-- Debug utility function
-- @param message string The debug message to print
local function Debug(message)
    if HunterRangedSpeedDB and HunterRangedSpeedDB.debug then
        print(addonName .. " [DEBUG]: " .. tostring(message))
    end
end

-- Relevant haste/attack speed buffs to track (TBC Classic Anniversary)
-- Using spell IDs instead of names to avoid localization issues
local relevantBuffs = {
    -- Hunter abilities
    [3045] = "Rapid Fire",
    [6150] = "Quick Shots",

    -- Troll Racial
    [20554] = "Berserking",

    -- Shaman
    [2825] = "Bloodlust",
    [32182] = "Heroism",

    -- Drums
    [35476] = "Drums of Battle",
    [351355] = "Greater Drums of Battle",

    -- Trinket procs (haste)
    [33807] = "Abacus of Violent Odds",
    [34775] = "Dragonspine Trophy",

    -- Consumables
    [28507] = "Haste Potion",
}

-- Check active buffs and detect changes
-- @return boolean True if any relevant buff changed
local function CheckBuffs()
    local currentBuffs = {}
    local hasRelevantChange = false

    -- Scan all player buffs
    for i = 1, 40 do
        local name, _, _, _, _, _, _, _, _, spellId = UnitBuff("player", i)
        if not name then break end

        -- Check if spell ID is in our relevant buffs list
        if spellId and relevantBuffs[spellId] then
            currentBuffs[spellId] = true

            -- New buff detected
            if not activeBuffs[spellId] then
                Debug("Buff gained: " .. relevantBuffs[spellId] .. " (ID: " .. spellId .. ")")
                hasRelevantChange = true
            end
        end
    end

    -- Detect lost buffs
    for buffId, _ in pairs(activeBuffs) do
        if not currentBuffs[buffId] then
            Debug("Buff lost: " .. relevantBuffs[buffId] .. " (ID: " .. buffId .. ")")
            hasRelevantChange = true
        end
    end

    activeBuffs = currentBuffs
    return hasRelevantChange
end

-- Check if the current player is a hunter
-- @return boolean True if player is a hunter
local function IsPlayerHunter()
    local _, class = UnitClass("player")
    return class == "HUNTER"
end

-- Get the player's ranged weapon attack speed
-- @return number Attack speed in seconds, or 0 if no ranged weapon
-- @return boolean True if speed changed from last check
local function GetRangedSpeed()
    local speed = UnitRangedDamage("player")
    speed = speed or 0

    local changed = (speed ~= cachedSpeed)
    if changed then
        Debug(string.format("Speed changed: %.2f -> %.2f", cachedSpeed, speed))
        cachedSpeed = speed
    end

    return speed, changed
end

-- Create the buff icons frame
-- @return Frame The created buff icons frame
local function CreateBuffIconsFrame()
    if buffIconsFrame then
        return buffIconsFrame
    end

    buffIconsFrame = CreateFrame("Frame", addonName .. "BuffIconsFrame", UIParent)
    buffIconsFrame:SetSize(200, 50)
    buffIconsFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 100)

    -- Enable dragging
    buffIconsFrame:SetMovable(true)
    buffIconsFrame:EnableMouse(not HunterRangedSpeedDB.buffIconsLocked)
    buffIconsFrame:RegisterForDrag("LeftButton")
    buffIconsFrame:SetScript("OnDragStart", function(self)
        if not HunterRangedSpeedDB.buffIconsLocked then
            self:StartMoving()
        end
    end)
    buffIconsFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, xOfs, yOfs = self:GetPoint()
        HunterRangedSpeedDB.buffIconsPosition = {
            point = point,
            relativePoint = relativePoint,
            xOfs = xOfs,
            yOfs = yOfs
        }
    end)

    -- Restore saved position
    if HunterRangedSpeedDB.buffIconsPosition then
        buffIconsFrame:ClearAllPoints()
        buffIconsFrame:SetPoint(
            HunterRangedSpeedDB.buffIconsPosition.point,
            UIParent,
            HunterRangedSpeedDB.buffIconsPosition.relativePoint,
            HunterRangedSpeedDB.buffIconsPosition.xOfs,
            HunterRangedSpeedDB.buffIconsPosition.yOfs
        )
    end

    buffIconsFrame:Hide()
    Debug("Buff icons frame created")

    return buffIconsFrame
end

-- Update buff icons display
local function UpdateBuffIcons()
    if not buffIconsFrame or not HunterRangedSpeedDB.showBuffIcons then
        if buffIconsFrame then
            buffIconsFrame:Hide()
        end
        return
    end

    -- Hide all existing icons first
    for _, icon in pairs(buffIcons) do
        icon:Hide()
    end

    -- Check if we have any active buffs
    local hasActiveBuffs = false
    for _ in pairs(activeBuffs) do
        hasActiveBuffs = true
        break
    end

    if not hasActiveBuffs then
        buffIconsFrame:Hide()
        return
    end

    -- Show frame and create/update icons
    buffIconsFrame:Show()

    local iconSize = HunterRangedSpeedDB.buffIconSize or 30
    local iconSpacing = 4
    local iconIndex = 0

    for buffId, _ in pairs(activeBuffs) do
        -- Get or create icon frame
        if not buffIcons[buffId] then
            buffIcons[buffId] = CreateFrame("Frame", nil, buffIconsFrame)
            buffIcons[buffId]:SetSize(iconSize, iconSize)

            -- Icon texture
            buffIcons[buffId].texture = buffIcons[buffId]:CreateTexture(nil, "ARTWORK")
            buffIcons[buffId].texture:SetAllPoints()
            buffIcons[buffId].texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)

            -- Cooldown frame (for visual clock effect and timer numbers)
            buffIcons[buffId].cooldown = CreateFrame("Cooldown", nil, buffIcons[buffId], "CooldownFrameTemplate")
            buffIcons[buffId].cooldown:SetAllPoints()
            buffIcons[buffId].cooldown:SetDrawEdge(false)
            buffIcons[buffId].cooldown:SetDrawSwipe(true)
            buffIcons[buffId].cooldown:SetSwipeColor(0, 0, 0, 0.7)
            buffIcons[buffId].cooldown:SetReverse(true)
        end

        local icon = buffIcons[buffId]
        icon:SetSize(iconSize, iconSize)
        icon:ClearAllPoints()
        icon:SetPoint("LEFT", buffIconsFrame, "LEFT", iconIndex * (iconSize + iconSpacing), 0)

        -- Get buff info including duration and expiration time
        for i = 1, 40 do
            local name, iconTexture, count, debuffType, duration, expirationTime, source, isStealable, nameplateShowPersonal, spellId = UnitBuff("player", i)
            if spellId == buffId then
                icon.texture:SetTexture(iconTexture)

                -- Set cooldown sweep effect
                if duration and duration > 0 and expirationTime and expirationTime > 0 then
                    icon.cooldown:SetCooldown(expirationTime - duration, duration)
                    icon.expirationTime = expirationTime
                    icon.duration = duration
                else
                    icon.cooldown:Clear()
                    icon.expirationTime = nil
                    icon.duration = nil
                end

                break
            end
        end

        icon:Show()
        iconIndex = iconIndex + 1
    end

    -- Adjust frame size based on number of icons
    local frameWidth = iconIndex * (iconSize + iconSpacing) + iconSpacing
    buffIconsFrame:SetSize(math.max(frameWidth, 50), iconSize + 10)

    Debug("Updated buff icons display: " .. iconIndex .. " icons shown")
end

-- Show preview buff icons for configuration
local function ShowBuffIconsPreview()
    if not buffIconsFrame or not HunterRangedSpeedDB.showBuffIcons then
        return
    end

    -- Hide all existing icons first
    for _, icon in pairs(buffIcons) do
        icon:Hide()
    end

    -- Show frame with preview icons
    buffIconsFrame:Show()

    local iconSize = HunterRangedSpeedDB.buffIconSize or 30
    local iconSpacing = 4

    -- Show preview icons for the first 3 tracked buffs
    local previewBuffs = {3045, 2825, 20554} -- Rapid Fire, Bloodlust, Berserking
    local previewIcons = {
        [3045] = "Interface\\Icons\\Ability_Hunter_RunningShot",
        [2825] = "Interface\\Icons\\Spell_Nature_BloodLust",
        [20554] = "Interface\\Icons\\Racial_Troll_Berserking"
    }

    for i, buffId in ipairs(previewBuffs) do
        local iconIndex = i - 1

        -- Get or create icon frame
        if not buffIcons[buffId] then
            buffIcons[buffId] = CreateFrame("Frame", nil, buffIconsFrame)
            buffIcons[buffId]:SetSize(iconSize, iconSize)

            -- Icon texture
            buffIcons[buffId].texture = buffIcons[buffId]:CreateTexture(nil, "ARTWORK")
            buffIcons[buffId].texture:SetAllPoints()
            buffIcons[buffId].texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)

            -- Cooldown frame (for visual clock effect and timer numbers)
            buffIcons[buffId].cooldown = CreateFrame("Cooldown", nil, buffIcons[buffId], "CooldownFrameTemplate")
            buffIcons[buffId].cooldown:SetAllPoints()
            buffIcons[buffId].cooldown:SetDrawEdge(false)
            buffIcons[buffId].cooldown:SetDrawSwipe(true)
            buffIcons[buffId].cooldown:SetSwipeColor(0, 0, 0, 0.7)
            buffIcons[buffId].cooldown:SetReverse(true)
        end

        local icon = buffIcons[buffId]
        icon:SetSize(iconSize, iconSize)
        icon:ClearAllPoints()
        icon:SetPoint("LEFT", buffIconsFrame, "LEFT", iconIndex * (iconSize + iconSpacing), 0)

        icon.texture:SetTexture(previewIcons[buffId])
        icon.cooldown:Clear()
        icon:Show()
    end

    -- Adjust frame size
    local frameWidth = #previewBuffs * (iconSize + iconSpacing) + iconSpacing
    buffIconsFrame:SetSize(math.max(frameWidth, 50), iconSize + 10)

    Debug("Showing buff icons preview for configuration")
end

-- Hide preview buff icons
local function HideBuffIconsPreview()
    -- Update to show real buffs or hide if none active
    UpdateBuffIcons()
end

-- Update the display frame with current speed and settings
-- @param forceUpdate boolean Force update even if speed hasn't changed
local function UpdateDisplay(forceUpdate)
    if not frame or not frame:IsShown() then
        return
    end

    local speed, changed = GetRangedSpeed()
    local config = HunterRangedSpeedDB

    -- Only update if speed changed or forced update
    if not changed and not forceUpdate then
        return
    end
    
    local labelFont = "Fonts\\FRIZQT__.TTF"
    local labelSize = 10
    local numberSize = config.fontSize or 18
    
    if speed > 0 then
        frame.numberText:SetFont(labelFont, numberSize)
        frame.numberText:SetText(string.format("%.2f", speed))
        frame.numberText:Show()
        
        if config.showLabel then
            frame.labelText:SetFont(labelFont, labelSize)
            frame.labelText:SetText(L["SPEED"])
            frame.labelText:Show()
            frame:SetHeight(numberSize + labelSize + 20)
        else
            frame.labelText:Hide()
            frame:SetHeight(numberSize + 16)
        end
    else
        if config.showLabel then
            frame.numberText:SetFont(labelFont, numberSize)
            frame.numberText:SetText("--")
            frame.numberText:Show()
            
            frame.labelText:SetFont(labelFont, labelSize)
            frame.labelText:SetText(L["NO_RANGED"])
            frame.labelText:Show()
            frame:SetHeight(numberSize + labelSize + 20)
        else
            frame.numberText:SetFont(labelFont, numberSize)
            frame.numberText:SetText("--")
            frame.numberText:Show()
            frame.labelText:Hide()
            frame:SetHeight(numberSize + 16)
        end
    end
    
    -- Auto-adjust frame width based on text content
    local textWidth = frame.numberText:GetStringWidth()
    frame:SetWidth(math.max(textWidth + 30, 70))
    
    -- Apply background color or transparent
    if config.transparentBg then
        frame.bg:SetColorTexture(0, 0, 0, 0)
    else
        frame.bg:SetColorTexture(config.bgColor.r, config.bgColor.g, config.bgColor.b, config.bgColor.a)
    end
    
    -- Apply text color
    frame.labelText:SetTextColor(config.textColor.r, config.textColor.g, config.textColor.b, config.textColor.a)
    frame.numberText:SetTextColor(config.textColor.r, config.textColor.g, config.textColor.b, config.textColor.a)
end

-- Create the configuration UI frame
-- @return Frame The created configuration frame
local function CreateConfigFrame()
    if configFrame then
        return configFrame
    end
    
    configFrame = CreateFrame("Frame", addonName .. "ConfigFrame", UIParent, "BackdropTemplate")
    configFrame:SetSize(380, 480)
    configFrame:SetPoint("CENTER")
    configFrame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 8, right = 8, top = 8, bottom = 8 }
    })
    configFrame:SetMovable(true)
    configFrame:EnableMouse(true)
    configFrame:RegisterForDrag("LeftButton")
    configFrame:SetScript("OnDragStart", configFrame.StartMoving)
    configFrame:SetScript("OnDragStop", configFrame.StopMovingOrSizing)
    configFrame:Hide()
    
    -- Title
    configFrame.title = configFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    configFrame.title:SetPoint("TOP", 0, -20)
    configFrame.title:SetText(L["CONFIG_TITLE"])
    
    -- Text Color Button
    configFrame.textColorButton = CreateFrame("Button", nil, configFrame, "UIPanelButtonTemplate")
    configFrame.textColorButton:SetSize(200, 30)
    configFrame.textColorButton:SetPoint("TOP", 0, -55)
    configFrame.textColorButton:SetText(L["CONFIG_TEXT_COLOR"])
    configFrame.textColorButton:SetScript("OnClick", function()
        local config = HunterRangedSpeedDB
        ColorPickerFrame.func = function()
            local r, g, b = ColorPickerFrame:GetColorRGB()
            config.textColor.r = r
            config.textColor.g = g
            config.textColor.b = b
            UpdateDisplay(true)
        end
        ColorPickerFrame.swatchFunc = function()
            local r, g, b = ColorPickerFrame:GetColorRGB()
            config.textColor.r = r
            config.textColor.g = g
            config.textColor.b = b
            UpdateDisplay(true)
        end
        ColorPickerFrame.opacityFunc = function()
            config.textColor.a = 1 - OpacitySliderFrame:GetValue()
            UpdateDisplay(true)
        end
        ColorPickerFrame.hasOpacity = true
        ColorPickerFrame.opacity = 1 - config.textColor.a
        ColorPickerFrame:SetColorRGB(config.textColor.r, config.textColor.g, config.textColor.b)
        ColorPickerFrame.previousValues = {config.textColor.r, config.textColor.g, config.textColor.b, config.textColor.a}
        ColorPickerFrame.cancelFunc = function(prev)
            config.textColor.r = prev[1]
            config.textColor.g = prev[2]
            config.textColor.b = prev[3]
            config.textColor.a = prev[4]
            UpdateDisplay()
        end
        ColorPickerFrame:Show()
    end)
    
    -- Background Color Button
    configFrame.bgColorButton = CreateFrame("Button", nil, configFrame, "UIPanelButtonTemplate")
    configFrame.bgColorButton:SetSize(200, 30)
    configFrame.bgColorButton:SetPoint("TOP", 0, -95)
    configFrame.bgColorButton:SetText(L["CONFIG_BG_COLOR"])
    configFrame.bgColorButton:SetScript("OnClick", function()
        local config = HunterRangedSpeedDB
        
        ColorPickerFrame.func = function()
            local r, g, b = ColorPickerFrame:GetColorRGB()
            config.bgColor.r = r
            config.bgColor.g = g
            config.bgColor.b = b
            if ColorPickerFrame.hasOpacity and OpacitySliderFrame then
                config.bgColor.a = 1 - OpacitySliderFrame:GetValue()
            end
            UpdateDisplay(true)
        end
        ColorPickerFrame.swatchFunc = function()
            local r, g, b = ColorPickerFrame:GetColorRGB()
            config.bgColor.r = r
            config.bgColor.g = g
            config.bgColor.b = b
            if ColorPickerFrame.hasOpacity and OpacitySliderFrame then
                config.bgColor.a = 1 - OpacitySliderFrame:GetValue()
            end
            UpdateDisplay(true)
        end
        ColorPickerFrame.opacityFunc = function()
            config.bgColor.a = 1 - OpacitySliderFrame:GetValue()
            UpdateDisplay(true)
        end
        ColorPickerFrame.hasOpacity = true
        ColorPickerFrame.opacity = 1 - config.bgColor.a
        ColorPickerFrame:SetColorRGB(config.bgColor.r, config.bgColor.g, config.bgColor.b)
        ColorPickerFrame.previousValues = {config.bgColor.r, config.bgColor.g, config.bgColor.b, config.bgColor.a}
        ColorPickerFrame.cancelFunc = function(prev)
            config.bgColor.r = prev[1]
            config.bgColor.g = prev[2]
            config.bgColor.b = prev[3]
            config.bgColor.a = prev[4]
            UpdateDisplay()
        end
        ColorPickerFrame:Show()
    end)
    
    -- Show Label Checkbox
    configFrame.showLabelCheck = CreateFrame("CheckButton", nil, configFrame, "UICheckButtonTemplate")
    configFrame.showLabelCheck:SetPoint("TOPLEFT", 40, -145)
    configFrame.showLabelCheck.text = configFrame.showLabelCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    configFrame.showLabelCheck.text:SetPoint("LEFT", configFrame.showLabelCheck, "RIGHT", 5, 0)
    configFrame.showLabelCheck.text:SetText(L["CONFIG_SHOW_LABEL"])
    configFrame.showLabelCheck:SetScript("OnClick", function(self)
        HunterRangedSpeedDB.showLabel = self:GetChecked()
        UpdateDisplay(true)
    end)
    
    -- Lock Position Checkbox
    configFrame.lockCheck = CreateFrame("CheckButton", nil, configFrame, "UICheckButtonTemplate")
    configFrame.lockCheck:SetPoint("TOPLEFT", 40, -175)
    configFrame.lockCheck.text = configFrame.lockCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    configFrame.lockCheck.text:SetPoint("LEFT", configFrame.lockCheck, "RIGHT", 5, 0)
    configFrame.lockCheck.text:SetText(L["CONFIG_LOCK"])
    configFrame.lockCheck:SetScript("OnClick", function(self)
        HunterRangedSpeedDB.locked = self:GetChecked()
        if frame then
            if HunterRangedSpeedDB.locked then
                frame:EnableMouse(false)
            else
                frame:EnableMouse(true)
            end
        end
    end)
    
    -- Transparent Background Checkbox
    configFrame.transparentCheck = CreateFrame("CheckButton", nil, configFrame, "UICheckButtonTemplate")
    configFrame.transparentCheck:SetPoint("TOPLEFT", 40, -205)
    configFrame.transparentCheck.text = configFrame.transparentCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    configFrame.transparentCheck.text:SetPoint("LEFT", configFrame.transparentCheck, "RIGHT", 5, 0)
    configFrame.transparentCheck.text:SetText(L["CONFIG_TRANSPARENT"])
    configFrame.transparentCheck:SetScript("OnClick", function(self)
        HunterRangedSpeedDB.transparentBg = self:GetChecked()

        if HunterRangedSpeedDB.transparentBg then
            configFrame.bgColorButton:Hide()
        else
            configFrame.bgColorButton:Show()
        end

        UpdateDisplay(true)
    end)

    -- Debug Mode Checkbox
    configFrame.debugCheck = CreateFrame("CheckButton", nil, configFrame, "UICheckButtonTemplate")
    configFrame.debugCheck:SetPoint("TOPLEFT", 40, -235)
    configFrame.debugCheck.text = configFrame.debugCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    configFrame.debugCheck.text:SetPoint("LEFT", configFrame.debugCheck, "RIGHT", 5, 0)
    configFrame.debugCheck.text:SetText(L["CONFIG_DEBUG"])
    configFrame.debugCheck:SetScript("OnClick", function(self)
        HunterRangedSpeedDB.debug = self:GetChecked()
        if HunterRangedSpeedDB.debug then
            Debug("Debug mode enabled")
        else
            print(addonName .. " [DEBUG]: Debug mode disabled")
        end
    end)

    -- Show Buff Icons Checkbox
    configFrame.showBuffIconsCheck = CreateFrame("CheckButton", nil, configFrame, "UICheckButtonTemplate")
    configFrame.showBuffIconsCheck:SetPoint("TOPLEFT", 40, -265)
    configFrame.showBuffIconsCheck.text = configFrame.showBuffIconsCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    configFrame.showBuffIconsCheck.text:SetPoint("LEFT", configFrame.showBuffIconsCheck, "RIGHT", 5, 0)
    configFrame.showBuffIconsCheck.text:SetText(L["CONFIG_SHOW_BUFF_ICONS"])
    configFrame.showBuffIconsCheck:SetScript("OnClick", function(self)
        HunterRangedSpeedDB.showBuffIcons = self:GetChecked()
        -- Update preview if config is open
        if configFrame and configFrame:IsShown() then
            if HunterRangedSpeedDB.showBuffIcons then
                ShowBuffIconsPreview()
            else
                buffIconsFrame:Hide()
            end
        else
            UpdateBuffIcons()
        end
    end)

    -- Lock Buff Icons Position Checkbox
    configFrame.lockBuffIconsCheck = CreateFrame("CheckButton", nil, configFrame, "UICheckButtonTemplate")
    configFrame.lockBuffIconsCheck:SetPoint("TOPLEFT", 40, -295)
    configFrame.lockBuffIconsCheck.text = configFrame.lockBuffIconsCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    configFrame.lockBuffIconsCheck.text:SetPoint("LEFT", configFrame.lockBuffIconsCheck, "RIGHT", 5, 0)
    configFrame.lockBuffIconsCheck.text:SetText(L["CONFIG_BUFF_ICONS_LOCK"])
    configFrame.lockBuffIconsCheck:SetScript("OnClick", function(self)
        HunterRangedSpeedDB.buffIconsLocked = self:GetChecked()
        if buffIconsFrame then
            if HunterRangedSpeedDB.buffIconsLocked then
                buffIconsFrame:EnableMouse(false)
            else
                buffIconsFrame:EnableMouse(true)
            end
        end
    end)

    -- Buff Icon Size Slider (20-80 range)
    configFrame.buffIconSizeSlider = CreateFrame("Slider", addonName .. "BuffIconSizeSlider", configFrame, "OptionsSliderTemplate")
    configFrame.buffIconSizeSlider:SetPoint("TOPLEFT", 80, -335)
    configFrame.buffIconSizeSlider:SetMinMaxValues(20, 80)
    configFrame.buffIconSizeSlider:SetValue(HunterRangedSpeedDB.buffIconSize or 30)
    configFrame.buffIconSizeSlider:SetValueStep(2)
    configFrame.buffIconSizeSlider:SetObeyStepOnDrag(true)
    configFrame.buffIconSizeSlider:SetWidth(220)

    -- Visible slider track bar
    configFrame.buffIconSizeSlider.track = configFrame.buffIconSizeSlider:CreateTexture(nil, "ARTWORK")
    configFrame.buffIconSizeSlider.track:SetColorTexture(0.5, 0.5, 0.5, 1)
    configFrame.buffIconSizeSlider.track:SetHeight(4)
    configFrame.buffIconSizeSlider.track:SetPoint("LEFT", configFrame.buffIconSizeSlider, "LEFT", 3, 0)
    configFrame.buffIconSizeSlider.track:SetPoint("RIGHT", configFrame.buffIconSizeSlider, "RIGHT", -3, 0)

    _G[configFrame.buffIconSizeSlider:GetName() .. 'Low']:SetText('20')
    _G[configFrame.buffIconSizeSlider:GetName() .. 'High']:SetText('80')
    _G[configFrame.buffIconSizeSlider:GetName() .. 'Text']:SetText(L["CONFIG_BUFF_ICON_SIZE"] .. ": " .. (HunterRangedSpeedDB.buffIconSize or 30))

    configFrame.buffIconSizeSlider:SetScript("OnValueChanged", function(self, value)
        local val = math.floor(value + 0.5)
        HunterRangedSpeedDB.buffIconSize = val
        _G[self:GetName() .. 'Text']:SetText(L["CONFIG_BUFF_ICON_SIZE"] .. ": " .. val)
        -- Update preview if config is open
        if configFrame and configFrame:IsShown() then
            ShowBuffIconsPreview()
        else
            UpdateBuffIcons()
        end
    end)

    -- Font Size Slider (16-40 range)
    configFrame.fontSizeSlider = CreateFrame("Slider", addonName .. "FontSizeSlider", configFrame, "OptionsSliderTemplate")
    configFrame.fontSizeSlider:SetPoint("TOPLEFT", 80, -385)
    configFrame.fontSizeSlider:SetMinMaxValues(16, 40)
    configFrame.fontSizeSlider:SetValue(HunterRangedSpeedDB.fontSize or 18)
    configFrame.fontSizeSlider:SetValueStep(1)
    configFrame.fontSizeSlider:SetObeyStepOnDrag(true)
    configFrame.fontSizeSlider:SetWidth(220)
    
    -- Visible slider track bar
    configFrame.fontSizeSlider.track = configFrame.fontSizeSlider:CreateTexture(nil, "ARTWORK")
    configFrame.fontSizeSlider.track:SetColorTexture(0.5, 0.5, 0.5, 1)
    configFrame.fontSizeSlider.track:SetHeight(4)
    configFrame.fontSizeSlider.track:SetPoint("LEFT", configFrame.fontSizeSlider, "LEFT", 3, 0)
    configFrame.fontSizeSlider.track:SetPoint("RIGHT", configFrame.fontSizeSlider, "RIGHT", -3, 0)
    
    _G[configFrame.fontSizeSlider:GetName() .. 'Low']:SetText('16')
    _G[configFrame.fontSizeSlider:GetName() .. 'High']:SetText('40')
    _G[configFrame.fontSizeSlider:GetName() .. 'Text']:SetText(L["CONFIG_FONT_SIZE"] .. ": " .. (HunterRangedSpeedDB.fontSize or 18))
    
    configFrame.fontSizeSlider:SetScript("OnValueChanged", function(self, value)
        local val = math.floor(value + 0.5)
        HunterRangedSpeedDB.fontSize = val
        _G[self:GetName() .. 'Text']:SetText(L["CONFIG_FONT_SIZE"] .. ": " .. val)
        UpdateDisplay(true)
    end)
    
    -- Reset Button
    configFrame.resetButton = CreateFrame("Button", nil, configFrame, "UIPanelButtonTemplate")
    configFrame.resetButton:SetSize(120, 25)
    configFrame.resetButton:SetPoint("BOTTOMLEFT", 30, 15)
    configFrame.resetButton:SetText(L["CONFIG_RESET"])
    configFrame.resetButton:SetScript("OnClick", function()
        HunterRangedSpeedDB.bgColor = {r = defaults.bgColor.r, g = defaults.bgColor.g, b = defaults.bgColor.b, a = defaults.bgColor.a}
        HunterRangedSpeedDB.textColor = {r = defaults.textColor.r, g = defaults.textColor.g, b = defaults.textColor.b, a = defaults.textColor.a}
        HunterRangedSpeedDB.showLabel = defaults.showLabel
        HunterRangedSpeedDB.locked = defaults.locked
        HunterRangedSpeedDB.transparentBg = defaults.transparentBg
        HunterRangedSpeedDB.fontSize = defaults.fontSize
        HunterRangedSpeedDB.debug = defaults.debug
        HunterRangedSpeedDB.showBuffIcons = defaults.showBuffIcons
        HunterRangedSpeedDB.buffIconSize = defaults.buffIconSize
        HunterRangedSpeedDB.buffIconsLocked = defaults.buffIconsLocked

        configFrame.showLabelCheck:SetChecked(defaults.showLabel)
        configFrame.lockCheck:SetChecked(defaults.locked)
        configFrame.transparentCheck:SetChecked(defaults.transparentBg)
        configFrame.fontSizeSlider:SetValue(defaults.fontSize)
        configFrame.debugCheck:SetChecked(defaults.debug)
        configFrame.showBuffIconsCheck:SetChecked(defaults.showBuffIcons)
        configFrame.buffIconSizeSlider:SetValue(defaults.buffIconSize)
        configFrame.lockBuffIconsCheck:SetChecked(defaults.buffIconsLocked)

        configFrame.bgColorButton:Show()

        if frame then
            frame:EnableMouse(not defaults.locked)
        end
        if buffIconsFrame then
            buffIconsFrame:EnableMouse(not defaults.buffIconsLocked)
        end

        UpdateDisplay(true)
        UpdateBuffIcons()
        Debug("Settings reset to defaults")
        print(addonName .. ": Settings reset to defaults")
    end)
    
    -- Close Button
    configFrame.closeButton = CreateFrame("Button", nil, configFrame, "UIPanelButtonTemplate")
    configFrame.closeButton:SetSize(120, 25)
    configFrame.closeButton:SetPoint("BOTTOMRIGHT", -30, 15)
    configFrame.closeButton:SetText(L["CONFIG_CLOSE"])
    configFrame.closeButton:SetScript("OnClick", function()
        configFrame:Hide()
        HideBuffIconsPreview()
    end)
    
    return configFrame
end

-- Show the configuration frame and update UI states
local function ShowConfig()
    if not configFrame then
        CreateConfigFrame()
    end

    configFrame.showLabelCheck:SetChecked(HunterRangedSpeedDB.showLabel)
    configFrame.lockCheck:SetChecked(HunterRangedSpeedDB.locked)
    configFrame.transparentCheck:SetChecked(HunterRangedSpeedDB.transparentBg)
    configFrame.debugCheck:SetChecked(HunterRangedSpeedDB.debug)
    configFrame.fontSizeSlider:SetValue(HunterRangedSpeedDB.fontSize or 18)
    configFrame.showBuffIconsCheck:SetChecked(HunterRangedSpeedDB.showBuffIcons)
    configFrame.buffIconSizeSlider:SetValue(HunterRangedSpeedDB.buffIconSize or 30)
    configFrame.lockBuffIconsCheck:SetChecked(HunterRangedSpeedDB.buffIconsLocked)

    if HunterRangedSpeedDB.transparentBg then
        configFrame.bgColorButton:Hide()
    else
        configFrame.bgColorButton:Show()
    end

    configFrame:Show()
    ShowBuffIconsPreview()
    Debug("Config window opened")
end

-- Create the main display frame that shows ranged speed
-- @return Frame The created display frame
local function CreateDisplayFrame()
    frame = CreateFrame("Frame", addonName .. "Frame", UIParent)
    frame:SetSize(80, 40)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 200)
    
    -- Enable dragging
    frame:SetMovable(true)
    frame:EnableMouse(not HunterRangedSpeedDB.locked)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if not HunterRangedSpeedDB.locked then
            self:StartMoving()
        end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, xOfs, yOfs = self:GetPoint()
        HunterRangedSpeedDB.position = {
            point = point,
            relativePoint = relativePoint,
            xOfs = xOfs,
            yOfs = yOfs
        }
    end)
    
    -- Background texture
    frame.bg = frame:CreateTexture(nil, "BACKGROUND")
    local r = HunterRangedSpeedDB.bgColor.r or 0
    local g = HunterRangedSpeedDB.bgColor.g or 0
    local b = HunterRangedSpeedDB.bgColor.b or 0
    local a = HunterRangedSpeedDB.bgColor.a or 0.7
    frame.bg:SetColorTexture(r, g, b, a)
    frame.bg:SetAllPoints(true)
    
    -- Number text (displays speed value)
    frame.numberText = frame:CreateFontString(nil, "OVERLAY")
    frame.numberText:SetFont("Fonts\\FRIZQT__.TTF", 18)
    frame.numberText:SetPoint("TOP", frame, "TOP", 0, -8)
    frame.numberText:SetJustifyH("CENTER")
    
    -- Label text (displays "Speed" below number)
    frame.labelText = frame:CreateFontString(nil, "OVERLAY")
    frame.labelText:SetFont("Fonts\\FRIZQT__.TTF", 10)
    frame.labelText:SetPoint("TOP", frame.numberText, "BOTTOM", 0, -4)
    frame.labelText:SetJustifyH("CENTER")
    
    -- Restore saved position
    if HunterRangedSpeedDB.position then
        frame:ClearAllPoints()
        frame:SetPoint(
            HunterRangedSpeedDB.position.point,
            UIParent,
            HunterRangedSpeedDB.position.relativePoint,
            HunterRangedSpeedDB.position.xOfs,
            HunterRangedSpeedDB.position.yOfs
        )
    end
    
    -- Update speed display periodically as fallback
    -- Most updates are triggered by events (UNIT_AURA, PLAYER_EQUIPMENT_CHANGED)
    frame:SetScript("OnUpdate", function(self, elapsed)
        timeSinceLastUpdate = timeSinceLastUpdate + elapsed
        if timeSinceLastUpdate >= updateInterval then
            UpdateDisplay()
            timeSinceLastUpdate = 0
        end
    end)
    
    UpdateDisplay()
    
    return frame
end

-- Toggle frame visibility
local function ToggleFrame()
    if frame then
        if frame:IsShown() then
            frame:Hide()
            print(addonName .. ": " .. L["HIDDEN"])
        else
            frame:Show()
            UpdateDisplay()
            print(addonName .. ": " .. L["VISIBLE"])
        end
    end
end

-- Event handling
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("UNIT_AURA")

eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        HunterRangedSpeedDB = HunterRangedSpeedDB or {}
        
        -- Initialize saved variables with defaults
        if not HunterRangedSpeedDB.bgColor then
            HunterRangedSpeedDB.bgColor = {r = defaults.bgColor.r, g = defaults.bgColor.g, b = defaults.bgColor.b, a = defaults.bgColor.a}
        end
        if not HunterRangedSpeedDB.textColor then
            HunterRangedSpeedDB.textColor = {r = defaults.textColor.r, g = defaults.textColor.g, b = defaults.textColor.b, a = defaults.textColor.a}
        end
        if HunterRangedSpeedDB.showLabel == nil then
            HunterRangedSpeedDB.showLabel = defaults.showLabel
        end
        if HunterRangedSpeedDB.locked == nil then
            HunterRangedSpeedDB.locked = defaults.locked
        end
        if HunterRangedSpeedDB.transparentBg == nil then
            HunterRangedSpeedDB.transparentBg = defaults.transparentBg
        end
        if HunterRangedSpeedDB.fontSize == nil then
            HunterRangedSpeedDB.fontSize = defaults.fontSize
        end
        if HunterRangedSpeedDB.debug == nil then
            HunterRangedSpeedDB.debug = defaults.debug
        end
        if HunterRangedSpeedDB.showBuffIcons == nil then
            HunterRangedSpeedDB.showBuffIcons = defaults.showBuffIcons
        end
        if HunterRangedSpeedDB.buffIconSize == nil then
            HunterRangedSpeedDB.buffIconSize = defaults.buffIconSize
        end
        if HunterRangedSpeedDB.buffIconsLocked == nil then
            HunterRangedSpeedDB.buffIconsLocked = defaults.buffIconsLocked
        end

        if IsPlayerHunter() then
            if not frame then
                CreateDisplayFrame()
                Debug("Display frame created")
            end
            if not buffIconsFrame then
                CreateBuffIconsFrame()
            end

            print(addonName .. " " .. L["LOADED"])
        end

    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        if IsPlayerHunter() and frame then
            Debug("Event: " .. event)
            CheckBuffs()
            UpdateDisplay(true)
        end

    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        if IsPlayerHunter() then
            Debug("Equipment changed (weapon swap detected)")
            UpdateDisplay()
        end

    elseif event == "UNIT_AURA" and arg1 == "player" then
        if IsPlayerHunter() and frame then
            local hasBuffChange = CheckBuffs()
            if hasBuffChange then
                UpdateDisplay()
                UpdateBuffIcons()
            end
        end
    end
end)

-- Slash commands
SLASH_HUNTERRANGEDSPEED1 = "/hrs"
SLASH_HUNTERRANGEDSPEED2 = "/hunterrangedspeed"
SlashCmdList["HUNTERRANGEDSPEED"] = function(msg)
    if not IsPlayerHunter() then
        print(L["HUNTER_ONLY"])
        return
    end

    -- List all active buffs with their spell IDs (debug mode only)
    if msg == "buffs" then
        if not HunterRangedSpeedDB.debug then
            print(addonName .. ": This command only works with debug mode enabled. Enable it in /hrs config.")
            return
        end

        print(addonName .. ": Current buffs:")
        for i = 1, 40 do
            local name, _, _, _, _, _, _, _, _, spellId = UnitBuff("player", i)
            if not name then break end
            print("  [" .. (spellId or "nil") .. "] " .. name)
        end
        return
    end

    ShowConfig()
end