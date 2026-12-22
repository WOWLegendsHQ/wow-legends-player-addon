#!/usr/bin/env python3
r"""Loads the Player addon AND the WoW Legends UI addon into one Lua state.

Both are public and players run them together, and both show the Warband Camp.
Against a fake realm (with the server's one-question-per-2-seconds gate) this
checks that:

  * neither overwrites a global, a frame name, a popup or a slash command of
    the other;
  * nobody types `.camp` into the player's chat at login, on any realm;
  * both show the same camp, whoever asked, and a change made in one reaches
    the other;
  * an older realm (no WLCAMP) is asked in chat only once the tab is opened.

    pip install lupa
    python tools/test_side_by_side.py [path-to-the-WoWLegends_UI-folder]
"""
import os
import re
import sys
from lupa import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
PLAYER = os.path.abspath(os.path.join(HERE, "..", "WoWLegendsPlayer"))
UI_DEFAULT = os.path.join(HERE, "..", "..", "UI-addon", "WoWLegends_UI")

STUB = r'''
unpack = table.unpack
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
table.getn = function(t) return #t end
NOW, FRAMES, ERRORS, CHAT, ASKED, PRINTED = 1000, {}, {}, {}, {}, {}
ME = "Tester"
local M = {}
local noop = function(self) return self end
local MT = {}
-- WoW's own methods are CamelCase; an unset lower-case field must read as nil.
MT.__index = function(_, k)
    if M[k] then return M[k] end
    if type(k) == "string" and k:match("^%u%l") then return noop end
end
local function new(kind, name, parent)
    local f = setmetatable({ _s = {}, _e = {}, _kind = kind, _name = name, _parent = parent, _shown = true }, MT)
    FRAMES[#FRAMES + 1] = f
    if name then
        if _G[name] then ERRORS[#ERRORS + 1] = "frame name used twice: " .. name end
        _G[name] = f
    end
    return f
end
function M.GetName(s) return s._name end
function M.GetParent(s) return s._parent end
function M.IsShown(s) return s._shown end
function M.IsVisible(s) return s._shown and (not s._parent or s._parent:IsVisible()) end
local function tellKids(s, script)
    if s._s[script] then s._s[script](s) end
    for i = 1, #FRAMES do
        local k = FRAMES[i]
        if k._parent == s and k._shown then tellKids(k, script) end
    end
end
function M.Show(s) if not s._shown then s._shown = true; if s:IsVisible() then tellKids(s, "OnShow") end end end
function M.Hide(s) if s._shown then local v = s:IsVisible(); s._shown = false; if v then tellKids(s, "OnHide") end end end
function M.SetText(s, t) s._text = t end
function M.GetText(s) return s._text or "" end
function M.SetScript(s, n, fn) s._s[n] = fn end
function M.GetScript(s, n) return s._s[n] end
function M.HookScript(s, n, fn)
    local prev = s._s[n]
    s._s[n] = prev and function(...) prev(...); fn(...) end or fn
end
function M.RegisterEvent(s, e) s._e[e] = true end
function M.UnregisterEvent(s, e) s._e[e] = nil end
function M.CreateFontString(s) return new("FontString", nil, s) end
function M.CreateTexture(s) return new("Texture", nil, s) end
function M.GetFontString(s) s._fs = s._fs or new("FontString", nil, s); return s._fs end
function M.SetMinMaxValues(s, a, b) s._min, s._max = a, b end
function M.GetMinMaxValues(s) return s._min or 0, s._max or 0 end
function M.SetValue(s, v) s._v = v; if s._s.OnValueChanged then s._s.OnValueChanged(s, v) end end
function M.GetValue(s) return s._v or 0 end
function M.GetPoint() return "CENTER", nil, "CENTER", 0, 0 end
function M.GetCenter() return 500, 400 end
function M.HasFocus() return false end
function M.GetID(s) return s._id or 1 end
function M.SetID(s, n) s._id = n end
function M.GetObjectType(s) return s._kind end
function M.GetRegions() end
function M.GetChildren() end
function M.GetFont() return "font", 12, "" end
for _, n in ipairs({ "GetWidth", "GetHeight", "GetStringWidth", "GetTextWidth", "GetStringHeight", "GetTop", "GetBottom", "GetLeft",
    "GetRight", "GetVerticalScroll", "GetVerticalScrollRange", "GetFrameLevel", "GetEffectiveScale", "GetScale" }) do
    M[n] = function() return 12 end
end
CreateFrame = function(kind, name, parent, template)
    local f = new(kind, name, parent)
    if name and template and template:find("ScrollFrame") then new("Slider", name .. "ScrollBar", f) end
    return f
end
UIParent, Minimap, WorldMapFrame = new("Frame", "UIParent"), new("Frame", "Minimap"), new("Frame", "WorldMapFrame")
for _, n in ipairs({ "GameTooltip", "WorldMapButton", "WorldMapDetailFrame", "WorldMapTooltip", "WatchFrame",
    "GossipFrame", "MinimapCluster", "WorldMapPositioningGuide" }) do new("Frame", n) end
WorldMapFrame._shown = false
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) PRINTED[#PRINTED + 1] = tostring(m) end }
StaticPopupDialogs, SlashCmdList, UISpecialFrames, RAID_CLASS_COLORS = {}, {}, {}, {}
StaticPopup_Show, StaticPopup_Hide = function() end, function() end
YES, NO, CANCEL, OKAY, CLOSE = "Yes", "No", "Cancel", "Okay", "Close"
for _, n in ipairs({ "GameFontNormal", "GameFontNormalSmall", "GameFontNormalLarge", "GameFontHighlight",
    "GameFontHighlightSmall", "GameFontDisable", "GameFontDisableSmall" }) do _G[n] = setmetatable({}, MT) end
strsplit = function(sep, s, max)
    local out, from = {}, 1
    while true do
        local at = s:find(sep, from, true)
        if not at or (max and #out + 1 >= max) then out[#out + 1] = s:sub(from); break end
        out[#out + 1] = s:sub(from, at - 1); from = at + #sep
    end
    return unpack(out)
end
HOOKED = {}
hooksecurefunc = function(a, b, c)
    local t, n, fn = a, b, c
    if type(a) == "string" then t, n, fn = _G, a, b end
    HOOKED[n] = true                     -- a hook is allowed, a replacement is not
    local old = t[n] or function() end
    t[n] = function(...) old(...); fn(...) end
end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
GetTime = function() return NOW end
time = os.time
date = os.date
GetLocale = function() return "enUS" end
geterrorhandler = function() return function(e) ERRORS[#ERRORS + 1] = tostring(e) end end
GetRealmName = function() return "Realm" end
GetAddOnMetadata = function() return "0.0.0" end
IsAddOnLoaded = function() return true end
SecondsToTime = function(s) return math.floor(s) .. " sec" end
UnitName = function(u) if u == "player" then return ME end end
UnitLevel = function() return 80 end
UnitClass = function() return "Warrior", "WARRIOR", 1 end
UnitRace = function() return "Human", "Human", 1 end
UnitFactionGroup = function() return "Alliance", "Alliance" end
UnitSex = function() return 2 end
UnitGUID = function() end
UnitExists = function() return false end
UnitIsPlayer = function() return false end
IsShiftKeyDown = function() return false end
GetCursorPosition = function() return 0, 0 end
for _, n in ipairs({ "GetNumRaidMembers", "GetNumPartyMembers", "GetMoney", "GetCurrentMapContinent",
    "GetCurrentMapZone", "GetCurrentMapAreaID", "GetCurrentMapDungeonLevel", "FauxScrollFrame_GetOffset" }) do
    _G[n] = function() return 0 end
end
GetMapContinents = function() return "Kalimdor", "Eastern Kingdoms", "Outland", "Northrend" end
GetMapZones = function() end
for _, n in ipairs({ "PlaySound", "PlaySoundFile", "ChatFrame_OpenChat", "EasyMenu", "CloseDropDownMenus",
    "ToggleFrame", "SetMapToCurrentZone", "SetMapZoom", "SetMapByID", "WorldMapFrame_Update", "SetPortraitTexture",
    "FauxScrollFrame_Update", "FauxScrollFrame_SetOffset", "FauxScrollFrame_OnVerticalScroll",
    "ScrollFrame_OnScrollRangeChanged", "ScrollFrame_OnVerticalScroll", "UIDropDownMenu_SetWidth",
    "UIDropDownMenu_JustifyText", "UIDropDownMenu_Initialize", "UIDropDownMenu_AddButton",
    "UIDropDownMenu_SetText", "UIDropDownMenu_SetSelectedValue", "ToggleDropDownMenu", "GetItemInfo",
    "GetItemIcon", "WatchFrame_Update", "SetItemRef", "PanelTemplates_TabResize" }) do
    _G[n] = _G[n] or function() end
end
UIDropDownMenu_CreateInfo = function() return {} end

function fire(event, ...)
    for i = 1, #FRAMES do
        local f = FRAMES[i]
        if f._e[event] and f._s.OnEvent then
            local ok, err = pcall(f._s.OnEvent, f, event, ...)
            if not ok then ERRORS[#ERRORS + 1] = event .. ": " .. tostring(err) end
        end
    end
end
function advance(secs)
    local stop = NOW + secs
    while NOW < stop do
        NOW = NOW + 0.1
        for i = 1, #FRAMES do
            local f = FRAMES[i]
            if f._s.OnUpdate and f:IsVisible() then
                local ok, err = pcall(f._s.OnUpdate, f, 0.1)
                if not ok then ERRORS[#ERRORS + 1] = "OnUpdate: " .. tostring(err) end
            end
        end
    end
end

-- ── the fake realm ──
REALM = "new"                            -- new | old | off
CAMP = { zone = "Durotar", things = 29, cap = 200 }
local lastQ
function push()
    local s = CAMP and table.concat({ "S", "camp", CAMP.zone, 5, 0.4, 0.6, CAMP.things, CAMP.cap, 0, 1 }, "\t")
        or "S\tnone\t\t0\t0\t0\t0\t200\t3600\t0"
    fire("CHAT_MSG_ADDON", "WLCAMP", s, "WHISPER", ME)
end
SendAddonMessage = function(prefix, text, kind, to)
    ASKED[#ASKED + 1] = prefix .. " " .. text
    if kind ~= "WHISPER" or to ~= ME then ERRORS[#ERRORS + 1] = "addon message not to myself: " .. prefix end
    if REALM == "old" then fire("CHAT_MSG_ADDON", prefix, text, kind, ME); return end   -- echoed, as any whisper
    if prefix ~= "WLCAMP" or text ~= "Q" then return end
    if lastQ and NOW - lastQ < 2 then return end
    lastQ = NOW
    if REALM == "off" then fire("CHAT_MSG_ADDON", prefix, "X", kind, ME) else push() end
end
SendChatMessage = function(msg)
    CHAT[#CHAT + 1] = msg
    if msg == ".camp" and REALM == "old" then
        fire("CHAT_MSG_SYSTEM", "Your Warband Camp is in |cffffff00Durotar|r, with 27 of 200 things set up.")
    elseif msg:find("^%.camp place") and REALM == "new" then
        CAMP.things = CAMP.things + 1
        fire("CHAT_MSG_SYSTEM", "|cffffff00Tent|r set up (28 of 200).")
        push()
    end
end
function count(list, what) local n = 0; for _, v in ipairs(list) do if v == what then n = n + 1 end end return n end
-- which globals (and slash / popup entries) the next addon replaces
local snap
function remember()
    snap = {}
    for _, t in ipairs({ _G, SlashCmdList, StaticPopupDialogs }) do
        local c = {}
        for k, v in pairs(t) do c[k] = v end
        snap[#snap + 1] = { t, c }
    end
end
function replaced()
    local out = {}
    for _, e in ipairs(snap) do
        for k, v in pairs(e[2]) do
            if e[1][k] ~= v and not HOOKED[k] and not tostring(k):find("^LOAD_") then out[#out + 1] = tostring(k) end
        end
    end
    return table.concat(out, ", ")
end
function onScreen(words)
    for i = 1, #FRAMES do
        local f = FRAMES[i]
        if type(f._text) == "string" and f:IsVisible() and f._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):find(words, 1, true) then return true end
    end
    return false
end
'''


def load(lua, base):
    """Run every file of the addon's own .toc; returns the shared table."""
    name = os.path.basename(base)
    ns = lua.table()
    toc = open(os.path.join(base, name + ".toc"), encoding="utf-8-sig").read()
    for rel in re.findall(r"^([^#\s].*\.lua)\s*$", toc, re.M):
        path = os.path.join(base, rel.replace("\\", os.sep))
        if re.match(r"Locales\\", rel) and not os.path.exists(path):
            continue                     # a language nobody has written yet: the game skips it too
        lua.globals().LOAD_PATH = path.replace("\\", "/")
        lua.globals().LOAD_NS, lua.globals().LOAD_NAME = ns, name
        lua.execute("assert(loadfile(LOAD_PATH))(LOAD_NAME, LOAD_NS)")
    return ns


def world(order, realm, saved=None):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(STUB)
    g = lua.globals()
    g.REALM = realm
    seen = {}
    for base in order:
        g.remember()
        ns = load(lua, base)
        seen[os.path.basename(base)] = ns
        replaced = g.replaced()
    if saved:
        lua.execute("WoWLegendsPlayer_DB = " + saved)      # as after a login with saved settings
    for base in order:
        g.fire("ADDON_LOADED", os.path.basename(base))
    g.fire("PLAYER_LOGIN")
    g.fire("PLAYER_ENTERING_WORLD")
    return g, seen["WoWLegendsPlayer"], seen["WoWLegends_UI"], replaced


fails, checks = [], 0


def check(name, ok):
    global checks
    checks += 1
    if not ok:
        fails.append(name)


def open_warband(P):
    for i, t in P.tabs.items():
        if t.id == "warband":
            P.SelectTab(i)


def main():
    ui = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else UI_DEFAULT)
    if not os.path.isdir(ui):
        print("WoW Legends UI addon not found: %s" % ui)
        print("(pass the path to its WoWLegends_UI folder as the first argument)")
        return 2

    for order in ([PLAYER, ui], [ui, PLAYER]):
        tag = "Player first" if order[0] == PLAYER else "UI first"

        # ── a v1.9.0 realm ──
        g, P, U, replaced = world(order, "new")
        W = P.Warband
        check(tag + ": the second addon replaces nothing of the first (%s)" % replaced, replaced == "")
        slashes = [v.lower() for k, v in g.items() if isinstance(k, str) and k.startswith("SLASH_")]
        check(tag + ": no slash command twice", len(slashes) == len(set(slashes)) and "/wlp" in slashes)
        popups = list(g.StaticPopupDialogs.keys())
        check(tag + ": popups keep their own prefix", all(k.startswith(("WLP_", "WLUI_")) for k in popups))
        g.advance(15)
        check(tag + ": nothing typed into chat at login", len(g.CHAT) == 0)
        check(tag + ": camp known after login", W.live and W.zone == "Durotar" and W.total == 29)
        check(tag + ": the UI addon heard the same answer", U.Camp.status.props == 29)

        # open both windows on their camp pages in the same moment
        asked = g.count(g.ASKED, "WLCAMP Q")
        g.WoWLegendsPlayer_MainFrame.Show(g.WoWLegendsPlayer_MainFrame)
        open_warband(P)
        U.Main.Open("camp")
        g.advance(6)
        check(tag + ": both windows ask at most three times", g.count(g.ASKED, "WLCAMP Q") - asked <= 3)
        check(tag + ": Player tab shows the camp", g.onScreen("29 things set up, staff included"))
        check(tag + ": UI page shows the camp", g.onScreen("29 things put up"))
        check(tag + ": still nothing in chat", len(g.CHAT) == 0)

        # a prop placed from the Player tab reaches the UI page, and the reverse
        P.RunCommand(".camp place tent")
        check(tag + ": placed here, seen there", W.total == 30 and U.Camp.status.props == 30)
        U.Camp.Command(".camp place tent")
        check(tag + ": placed there, seen here", W.total == 31 and U.Camp.status.props == 31)
        g.advance(5)
        check(tag + ": both agree on screen", g.onScreen("31 things set up") and g.onScreen("31 things put up"))
        check(tag + ": no Lua error", not list(g.ERRORS.values()))
        for e in g.ERRORS.values():
            print("  ERROR", e)

        # ── camps switched off ──
        g, P, U, _ = world(order, "off")
        W = P.Warband
        g.advance(15)
        check(tag + ": off realm, known and silent", W.enabled is False and len(g.CHAT) == 0)

        # ── an older realm ──
        g, P, U, _ = world(order, "old")
        W = P.Warband
        g.advance(15)
        check(tag + ": older realm, login is silent too", W.silent and not W.live and len(g.CHAT) == 0)
        open_warband(P)
        g.advance(1)
        check(tag + ": hidden window asks nothing", len(g.CHAT) == 0)
        g.WoWLegendsPlayer_MainFrame.Show(g.WoWLegendsPlayer_MainFrame)
        g.advance(1)
        check(tag + ": opening the tab asks once in chat", list(g.CHAT.values()) == [".camp"])
        check(tag + ": and shows the answer", g.onScreen("27 of 200 things set up"))
        for _ in range(3):
            g.WoWLegendsPlayer_MainFrame.Hide(g.WoWLegendsPlayer_MainFrame)
            g.WoWLegendsPlayer_MainFrame.Show(g.WoWLegendsPlayer_MainFrame)
        g.advance(6)
        check(tag + ": reopening does not ask again", list(g.CHAT.values()) == [".camp"])
        check(tag + ": older realm, no Lua error", not list(g.ERRORS.values()))
        for e in g.ERRORS.values():
            print("  ERROR", e)

    # ── saved settings: the window comes back as it was left, in the saved language ──
    for shown, code, word in (("true", "deDE", "Begleiter"), ("false", "deDE", "Begleiter"),
                              ("true", "esES", "Compañero"), ("true", "ruRU", "Спутник")):
        g, P, U, _ = world([PLAYER, ui], "new", '{ language = "%s", frame = { shown = %s } }' % (code, shown))
        main = g.WoWLegendsPlayer_MainFrame
        check("window left %s comes back so" % shown, bool(main.IsVisible(main)) == (shown == "true"))
        main.Show(main)
        check("%s is on screen" % code, P.locale == code and g.onScreen(word))
        check("%s, no Lua error" % code, not list(g.ERRORS.values()))
        for e in g.ERRORS.values():
            print("  ERROR", e)

    for f in fails:
        print("FAILED:", f)
    print("%d/%d checks passed" % (checks - len(fails), checks))
    print("\nSIDE BY SIDE TEST:", "FAIL" if fails else "PASS")
    return 1 if fails else 0


if __name__ == "__main__":
    raise SystemExit(main())
