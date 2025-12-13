-- Hunter Ranged Speed Addon
-- Displays ranged weapon attack speed for hunters
-- Version: 0.1.0
-- Author: javiev/Patagón - Nightslayer

local addonName = "HunterRangedSpeed"
local frame = nil
local configFrame = nil
local updateInterval = 0.1
local timeSinceLastUpdate = 0

-- Default configuration values
local defaults = {
    bgColor = {r = 0, g = 0, b = 0, a = 0.7},
    textColor = {r = 1, g = 1, b = 1, a = 1},
    showLabel = true,
    locked = false,
    transparentBg = false,
    fontSize = 18,
    position = nil,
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
}

-- Check if the current player is a hunter
-- @return boolean True if player is a hunter
local function IsPlayerHunter()
    local _, class = UnitClass("player")
    return class == "HUNTER"
end

-- Get the player's ranged weapon attack speed
-- @return number Attack speed in seconds, or 0 if no ranged weapon
local function GetRangedSpeed()
    local speed = UnitRangedDamage("player")
    return speed or 0
end

-- Update the display frame with current speed and settings
local function UpdateDisplay()
    if not frame or not frame:IsShown() then
        return
    end
    
    local speed = GetRangedSpeed()
    local config = HunterRangedSpeedDB
    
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
    configFrame:SetSize(380, 360)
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
            UpdateDisplay()
        end
        ColorPickerFrame.swatchFunc = function()
            local r, g, b = ColorPickerFrame:GetColorRGB()
            config.textColor.r = r
            config.textColor.g = g
            config.textColor.b = b
            UpdateDisplay()
        end
        ColorPickerFrame.opacityFunc = function()
            config.textColor.a = 1 - OpacitySliderFrame:GetValue()
            UpdateDisplay()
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
            UpdateDisplay()
        end
        ColorPickerFrame.swatchFunc = function()
            local r, g, b = ColorPickerFrame:GetColorRGB()
            config.bgColor.r = r
            config.bgColor.g = g
            config.bgColor.b = b
            if ColorPickerFrame.hasOpacity and OpacitySliderFrame then
                config.bgColor.a = 1 - OpacitySliderFrame:GetValue()
            end
            UpdateDisplay()
        end
        ColorPickerFrame.opacityFunc = function()
            config.bgColor.a = 1 - OpacitySliderFrame:GetValue()
            UpdateDisplay()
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
        UpdateDisplay()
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
        
        UpdateDisplay()
    end)
    
    -- Font Size Slider (16-40 range)
    configFrame.fontSizeSlider = CreateFrame("Slider", addonName .. "FontSizeSlider", configFrame, "OptionsSliderTemplate")
    configFrame.fontSizeSlider:SetPoint("TOPLEFT", 80, -275)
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
        UpdateDisplay()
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
        
        configFrame.showLabelCheck:SetChecked(defaults.showLabel)
        configFrame.lockCheck:SetChecked(defaults.locked)
        configFrame.transparentCheck:SetChecked(defaults.transparentBg)
        configFrame.fontSizeSlider:SetValue(defaults.fontSize)
        
        configFrame.bgColorButton:Show()
        
        if frame then
            frame:EnableMouse(not defaults.locked)
        end
        
        UpdateDisplay()
        print(addonName .. ": Settings reset to defaults")
    end)
    
    -- Close Button
    configFrame.closeButton = CreateFrame("Button", nil, configFrame, "UIPanelButtonTemplate")
    configFrame.closeButton:SetSize(120, 25)
    configFrame.closeButton:SetPoint("BOTTOMRIGHT", -30, 15)
    configFrame.closeButton:SetText(L["CONFIG_CLOSE"])
    configFrame.closeButton:SetScript("OnClick", function()
        configFrame:Hide()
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
    configFrame.fontSizeSlider:SetValue(HunterRangedSpeedDB.fontSize or 18)
    
    if HunterRangedSpeedDB.transparentBg then
        configFrame.bgColorButton:Hide()
    else
        configFrame.bgColorButton:Show()
    end
    
    configFrame:Show()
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
    
    -- Update speed display every 0.1 seconds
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
eventFrame:RegisterEvent("UNIT_INVENTORY_CHANGED")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")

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
        
        if IsPlayerHunter() then
            if not frame then
                CreateDisplayFrame()
            end
            
            print(addonName .. " " .. L["LOADED"])
        end
        
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        if IsPlayerHunter() and frame then
            UpdateDisplay()
        end
        
    elseif (event == "UNIT_INVENTORY_CHANGED" and arg1 == "player") or event == "PLAYER_EQUIPMENT_CHANGED" then
        if IsPlayerHunter() then
            UpdateDisplay()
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
    
    ShowConfig()
end

-- Debug utility function
local function Debug(message)
    if HunterRangedSpeedDB and HunterRangedSpeedDB.debug then
        print(addonName .. " [DEBUG]: " .. tostring(message))
    end
end