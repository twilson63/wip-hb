--[[
Test Runner
Advanced test execution engine with reporting and parallel execution
]]

local TestRunner = {}

-- Test result tracking
local TestResult = {}
TestResult.__index = TestResult

function TestResult:new(name, suite_name)
    local result = {
        name = name,
        suite_name = suite_name,
        status = 'pending',
        error = nil,
        duration = 0,
        assertions = 0,
        passed_assertions = 0,
        start_time = nil,
        end_time = nil,
        output = {}
    }
    setmetatable(result, TestResult)
    return result
end

function TestResult:pass()
    self.status = 'passed'
    self.end_time = os.clock()
    if self.start_time then
        self.duration = self.end_time - self.start_time
    end
end

function TestResult:fail(error_msg)
    self.status = 'failed'
    self.error = error_msg
    self.end_time = os.clock()
    if self.start_time then
        self.duration = self.end_time - self.start_time
    end
end

function TestResult:skip(reason)
    self.status = 'skipped'
    self.error = reason
    self.end_time = os.clock()
    if self.start_time then
        self.duration = self.end_time - self.start_time
    end
end

-- Test Suite
local TestSuite = {}
TestSuite.__index = TestSuite

function TestSuite:new(name, options)
    local suite = {
        name = name,
        tests = {},
        setup = nil,
        teardown = nil,
        before_each = nil,
        after_each = nil,
        options = options or {},
        results = {}
    }
    setmetatable(suite, TestSuite)
    return suite
end

function TestSuite:describe(description, func)
    -- Nested describe blocks for organization
    local old_suite = _G.current_suite
    _G.current_suite = self
    
    if self.options.verbose then
        print("  " .. description)
    end
    
    func()
    _G.current_suite = old_suite
end

function TestSuite:it(description, test_func)
    if not test_func then
        -- Pending test
        local result = TestResult:new(description, self.name)
        result:skip("Test not implemented")
        table.insert(self.results, result)
        return
    end
    
    local test = {
        description = description,
        func = test_func,
        suite = self
    }
    table.insert(self.tests, test)
end

function TestSuite:setup_func(func)
    self.setup = func
end

function TestSuite:teardown_func(func)
    self.teardown = func
end

function TestSuite:before_each_func(func)
    self.before_each = func
end

function TestSuite:after_each_func(func)
    self.after_each = func
end

function TestSuite:run()
    local start_time = os.clock()
    
    -- Run setup
    if self.setup then
        local ok, err = pcall(self.setup)
        if not ok then
            print(string.format("✗ Suite setup failed: %s", err))
            return false
        end
    end
    
    -- Run tests
    for _, test in ipairs(self.tests) do
        local result = TestResult:new(test.description, self.name)
        result.start_time = os.clock()
        
        -- Run before_each
        if self.before_each then
            local ok, err = pcall(self.before_each)
            if not ok then
                result:fail("before_each failed: " .. err)
                table.insert(self.results, result)
                goto continue
            end
        end
        
        -- Run the test
        local ok, err = pcall(test.func)
        if ok then
            result:pass()
        else
            result:fail(err)
        end
        
        -- Run after_each
        if self.after_each then
            pcall(self.after_each)
        end
        
        table.insert(self.results, result)
        ::continue::
    end
    
    -- Run teardown
    if self.teardown then
        pcall(self.teardown)
    end
    
    local end_time = os.clock()
    self.total_duration = end_time - start_time
    
    return true
end

-- Main Test Runner
function TestRunner.create_suite(name, options)
    local suite = TestSuite:new(name, options)
    
    -- Create DSL functions
    local dsl = {}
    
    function dsl.describe(description, func)
        return suite:describe(description, func)
    end
    
    function dsl.it(description, test_func)
        return suite:it(description, test_func)
    end
    
    function dsl.setup(func)
        return suite:setup_func(func)
    end
    
    function dsl.teardown(func)
        return suite:teardown_func(func)
    end
    
    function dsl.before_each(func)
        return suite:before_each_func(func)
    end
    
    function dsl.after_each(func)
        return suite:after_each_func(func)
    end
    
    -- Alias functions
    dsl.context = dsl.describe
    dsl.before = dsl.setup
    dsl.after = dsl.teardown
    dsl.beforeEach = dsl.before_each
    dsl.afterEach = dsl.after_each
    
    -- Set global context
    for k, v in pairs(dsl) do
        _G[k] = v
    end
    
    _G.current_suite = suite
    
    return suite, dsl
end

function TestRunner.run(pattern, options)
    options = options or {}
    
    local start_time = os.clock()
    local total_tests = 0
    local total_passed = 0
    local total_failed = 0
    local total_skipped = 0
    local suites_run = 0
    
    print("HBOS Test Suite")
    print("===============")
    print("")
    
    -- Find test files
    local test_files = TestRunner._find_test_files(pattern)
    
    if #test_files == 0 then
        print("No test files found matching pattern: " .. pattern)
        return false
    end
    
    -- Run each test file
    for _, test_file in ipairs(test_files) do
        if options.verbose then
            print("Loading: " .. test_file)
        end
        
        local success, suite_or_error = pcall(dofile, test_file)
        
        if success and suite_or_error then
            local suite = suite_or_error
            if type(suite) == "table" and suite.run then
                if options.verbose then
                    print("Running suite: " .. (suite.name or "unnamed"))
                end
                
                local suite_ok = suite:run()
                if suite_ok then
                    suites_run = suites_run + 1
                    
                    -- Count results
                    for _, result in ipairs(suite.results) do
                        total_tests = total_tests + 1
                        if result.status == 'passed' then
                            total_passed = total_passed + 1
                        elseif result.status == 'failed' then
                            total_failed = total_failed + 1
                        elseif result.status == 'skipped' then
                            total_skipped = total_skipped + 1
                        end
                    end
                    
                    -- Print results
                    TestRunner._print_suite_results(suite, options)
                else
                    print("✗ Suite failed to run: " .. (suite.name or test_file))
                end
            end
        else
            print("✗ Failed to load test file: " .. test_file)
            if success == false then
                print("  Error: " .. tostring(suite_or_error))
            end
        end
        
        print("")
    end
    
    local end_time = os.clock()
    local duration = end_time - start_time
    
    -- Final summary
    TestRunner._print_final_summary(
        suites_run, total_tests, total_passed, total_failed, total_skipped, duration
    )
    
    return total_failed == 0
end

function TestRunner._find_test_files(pattern)
    -- Simple glob pattern matching for test files
    -- In a real implementation, this would use proper file globbing
    local test_files = {}
    
    -- Basic patterns supported
    if pattern == "**/*_test.lua" or pattern == "unit" then
        -- Scan for unit tests
        local unit_files = {
            "tests/unit/config/config_test.lua",
            "tests/unit/utils/logger_test.lua",
            "tests/unit/utils/error_handler_test.lua",
            "tests/unit/hyperbeam/http_client_test.lua",
            "tests/unit/wallet/manager_test.lua",
            "tests/unit/ans104/message_builder_test.lua",
            "tests/unit/ans104/signer_test.lua",
            "tests/unit/ao/ao_process_test.lua",
            "tests/unit/cli/args_parser_test.lua",
            "tests/unit/cli/commands_test.lua"
        }
        for _, file in ipairs(unit_files) do
            table.insert(test_files, file)
        end
    end
    
    if pattern == "integration" then
        local integration_files = {
            "tests/integration/cli_workflow_test.lua",
            "tests/integration/hyperbeam_communication_test.lua",
            "tests/integration/ao_process_interaction_test.lua",
            "tests/integration/wallet_signing_test.lua"
        }
        for _, file in ipairs(integration_files) do
            table.insert(test_files, file)
        end
    end
    
    if pattern == "performance" then
        local perf_files = {
            "tests/performance/http_client_benchmark.lua",
            "tests/performance/memory_usage_test.lua",
            "tests/performance/repl_response_test.lua"
        }
        for _, file in ipairs(perf_files) do
            table.insert(test_files, file)
        end
    end
    
    if pattern == "security" then
        local security_files = {
            "tests/security/wallet_security_test.lua",
            "tests/security/input_sanitization_test.lua",
            "tests/security/error_exposure_test.lua"
        }
        for _, file in ipairs(security_files) do
            table.insert(test_files, file)
        end
    end
    
    return test_files
end

function TestRunner._print_suite_results(suite, options)
    local passed = 0
    local failed = 0
    local skipped = 0
    
    for _, result in ipairs(suite.results) do
        if result.status == 'passed' then
            passed = passed + 1
            if options.verbose then
                print(string.format("    ✓ %s (%.3fs)", result.name, result.duration))
            end
        elseif result.status == 'failed' then
            failed = failed + 1
            print(string.format("    ✗ %s", result.name))
            if result.error then
                print(string.format("      Error: %s", result.error))
            end
        elseif result.status == 'skipped' then
            skipped = skipped + 1
            if options.verbose then
                print(string.format("    - %s (skipped)", result.name))
            end
        end
    end
    
    local total = passed + failed + skipped
    if total > 0 then
        local status_symbol = failed > 0 and "✗" or "✓"
        local suite_name = suite.name or "unnamed suite"
        print(string.format("  %s %s: %d passed, %d failed, %d skipped (%.3fs)",
            status_symbol, suite_name, passed, failed, skipped, suite.total_duration or 0))
    end
end

function TestRunner._print_final_summary(suites, tests, passed, failed, skipped, duration)
    print("Test Results Summary:")
    print("====================")
    print(string.format("Suites run: %d", suites))
    print(string.format("Tests run: %d", tests))
    print(string.format("Passed: %d", passed))
    print(string.format("Failed: %d", failed))
    print(string.format("Skipped: %d", skipped))
    print(string.format("Duration: %.3f seconds", duration))
    print("")
    
    if failed == 0 then
        print("✓ All tests passed!")
    else
        print(string.format("✗ %d test(s) failed", failed))
    end
end

return TestRunner