-- WoWLegendsPlayer/UI/Tabs/Warband.lua
-- * Warband Camp (repack v1.5.0, task #74): manage the whole camp by buttons —
-- claim/travel/visit/break, gather alts, and place props from categorized
-- dropdowns. Authored from handoffs/2026-08-09_addon_warband_tab.md.
-- State + reply parsing live in Core/Warband.lua; the prop catalogue in
-- Data/WarbandProps.lua. When the realm says camps are off, this panel greys
-- out for the session.
-- The WoW Legends UI addon has a camp section too. Both stay: this tab also
-- works without that addon and on older realms. They show the same server state.
-- Camp staff (repack v1.6.0) ride the same place dropdown as a last category;
-- they have their own server-side cap and NO readable count, so no gauge.
-- Boundaries: NO Warband Bank, NO banner picker (still unbuilt server-side).

local addonName, WLP = ...
local T, TF = WLP.T, WLP.TF

local function row(id, label, fmt, tooltip, args)
    return { id = id, label = label, format = fmt, wl = true, group = "Warband",
             tooltip = tooltip, args = args }
end

local CampRows = {
    row("wb_claim", "Claim camp", ".camp claim",
        "Found your Warband Camp on the ground you're standing on. The server refuses with a one-line reason if the spot won't work (indoors, water, city, bridge, too close to another camp, ...)."),
    row("wb_go", "Travel to camp", ".camp go",
        "Teleport to your camp. 5-minute cooldown (shared with Visit); blocked in combat, while dead, and in BGs/arenas/Pilgrim's Way."),
    row("wb_back", "Back to where I was", ".camp back",
        "After Travel or Visit, go back to exactly where you were (repack v1.8.0) - swap professions at camp, then return to your quest. One trip back per visit, within an hour, and only from the camp you travelled to. Starts the same 5-minute travel cooldown."),
    row("wb_alts", "Gather alts", ".camp alts",
        "Manually re-gather your alts at the camp (max 8). They normally gather on their own at login."),
    row("wb_visit", "Visit player", ".camp visit %s",
        "Travel to another player's camp. Shares the 5-minute cooldown with Travel. Blank = your current target.",
        { {key="name",placeholder="player",fallback="target",width=120} }),
    row("wb_list", "Nearby camps", ".camp list",
        "List camps near you - who, zone, distance - in your chat."),
}

local function warbandBuilder(parent)
    local W = WLP.Warband
    local c = WLP.colors

    -- ─── Status bar ────────────────────────────────────────────────────────
    local statusFS = WLP.FontString(parent, "OVERLAY", "GameFontNormal")
    statusFS:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -8)
    statusFS:SetWidth(640)      -- wraps before it reaches the Refresh button
    statusFS:SetJustifyH("LEFT")

    local refresh = WLP.MakeFlatButton(parent, 90, 22, T("Refresh"), { justify = "CENTER" })
    refresh:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, -6)
    refresh:SetScript("OnClick", function()
        -- silent on a WLCAMP realm; an older one can only answer in chat
        if W.silent and not W.live then WLP.RunCommand(".camp") else W.Probe(0) end
    end)

    -- ─── Body (everything below the status bar; hidden when disabled) ──────
    local body = CreateFrame("Frame", nil, parent)
    body:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -34)
    body:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)

    -- Left: camp actions
    local used = WLP.LayoutRows(body, CampRows, { yTop = 8, x = 8, columnWidth = 360,
        sectionTitle = "Your camp" })

    local breakBtn = WLP.MakeFlatButton(body, 168, 24, T("Break camp..."), { justify = "CENTER", danger = true })
    breakBtn:SetPoint("TOPLEFT", body, "TOPLEFT", 18, -(used + 4))
    breakBtn:SetScript("OnClick", function()
        -- The server itself is two-step: `.camp leave` prints its warning line,
        -- our popup then sends `.camp leave confirm`.
        WLP.RunCommand(".camp leave")
        StaticPopup_Show("WLP_CONFIRM_CAMP_LEAVE")
    end)
    breakBtn:SetScript("OnEnter", function(self)
        local tip = WLP.Tooltip()
        tip:SetOwner(self, "ANCHOR_RIGHT")
        tip:SetText(T("Break camp"), 1, 0.45, 0.45)
        tip:AddLine(T("Destroys your camp and ALL its props. Cannot be undone. Asks for confirmation."), 1, 1, 1, true)
        WLP.ShowTooltip(tip)
    end)
    breakBtn:SetScript("OnLeave", function() WLP.Tooltip():Hide() end)

    -- Right: prop placement
    local hdr = WLP.CreateSectionHeader(body, "Place props")
    hdr:SetPoint("TOPLEFT", body, "TOPLEFT", 380, -8)

    local catDD = WLP.CreateChoice(body, 170, 24, WLP.WarbandProps.CategoryNames(), "category")
    catDD:SetPoint("TOPLEFT", body, "TOPLEFT", 384, -(8 + hdr:GetHeight() + 8))

    local propDD = WLP.CreateChoice(body, 170, 24, {}, "prop")
    propDD:SetPoint("LEFT", catDD, "RIGHT", 8, 0)

    -- Category pick fills the prop list (dot-call style, matching CreateChoice).
    -- It also swaps the hint: staff obey different rules from scenery.
    local origCatSet = catDD.SetValue
    catDD.SetValue = function(v)
        origCatSet(v)
        propDD.SetChoices(v and WLP.WarbandProps.PropChoices(v) or {})
        propDD.SetValue(nil)
        if body.SetPlaceHint then body.SetPlaceHint(v and WLP.WarbandProps.IsStaff(v)) end
    end

    local placeBtn = WLP.MakeFlatButton(body, 110, 24, T("Place"), { justify = "CENTER" })
    placeBtn:SetPoint("TOPLEFT", catDD, "BOTTOMLEFT", 0, -10)
    local removeBtn = WLP.MakeFlatButton(body, 140, 24, T("Remove nearest"), { justify = "CENTER" })
    removeBtn:SetPoint("LEFT", placeBtn, "RIGHT", 8, 0)
    removeBtn:SetScript("OnClick", function() WLP.RunCommand(".camp remove") end)

    -- 3-second per-prop server cooldown -> debounce the button client-side.
    local lastPlace = 0
    placeBtn:SetScript("OnClick", function()
        local key = propDD.GetValue()
        if not key then WLP.Warn(T("pick a category and a prop first.")) return end
        if GetTime() - lastPlace < 3 then return end   -- "Steady on - one thing at a time."
        lastPlace = GetTime()
        WLP.RunCommand(".camp place " .. key)
        placeBtn.label:SetText(T("Placing..."))
        WLP.After(3, function() placeBtn.label:SetText(T("Place")) end)
    end)

    -- Rotate (repack v1.7.0): turns the prop nearest you (within 10 yd) in
    -- place. Since v1.8.0 it turns camp staff too - except guards, which
    -- wander. Shares the placing cooldown server-side ("Give it a moment.").
    local function rotateBtn(label, arg, anchor, tipText)
        local b = WLP.MakeFlatButton(body, 84, 22, T(label), { justify = "CENTER" })
        b:SetPoint(unpack(anchor))
        b:SetScript("OnClick", function() WLP.RunCommand(".camp rotate" .. (arg and (" " .. arg) or "")) end)
        b:SetScript("OnEnter", function(self)
            local tip = WLP.Tooltip()
            tip:SetOwner(self, "ANCHOR_RIGHT")
            tip:SetText(T(label), 1, 0.82, 0.30)
            tip:AddLine(T(tipText), 1, 1, 1, true)
            tip:AddLine(T("Turns the prop nearest you (within 10 yd) without moving it. On repack v1.8.0+ it turns your banker, merchant, barmaid or steward too when you stand next to them; guards wander, so they are left as they are."), 0.7, 0.7, 0.7, true)
            WLP.ShowTooltip(tip)
        end)
        b:SetScript("OnLeave", function() WLP.Tooltip():Hide() end)
        return b
    end
    local rotL = rotateBtn("Turn left", "left", { "TOPLEFT", placeBtn, "BOTTOMLEFT", 0, -8 },
        "45 degrees to the left.")
    local rotR = rotateBtn("Turn right", "right", { "LEFT", rotL, "RIGHT", 6, 0 },
        "45 degrees to the right.")
    rotateBtn("Face me", "face", { "LEFT", rotR, "RIGHT", 6, 0 },
        "Turns it to face you.")

    local placeHint = WLP.FontString(body, "OVERLAY", "GameFontDisableSmall")
    -- Width only, never a second anchor: "RIGHT" pins the string's vertical
    -- centre to the middle of the body, which squeezes it to ONE truncated
    -- line ("...") on the 3.3.5 client (PTR client test, 2026-10-15). With a
    -- fixed width and no height the client wraps it and grows it downwards.
    placeHint:SetPoint("TOPLEFT", rotL, "BOTTOMLEFT", -4, -8)
    placeHint:SetWidth(360)
    placeHint:SetJustifyH("LEFT")
    placeHint:SetJustifyV("TOP")

    local PROP_HINT = T("Props appear IN FRONT of you - face where you want it before clicking Place. "
        .. "Bigger props land further out; stand on a table to place at table height. "
        .. "You must be within 32 yd of the camp centre, on the ground.")
    -- Staff are counted separately from props server-side, and nothing reports
    -- how many you have - so no gauge, and the cap only shows up as a refusal.
    local STAFF_HINT = TF("Camp staff are people, not scenery: up to %d of them, counted separately from your props "
        .. "(the gauge above does not move). Guards take YOUR faction and defend the camp; "
        .. "the banker, merchant, barmaid and steward are neutral, so any visitor can use them "
        .. "(the steward can repair, keep a mailbox, cure resurrection sickness and reset dungeons - "
        .. "whichever the server owner leaves on). "
        .. "Remove nearest sends one away too, and the Turn buttons face them (not guards, repack v1.8.0+).",
        WLP.WarbandProps.staffCap or 6)
    function body.SetPlaceHint(isStaff)
        placeHint:SetText(isStaff and STAFF_HINT or PROP_HINT)
    end
    body.SetPlaceHint(false)

    -- ─── Facts footer ──────────────────────────────────────────────────────
    local facts = WLP.FontString(body, "OVERLAY", "GameFontNormalSmall")
    facts:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 8, 8)
    facts:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -8, 8)
    -- Two bottom anchors give a width but no room to grow: the 3.3.5 client
    -- kept 2 lines, cut the 2nd with "..." and dropped the Cooldowns line
    -- (PTR client screenshot, 2026-11-05). An explicit height fixes the box.
    facts:SetHeight(70)
    facts:SetJustifyH("LEFT")
    facts:SetJustifyV("BOTTOM")
    facts:SetText(c.muted
        .. T("The camp belongs to your ACCOUNT - every character shares it. Others see it only within 40 yd; "
        .. "friends can walk right in, no invite needed. Your alts gather there at login (max 8) and stroll "
        .. "around - whisper an alt 'follow' (a bot whisper, not a dot-command) to take it adventuring.")
        .. "\n" .. T("Cooldowns: Travel / Visit share 5 min; placing has a 3 s per-prop breather.") .. c.reset)

    -- ─── Disabled view (camps are off) ────────────────────────────────────
    local disabledFS = WLP.CreateParagraph(parent, 8, -60, 740, "GameFontNormal")
    disabledFS:SetText(c.danger .. T("Warband Camps are not enabled on this realm.") .. c.reset
        .. "\n\n" .. c.muted .. T("The server owner can turn them on in mod_wowlegends.conf. This panel wakes up on its own once they are.") .. c.reset)
    disabledFS:Hide()

    -- ─── State -> UI ───────────────────────────────────────────────────────
    local function render()
        if W.probed and W.enabled == false then
            body:Hide(); disabledFS:Show()
            statusFS:SetText(c.danger .. T("Warband Camps: disabled") .. c.reset)
            return
        end
        disabledFS:Hide(); body:Show()
        if not W.probed then
            statusFS:SetText(c.muted .. T("Camp: checking... (or hit Refresh)") .. c.reset)
        elseif W.hasCamp == false then
            local wait = W.claimAt and (W.claimAt - GetTime()) or 0
            statusFS:SetText(c.label .. T("Camp:") .. " " .. c.reset
                .. (wait > 0 and TF("none - you can claim a new one in %s", SecondsToTime(wait))
                    or T("none yet - stand somewhere nice in the open world and Claim.")))
        else
            -- A WLCAMP realm reports props and staff as ONE number while its cap
            -- counts props only, so "N of cap" would be wrong there.
            local things
            if W.total then
                things = W.total == 1 and T("1 thing set up, staff included")
                    or TF("%d things set up, staff included", W.total)
                if W.cap then things = things .. " " .. TF("(room for %d props)", W.cap) end
            elseif W.count and W.cap then
                things = TF("%d of %d things set up", W.count, W.cap)
            elseif W.count then
                things = TF("%d things set up", W.count)
            else
                things = T("contents unknown")
            end
            -- Staff have no gauge (the server reports no count) - the only
            -- honest thing to show is that the last hire hit the cap.
            local staff = W.staffFull
                and (c.danger .. "  -  " .. TF("camp staff full (%d) - Remove nearest to free a place",
                     W.staffCap or WLP.WarbandProps.staffCap or 6) .. c.reset)
                or ""
            statusFS:SetText(c.label .. T("Camp:") .. " " .. c.reset .. c.accent .. (W.zone or "?") .. c.reset
                .. c.muted .. "  -  " .. things .. c.reset .. staff)
        end
    end
    W.OnChange(render)
    parent:HookScript("OnShow", function() W.SetTabVisible(true); render() end)
    parent:HookScript("OnHide", function() W.SetTabVisible(false) end)
    render()
end

WLP.RegisterTab({
    id = "warband", label = "Warband", wl = true,
    builder = warbandBuilder,
})
