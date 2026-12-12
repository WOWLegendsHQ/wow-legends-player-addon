#!/usr/bin/env python3
"""Unit test of the XP cap / rate reader (Core/XPRate.lua).

The cap line ends in a full stop right after the number ("... limit is 100."),
owners can set fractions, and the module ships the lines in two languages.
The strings are the ones in mod-individual-xp's acore_string SQL.

    pip install lupa
    python tools/test_xp.py
"""
import os
from lupa import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.abspath(os.path.join(HERE, "..", "WoWLegendsPlayer")).replace("\\", "/")

lua = LuaRuntime(unpack_returned_tuples=True)
g = lua.globals()
g.BASE = BASE
lua.execute(r'''
CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
REALM = "One"
GetRealmName = function() return REALM end
WLP = { db = {} }
assert(loadfile(BASE .. "/Core/XPRate.lua"))("WoWLegendsPlayer", WLP)
''')
X = g.WLP.XPRate
say = X.ParseSystem
fails, checks = [], 0


def check(name, ok):
    global checks
    checks += 1
    if not ok:
        fails.append(name)


check("10 until heard", X.Cap() == 10)
check("cap 100", say("|cffffffff[XP] The maximum rate limit is 100.|r") and X.Cap() == 100)
check("cap 2.5", say("|cffffffff[XP] The maximum rate limit is 2.5.|r") and X.Cap() == 2.5)
check("cap, Spanish", say("|cffffffff[XP] El l\u00edmite m\u00e1ximo de XP es 50.|r") and X.Cap() == 50)
g.REALM = "Two"
check("caps are per realm", X.Cap() == 10)
g.REALM = "One"
check("and kept", X.Cap() == 50)
check("rate at login", say("|cffffffff[XP] Your current XP rate is 3.|r") and X.rate == 3)
check("rate set", say("[XP] You have updated your XP rate to 7.5.") and X.rate == 7.5)
check("rate reset", say("[XP] You have restored your XP rate to the default value of 1.") and X.rate == 1)
check("cap untouched by rates", X.Cap() == 50)
check("the minimum line is neither", not say("[XP] The minimum rate limit is 1.") and X.Cap() == 50 and X.rate == 1)
check("other lines ignored", not say("The maximum rate limit is 900.") and X.Cap() == 50)
check("nonsense cap ignored", say("[XP] The maximum rate limit is 0.") and X.Cap() == 50)

for f in fails:
    print("FAILED:", f)
print("%d/%d checks passed" % (checks - len(fails), checks))
print("\nXP TEST:", "FAIL" if fails else "PASS")
raise SystemExit(1 if fails else 0)
