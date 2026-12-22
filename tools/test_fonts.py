#!/usr/bin/env python3
"""Russian on a client that is not Russian (Core/Fonts.lua).

The normal font of those clients has no Cyrillic letters, so every Russian text
must sit in the chat font, and shared frames (tooltip, popup) must be left as
they were. On a Russian client, and in every other language, nothing changes.

    python tools/test_fonts.py
"""
import os, re, sys
from lupa import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.abspath(os.path.join(HERE, "..", "WoWLegendsPlayer")).replace("\\", "/")
SRC = open(os.path.join(HERE, "harness.lua"), encoding="utf-8").read()
bad = 0


def check(what, ok, more=""):
    global bad
    bad += not ok
    print(("ok    " if ok else "FAIL  ") + what + ("  " + str(more) if more and not ok else ""))


def world(client, setting=None):
    lua = LuaRuntime(unpack_returned_tuples=True)
    g = lua.globals()
    g.BASE, g.LOCALE, g.SETTING = ADDON, client, setting
    # Count what lands in the shared tooltip.
    lua.execute(SRC.replace("GameTooltip = newFrame()",
        "GameTooltip = newFrame(); SHARED = 0\n"
        "GameTooltip.AddLine = function(s) SHARED = SHARED + 1; return s end"))
    check("%s client, setting %s: no Lua errors" % (client, setting),
          not len(g.RESULT.errors) and not len(g.RESULT.click_errors),
          list(g.RESULT.errors.values()) + list(g.RESULT.click_errors.values()))
    return lua, g


def texts(g):
    return [(f._text, f._file) for f in g.ALL_FRAMES.values() if f._isText and isinstance(f._text, str)]


cyr = lambda s: re.search("[\u0400-\u04ff]", s)
chat = lambda f: bool(f) and "ARIALN" in f

lua, g = world("enUS", "ruRU")
t = [(s, f) for s, f in texts(g) if cyr(s)]
check("Russian is on screen", g.WLP_TEST.locale == "ruRU" and len(t) > 150, len(t))
check("every Russian text is in the chat font", all(chat(f) for _, f in t), [s for s, f in t if not chat(f)][:5])
check("the shared tooltip is not used", g.SHARED == 0, g.SHARED)
lua.execute("""
  local P = WLP_TEST
  local function part(o) return setmetatable({ obj = o }, { __index = {
    GetFontObject = function(s) return s.obj end, SetFontObject = function(s, o) s.obj = o end } }) end
  local b = { n = GameFontNormal, h = GameFontHighlight,
    GetNormalFontObject = function(s) return s.n end, SetNormalFontObject = function(s, o) s.n = o end,
    GetHighlightFontObject = function(s) return s.h end, SetHighlightFontObject = function(s, o) s.h = o end }
  for _, n in ipairs({ "GameFontNormal", "GameFontHighlight" }) do
    _G[n].GetFont = function() return "Fonts\\\\FRIZQT__.TTF", 12, "" end
    _G[n].GetTextColor = function() return 1, 1, 1 end
  end
  local d = { text = part(GameFontHighlight), button1 = b, which = "WLP_CONFIRM_CAMP_LEAVE" }
  local def = StaticPopupDialogs[d.which]
  def.OnShow(d); SHOWN = d.text.obj:GetFont() .. b.n:GetFont() .. b.h:GetFont()
  def.OnShow(d); def.OnHide(d)
  RESTORED = d.text.obj == GameFontHighlight and b.n == GameFontNormal and b.h == GameFontHighlight
  ALLFOUR = true
  for _, p in pairs(StaticPopupDialogs) do if not (p.OnShow and p.OnHide) then ALLFOUR = false end end
""")
check("popup: chat font while it is open", g.SHOWN.count("ARIALN") == 3, g.SHOWN)
check("popup: the client's fonts are back afterwards", g.RESTORED)
check("every popup of the addon does this", g.ALLFOUR)

for client, setting in (("ruRU", None), ("enUS", None), ("deDE", None), ("esMX", None)):
    lua, g = world(client, setting)
    names = set(g.WLP_TEST.localeNames.values()) | {"", g.WLP_TEST.T("Language: auto")}
    wrong = [s for s, f in texts(g) if chat(f) and s not in names]
    check("%s: only the language box uses the chat font" % client, not wrong, wrong[:5])
    check("%s: the shared tooltip is used" % client, g.SHARED > 0)
    box = [f for s, f in texts(g) if s == "Русский"]
    check("%s: the language box shows Русский in the chat font" % client, box and all(chat(f) for f in box), box)
    if client == "esMX":
        check("esMX gets the Spanish file", g.WLP_TEST.locale == "esES" and g.WLP_TEST.T("Favorites") == "Favoritos")

print("RESULT:", "FAIL" if bad else "PASS")
sys.exit(1 if bad else 0)
