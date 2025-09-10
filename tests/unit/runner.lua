#!/usr/bin/env lua

--[[
Unit Test Runner
Runs all unit tests
]]

local function run_unit_tests()
    -- Simple test framework
    local tests = {}
    local passed = 0
    local failed = 0
    
    -- Add test functions
    local function test(name, func)
        table.insert(tests, {name = name, func = func})
    end
    
    local function assert_equal(actual, expected, message)
        if actual ~= expected then
            error((message or "Assertion failed") .. 
                  ": expected " .. tostring(expected) .. 
                  ", got " .. tostring(actual))
        end
    end
    
    local function assert_true(value, message)
        if not value then
            error((message or "Assertion failed") .. ": expected true, got " .. tostring(value))
        end
    end
    
    local function assert_false(value, message)
        if value then
            error((message or "Assertion failed") .. ": expected false, got " .. tostring(value))
        end
    end
    
    -- Make test functions available globally
    _G.test = test
    _G.assert_equal = assert_equal
    _G.assert_true = assert_true
    _G.assert_false = assert_false
    
    print("Running unit tests...")
    print("")
    
    -- Run all tests
    for _, test_case in ipairs(tests) do
        local success, err = pcall(test_case.func)
        if success then
            print("✓ " .. test_case.name)
            passed = passed + 1
        else
            print("✗ " .. test_case.name .. ": " .. tostring(err))
            failed = failed + 1
        end
    end
    
    print("")
    print("Unit test results:")
    print("Passed: " .. passed)
    print("Failed: " .. failed)
    
    return passed + failed, passed
end

return {
    run = run_unit_tests
}