-- WoWLegendsPlayer/Core/Fonts.lua
-- Russian on a client that is not Russian. The normal interface font of those
-- clients (FRIZQT__.TTF) has no Cyrillic letters, but their chat font
-- (ARIALN.TTF) has all of them. So the addon's own texts switch to the chat font
-- in that one case; everywhere else nothing changes. Shared frames (tooltip,
-- popup) belong to the client and other addons: they are never left changed.

local addonName, WLP = ...

local CHAT_FONT = "Fonts\\ARIALN.TTF"
local BIGGER = 1            -- it runs narrower and smaller than the normal font

local function needed()
    return WLP.locale == "ruRU" and GetLocale() ~= "ruRU"
end

-- Any text or edit box of our own. force = also when the language does not need
-- it (the language box, which lists every language by its own name).
function WLP.ApplyFont(region, force)
    if not (force or needed()) then return region end
    local _, size, flags = region:GetFont()
    region:SetFont(CHAT_FONT, (size or 10) + BIGGER, flags)
    return region
end

function WLP.FontString(parent, layer, font, force)
    return WLP.ApplyFont(parent:CreateFontString(nil, layer, font), force)
end

-- ─── Tooltip ───────────────────────────────────────────────────────────────
local tip
function WLP.Tooltip()
    if not needed() then return GameTooltip end
    tip = tip or CreateFrame("GameTooltip", "WoWLegendsPlayer_Tooltip", UIParent, "GameTooltipTemplate")
    return tip
end

-- Use instead of :Show(), after the last line was added.
function WLP.ShowTooltip(t)
    if t ~= GameTooltip then
        for i = 1, t:NumLines() do
            local fs = _G[t:GetName() .. "TextLeft" .. i]
            if fs then fs:SetFont(CHAT_FONT, i == 1 and 15 or 13) end
        end
    end
    t:Show()
end

-- ─── Popups ────────────────────────────────────────────────────────────────
-- OnShow / OnHide of our popups: the font goes in and out with the popup. A
-- button takes its font from font objects, a text can be set directly.
local objects = {}
local function chatFontObject(name)
    if not objects[name] then
        local o = CreateFont("WoWLegendsPlayer_" .. name)
        local _, size, flags = _G[name]:GetFont()
        o:SetFont(CHAT_FONT, size + BIGGER, flags)
        o:SetTextColor(_G[name]:GetTextColor())
        objects[name] = o
    end
    return objects[name]
end

function WLP.PopupOnShow(dialog)
    if not needed() or dialog.wlpFonts then return end
    local text, button = dialog.text, dialog.button1
    dialog.wlpFonts = { text:GetFontObject(), button:GetNormalFontObject(), button:GetHighlightFontObject() }
    text:SetFontObject(chatFontObject("GameFontHighlight"))
    button:SetNormalFontObject(chatFontObject("GameFontNormal"))
    button:SetHighlightFontObject(chatFontObject("GameFontHighlight"))
    if StaticPopup_Resize then StaticPopup_Resize(dialog, dialog.which) end
end

function WLP.PopupOnHide(dialog)
    local old = dialog.wlpFonts
    if not old then return end
    dialog.wlpFonts = nil
    dialog.text:SetFontObject(old[1] or GameFontHighlight)
    dialog.button1:SetNormalFontObject(old[2] or GameFontNormal)
    dialog.button1:SetHighlightFontObject(old[3] or GameFontHighlight)
end
