-- WoWLegendsPlayer/UI/Tabs/XP.lua
-- ★ Your personal XP rate (PLAYER_COMMANDS.md §5). A slider up to the realm's
-- own cap (Core/XPRate.lua) + Apply, plus set / view / enable / disable / reset rows.

local addonName, WLP = ...

local Rows = {
    { id="xp_view", label="View XP rate", format=".xp view", wl=true, group="XP",
      tooltip="Show your current XP rate." },
    { id="xp_set", label="Set exact rate", format=".xp set %s", wl=true, group="XP",
      args={ {key="rate",placeholder="rate",numeric=true,width=70} },
      tooltip="Type any rate, decimals included (e.g. 2.5). Above the realm's maximum the server refuses and tells you the maximum." },
    { id="xp_enable", label="Resume XP gain", format=".xp enable", wl=true, group="XP",
      tooltip="Start gaining experience again after Freeze my level. Your rate is the one you had." },
    { id="xp_disable", label="Freeze my level", format=".xp disable", wl=true, group="XP",
      tooltip="Stop gaining experience on this character - you earn NO XP at all until you resume. Your rate is kept." },
    { id="xp_default", label="Reset to default", format=".xp default", wl=true, group="XP",
      tooltip="Reset your XP rate to the server's configured default." },
}

local function xpBuilder(parent)
    local info = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    info:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -8)
    info:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, -8)
    info:SetJustifyH("LEFT")
    info:SetText(WLP.colors.muted ..
        "Set your own leveling pace. 1 = Blizzlike, up to the realm's maximum. "
        .. "Drag the slider and hit Apply." .. WLP.colors.reset)

    local hdr = WLP.CreateSectionHeader(parent, "Set your XP rate")
    hdr:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -(8 + info:GetStringHeight() + 14))

    local slider = CreateFrame("Slider", "WoWLegendsPlayer_XPSlider", parent, "OptionsSliderTemplate")
    slider:SetWidth(240)
    slider:SetHeight(18)
    slider:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 8, -22)
    slider:SetMinMaxValues(1, WLP.XPRate.DEFAULT_CAP)
    slider:SetValueStep(1)
    slider:SetValue(1)
    local sName = slider:GetName()
    if _G[sName .. "Low"]  then _G[sName .. "Low"]:SetText("1x") end
    if _G[sName .. "Text"] then _G[sName .. "Text"]:SetText("XP rate: 1x") end
    slider:SetScript("OnValueChanged", function(self)
        local v = math.floor(self:GetValue() + 0.5)
        if _G[self:GetName() .. "Text"] then _G[self:GetName() .. "Text"]:SetText("XP rate: " .. v .. "x") end
    end)

    local apply = WLP.MakeFlatButton(parent, 110, 24, "Apply rate", { justify = "CENTER" })
    apply:SetPoint("LEFT", slider, "RIGHT", 24, 0)
    apply:SetScript("OnClick", function()
        local v = math.floor(slider:GetValue() + 0.5)
        WLP.RunCommand(".xp set " .. v)
    end)

    local hint = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, -10)

    -- The slider ends at the realm's cap and follows the rate the server reports.
    local shownRate
    local function render()
        local cap = math.max(1, math.floor(WLP.XPRate.Cap()))
        slider:SetMinMaxValues(1, cap)
        if _G[sName .. "High"] then _G[sName .. "High"]:SetText(cap .. "x") end
        hint:SetText("This realm's maximum: " .. cap .. "x (read from the server's login message; 10x until it has been seen).")
        local rate = WLP.XPRate.rate
        if rate and rate ~= shownRate then
            shownRate = rate
            slider:SetValue(math.min(cap, math.max(1, rate)))
        end
    end
    WLP.XPRate.OnChange(render)
    render()

    WLP.LayoutRows(parent, Rows, { yTop = 8 + info:GetStringHeight() + 14 + 120, x = 8,
        sectionTitle = "Manage" })
end

WLP.RegisterTab({
    id = "xp", label = "XP Rate", wl = true,
    builder = xpBuilder,
})
