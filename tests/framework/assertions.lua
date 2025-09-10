--[[
Assertions Library
Comprehensive assertion functions for test validation
]]

local TestUtilities = require('tests.framework.utils')
local Assertions = {}

-- Assertion failure handling
function Assertions._fail(message, expected, actual, operator)
    local error_msg = message or "Assertion failed"
    
    if expected ~= nil or actual ~= nil then
        error_msg = error_msg .. string.format(
            "\n  Expected: %s\n  Actual: %s", 
            tostring(expected), 
            tostring(actual)
        )
    end
    
    if operator then
        error_msg = error_msg .. "\n  Operator: " .. operator
    end
    
    error(error_msg, 2)
end

-- Basic assertions
function Assertions.equal(actual, expected, message)
    if actual ~= expected then
        Assertions._fail(
            message or "Values are not equal",
            expected, actual, "=="
        )
    end
end

function Assertions.not_equal(actual, expected, message)
    if actual == expected then
        Assertions._fail(
            message or "Values should not be equal",
            "not " .. tostring(expected), actual, "~="
        )
    end
end

function Assertions.deep_equal(actual, expected, message)
    if not TestUtilities.deep_equal(actual, expected) then
        Assertions._fail(
            message or "Objects are not deeply equal",
            expected, actual, "deep =="
        )
    end
end

function Assertions.not_deep_equal(actual, expected, message)
    if TestUtilities.deep_equal(actual, expected) then
        Assertions._fail(
            message or "Objects should not be deeply equal",
            "not " .. tostring(expected), actual, "deep ~="
        )
    end
end

-- Truth assertions
function Assertions.is_true(value, message)
    if value ~= true then
        Assertions._fail(
            message or "Value is not true",
            true, value, "is true"
        )
    end
end

function Assertions.is_false(value, message)
    if value ~= false then
        Assertions._fail(
            message or "Value is not false",
            false, value, "is false"
        )
    end
end

function Assertions.is_truthy(value, message)
    if not value then
        Assertions._fail(
            message or "Value is not truthy",
            "truthy value", value, "is truthy"
        )
    end
end

function Assertions.is_falsy(value, message)
    if value then
        Assertions._fail(
            message or "Value is not falsy",
            "falsy value", value, "is falsy"
        )
    end
end

-- Nil assertions
function Assertions.is_nil(value, message)
    if value ~= nil then
        Assertions._fail(
            message or "Value is not nil",
            nil, value, "is nil"
        )
    end
end

function Assertions.is_not_nil(value, message)
    if value == nil then
        Assertions._fail(
            message or "Value is nil",
            "not nil", value, "is not nil"
        )
    end
end

-- Type assertions
function Assertions.is_type(value, expected_type, message)
    local actual_type = type(value)
    if actual_type ~= expected_type then
        Assertions._fail(
            message or string.format("Value is not of type %s", expected_type),
            expected_type, actual_type, "type"
        )
    end
end

function Assertions.is_string(value, message)
    Assertions.is_type(value, "string", message or "Value is not a string")
end

function Assertions.is_number(value, message)
    Assertions.is_type(value, "number", message or "Value is not a number")
end

function Assertions.is_boolean(value, message)
    Assertions.is_type(value, "boolean", message or "Value is not a boolean")
end

function Assertions.is_table(value, message)
    Assertions.is_type(value, "table", message or "Value is not a table")
end

function Assertions.is_function(value, message)
    Assertions.is_type(value, "function", message or "Value is not a function")
end

-- Numeric assertions
function Assertions.greater_than(actual, expected, message)
    if not (actual > expected) then
        Assertions._fail(
            message or string.format("%s is not greater than %s", actual, expected),
            "> " .. tostring(expected), actual, ">"
        )
    end
end

function Assertions.greater_than_or_equal(actual, expected, message)
    if not (actual >= expected) then
        Assertions._fail(
            message or string.format("%s is not greater than or equal to %s", actual, expected),
            ">= " .. tostring(expected), actual, ">="
        )
    end
end

function Assertions.less_than(actual, expected, message)
    if not (actual < expected) then
        Assertions._fail(
            message or string.format("%s is not less than %s", actual, expected),
            "< " .. tostring(expected), actual, "<"
        )
    end
end

function Assertions.less_than_or_equal(actual, expected, message)
    if not (actual <= expected) then
        Assertions._fail(
            message or string.format("%s is not less than or equal to %s", actual, expected),
            "<= " .. tostring(expected), actual, "<="
        )
    end
end

function Assertions.near(actual, expected, tolerance, message)
    tolerance = tolerance or 0.001
    local diff = math.abs(actual - expected)
    if diff > tolerance then
        Assertions._fail(
            message or string.format("%s is not near %s (tolerance: %s)", actual, expected, tolerance),
            string.format("%s ± %s", expected, tolerance), actual, "~="
        )
    end
end

-- String assertions
function Assertions.contains(haystack, needle, message)
    if type(haystack) == "string" then
        if not haystack:find(needle, 1, true) then
            Assertions._fail(
                message or string.format("String does not contain '%s'", needle),
                "contains '" .. needle .. "'", haystack, "contains"
            )
        end
    elseif type(haystack) == "table" then
        if not TestUtilities.array_contains(haystack, needle) then
            Assertions._fail(
                message or "Array does not contain expected value",
                "contains " .. tostring(needle), haystack, "contains"
            )
        end
    else
        error("contains assertion only works with strings and tables")
    end
end

function Assertions.not_contains(haystack, needle, message)
    if type(haystack) == "string" then
        if haystack:find(needle, 1, true) then
            Assertions._fail(
                message or string.format("String should not contain '%s'", needle),
                "does not contain '" .. needle .. "'", haystack, "not contains"
            )
        end
    elseif type(haystack) == "table" then
        if TestUtilities.array_contains(haystack, needle) then
            Assertions._fail(
                message or "Array should not contain value",
                "does not contain " .. tostring(needle), haystack, "not contains"
            )
        end
    else
        error("not_contains assertion only works with strings and tables")
    end
end

function Assertions.starts_with(str, prefix, message)
    if not TestUtilities.starts_with(str, prefix) then
        Assertions._fail(
            message or string.format("String does not start with '%s'", prefix),
            "starts with '" .. prefix .. "'", str, "starts with"
        )
    end
end

function Assertions.ends_with(str, suffix, message)
    if not TestUtilities.ends_with(str, suffix) then
        Assertions._fail(
            message or string.format("String does not end with '%s'", suffix),
            "ends with '" .. suffix .. "'", str, "ends with"
        )
    end
end

function Assertions.matches(str, pattern, message)
    if not str:match(pattern) then
        Assertions._fail(
            message or string.format("String does not match pattern '%s'", pattern),
            "matches '" .. pattern .. "'", str, "matches"
        )
    end
end

-- Table assertions
function Assertions.has_key(table_obj, key, message)
    if table_obj[key] == nil then
        Assertions._fail(
            message or string.format("Table does not have key '%s'", key),
            "has key '" .. tostring(key) .. "'", table_obj, "has key"
        )
    end
end

function Assertions.not_has_key(table_obj, key, message)
    if table_obj[key] ~= nil then
        Assertions._fail(
            message or string.format("Table should not have key '%s'", key),
            "does not have key '" .. tostring(key) .. "'", table_obj, "not has key"
        )
    end
end

function Assertions.has_length(obj, expected_length, message)
    local actual_length
    if type(obj) == "string" then
        actual_length = #obj
    elseif type(obj) == "table" then
        actual_length = #obj  -- Works for arrays
        if actual_length == 0 then
            -- Check if it's a hash table
            actual_length = TestUtilities.table_size(obj)
        end
    else
        error("has_length only works with strings and tables")
    end
    
    if actual_length ~= expected_length then
        Assertions._fail(
            message or string.format("Length is not %d", expected_length),
            expected_length, actual_length, "length"
        )
    end
end

function Assertions.is_empty(obj, message)
    if type(obj) == "string" then
        if #obj ~= 0 then
            Assertions._fail(message or "String is not empty", "empty string", obj, "is empty")
        end
    elseif type(obj) == "table" then
        if next(obj) ~= nil then
            Assertions._fail(message or "Table is not empty", "empty table", obj, "is empty")
        end
    else
        error("is_empty only works with strings and tables")
    end
end

function Assertions.is_not_empty(obj, message)
    if type(obj) == "string" then
        if #obj == 0 then
            Assertions._fail(message or "String is empty", "non-empty string", obj, "is not empty")
        end
    elseif type(obj) == "table" then
        if next(obj) == nil then
            Assertions._fail(message or "Table is empty", "non-empty table", obj, "is not empty")
        end
    else
        error("is_not_empty only works with strings and tables")
    end
end

-- Function assertions
function Assertions.throws(func, expected_error_pattern, message)
    local success, error_msg = pcall(func)
    
    if success then
        Assertions._fail(
            message or "Function did not throw an error",
            "error to be thrown", "no error", "throws"
        )
    end
    
    if expected_error_pattern then
        if not error_msg:match(expected_error_pattern) then
            Assertions._fail(
                message or "Error message does not match expected pattern",
                expected_error_pattern, error_msg, "error matches"
            )
        end
    end
end

function Assertions.not_throws(func, message)
    local success, error_msg = pcall(func)
    
    if not success then
        Assertions._fail(
            message or "Function threw an unexpected error",
            "no error", error_msg, "not throws"
        )
    end
end

-- Performance assertions
function Assertions.completes_within(func, max_duration, message)
    local start_time = os.clock()
    func()
    local actual_duration = os.clock() - start_time
    
    if actual_duration > max_duration then
        Assertions._fail(
            message or string.format("Function took too long to complete (%.3fs)", actual_duration),
            string.format("within %.3fs", max_duration),
            string.format("%.3fs", actual_duration),
            "completes within"
        )
    end
end

-- Mock assertions
function Assertions.was_called(mock_func, message)
    local mock_system = require('tests.framework.mocks')
    if not mock_system.was_called(mock_func) then
        Assertions._fail(
            message or "Mock function was not called",
            "function to be called", "function not called", "was called"
        )
    end
end

function Assertions.was_called_times(mock_func, expected_count, message)
    local mock_system = require('tests.framework.mocks')
    local actual_count = mock_system.call_count(mock_func)
    
    if actual_count ~= expected_count then
        Assertions._fail(
            message or string.format("Mock function was not called expected number of times"),
            expected_count, actual_count, "called times"
        )
    end
end

function Assertions.was_called_with(mock_func, expected_args, message)
    local mock_system = require('tests.framework.mocks')
    local calls = mock_system.get_calls(mock_func)
    
    for _, call in ipairs(calls) do
        if TestUtilities.deep_equal(call.args, expected_args) then
            return -- Found matching call
        end
    end
    
    Assertions._fail(
        message or "Mock function was not called with expected arguments",
        expected_args, calls, "called with"
    )
end

-- Aliases for common assertions
Assertions.eq = Assertions.equal
Assertions.ne = Assertions.not_equal
Assertions.ok = Assertions.is_truthy
Assertions.nok = Assertions.is_falsy
Assertions.same = Assertions.deep_equal
Assertions.not_same = Assertions.not_deep_equal

return Assertions