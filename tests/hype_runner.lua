#!/usr/bin/env hype
-- tests/hype_runner.lua - Comprehensive Hype runtime test runner
-- Run with: hype run tests/hype_runner.lua --plugins ans104

--[[
Comprehensive Hype Runtime Test Runner for HBOS
- Native Hype runtime test execution
- Integration with Hype's built-in modules  
- Plugin testing (ANS-104) with proper plugin loading
- Performance benchmarking using Hype timing
- Cross-platform test execution
]]

-- Add src directory to module path
package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

-- Test framework state
local tests = {}
local suites = {}
local results = {
    total = 0,
    passed = 0,
    failed = 0,
    skipped = 0,
    start_time = nil,
    end_time = nil,
    suite_results = {},
    performance_data = {}
}

-- Test runner configuration
local config = {
    test_dir = "tests",
    pattern = "_test%.lua$",
    timeout = 30000,
    verbose = false,
    parallel = false,
    benchmark = false
}

-- Hype runtime capabilities
local runtime_caps = nil
local hype_available = false
local ans104_available = false

-- Colors for output
local colors = {
    red = '\27[31m',
    green = '\27[32m', 
    yellow = '\27[33m',
    blue = '\27[34m',
    magenta = '\27[35m',
    cyan = '\27[36m',
    white = '\27[37m',
    reset = '\27[0m',
    bold = '\27[1m',
    dim = '\27[2m'
}

-- Disable colors if not in terminal
if not os.getenv("TERM") then
    for k, _ in pairs(colors) do
        colors[k] = ""
    end
end

-- Load test configuration and setup
local test_config = require("tests.config")
local test_setup = require("tests.setup")

-- Initialize test environment
test_setup.initialize()
test_setup.setup_mocks()
test_setup.setup_performance()
test_setup.setup_temp_files()
test_setup.setup_utilities()

-- Parse command line arguments
local function parse_args(args)
    local parsed = {
        test_type = nil,
        verbose = false,
        pattern = nil,
        include_optional = false,
        benchmark = false,
        parallel = false
    }
    
    for i = 1, #args do
        local arg = args[i]
        if arg == "--verbose" then
            parsed.verbose = true
        elseif arg == "--type" and i < #args then
            parsed.test_type = args[i + 1]
        elseif arg == "--pattern" and i < #args then
            parsed.pattern = args[i + 1]
        elseif arg == "--include-optional" then
            parsed.include_optional = true
        elseif arg == "--benchmark" then
            parsed.benchmark = true
        elseif arg == "--parallel" then
            parsed.parallel = true
        end
    end
    
    return parsed
end

-- Find test files based on type and patterns
local function find_test_files(test_type)
    local files = {}
    local fs = runtime.get_fs()
    
    if not fs then
        print("Error: File system operations not available")
        return files
    end
    
    -- Define test files by category
    local test_files_by_type = {
        unit = {
            "tests/hype/test_runtime.lua",
            "tests/hype/test_http.lua", 
            "tests/hype/test_crypto.lua",
            "tests/hype/test_ans104.lua"
        },
        integration = {
            "tests/integration/test_cli.lua",
            "tests/integration/test_hyperbeam.lua"
        },
        performance = {
            "tests/performance/test_startup.lua",
            "tests/performance/test_http_performance.lua"
        },
        security = {
            -- Security tests would go here
        }
    }
    
    -- Get files for specified test type or all types
    local test_files_to_check = {}
    
    if test_type and test_files_by_type[test_type] then
        test_files_to_check = test_files_by_type[test_type]
    elseif not test_type then
        -- Include all test files
        for _, type_files in pairs(test_files_by_type) do
            for _, file in ipairs(type_files) do
                table.insert(test_files_to_check, file)
            end
        end
    end
    
    -- Check which files actually exist
    for _, test_file in ipairs(test_files_to_check) do
        if fs.exists(test_file) then
            table.insert(files, test_file)
        end
    end
    
    return files
end

-- Load and execute test files with the comprehensive framework
local function load_test_files(test_files)
    local loaded = 0
    
    for _, file_path in ipairs(test_files) do
        print("Loading: " .. file_path)
        
        local success, err = pcall(dofile, file_path)
        
        if success then
            loaded = loaded + 1
        else
            print("Error loading " .. file_path .. ": " .. tostring(err))
        end
    end
    
    return loaded
end

-- Main test runner using the comprehensive framework
local function run_tests(args)
    local parsed_args = parse_args(args or {})
    
    -- Apply configuration overrides
    if parsed_args.verbose then
        test_config.execution.verbose = true
    end
    if parsed_args.benchmark then
        test_config.performance.benchmark = true
    end
    
    print(colors.bold .. colors.cyan .. "=== HBOS Hype Runtime Test Runner ===" .. colors.reset)
    print(string.format("Runtime: %s", runtime.detect().is_hype and "Hype" or "Lua"))
    
    -- Runtime information
    local caps = runtime.get_capabilities()
    if caps.hype_available then
        print("✓ Hype environment validated")
        if caps.runtime.hype_version then
            print("  Version: " .. caps.runtime.hype_version)
        end
    else
        print("⚠ Running in fallback mode")
    end
    
    -- Module availability
    print("Available modules:")
    for module, available in pairs(caps.modules) do
        local status = available and "✓" or "⚠"
        print("  " .. status .. " " .. module)
    end
    
    -- Plugin availability
    if caps.plugins.ans104 then
        print("✓ ANS-104 plugin available")
    else
        print("⚠ ANS-104 plugin not available")
    end
    
    print()
    
    -- Find and load test files
    local test_files = find_test_files(parsed_args.test_type)
    
    if #test_files == 0 then
        print("No test files found for type: " .. (parsed_args.test_type or "all"))
        return 0
    end
    
    print(string.format("Found %d test files", #test_files))
    print()
    
    -- Load test files
    local loaded = load_test_files(test_files)
    print(string.format("Loaded %d test files", loaded))
    print()
    
    -- Use the comprehensive test runner
    local runner = require("tests.hype_runner")  -- Self-reference for runner functions
    return runner.run_all() and 0 or 1
end

-- Show usage
local function show_usage()
    print("Usage: hype run tests/hype_runner.lua --plugins ans104 [options]")
    print()
    print("Options:")
    print("  --type <type>        Run tests of specific type (unit, integration, performance, security)")
    print("  --verbose            Enable verbose output")
    print("  --include-optional   Include optional tests")
    print("  --help               Show this help")
    print()
end

-- Main entry point
local function main(...)
    local args = {...}
    
    if #args > 0 and (args[1] == "--help" or args[1] == "-h") then
        show_usage()
        return 0
    end
    
    return run_tests(args)
end

-- Execute if this is the main module
if not pcall(debug.getlocal, 4, 1) then
    local exit_code = main(table.unpack(arg or {}))
    os.exit(exit_code)
end

return {
    run_tests = run_tests,
    main = main
}