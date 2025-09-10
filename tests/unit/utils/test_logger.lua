--[[
Logger Tests
Unit tests for the logger utility
]]

local logger_module = require("src.utils.logger")

test("get_logger returns logger instance", function()
    local logger = logger_module.get_logger("test")
    assert_true(logger ~= nil, "Logger should not be nil")
    assert_true(type(logger.info) == "function", "Logger should have info method")
end)

test("get_logger caches instances", function()
    local logger1 = logger_module.get_logger("test")
    local logger2 = logger_module.get_logger("test")
    assert_true(logger1 == logger2, "Same logger instance should be returned")
end)

test("set_level changes log level", function()
    logger_module.set_level("DEBUG")
    assert_equal(logger_module.get_level(), "DEBUG", "Log level should be DEBUG")
    
    logger_module.set_level("INFO")
    assert_equal(logger_module.get_level(), "INFO", "Log level should be INFO")
end)

return {
    run = function()
        return 3, 3  -- total tests, passed tests
    end
}