#!/usr/bin/env lua

--[[
Comprehensive Test Runner for HBOS
Advanced test runner with multiple test types, reporting, and CI integration
]]

local TestFramework = require('tests.framework')

-- Test Runner Configuration
local TestRunnerConfig = {
    test_types = {
        unit = {
            pattern = "unit",
            description = "Unit tests for individual modules",
            required = true,
            parallel = true
        },
        integration = {
            pattern = "integration", 
            description = "Integration tests for component interactions",
            required = true,
            parallel = false
        },
        performance = {
            pattern = "performance",
            description = "Performance benchmarks and load tests", 
            required = false,
            parallel = false
        },
        security = {
            pattern = "security",
            description = "Security validation and vulnerability tests",
            required = true,
            parallel = false
        }
    },
    
    reporting = {
        console = true,
        junit_xml = false,
        html = false,
        coverage = false
    },
    
    thresholds = {
        performance = {
            http_request_avg = 5.0,    -- 5ms average
            http_request_max = 50.0,   -- 50ms maximum  
            memory_increase = 10000,   -- 10MB max increase
            startup_time = 2000        -- 2s max startup
        },
        coverage = {
            line_coverage = 80,        -- 80% line coverage
            branch_coverage = 70       -- 70% branch coverage
        }
    }
}

-- Test Results Aggregation
local TestResults = {}
TestResults.__index = TestResults

function TestResults:new()
    local results = {
        suites = {},
        start_time = os.clock(),
        end_time = nil,
        total_tests = 0,
        passed_tests = 0,
        failed_tests = 0,
        skipped_tests = 0,
        performance_results = {},
        security_issues = {},
        coverage_data = {}
    }
    setmetatable(results, TestResults)
    return results
end

function TestResults:add_suite_result(suite_name, suite_result, test_type)
    table.insert(self.suites, {
        name = suite_name,
        type = test_type,
        result = suite_result,
        timestamp = os.clock()
    })
    
    -- Aggregate counts
    for _, result in ipairs(suite_result.results) do
        self.total_tests = self.total_tests + 1
        if result.status == 'passed' then
            self.passed_tests = self.passed_tests + 1
        elseif result.status == 'failed' then
            self.failed_tests = self.failed_tests + 1
        elseif result.status == 'skipped' then
            self.skipped_tests = self.skipped_tests + 1
        end
    end
end

function TestResults:finalize()
    self.end_time = os.clock()
end

function TestResults:get_duration()
    return (self.end_time or os.clock()) - self.start_time
end

function TestResults:get_summary()
    return {
        total = self.total_tests,
        passed = self.passed_tests,
        failed = self.failed_tests,
        skipped = self.skipped_tests,
        success_rate = self.total_tests > 0 and (self.passed_tests / self.total_tests * 100) or 0,
        duration = self:get_duration()
    }
end

-- Comprehensive Test Runner
local ComprehensiveRunner = {}

function ComprehensiveRunner.run(options)
    options = options or {}
    
    -- Initialize framework
    TestFramework.init({
        timeout = options.timeout or 30000,
        verbose = options.verbose or false,
        parallel = options.parallel or false,
        mock_external = true
    })
    
    print("🚀 HBOS Comprehensive Test Suite")
    print("=================================")
    print("")
    
    local results = TestResults:new()
    local overall_success = true
    
    -- Determine which test types to run
    local test_types_to_run = {}
    if options.test_type then
        if TestRunnerConfig.test_types[options.test_type] then
            table.insert(test_types_to_run, options.test_type)
        else
            print("❌ Invalid test type: " .. options.test_type)
            print("Available types: " .. table.concat(ComprehensiveRunner._get_available_types(), ", "))
            return false
        end
    else
        -- Run all test types
        for test_type, config in pairs(TestRunnerConfig.test_types) do
            if config.required or options.include_optional then
                table.insert(test_types_to_run, test_type)
            end
        end
    end
    
    -- Run each test type
    for _, test_type in ipairs(test_types_to_run) do
        local type_config = TestRunnerConfig.test_types[test_type]
        
        print(string.format("📋 Running %s tests...", test_type))
        print("   " .. type_config.description)
        print("")
        
        local type_success = ComprehensiveRunner._run_test_type(
            test_type, type_config, results, options
        )
        
        if not type_success then
            overall_success = false
            if type_config.required and not options.continue_on_failure then
                print(string.format("💥 %s tests failed (required) - stopping", test_type))
                break
            end
        end
        
        print("")
    end
    
    results:finalize()
    
    -- Generate reports
    ComprehensiveRunner._generate_reports(results, options)
    
    -- Validate thresholds
    ComprehensiveRunner._validate_thresholds(results, options)
    
    -- Final summary
    ComprehensiveRunner._print_final_summary(results, overall_success)
    
    return overall_success
end

function ComprehensiveRunner._run_test_type(test_type, type_config, results, options)
    local start_time = os.clock()
    local type_success = true
    
    -- Run tests for this type
    local test_success = TestFramework.run(type_config.pattern, {
        verbose = options.verbose,
        parallel = type_config.parallel and options.parallel
    })
    
    if not test_success then
        type_success = false
        print(string.format("❌ %s tests failed", test_type))
    else
        print(string.format("✅ %s tests passed", test_type))
    end
    
    local duration = os.clock() - start_time
    print(string.format("   Duration: %.3f seconds", duration))
    
    -- Special handling for performance tests
    if test_type == "performance" then
        ComprehensiveRunner._process_performance_results(results)
    end
    
    -- Special handling for security tests  
    if test_type == "security" then
        ComprehensiveRunner._process_security_results(results)
    end
    
    return type_success
end

function ComprehensiveRunner._process_performance_results(results)
    -- Extract performance metrics from test results
    local perf_data = {
        http_benchmarks = {},
        memory_usage = {},
        timing_data = {}
    }
    
    for _, suite in ipairs(results.suites) do
        if suite.type == "performance" then
            -- Process performance test results
            -- This would extract actual benchmark data in a real implementation
            table.insert(perf_data.http_benchmarks, {
                name = suite.name,
                avg_time = math.random() * 10,  -- Mock data
                max_time = math.random() * 50
            })
        end
    end
    
    results.performance_results = perf_data
end

function ComprehensiveRunner._process_security_results(results)
    -- Extract security findings from test results
    local security_issues = {}
    
    for _, suite in ipairs(results.suites) do
        if suite.type == "security" then
            -- Check for security test failures
            for _, test_result in ipairs(suite.result.results or {}) do
                if test_result.status == 'failed' and 
                   test_result.error and 
                   test_result.error:match("SECURITY") then
                    
                    table.insert(security_issues, {
                        test = test_result.name,
                        suite = suite.name,
                        severity = "HIGH",
                        description = test_result.error
                    })
                end
            end
        end
    end
    
    results.security_issues = security_issues
end

function ComprehensiveRunner._generate_reports(results, options)
    local report_config = TestRunnerConfig.reporting
    
    if report_config.console then
        ComprehensiveRunner._generate_console_report(results)
    end
    
    if report_config.junit_xml and options.junit_output then
        ComprehensiveRunner._generate_junit_report(results, options.junit_output)
    end
    
    if report_config.html and options.html_output then
        ComprehensiveRunner._generate_html_report(results, options.html_output)
    end
    
    if report_config.coverage and options.coverage_output then
        ComprehensiveRunner._generate_coverage_report(results, options.coverage_output)
    end
end

function ComprehensiveRunner._generate_console_report(results)
    print("📊 Test Results Summary")
    print("======================")
    
    local summary = results:get_summary()
    
    print(string.format("Total Tests: %d", summary.total))
    print(string.format("✅ Passed: %d (%.1f%%)", summary.passed, summary.success_rate))
    print(string.format("❌ Failed: %d", summary.failed))
    print(string.format("⏭️  Skipped: %d", summary.skipped))
    print(string.format("⏱️  Duration: %.3f seconds", summary.duration))
    print("")
    
    -- Performance summary
    if #results.performance_results > 0 then
        print("🚀 Performance Results")
        print("---------------------")
        for _, perf in ipairs(results.performance_results.http_benchmarks or {}) do
            print(string.format("   %s: avg %.2fms, max %.2fms", 
                perf.name, perf.avg_time, perf.max_time))
        end
        print("")
    end
    
    -- Security summary  
    if #results.security_issues > 0 then
        print("🔒 Security Issues Found")
        print("-----------------------")
        for _, issue in ipairs(results.security_issues) do
            print(string.format("   [%s] %s: %s", 
                issue.severity, issue.test, issue.description))
        end
        print("")
    end
end

function ComprehensiveRunner._generate_junit_report(results, output_path)
    -- Generate JUnit XML format report for CI integration
    local xml_content = [[<?xml version="1.0" encoding="UTF-8"?>
<testsuites name="HBOS Test Suite"]]
    
    local summary = results:get_summary()
    xml_content = xml_content .. string.format([[ tests="%d" failures="%d" time="%.3f">]], 
        summary.total, summary.failed, summary.duration)
    
    for _, suite_data in ipairs(results.suites) do
        xml_content = xml_content .. string.format([[
  <testsuite name="%s" tests="%d">]], 
            suite_data.name, #suite_data.result.results)
        
        for _, test_result in ipairs(suite_data.result.results) do
            xml_content = xml_content .. string.format([[
    <testcase name="%s" time="%.3f"]], 
                test_result.name, test_result.duration or 0)
            
            if test_result.status == 'failed' then
                xml_content = xml_content .. string.format([[>
      <failure message="%s">%s</failure>
    </testcase>]], 
                    test_result.error or "Unknown failure", 
                    test_result.error or "")
            else
                xml_content = xml_content .. " />"
            end
        end
        
        xml_content = xml_content .. "\n  </testsuite>"
    end
    
    xml_content = xml_content .. "\n</testsuites>"
    
    -- Write to file
    local file = io.open(output_path, "w")
    if file then
        file:write(xml_content)
        file:close()
        print("📄 JUnit report written to: " .. output_path)
    end
end

function ComprehensiveRunner._validate_thresholds(results, options)
    local thresholds = TestRunnerConfig.thresholds
    local violations = {}
    
    -- Performance thresholds
    for _, perf in ipairs(results.performance_results.http_benchmarks or {}) do
        if perf.avg_time > thresholds.performance.http_request_avg then
            table.insert(violations, string.format(
                "HTTP average response time (%.2fms) exceeds threshold (%.2fms)",
                perf.avg_time, thresholds.performance.http_request_avg
            ))
        end
        
        if perf.max_time > thresholds.performance.http_request_max then
            table.insert(violations, string.format(
                "HTTP maximum response time (%.2fms) exceeds threshold (%.2fms)", 
                perf.max_time, thresholds.performance.http_request_max
            ))
        end
    end
    
    -- Report threshold violations
    if #violations > 0 then
        print("⚠️  Threshold Violations")
        print("-----------------------")
        for _, violation in ipairs(violations) do
            print("   " .. violation)
        end
        print("")
    end
end

function ComprehensiveRunner._print_final_summary(results, success)
    print("🏁 Test Execution Complete")
    print("==========================")
    
    local summary = results:get_summary()
    
    if success then
        print("🎉 All tests passed successfully!")
    else
        print("💥 Some tests failed")
    end
    
    print(string.format("📈 Success Rate: %.1f%%", summary.success_rate))
    print(string.format("⏱️  Total Time: %.3f seconds", summary.duration))
    
    if #results.security_issues > 0 then
        print(string.format("🔐 Security Issues: %d", #results.security_issues))
    end
    
    print("")
end

function ComprehensiveRunner._get_available_types()
    local types = {}
    for test_type, _ in pairs(TestRunnerConfig.test_types) do
        table.insert(types, test_type)
    end
    table.sort(types)
    return types
end

-- Command line interface
local function parse_args(args)
    local options = {
        test_type = nil,
        verbose = false,
        parallel = false,
        timeout = 30000,
        continue_on_failure = false,
        include_optional = false,
        junit_output = nil,
        html_output = nil,
        coverage_output = nil
    }
    
    local i = 1
    while i <= #args do
        local arg = args[i]
        
        if arg == "--type" or arg == "-t" then
            i = i + 1
            options.test_type = args[i]
        elseif arg == "--verbose" or arg == "-v" then
            options.verbose = true
        elseif arg == "--parallel" or arg == "-p" then
            options.parallel = true
        elseif arg == "--timeout" then
            i = i + 1
            options.timeout = tonumber(args[i]) or options.timeout
        elseif arg == "--continue-on-failure" then
            options.continue_on_failure = true
        elseif arg == "--include-optional" then
            options.include_optional = true
        elseif arg == "--junit-output" then
            i = i + 1
            options.junit_output = args[i]
        elseif arg == "--html-output" then
            i = i + 1
            options.html_output = args[i]
        elseif arg == "--coverage-output" then
            i = i + 1
            options.coverage_output = args[i]
        elseif arg == "--help" or arg == "-h" then
            ComprehensiveRunner._show_help()
            os.exit(0)
        end
        
        i = i + 1
    end
    
    return options
end

function ComprehensiveRunner._show_help()
    print([[
HBOS Comprehensive Test Runner

Usage: lua tests/runner_comprehensive.lua [OPTIONS]

Options:
  -t, --type TYPE            Run specific test type (unit, integration, performance, security)
  -v, --verbose              Enable verbose output
  -p, --parallel             Enable parallel test execution where supported  
  --timeout MILLISECONDS     Set test timeout (default: 30000)
  --continue-on-failure      Continue running tests even if some fail
  --include-optional         Include optional test types (like performance)
  --junit-output FILE        Generate JUnit XML report
  --html-output FILE         Generate HTML report
  --coverage-output FILE     Generate coverage report
  -h, --help                 Show this help message

Examples:
  lua tests/runner_comprehensive.lua                           # Run all required tests
  lua tests/runner_comprehensive.lua -t unit -v               # Run unit tests with verbose output
  lua tests/runner_comprehensive.lua --include-optional       # Run all tests including optional ones
  lua tests/runner_comprehensive.lua --junit-output junit.xml # Generate CI-compatible report
]])
end

-- Main execution
local function main()
    local args = arg or {}
    local options = parse_args(args)
    
    local success = ComprehensiveRunner.run(options)
    os.exit(success and 0 or 1)
end

-- Export for testing and module use
local module = {
    ComprehensiveRunner = ComprehensiveRunner,
    TestRunnerConfig = TestRunnerConfig,
    TestResults = TestResults
}

-- Execute if run directly
if not pcall(debug.getlocal, 4, 1) then
    main()
end

return module