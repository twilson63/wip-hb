--[[
Unit Tests for Logging System
Tests for multi-level logging, formatting, and performance tracking
]]

local TestFramework = require('tests.framework')
TestFramework.init()

local logger = require('src.utils.logger')

local suite = TestFramework.suite("Logging System")

describe("Logger Configuration", function()
    it("should have correct default log levels", function()
        assert.equal(logger.LOG_LEVELS.DEBUG, 1)
        assert.equal(logger.LOG_LEVELS.INFO, 2)
        assert.equal(logger.LOG_LEVELS.WARN, 3)
        assert.equal(logger.LOG_LEVELS.ERROR, 4)
    end)
    
    it("should have level names for display", function()
        assert.equal(logger.LEVEL_NAMES[1], "DEBUG")
        assert.equal(logger.LEVEL_NAMES[2], "INFO")
        assert.equal(logger.LEVEL_NAMES[3], "WARN")
        assert.equal(logger.LEVEL_NAMES[4], "ERROR")
    end)
    
    it("should configure logging level", function()
        logger.configure({
            level = logger.LOG_LEVELS.WARN,
            debug_mode = true
        })
        
        local config = logger.get_config()
        assert.equal(config.level, logger.LOG_LEVELS.WARN)
        assert.is_true(config.debug_mode)
    end)
    
    it("should configure colors and timestamps", function()
        logger.configure({
            enable_colors = false,
            enable_timestamps = false
        })
        
        local config = logger.get_config()
        assert.is_false(config.enable_colors)
        assert.is_false(config.enable_timestamps)
    end)
end)

describe("Basic Logging", function()
    local captured_output = {}
    
    setup(function()
        -- Mock print function to capture output
        _G.original_print = print
        print = function(...)
            table.insert(captured_output, table.concat({...}, "\t"))
        end
        
        logger.configure({
            level = logger.LOG_LEVELS.DEBUG,
            enable_colors = false,
            enable_timestamps = false
        })
    end)
    
    teardown(function()
        print = _G.original_print
        logger.configure({
            level = logger.LOG_LEVELS.INFO,
            enable_colors = true,
            enable_timestamps = true
        })
    end)
    
    before_each(function()
        captured_output = {}
    end)
    
    it("should log debug messages", function()
        logger.debug("test debug message")
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "DEBUG")
        assert.contains(captured_output[1], "test debug message")
    end)
    
    it("should log info messages", function()
        logger.info("test info message")
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "INFO")
        assert.contains(captured_output[1], "test info message")
    end)
    
    it("should log warning messages", function()
        logger.warn("test warning message")
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "WARN")
        assert.contains(captured_output[1], "test warning message")
    end)
    
    it("should log error messages", function()
        logger.error("test error message")
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "ERROR")
        assert.contains(captured_output[1], "test error message")
    end)
    
    it("should respect log level filtering", function()
        logger.configure({level = logger.LOG_LEVELS.WARN})
        
        logger.debug("debug message")
        logger.info("info message")
        logger.warn("warning message")
        logger.error("error message")
        
        assert.equal(#captured_output, 2)  -- Only WARN and ERROR
        assert.contains(captured_output[1], "WARN")
        assert.contains(captured_output[2], "ERROR")
    end)
end)

describe("Contextual Logging", function()
    local captured_output = {}
    
    setup(function()
        _G.original_print = print
        print = function(...)
            table.insert(captured_output, table.concat({...}, "\t"))
        end
        
        logger.configure({
            level = logger.LOG_LEVELS.DEBUG,
            enable_colors = false,
            enable_timestamps = false
        })
    end)
    
    teardown(function()
        print = _G.original_print
    end)
    
    before_each(function()
        captured_output = {}
    end)
    
    it("should create contextual loggers", function()
        local ctx_logger = logger.get_logger("test.context")
        
        ctx_logger.info("contextual message")
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "[test.context]")
        assert.contains(captured_output[1], "contextual message")
    end)
    
    it("should support nested contexts", function()
        local ctx_logger = logger.get_logger("module.submodule.component")
        
        ctx_logger.debug("nested context message")
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "[module.submodule.component]")
    end)
    
    it("should support context data", function()
        local ctx_logger = logger.get_logger("http.client")
        
        ctx_logger.info("HTTP request", {
            method = "GET",
            url = "https://example.com",
            status = 200
        })
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "HTTP request")
        assert.contains(captured_output[1], "GET")
        assert.contains(captured_output[1], "https://example.com")
    end)
end)

describe("Performance Logging", function()
    local captured_output = {}
    
    setup(function()
        _G.original_print = print
        print = function(...)
            table.insert(captured_output, table.concat({...}, "\t"))
        end
        
        logger.configure({
            level = logger.LOG_LEVELS.DEBUG,
            enable_colors = false,
            enable_timestamps = false
        })
    end)
    
    teardown(function()
        print = _G.original_print
    end)
    
    before_each(function()
        captured_output = {}
    end)
    
    it("should measure operation timing", function()
        local timer = logger.start_timer("test_operation")
        
        -- Simulate some work
        test.sleep(0.01)
        
        logger.end_timer(timer, "Test operation completed")
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "Test operation completed")
        assert.contains(captured_output[1], "ms")
    end)
    
    it("should log performance metrics", function()
        logger.perf("database_query", {
            duration = 150,
            query = "SELECT * FROM processes",
            rows_returned = 42
        })
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "PERF")
        assert.contains(captured_output[1], "database_query")
        assert.contains(captured_output[1], "150")
        assert.contains(captured_output[1], "42")
    end)
    
    it("should track memory usage", function()
        local initial_memory = logger.get_memory_usage()
        
        -- Create some data
        local large_table = {}
        for i = 1, 1000 do
            large_table[i] = string.rep("x", 100)
        end
        
        local final_memory = logger.get_memory_usage()
        
        assert.greater_than(final_memory, initial_memory)
    end)
end)

describe("Error Logging", function()
    local captured_output = {}
    
    setup(function()
        _G.original_print = print
        print = function(...)
            table.insert(captured_output, table.concat({...}, "\t"))
        end
        
        logger.configure({
            level = logger.LOG_LEVELS.DEBUG,
            enable_colors = false,
            enable_timestamps = false
        })
    end)
    
    teardown(function()
        print = _G.original_print
    end)
    
    before_each(function()
        captured_output = {}
    end)
    
    it("should log errors with stack traces", function()
        local function failing_function()
            error("Something went wrong")
        end
        
        local ok, err = pcall(failing_function)
        if not ok then
            logger.error_with_stack("Function failed", err)
        end
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "ERROR")
        assert.contains(captured_output[1], "Function failed")
        assert.contains(captured_output[1], "Something went wrong")
    end)
    
    it("should log exception details", function()
        logger.exception("Network timeout", {
            url = "https://example.com",
            timeout = 30000,
            attempt = 3
        })
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "EXCEPTION")
        assert.contains(captured_output[1], "Network timeout")
        assert.contains(captured_output[1], "https://example.com")
    end)
    
    it("should sanitize sensitive information", function()
        logger.error("Authentication failed", {
            user = "test_user",
            password = "secret123",
            token = "bearer_token_xyz"
        })
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "test_user")
        assert.not_contains(captured_output[1], "secret123")
        assert.not_contains(captured_output[1], "bearer_token_xyz")
        assert.contains(captured_output[1], "[REDACTED]")
    end)
end)

describe("Logger Buffer Management", function()
    it("should maintain message buffer", function()
        logger.configure({buffer_size = 5})
        
        -- Fill buffer beyond capacity
        for i = 1, 10 do
            logger.info("Message " .. i)
        end
        
        local buffer = logger.get_buffer()
        assert.equal(#buffer, 5)  -- Should keep only last 5
        assert.contains(buffer[#buffer], "Message 10")  -- Last message
    end)
    
    it("should clear buffer on demand", function()
        logger.info("Test message")
        local buffer = logger.get_buffer()
        assert.greater_than(#buffer, 0)
        
        logger.clear_buffer()
        buffer = logger.get_buffer()
        assert.equal(#buffer, 0)
    end)
    
    it("should export buffer to file", function()
        local fs_mock = mock.mock_filesystem()
        
        logger.info("Export test message")
        logger.export_buffer("/test/log_export.txt")
        
        assert.is_true(fs_mock.file_exists("/test/log_export.txt"))
        
        mock.restore_all()
    end)
end)

return suite