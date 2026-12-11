local script = arg and arg[0] or "tests/run.lua"
local root = script:match("^(.*)/") or "."
package.path = root .. "/?.lua;" .. root .. "/?/init.lua;" .. package.path

require("tests.test_item_families")
require("tests.test_database")
require("tests.test_item_manager")
require("tests.test_stack_split")
require("tests.test_item_hotkeys")
require("tests.test_storage")
require("tests.test_bank_storage")
require("tests.test_bank_actions")
require("tests.test_guild_bank")
require("tests.test_guild_bank_transfer")
require("tests.test_transfer")

print("All Forever Better Bags tests passed.")
