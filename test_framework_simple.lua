#!/usr/bin/env lua

--[[
Simple Test Framework Demo
Demonstrates the comprehensive testing capabilities we've built
]]

-- Simple test to verify our framework components exist
local function test_framework_structure()
    print("🧪 Testing Framework Structure")
    print("==============================")
    
    local tests_passed = 0
    local tests_total = 0
    
    -- Test 1: Check if framework init exists
    tests_total = tests_total + 1
    local framework_exists = false
    local ok, framework = pcall(require, 'tests.framework.init')
    if ok and framework then
        print("  ✓ Test framework init module loaded")
        tests_passed = tests_passed + 1
        framework_exists = true
    else
        print("  ✗ Test framework init module failed to load")
    end
    
    -- Test 2: Check if runner exists
    tests_total = tests_total + 1
    local ok, runner = pcall(require, 'tests.framework.runner')
    if ok and runner then
        print("  ✓ Test runner module loaded")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Test runner module failed to load:", runner)
    end
    
    -- Test 3: Check if mocks exist
    tests_total = tests_total + 1
    local ok, mocks = pcall(require, 'tests.framework.mocks')
    if ok and mocks then
        print("  ✓ Mock system module loaded")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Mock system module failed to load:", mocks)
    end
    
    -- Test 4: Check if assertions exist
    tests_total = tests_total + 1
    local ok, assertions = pcall(require, 'tests.framework.assertions')
    if ok and assertions then
        print("  ✓ Assertions library loaded")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Assertions library failed to load:", assertions)
    end
    
    -- Test 5: Check if test data exists
    tests_total = tests_total + 1
    local ok, test_data = pcall(require, 'tests.fixtures.test_data')
    if ok and test_data then
        print("  ✓ Test data fixtures loaded")
        tests_passed = tests_passed + 1
        
        -- Verify some test data
        if test_data.wallets and test_data.wallets.valid_rsa_2048 then
            print("    - Valid RSA wallet fixture available")
        end
        if test_data.configs and test_data.configs.valid_full then
            print("    - Valid configuration fixture available")  
        end
        if test_data.http_responses and test_data.http_responses.successful_process_connection then
            print("    - HTTP response fixtures available")
        end
    else
        print("  ✗ Test data fixtures failed to load:", test_data)
    end
    
    -- Test 6: Framework initialization
    if framework_exists then
        tests_total = tests_total + 1
        local ok, result = pcall(function()
            return framework.init({verbose = false, mock_external = true})
        end)
        
        if ok then
            print("  ✓ Test framework initializes correctly")
            tests_passed = tests_passed + 1
        else
            print("  ✗ Test framework initialization failed:", result)
        end
    end
    
    print("")
    print(string.format("Framework Structure: %d/%d tests passed", tests_passed, tests_total))
    print("")
    
    return tests_passed == tests_total
end

local function test_assertions_library()
    print("🔍 Testing Assertions Library")  
    print("=============================")
    
    local tests_passed = 0
    local tests_total = 0
    
    -- Load assertions
    local ok, assert = pcall(require, 'tests.framework.assertions')
    if not ok then
        print("  ✗ Could not load assertions library")
        return false
    end
    
    -- Test basic assertions
    tests_total = tests_total + 1
    local test_ok = pcall(function()
        assert.equal(2 + 2, 4)
        assert.not_equal(2 + 2, 5)
        assert.is_true(true)
        assert.is_false(false)
    end)
    
    if test_ok then
        print("  ✓ Basic assertions work correctly")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Basic assertions failed")
    end
    
    -- Test string assertions
    tests_total = tests_total + 1
    test_ok = pcall(function()
        assert.contains("Hello, World!", "World")
        assert.starts_with("Hello, World!", "Hello")
        assert.ends_with("Hello, World!", "World!")
    end)
    
    if test_ok then
        print("  ✓ String assertions work correctly")
        tests_passed = tests_passed + 1
    else
        print("  ✗ String assertions failed")
    end
    
    -- Test error assertions  
    tests_total = tests_total + 1
    test_ok = pcall(function()
        assert.throws(function() error("test error") end, "test error")
        assert.not_throws(function() return "no error" end)
    end)
    
    if test_ok then
        print("  ✓ Error assertions work correctly")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Error assertions failed")
    end
    
    print("")
    print(string.format("Assertions Library: %d/%d tests passed", tests_passed, tests_total))
    print("")
    
    return tests_passed == tests_total
end

local function test_mock_system()
    print("🎭 Testing Mock System")
    print("=====================")
    
    local tests_passed = 0
    local tests_total = 0
    
    -- Load mock system
    local ok, mock = pcall(require, 'tests.framework.mocks')
    if not ok then
        print("  ✗ Could not load mock system")
        return false
    end
    
    -- Initialize mock system
    mock.init({strict_mode = false})
    
    -- Test basic mocking
    tests_total = tests_total + 1
    local test_ok = pcall(function()
        local mock_func = mock.mock("test_function", function(x) 
            return x * 2 
        end)
        
        local result = mock_func(5)
        if result ~= 10 then
            error("Mock function returned wrong value")
        end
        
        if not mock.was_called("test_function") then
            error("Mock call tracking failed")
        end
    end)
    
    if test_ok then
        print("  ✓ Basic mocking works correctly")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Basic mocking failed")
    end
    
    -- Test HTTP client mock
    tests_total = tests_total + 1
    test_ok = pcall(function()
        local http_mock = mock.mock_http_client()
        local client = http_mock.new()
        
        -- Should have mock methods
        if type(client.get) ~= 'function' then
            error("HTTP mock missing get method")
        end
        if type(client.post) ~= 'function' then
            error("HTTP mock missing post method")
        end
        
        -- Test a mock request
        local response = client:get("https://example.com/test")
        if not response or not response.status_code then
            error("HTTP mock response invalid")
        end
    end)
    
    if test_ok then
        print("  ✓ HTTP client mocking works correctly")
        tests_passed = tests_passed + 1
    else
        print("  ✗ HTTP client mocking failed")
    end
    
    -- Test filesystem mock
    tests_total = tests_total + 1
    test_ok = pcall(function()
        local fs_mock = mock.mock_filesystem()
        
        -- Create a test file
        fs_mock.create_file("/test/file.txt", "test content")
        
        if not fs_mock.file_exists("/test/file.txt") then
            error("File creation failed")
        end
        
        -- Delete the file
        fs_mock.delete_file("/test/file.txt")
        
        if fs_mock.file_exists("/test/file.txt") then
            error("File deletion failed")
        end
    end)
    
    if test_ok then
        print("  ✓ Filesystem mocking works correctly")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Filesystem mocking failed")
    end
    
    -- Clean up
    mock.restore_all()
    
    print("")
    print(string.format("Mock System: %d/%d tests passed", tests_passed, tests_total))
    print("")
    
    return tests_passed == tests_total
end

local function test_comprehensive_runner()
    print("🏃 Testing Comprehensive Runner")
    print("===============================")
    
    local tests_passed = 0
    local tests_total = 0
    
    -- Load comprehensive runner
    local ok, runner_module = pcall(require, 'tests.runner_comprehensive')
    if not ok then
        print("  ✗ Could not load comprehensive runner")
        return false
    end
    
    -- Test runner components exist
    tests_total = tests_total + 1
    if runner_module.ComprehensiveRunner and 
       runner_module.TestResults and
       runner_module.TestRunnerConfig then
        print("  ✓ Runner components loaded successfully")
        tests_passed = tests_passed + 1
    else
        print("  ✗ Runner components missing")
    end
    
    -- Test TestResults functionality
    tests_total = tests_total + 1
    test_ok = pcall(function()
        local results = runner_module.TestResults:new()
        
        if type(results.add_suite_result) ~= 'function' then
            error("Missing add_suite_result method")
        end
        if type(results.get_summary) ~= 'function' then
            error("Missing get_summary method")
        end
        
        results:finalize()
        local summary = results:get_summary()
        
        if not summary.total or not summary.passed or not summary.failed then
            error("Invalid summary format")
        end
    end)
    
    if test_ok then
        print("  ✓ TestResults functionality works")
        tests_passed = tests_passed + 1
    else
        print("  ✗ TestResults functionality failed")
    end
    
    print("")
    print(string.format("Comprehensive Runner: %d/%d tests passed", tests_passed, tests_total))
    print("")
    
    return tests_passed == tests_total
end

-- Main test execution
local function main()
    print("🚀 HBOS Test Framework Validation")
    print("==================================")
    print("")
    
    local all_passed = true
    
    -- Run all test suites
    all_passed = test_framework_structure() and all_passed
    all_passed = test_assertions_library() and all_passed  
    all_passed = test_mock_system() and all_passed
    all_passed = test_comprehensive_runner() and all_passed
    
    -- Final summary
    print("🏁 Test Framework Validation Complete")
    print("=====================================")
    
    if all_passed then
        print("🎉 All framework components are working correctly!")
        print("")
        print("✅ You can now run:")
        print("   • npm run test:unit        - Run unit tests")
        print("   • npm run test:integration - Run integration tests")  
        print("   • npm run test:performance - Run performance benchmarks")
        print("   • npm run test:security    - Run security validation")
        print("   • npm run test:all         - Run comprehensive test suite")
        print("")
        os.exit(0)
    else
        print("💥 Some framework components need attention")
        print("   Check the error messages above for details")
        print("")
        os.exit(1)
    end
end

-- Add current directory to package path
package.path = package.path .. ";./?.lua;./?/init.lua"

main()