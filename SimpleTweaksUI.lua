local ST = SimpleTweaks
local UI = {}
ST.UI = UI

function UI.CreatePanel(name, parent, alpha)
    local ok, panel = pcall(CreateFrame, "Frame", name, parent, "DefaultPanelTemplate")
    if not ok or not panel then
        panel = CreateFrame("Frame", name, parent, "BackdropTemplate")
        panel:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false,
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        panel:SetBackdropColor(0.06, 0.045, 0.03, alpha or 0.9)
        panel:SetBackdropBorderColor(0.78, 0.58, 0.28, 0.95)
        return panel, false
    end

    local background = panel.Bg
    if (type(background) == "table" or type(background) == "userdata") and background.SetColorTexture then
        background:SetColorTexture(0.06, 0.045, 0.03, alpha or 0.9)
    end
    local topTileStreaks = panel.TopTileStreaks
    if (type(topTileStreaks) == "table" or type(topTileStreaks) == "userdata") and topTileStreaks.Hide then
        topTileStreaks:Hide()
    end
    return panel, true
end

function UI.SetPanelTitle(panel, title, nativeTitle)
    if nativeTitle and panel.SetTitle then
        panel:SetTitle(title)
        local titleContainer = panel.TitleContainer
        local titleText = (type(titleContainer) == "table" or type(titleContainer) == "userdata") and titleContainer.TitleText
        if titleText then
            titleText:SetTextColor(1, 0.82, 0.15)
        end
        return
    end

    local titleText = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    titleText:SetPoint("TOP", 0, -20)
    titleText:SetText(title)
    titleText:SetTextColor(1, 0.82, 0.15)
end

local function GetFrameLevel(frame)
    if frame and frame.GetFrameLevel then
        return frame:GetFrameLevel()
    end
    return 0
end

function UI.AddPanelCloseButton(panel)
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButtonDefaultAnchors")
    local frameLevel = math.max(
        panel:GetFrameLevel(),
        GetFrameLevel(panel.TitleContainer),
        GetFrameLevel(panel.NineSlice),
        close:GetFrameLevel()
    )
    close:SetFrameLevel(frameLevel + 1)
    close:SetScript("OnClick", function() panel:Hide() end)
    return close
end

function UI.CreateButton(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "GameMenuButtonTemplate")
    button:SetSize(width, height)
    if button.SetNormalFontObject then
        button:SetNormalFontObject("GameFontNormalSmall")
    end
    if button.Text and button.Text.SetFontObject then
        button.Text:SetFontObject("GameFontNormalSmall")
    end
    button:SetText(text)
    return button
end

function UI.CreateCheckbox(parent, text)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check.Text:SetText(text)
    check.Text:SetTextColor(0.9, 0.79, 0.61)
    return check
end
