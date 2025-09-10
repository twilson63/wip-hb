-- Luacheck configuration for HBOS

-- Standard globals
std = "lua53"

-- Additional globals
globals = {
    -- Hype runtime globals
    "hype",
    "ans104",
    
    -- Common test globals
    "test",
    "assert_equal",
    "assert_true",
    "assert_false",
    
    -- Node.js-style globals (if using hybrid environment)
    "process",
    "require",
    "module",
    "exports"
}

-- Ignore certain warnings
ignore = {
    "211", -- Unused local variable
    "212", -- Unused argument
    "213", -- Unused loop variable
    "231", -- Variable never accessed
    "311", -- Value assigned to variable is unused
    "411", -- Redefining local variable
    "412", -- Redefining argument
    "421", -- Shadowing local variable
    "422", -- Shadowing argument
    "431", -- Shadowing upvalue
    "432", -- Shadowing upvalue argument
}

-- File-specific configurations
files["tests/**/*.lua"] = {
    -- Allow global test functions in test files
    globals = {
        "test",
        "assert_equal", 
        "assert_true",
        "assert_false",
        "describe",
        "it",
        "setup",
        "teardown"
    }
}

files["src/main.lua"] = {
    -- Allow global access in main entry point
    ignore = {"111", "112"}
}

-- Max line length
max_line_length = 100

-- Max complexity
max_cyclomatic_complexity = 10