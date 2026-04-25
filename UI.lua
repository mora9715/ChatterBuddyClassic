local _, ns = ...

local UI = {}
ns.UI = UI

local ROW_HEIGHT = 22
local VISIBLE_ROWS = 10
local frame, contentFrame
local tabButtons = {}
local rows = {}
local chanceSlider, chanceLabel
local cooldownBox, enabledCheck
local activityCheck, activityCheckText
local addBox, addButton
local scrollFrame
local currentActivity = "attack"

local function activity()
    return ns.Core:GetActivity(currentActivity)
end

local function rerender()
    UI:Refresh()
end

local function trim(s)
    return (s or ""):match("^%s*(.-)%s*$")
end

local function makeBackdrop(f)
    f:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
end

local function setTabSelected(btn, selected)
    if selected then
        btn:SetNormalFontObject("GameFontHighlightSmall")
        btn:LockHighlight()
    else
        btn:SetNormalFontObject("GameFontNormalSmall")
        btn:UnlockHighlight()
    end
end

local function buildHeader()
    enabledCheck = CreateFrame("CheckButton", "ChatterBuddyEnabledCheck", contentFrame, "UICheckButtonTemplate")
    enabledCheck:SetPoint("TOPLEFT", contentFrame, "TOPLEFT", 4, -4)
    enabledCheck:SetSize(24, 24)
    local enabledText = _G["ChatterBuddyEnabledCheckText"]
    enabledText:SetText("Enabled")
    enabledCheck:SetScript("OnClick", function(self)
        ChatterBuddyDB.enabled = self:GetChecked() and true or false
    end)

    local cdLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    cdLabel:SetPoint("LEFT", enabledText, "RIGHT", 40, 0)
    cdLabel:SetText("Global cooldown:")

    cooldownBox = CreateFrame("EditBox", "ChatterBuddyCooldownBox", contentFrame, "InputBoxTemplate")
    cooldownBox:SetSize(40, 20)
    cooldownBox:SetPoint("LEFT", cdLabel, "RIGHT", 10, 0)
    cooldownBox:SetAutoFocus(false)
    cooldownBox:SetNumeric(true)
    cooldownBox:SetMaxLetters(2)
    cooldownBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    cooldownBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    cooldownBox:SetScript("OnEditFocusLost", function(self)
        local v = tonumber(self:GetText()) or 0
        if v < 0 then v = 0 elseif v > 60 then v = 60 end
        ChatterBuddyDB.cooldown = v
        self:SetText(tostring(v))
    end)

    local secLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    secLabel:SetPoint("LEFT", cooldownBox, "RIGHT", 6, 0)
    secLabel:SetText("sec")
end

local function buildTabs()
    local prev
    for i, key in ipairs(ns.ACTIVITY_ORDER) do
        local label = ns.ACTIVITY_LABELS[key]
        local btn = CreateFrame("Button", nil, contentFrame, "UIPanelButtonTemplate")
        btn:SetSize(90, 22)
        btn:SetText(label)
        if i == 1 then
            btn:SetPoint("TOPLEFT", contentFrame, "TOPLEFT", 4, -38)
        else
            btn:SetPoint("LEFT", prev, "RIGHT", 4, 0)
        end
        btn:SetScript("OnClick", function()
            currentActivity = key
            for _, b in ipairs(tabButtons) do setTabSelected(b, b == btn) end
            rerender()
        end)
        tabButtons[i] = btn
        prev = btn
    end
end

local function buildActivityEnable()
    activityCheck = CreateFrame("CheckButton", "ChatterBuddyActivityCheck", contentFrame, "UICheckButtonTemplate")
    activityCheck:SetPoint("TOPLEFT", contentFrame, "TOPLEFT", 12, -72)
    activityCheck:SetSize(24, 24)
    activityCheckText = _G["ChatterBuddyActivityCheckText"]
    activityCheckText:SetText("Enabled")
    activityCheck:SetScript("OnClick", function(self)
        local a = activity()
        if a then a.enabled = self:GetChecked() and true or false end
    end)
end

local function buildChanceSlider()
    chanceSlider = CreateFrame("Slider", "ChatterBuddyChanceSlider", contentFrame, "OptionsSliderTemplate")
    chanceSlider:SetWidth(340)
    chanceSlider:SetHeight(16)
    chanceSlider:SetPoint("TOPLEFT", contentFrame, "TOPLEFT", 130, -82)
    chanceSlider:SetMinMaxValues(0, 100)
    chanceSlider:SetValueStep(1)
    chanceSlider:SetObeyStepOnDrag(true)
    _G[chanceSlider:GetName() .. "Low"]:SetText("0%")
    _G[chanceSlider:GetName() .. "High"]:SetText("100%")
    _G[chanceSlider:GetName() .. "Text"]:SetText("Chance")

    chanceLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    chanceLabel:SetPoint("LEFT", chanceSlider, "RIGHT", 12, 0)

    chanceSlider:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value + 0.5)
        local a = activity()
        if a then a.chance = value end
        chanceLabel:SetText(value .. "%")
    end)
end

local function deletePhrase(idx)
    local a = activity()
    if not a then return end
    table.remove(a.phrases, idx)
    rerender()
end

local function createRow(parent, i)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(420, ROW_HEIGHT)

    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    if i % 2 == 0 then
        row.bg:SetColorTexture(1, 1, 1, 0.04)
    else
        row.bg:SetColorTexture(1, 1, 1, 0.0)
    end

    row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.text:SetPoint("LEFT", row, "LEFT", 8, 0)
    row.text:SetPoint("RIGHT", row, "RIGHT", -34, 0)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)

    row.delete = CreateFrame("Button", nil, row, "UIPanelCloseButton")
    row.delete:SetSize(22, 22)
    row.delete:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    row.delete:SetScript("OnClick", function() deletePhrase(row.dataIndex) end)

    return row
end

local function buildPhraseList()
    local listBg = CreateFrame("Frame", nil, contentFrame, "BackdropTemplate")
    listBg:SetPoint("TOPLEFT", contentFrame, "TOPLEFT", 16, -120)
    listBg:SetSize(456, ROW_HEIGHT * VISIBLE_ROWS + 12)
    listBg:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    listBg:SetBackdropColor(0, 0, 0, 0.5)

    scrollFrame = CreateFrame("ScrollFrame", "ChatterBuddyScroll", listBg, "FauxScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", listBg, "TOPLEFT", 6, -6)
    scrollFrame:SetPoint("BOTTOMRIGHT", listBg, "BOTTOMRIGHT", -28, 6)
    scrollFrame:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, rerender)
    end)

    for i = 1, VISIBLE_ROWS do
        local r = createRow(listBg, i)
        if i == 1 then
            r:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 0, 0)
            r:SetPoint("TOPRIGHT", scrollFrame, "TOPRIGHT", 0, 0)
        else
            r:SetPoint("TOPLEFT", rows[i-1], "BOTTOMLEFT", 0, 0)
            r:SetPoint("TOPRIGHT", rows[i-1], "BOTTOMRIGHT", 0, 0)
        end
        rows[i] = r
    end
end

local function addPhraseFromBox()
    local text = trim(addBox:GetText())
    if text == "" then return end
    local a = activity()
    if not a then return end
    table.insert(a.phrases, text)
    addBox:SetText("")
    rerender()
end

local function buildAddRow()
    local label = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", contentFrame, "TOPLEFT", 16, -360)
    label:SetText("New phrase:")

    addBox = CreateFrame("EditBox", "ChatterBuddyAddBox", contentFrame, "InputBoxTemplate")
    addBox:SetSize(320, 20)
    addBox:SetPoint("LEFT", label, "RIGHT", 12, 0)
    addBox:SetAutoFocus(false)
    addBox:SetMaxLetters(255)
    addBox:SetScript("OnEnterPressed", addPhraseFromBox)
    addBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    addButton = CreateFrame("Button", nil, contentFrame, "UIPanelButtonTemplate")
    addButton:SetSize(60, 22)
    addButton:SetPoint("LEFT", addBox, "RIGHT", 8, 0)
    addButton:SetText("Add")
    addButton:SetScript("OnClick", addPhraseFromBox)

    local tip = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    tip:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -8)
    tip:SetText("Tip: use %t as a placeholder for the target's name.")
end

local function buildFrame()
    frame = CreateFrame("Frame", "ChatterBuddyFrame", UIParent, "BackdropTemplate")
    frame:SetSize(520, 460)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetUserPlaced(true)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("DIALOG")
    frame:Hide()
    makeBackdrop(frame)

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", frame, "TOP", 0, -14)
    title:SetText("ChatterBuddy")

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    contentFrame = CreateFrame("Frame", nil, frame)
    contentFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -36)
    contentFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, 16)

    buildHeader()
    buildTabs()
    buildActivityEnable()
    buildChanceSlider()
    buildPhraseList()
    buildAddRow()

    tinsert(UISpecialFrames, "ChatterBuddyFrame")
end

function UI:Refresh()
    if not frame then return end
    enabledCheck:SetChecked(ChatterBuddyDB.enabled and true or false)
    cooldownBox:SetText(tostring(ChatterBuddyDB.cooldown or 0))

    for i, btn in ipairs(tabButtons) do
        setTabSelected(btn, ns.ACTIVITY_ORDER[i] == currentActivity)
    end

    local a = activity()
    if not a then return end

    activityCheck:SetChecked(a.enabled ~= false)
    activityCheckText:SetText("Enable " .. (ns.ACTIVITY_LABELS[currentActivity] or ""))

    chanceSlider:SetValue(a.chance or 0)
    chanceLabel:SetText((a.chance or 0) .. "%")

    local count = #a.phrases
    FauxScrollFrame_Update(scrollFrame, count, VISIBLE_ROWS, ROW_HEIGHT)
    local offset = FauxScrollFrame_GetOffset(scrollFrame)
    for i = 1, VISIBLE_ROWS do
        local row = rows[i]
        local idx = i + offset
        if idx <= count then
            row.dataIndex = idx
            row.text:SetText(a.phrases[idx])
            row:Show()
        else
            row:Hide()
        end
    end
end

function UI:Toggle()
    if not frame then buildFrame() end
    if frame:IsShown() then
        frame:Hide()
    else
        self:Refresh()
        frame:Show()
    end
end

function UI:OnLogin()
end
