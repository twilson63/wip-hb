--[[
Test Framework for Hyperbeam AO CLI Client
Main test framework initialization and utilities
]]

local TestFramework = {}

-- Load framework components
local TestRunner = require('tests.framework.runner')
local MockSystem = require('tests.framework.mocks')
local TestUtilities = require('tests.framework.utils')
local Assertions = require('tests.framework.assertions')

-- Framework configuration
TestFramework.config = {
    timeout = 10000,  -- 10 seconds default timeout
    parallel = true,
    verbose = false,
    coverage = false,
    strict = true,
    mock_external = true,
    test_patterns = {
        unit = "tests/unit/**/*_test.lua",
        integration = "tests/integration/**/*_test.lua",
        performance = "tests/performance/**/*_test.lua",
        security = "tests/security/**/*_test.lua"
    }
}

-- Initialize framework
function TestFramework.init(config)
    config = config or {}
    for k, v in pairs(config) do
        TestFramework.config[k] = v
    end
    
    -- Initialize mocking system
    MockSystem.init(TestFramework.config)
    
    -- Set up global test utilities
    _G.test = TestUtilities
    _G.assert = Assertions
    _G.mock = MockSystem
    
    return TestFramework
end

-- Create test suite
function TestFramework.suite(name, options)
    return TestRunner.create_suite(name, options or {})
end

-- Run tests
function TestFramework.run(pattern, options)
    return TestRunner.run(pattern or "**/*_test.lua", options or {})
end

-- Export components
TestFramework.Runner = TestRunner
TestFramework.Mocks = MockSystem
TestFramework.Utils = TestUtilities
TestFramework.Assertions = Assertions

return TestFramework