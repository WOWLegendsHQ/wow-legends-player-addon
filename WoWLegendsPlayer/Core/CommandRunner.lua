-- WoWLegendsPlayer/Core/CommandRunner.lua
-- The single chokepoint for sending commands. Two kinds:
--   • dot-commands (.xp / .companion / .hardcore / .playerbots) → run as you
--   • bot orders ($word) → whisper one bot, or party/raid chat for all your bots

local addonName, WLP = ...
local T, TF = WLP.T, WLP.TF

-- Deliver a dot-command. AzerothCore (like TrinityCore) intercepts messages
-- that begin with the command prefix in the chat handler BEFORE they are
-- broadcast, so SendChatMessage("SAY") runs the command silently — no public
-- SAY line appears, only the server's response.
function WLP._ExecuteRaw(line)
    if WLP.IsBlank(line) then return end
    SendChatMessage(line, "SAY")
    WLP.PushHistory(line)
end

-- Public entry. opts.hardcore=true always pops the loud permadeath popup;
-- opts.danger=true (and the global confirm toggle) pops the generic confirm.
-- Either dialog runs _ExecuteRaw on accept.
function WLP.RunCommand(line, opts)
    if WLP.IsBlank(line) then return end
    opts = opts or {}
    -- Hardcore opt-in is irreversible — always confirm, regardless of the toggle.
    if opts.hardcore then
        local dialog = StaticPopup_Show("WLP_CONFIRM_HARDCORE", UnitName("player") or T("this character"))
        if dialog then dialog.data = line end
        return
    end
    local wantConfirm = opts.danger and (not WLP.db or WLP.db.confirmDanger ~= false)
    if wantConfirm then
        local dialog = StaticPopup_Show("WLP_CONFIRM_CMD", line)
        if dialog then dialog.data = line end
        return
    end
    WLP._ExecuteRaw(line)
end

-- Spoken lines (repack v1.6.0 natural-language LFG). Unlike a dot-command,
-- this one is REALLY said out loud: the server only listens for it on
-- CHAT_MSG_SAY / CHAT_MSG_YELL, and nearby bots (default 100 yd) answer by
-- whisper. Nothing is prefixed, nothing is hidden - what you send is what the
-- zone sees.
function WLP.RunSay(line)
    if WLP.IsBlank(line) then return end
    SendChatMessage(WLP.Trim(line), "SAY")
    WLP.PushHistory(line)
end

-- Bot orders use the '$' command prefix (WL sets AiPlayerbot.CommandPrefix="$")
-- and are delivered as chat: PARTY/RAID to command ALL your bots at once, or
-- WHISPER to order a single targeted bot. A plain (no-$) whisper would feed the
-- bot's AI chat instead of issuing an order, so we always force a leading '$'.
--   scope "all"     → RAID if you are in a raid, else PARTY (every bot you own)
--   scope "whisper" → the targeted bot (or opts.bot)
-- Default scope comes from the shared selector (WLP.GetBotScope()).
function WLP.RunBotOrder(text, opts)
    if WLP.IsBlank(text) then return end
    opts = opts or {}
    text = WLP.Trim(text)
    if text:sub(1, 1) ~= "$" then text = "$" .. text end
    local scope = opts.scope or WLP.GetBotScope() or "all"
    if scope == "whisper" then
        local bot = opts.bot
        if WLP.IsBlank(bot) then bot = UnitName("target") end
        if WLP.IsBlank(bot) then WLP.Warn(T("no bot targeted - target a bot to whisper the order, or switch scope to All my bots.")); return end
        SendChatMessage(text, "WHISPER", nil, bot)
    else
        local inRaid  = GetNumRaidMembers and GetNumRaidMembers() > 0
        local inParty = GetNumPartyMembers and GetNumPartyMembers() > 0
        if not inRaid and not inParty then
            -- Solo: a PARTY/RAID line is silently dropped, so the order would
            -- vanish with no feedback. Tell the player what to do instead.
            WLP.Warn(T("you have no group - \"All my bots\" orders need your bots in your party/raid. Add bots (Party tab), or switch scope to Targeted bot (whisper)."))
            return
        end
        SendChatMessage(text, inRaid and "RAID" or "PARTY")
    end
    WLP.PushHistory(text)   -- store clean so History can re-run it
end

-- Build a command string from a def + a table of arg values keyed by arg.key.
-- Returns (string) or (nil, errorMessage).
function WLP.BuildLine(def, values)
    if not def or not def.format then return nil, T("no command") end
    local args = def.args or {}
    if #args == 0 then return def.format end

    local resolved = {}
    for i, arg in ipairs(args) do
        local v = WLP.ResolveArg(values and values[arg.key], arg)
        if WLP.IsBlank(v) then
            if arg.optional then
                v = arg.default or ""
            else
                return nil, TF("missing: %s", T(arg.placeholder or arg.key))
            end
        end
        if arg.numeric and not WLP.IsBlank(v) then
            local n = tonumber(v)
            if not n then return nil, TF("%s must be a number", T(arg.placeholder or arg.key)) end
            v = tostring(n)
        end
        resolved[i] = v
    end

    -- Drop trailing blank optionals so the line stays tidy.
    while #resolved > 0 and resolved[#resolved] == "" do resolved[#resolved] = nil end

    local placeholders = 0
    for _ in def.format:gmatch("%%s") do placeholders = placeholders + 1 end

    if #resolved == placeholders then
        return string.format(def.format, unpack(resolved))
    else
        local padded = {}
        for i = 1, placeholders do padded[i] = resolved[i] or "" end
        local line = string.format(def.format, unpack(padded))
        return (line:gsub("%s+$", ""))
    end
end

-- Preview the command with <placeholders> shown for unfilled args. Bot orders
-- (def.send=="bot") are shown with the '$' prefix the server expects.
function WLP.PreviewLine(def, values)
    local line = def.format or ""
    for _, arg in ipairs(def.args or {}) do
        local v = values and values[arg.key]
        local sub = (v and v ~= "" and v) or ("<" .. T(arg.placeholder or arg.key) .. ">")
        line = line:gsub("%%s", sub:gsub("%%", "%%%%"), 1)
    end
    if def.send == "bot" and line:sub(1, 1) ~= "$" then line = "$" .. line end
    return line
end
