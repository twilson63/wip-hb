#!/usr/bin/env lua

-- Add src directory to Lua path
package.path = "./src/?.lua;./src/?/init.lua;" .. package.path

-- Load and run tests
local test_http = require('tests.hyperbeam.http.test_http_client')
local success = test_http.run_all()

print("\nTest runner completed.")
os.exit(success and 0 or 1)