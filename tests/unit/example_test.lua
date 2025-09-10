--[[
Example Unit Test
Simple example demonstrating the test framework
]]

-- Simple test suite that works with the existing runner structure
local TestSuite = {}

function TestSuite.run()
    local tests_run = 0
    local tests_passed = 0
    
    print("Running Example Unit Tests")
    print("--------------------------")
    
    -- Test 1: Basic assertion
    tests_run = tests_run + 1
    local result1 = 2 + 2
    if result1 == 4 then
        print("  ✓ Basic math test passed")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Basic math test failed")
    end
    
    -- Test 2: String operations
    tests_run = tests_run + 1
    local str = "Hello, HBOS!"
    if str:find("HBOS") then
        print("  ✓ String contains test passed")
        tests_passed = tests_passed + 1
    else
        print("  ✗ String contains test failed")
    end
    
    -- Test 3: Table operations
    tests_run = tests_run + 1
    local tbl = {a = 1, b = 2, c = 3}
    if tbl.a == 1 and tbl.b == 2 and tbl.c == 3 then
        print("  ✓ Table access test passed")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Table access test failed")
    end
    
    -- Test 4: Function definition and execution
    tests_run = tests_run + 1
    local function double(x)
        return x * 2
    end
    
    if double(5) == 10 then
        print("  ✓ Function execution test passed")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Function execution test failed")
    end
    
    -- Test 5: Error handling
    tests_run = tests_run + 1
    local success, err = pcall(function()
        error("Test error")
    end)
    
    if not success and err:find("Test error") then
        print("  ✓ Error handling test passed")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Error handling test failed")
    end
    
    print("")
    print(string.format("Example tests: %d passed, %d failed", 
        tests_passed, tests_run - tests_passed))
    
    return tests_run, tests_passed
end

return TestSuite