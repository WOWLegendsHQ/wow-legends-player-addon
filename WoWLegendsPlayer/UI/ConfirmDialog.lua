-- WoWLegendsPlayer/UI/ConfirmDialog.lua
-- Confirm popups. One generic popup for every danger=true command, plus a
-- louder dedicated popup for the irreversible Hardcore opt-in.
-- The texts are filled in at login, once the language is known (end of file).

local addonName, WLP = ...
local T, TF = WLP.T, WLP.TF

StaticPopupDialogs["WLP_CONFIRM_CMD"] = {
    text = "%s",
    button1 = YES,
    button2 = NO,
    OnAccept = function(self)
        local line = self.data
        if line and line ~= "" then WLP._ExecuteRaw(line) end
    end,
    OnShow = WLP.PopupOnShow,
    OnHide = WLP.PopupOnHide,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,   -- avoid UIParent taint on 3.3.5a
    showAlert = true,
}

-- Break camp is destructive and the server itself is two-step: the button has
-- already sent `.camp leave` (which prints the server's own warning); accepting
-- here sends the `confirm` form that actually destroys the camp + all props.
StaticPopupDialogs["WLP_CONFIRM_CAMP_LEAVE"] = {
    text = "",
    button1 = YES,
    button2 = CANCEL,
    OnAccept = function()
        WLP._ExecuteRaw(".camp leave confirm")
        if WLP.Warband then WLP.Warband.Probe(2) end
    end,
    OnShow = WLP.PopupOnShow,
    OnHide = WLP.PopupOnHide,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
    showAlert = true,
}

-- Hardcore is permadeath and irreversible — spell that out before sending.
-- The server still requires the player to confirm in-game (run .hardcore on
-- twice within 30s), so this popup is the addon's own first gate.
StaticPopupDialogs["WLP_CONFIRM_HARDCORE"] = {
    text = "%s",
    button1 = YES,
    button2 = CANCEL,
    OnAccept = function(self)
        if self.data and self.data ~= "" then WLP._ExecuteRaw(self.data) end
    end,
    OnShow = WLP.PopupOnShow,
    OnHide = WLP.PopupOnHide,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
    showAlert = true,
}

-- After a language change: the texts are set while the window is built.
StaticPopupDialogs["WLP_RELOAD_UI"] = {
    text = "%s",
    button1 = YES,
    button2 = NO,
    OnAccept = function() ReloadUI() end,
    OnShow = WLP.PopupOnShow,
    OnHide = WLP.PopupOnHide,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

function WLP.AskReload()
    StaticPopup_Show("WLP_RELOAD_UI", "|cffffc94dWoW Legends|r\n\n" .. T("Reload the interface now to change the language?"))
end

-- The client runs popup texts through format(): a "%" of a translation is doubled.
local function plain(text) return (text:gsub("%%", "%%%%")) end

WLP.AddLogin(function()
    local red, white, gold = "|cffff4444", "|cffffffff", "|cffffd100"
    StaticPopupDialogs["WLP_CONFIRM_CMD"].text = "|cffffc94dWoW Legends|r\n\n"
        .. plain(T("Run this command?")) .. "\n\n" .. gold .. "%s|r"

    local camp = StaticPopupDialogs["WLP_CONFIRM_CAMP_LEAVE"]
    camp.text = red .. plain(T("Break camp?")) .. "|r\n\n"
        .. plain(T("This destroys your Warband Camp and EVERYTHING placed in it. It cannot be undone, and the camp belongs to your whole account."))
        .. "\n\n" .. plain(T("Really break it?"))
    camp.button1 = T("Yes, break camp")

    local hc = StaticPopupDialogs["WLP_CONFIRM_HARDCORE"]
    hc.text = red .. plain(T("HARDCORE - PERMADEATH")) .. "|r\n\n"
        .. TF("This opts %s into Hardcore.", white .. "%s|r") .. "\n\n"
        .. plain(TF("If this character dies, it is gone %s. This cannot be undone, and only works at level 1.", red .. T("forever") .. "|r")) .. "\n\n"
        .. plain(T("The server will ask you to confirm again in-game (run it twice within 30s).")) .. "\n\n"
        .. plain(T("Arm the Hardcore opt-in?"))
    hc.button1 = T("Yes, make me Hardcore")
end)
