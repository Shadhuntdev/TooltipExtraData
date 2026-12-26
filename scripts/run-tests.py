#!/usr/bin/env python3
"""
Runs the TooltipExtraData Lua tests with an embedded Lua 5.1 (no Lua install needed).

    pip install lupa
    python scripts/run-tests.py

Each tests/*.lua file is executed with the addon folder as working directory.
"""
import glob
import os
import sys

try:
    import lupa.lua51 as lupa
except ImportError:
    sys.exit("Install lupa first:  pip install lupa")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

failed = False
for path in sorted(glob.glob("tests/*_test.lua")):
    print("==", path)
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    if lua.eval("_VERSION") != "Lua 5.1":
        sys.exit("lupa did not provide Lua 5.1")
    try:
        lua.execute('assert(loadfile("%s"))()' % path.replace("\\", "/"))
    except lupa.LuaError as err:
        print("ERROR:", err)
        failed = True

sys.exit(1 if failed else 0)
