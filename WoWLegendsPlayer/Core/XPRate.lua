-- WoWLegendsPlayer/Core/XPRate.lua
-- Your XP rate and the realm's cap, read from the server's own [XP] lines.
--
-- The cap is announced at login and in the refusal of a rate above it; it is
-- NOT in the answer to `.xp view`. A /reload brings no login lines, so the last
-- cap heard is remembered per realm. Until one is heard: 10, the module default.
-- Owners can raise it (repack v1.9.0's App goes up to 100).

local addonName, WLP = ...

local X = { DEFAULT_CAP = 10, MAX_CAP = 1000, rate = nil }
WLP.XPRate = X

local callbacks = {}
function X.OnChange(fn) table.insert(callbacks, fn) end
local function notify()
    for _, fn in ipairs(callbacks) do pcall(fn) end
end

local function realm() return (GetRealmName and GetRealmName()) or "?" end

function X.Cap()
    local caps = WLP.db and WLP.db.xpCaps
    return caps and caps[realm()] or X.DEFAULT_CAP
end

-- Both languages the module ships its lines in. "%d+%.?%d*" because the number
-- ends the sentence: "... limit is 100."
local NUM = "(%d+%.?%d*)"
local CAP_LINES  = { "maximum rate limit is " .. NUM, "ximo de XP es " .. NUM }
local RATE_LINES = { "current XP rate is " .. NUM, "updated your XP rate to " .. NUM,
                     "XP rate to the default value of " .. NUM,
                     "experiencia actual es " .. NUM, "actualizado tu XP a " .. NUM }

local function first(msg, patterns)
    for _, p in ipairs(patterns) do
        local n = tonumber(msg:match(p) or "")
        if n then return n end
    end
end

-- Returns true if it was one of the module's lines.
function X.ParseSystem(msg)
    if type(msg) ~= "string" or not msg:find("[XP]", 1, true) then return false end
    local cap = first(msg, CAP_LINES)
    if cap then
        if WLP.db and cap >= 1 and cap <= X.MAX_CAP then
            WLP.db.xpCaps = WLP.db.xpCaps or {}
            WLP.db.xpCaps[realm()] = cap
        end
        notify(); return true
    end
    local rate = first(msg, RATE_LINES)
    if rate then
        X.rate = rate
        notify(); return true
    end
    return false
end

local listener = CreateFrame("Frame")
listener:RegisterEvent("CHAT_MSG_SYSTEM")
listener:SetScript("OnEvent", function(_, _, msg) X.ParseSystem(msg) end)
