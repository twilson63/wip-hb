#!/usr/bin/env lua

--[[
Test Runner
Main test runner for HBOS
]]

local function run_tests()
    local test_files = {
        "tests/unit/example_test.lua",
        "tests/unit/cli/test_app.lua",
        "tests/unit/cli/test_commands.lua",
        "tests/unit/cli/test_parser.lua",
        "tests/unit/hyperbeam/test_client.lua",
        "tests/unit/ao/test_client.lua",
        "tests/unit/wallet/test_manager.lua",
        "tests/unit/utils/test_logger.lua",
        "tests/unit/config/test_manager.lua"
    }
    
    local total_tests = 0
    local passed_tests = 0
    local failed_tests = 0
    
    print("HBOS Test Suite")
    print("===============")
    print("")
    
    for _, test_file in ipairs(test_files) do
        print("Running: " .. test_file)
        
        local success, result = pcall(dofile, test_file)
        if success and result then
            local tests_run, tests_passed = result.run()
            total_tests = total_tests + tests_run
            passed_tests = passed_tests + tests_passed
            failed_tests = failed_tests + (tests_run - tests_passed)
            
            if tests_passed == tests_run then
                print("  ✓ All tests passed (" .. tests_run .. " tests)")
            else
                print("  ✗ " .. (tests_run - tests_passed) .. " tests failed")
            end
        else
            print("  ✗ Failed to load test file: " .. tostring(result))
            failed_tests = failed_tests + 1
        end
        
        print("")
    end
    
    print("Test Results:")
    print("=============")
    print("Total tests: " .. total_tests)
    print("Passed: " .. passed_tests)
    print("Failed: " .. failed_tests)
    print("")
    
    if failed_tests == 0 then
        print("✓ All tests passed!")
        os.exit(0)
    else
        print("✗ " .. failed_tests .. " test(s) failed")
        os.exit(1)
    end
end

-- Run tests
run_tests()