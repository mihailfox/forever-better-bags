local script = arg and arg[0] or "tests/run.lua"
local root = script:match("^(.*)/") or "."
package.path = root .. "/?.lua;" .. root .. "/?/init.lua;" .. package.path

require("tests.test_item_families")
require("tests.test_database")

print("All Forever Better Bags tests passed.")
