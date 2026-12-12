-- WoWLegendsPlayer/Core/Warband.lua
-- Warband Camp state: a small session-cached table the Warband tab renders from.
--
-- Two sources, best first:
--   1. WLCAMP addon messages (repack v1.9.0+): we whisper "Q" to ourselves, the
--      server swallows it and answers "S ..." (or "X" = camps are off), and
--      pushes a fresh S after every change to the camp. Nothing reaches chat.
--      The WoW Legends UI addon speaks the same protocol. The two never get in
--      each other's way: both hear every answer, whoever asked.
--   2. Older realms never answer Q. There we parse the CHAT_MSG_SYSTEM replies
--      to `.camp` commands (literal v1.5.0+ strings, |cffxxxxxx..|r stripped).
--      `.camp` prints a paragraph in the player's chat, so it is sent only once
--      the Warband tab is really on screen - never at login.

local addonName, WLP = ...

local W = {
    probed  = false,   -- have we heard ANY camp status yet this session
    live    = false,   -- the realm speaks WLCAMP: chat lines no longer count
    silent  = false,   -- Q went unanswered: an older realm, use `.camp`
    total   = nil,     -- live only: props + staff together (the server's sum)
    claimAt = nil,     -- live only: GetTime() at which a new claim is allowed
    enabled = nil,     -- false only after the literal not-enabled line
    hasCamp = nil,
    zone    = nil,
    count   = nil,     -- props placed (older realms only)
    cap     = nil,     -- prop cap; nil = unlimited (MaxProps=0) or unknown
    -- Camp staff (v1.6.0): the server never reports how many you have, only
    -- that you hit the cap. No gauge is possible until it does.
    staffFull = false,
    staffCap  = nil,   -- learned from the cap refusal only
}
WLP.Warband = W

-- UI refresh hooks (the tab registers one).
local callbacks = {}
function W.OnChange(fn) table.insert(callbacks, fn) end
local function notify()
    for _, fn in ipairs(callbacks) do pcall(fn) end
end

local function strip(msg)
    return (msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- ─── WLCAMP (silent) ───────────────────────────────────────────────────────
local PREFIX    = "WLCAMP"
local ASK_GAP   = 2.1    -- the server takes one Q per 2 s and drops extras
local ASK_WAIT  = 4      -- no answer after this long = an older realm
local lastAsk, askQueued = nil, false

-- `.camp` as a chat command, no history entry. Older realms only.
local function chatProbe(delay)
    WLP.After(delay or 0, function()
        if not W.live then SendChatMessage(".camp", "SAY") end
    end)
end

local function ask()
    local now = GetTime()
    if lastAsk and now - lastAsk < ASK_GAP then
        if not askQueued then
            askQueued = true
            WLP.After(ASK_GAP - (now - lastAsk) + 0.05, function() askQueued = false; ask() end)
        end
        return
    end
    lastAsk = now
    SendAddonMessage(PREFIX, "Q", "WHISPER", UnitName("player"))
end

-- The tab reports whether it is on screen; only then may an older realm be
-- asked in chat, and by itself only once per session.
local tabVisible, chatAsked = false, false
local function chatProbeOnce()
    if W.live or not W.silent or not tabVisible or chatAsked or W.probed then return end
    chatAsked = true
    chatProbe(0)
end

function W.SetTabVisible(on)
    tabVisible = on and true or false
    if not tabVisible then return end
    if W.silent and not W.live then chatProbeOnce() else W.Probe(0) end
end

-- Fetch a fresh state. Delay lets claim/leave settle server-side.
function W.Probe(delay)
    if W.silent and not W.live then chatProbe(delay); return end
    WLP.After(delay or 0, function()
        ask()
        if W.live then return end
        WLP.After(ASK_WAIT, function()
            if W.live or W.silent then return end
            W.silent = true
            chatProbeOnce()
            notify()
        end)
    end)
end

-- One WLCAMP payload (the part after the prefix). Returns true if it was state.
--   S  state zone areaId x y props maxProps claimCdSecs inCamp   |   X
-- K / L answers (catalogue, camps to visit) belong to the WoW Legends UI addon,
-- and "Q" is our own request echoed by a realm without the server half.
function W.ParseAddon(payload)
    if type(payload) ~= "string" then return false end
    if payload == "X" then
        W.live, W.probed, W.enabled = true, true, false
        notify(); return true
    end
    if payload:sub(1, 2) ~= "S\t" then return false end
    local f = { strsplit("\t", payload) }
    local was = W.total
    W.live, W.probed, W.enabled = true, true, true
    W.hasCamp = f[2] == "camp"
    W.count = nil
    local cap = tonumber(f[8]) or 0
    W.cap = cap > 0 and cap or nil            -- 0 = the owner set no limit
    local cd = tonumber(f[9]) or 0
    W.claimAt = cd > 0 and (GetTime() + cd) or nil
    if W.hasCamp then
        W.zone  = f[3] ~= "" and f[3] or nil
        W.total = tonumber(f[7]) or 0
        -- something was taken down: there may be room for staff again
        if was and W.total < was then W.staffFull = false end
    else
        W.zone, W.total, W.staffFull = nil, nil, false
    end
    notify(); return true
end

-- Parse one system line. Returns true if it was a Warband line.
-- NOTE: the "N of M" status form MUST be tried before the unlimited form —
-- "with (%d+) things set up" would otherwise swallow "with 12 of 200 things
-- set up" and mis-capture the zone.
function W.ParseSystem(msg)
    if type(msg) ~= "string" then return false end
    msg = strip(msg)

    -- On a WLCAMP realm the server pushes the state; from chat we still need
    -- only what that state does not carry: the staff cap refusal.
    if W.live then
        local cap = msg:match("You already have (%d+) at your camp")
        if cap then
            W.staffFull, W.staffCap = true, tonumber(cap)
            notify(); return true
        end
        if msg:find("takes up position at your camp", 1, true) or msg:find("will arrive shortly", 1, true) then
            W.staffFull = false
            notify(); return true
        end
        return false
    end

    if msg:find("Warband Camps are not enabled", 1, true) then
        W.probed, W.enabled = true, false
        notify(); return true
    end
    if msg:find("You have no Warband Camp yet", 1, true) then
        W.probed, W.enabled, W.hasCamp = true, true, false
        W.zone, W.count, W.cap = nil, nil, nil
        notify(); return true
    end

    local zone, n, m = msg:match("Your Warband Camp is in (.-), with (%d+) of (%d+) things set up")
    if zone then
        W.probed, W.enabled, W.hasCamp = true, true, true
        W.zone, W.count, W.cap = zone, tonumber(n), tonumber(m)
        notify(); return true
    end
    local zone2, n2 = msg:match("Your Warband Camp is in (.-), with (%d+) things set up")
    if zone2 then
        W.probed, W.enabled, W.hasCamp = true, true, true
        W.zone, W.count, W.cap = zone2, tonumber(n2), nil
        notify(); return true
    end

    -- Place success: "<Label> set up (N of M)." / "<Label> set up (N so far)."
    local pn, pm = msg:match("set up %((%d+) of (%d+)%)")
    if pn then
        W.enabled, W.hasCamp = true, true
        W.count, W.cap = tonumber(pn), tonumber(pm)
        notify(); return true
    end
    local ps = msg:match("set up %((%d+) so far%)")
    if ps then
        W.enabled, W.hasCamp = true, true
        W.count = tonumber(ps)          -- cap unchanged (unlimited realms)
        notify(); return true
    end

    -- Camp staff (repack v1.6.0). They live in their own server table with
    -- their own cap, so they must NOT touch W.count/W.cap — the prop gauge
    -- would drift. Nothing reports how many staff you have, so the only state
    -- we can hold is "the last place attempt hit the cap".
    -- "<Label> takes up position at your camp." / "<Label> will arrive shortly."
    local hired = msg:match("(.+) takes up position at your camp")
        or msg:match("(.+) will arrive shortly")
    if hired then
        W.enabled, W.hasCamp = true, true
        W.staffFull = false
        notify(); return true
    end

    -- Staff cap: "You already have 6 at your camp. Send one away with .camp remove first."
    local staffCap = msg:match("You already have (%d+) at your camp")
    if staffCap then
        W.enabled, W.hasCamp = true, true
        W.staffFull, W.staffCap = true, tonumber(staffCap)
        notify(); return true
    end

    -- Cap reached: "Your camp is full (N things)."
    local full = msg:match("Your camp is full %((%d+) things%)")
    if full then
        W.enabled, W.hasCamp = true, true
        W.count = tonumber(full)
        if W.cap == nil then W.cap = tonumber(full) end
        notify(); return true
    end

    -- Claim success: "This ground is yours. Your Warband Camp is founded ..."
    if msg:find("This ground is yours", 1, true) then
        W.enabled, W.hasCamp = true, true
        W.Probe(2)                      -- fetch zone + counts
        notify(); return true
    end

    return false
end

-- ─── Wiring ────────────────────────────────────────────────────────────────
local listener = CreateFrame("Frame")
listener:RegisterEvent("CHAT_MSG_SYSTEM")
listener:RegisterEvent("CHAT_MSG_ADDON")
listener:SetScript("OnEvent", function(_, event, a1, a2, a3, a4)
    if event == "CHAT_MSG_ADDON" then
        -- the server whispers as the player himself; nobody else can do that
        if a1 == PREFIX and a3 == "WHISPER" and a4 == UnitName("player") then W.ParseAddon(a2) end
        return
    end
    W.ParseSystem(a1)
end)

-- One silent question per session, shortly after login so the world is settled.
WLP.AddLogin(function() W.Probe(5) end)
