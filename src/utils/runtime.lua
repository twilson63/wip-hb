-- runtime.lua - Hype runtime integration and feature detection
-- Provides native Hype runtime integration with fallback compatibility

local runtime = {}

-- Initialize Hype runtime if available
local hype = nil
local hype_available = false

-- Try to load Hype runtime
local function init_hype()
    local success, hype_module = pcall(require, 'hype')
    if success then
        hype = hype_module
        hype_available = true
    end
end

init_hype()

-- Runtime detection with Hype-first approach
function runtime.detect()
    local env = {
        is_hype = hype_available,
        is_lua = not hype_available and not jit,
        is_luajit = not hype_available and jit ~= nil,
        version = _VERSION,
        hype_version = hype and hype.version or nil
    }
    
    return env
end

-- Try to load a module with fallback
function runtime.require_with_fallback(module_name, fallback_path)
    local ok, module = pcall(require, module_name)
    if ok then
        return module
    end
    
    -- Try fallback
    if fallback_path then
        local fallback_ok, fallback_module = pcall(require, fallback_path)
        if fallback_ok then
            return fallback_module
        end
    end
    
    -- If all else fails, error
    error("Could not load module '" .. module_name .. "' or fallback '" .. (fallback_path or "none") .. "'")
end

-- Get HTTP client using Hype's built-in HTTP module
function runtime.get_http()
    if hype_available then
        -- Use Hype's native HTTP module
        local success, http_module = pcall(require, 'http')
        if success then
            return http_module
        end
    end
    
    -- Fallback to mock implementation for testing
    return runtime.require_with_fallback('http', 'utils.http_mock')
end

-- Get JSON handler using Hype's built-in JSON module
function runtime.get_json()
    if hype_available then
        -- Use Hype's native JSON module
        local success, json_module = pcall(require, 'json')
        if success then
            return json_module
        end
    end
    
    -- Fallback to mock implementation for testing
    return runtime.require_with_fallback('json', 'utils.json_mock')
end

-- Get crypto module using Hype's built-in crypto capabilities
function runtime.get_crypto()
    if hype_available then
        local success, crypto_module = pcall(require, 'crypto')
        if success then
            return crypto_module
        end
    end
    
    -- Fallback to basic crypto operations
    return runtime.require_with_fallback('crypto', 'utils.crypto_fallback')
end

-- Get key-value store using Hype's built-in KV module
function runtime.get_kv()
    if hype_available then
        local success, kv_module = pcall(require, 'kv')
        if success then
            return kv_module
        end
    end
    
    -- Return nil if no KV store available (optional feature)
    return nil
end

-- Get file system operations using Hype's built-in FS module
function runtime.get_fs()
    if hype_available then
        local success, fs_module = pcall(require, 'fs')
        if success then
            return fs_module
        end
    end
    
    -- Fallback to basic file operations
    return {
        read = function(path)
            local file = io.open(path, 'r')
            if not file then return nil end
            local content = file:read('*all')
            file:close()
            return content
        end,
        write = function(path, content)
            local file = io.open(path, 'w')
            if not file then return false end
            file:write(content)
            file:close()
            return true
        end,
        exists = function(path)
            local file = io.open(path, 'r')
            if file then
                file:close()
                return true
            end
            return false
        end
    }
end

-- Check if we're running in Hype runtime (legacy compatibility)
function runtime.is_hype()
    return hype_available
end

-- Check if we're running in full Hype runtime environment
function runtime.has_full_capabilities()
    return hype_available and 
           pcall(require, 'http') and 
           pcall(require, 'json') and
           pcall(require, 'crypto')
end

-- Get comprehensive runtime capabilities report
function runtime.get_capabilities()
    local caps = {
        runtime = runtime.detect(),
        hype_available = hype_available,
        modules = {}
    }
    
    -- Test core Hype modules
    local test_modules = {'http', 'json', 'crypto', 'fs', 'kv', 'time', 'signal'}
    
    for _, module_name in ipairs(test_modules) do
        caps.modules[module_name] = pcall(require, module_name)
    end
    
    -- Test ANS-104 plugin
    caps.plugins = {
        ans104 = pcall(require, 'ans104')
    }
    
    return caps
end

-- Get runtime information (legacy compatibility)
function runtime.get_info()
    return {
        is_hype = runtime.is_hype(),
        lua_version = _VERSION,
        has_http = pcall(require, 'http'),
        has_json = pcall(require, 'json'),
        has_crypto = pcall(require, 'crypto'),
        has_fs = pcall(require, 'fs')
    }
end

-- Get high-precision timer using Hype's time module
function runtime.get_timer()
    if hype_available and hype.time then
        return {
            now = hype.time.now,
            sleep = hype.time.sleep,
            timeout = hype.time.timeout,
            interval = hype.time.interval
        }
    end
    
    -- Fallback to os.clock with basic operations
    return {
        now = os.clock,
        sleep = function(ms)
            local start = os.clock()
            repeat until os.clock() > start + (ms / 1000)
        end,
        timeout = function(ms, callback)
            -- Basic timeout implementation
            local start = os.clock()
            while os.clock() - start < (ms / 1000) do
                if callback() then break end
            end
        end
    }
end

-- Get signal handling using Hype's signal module
function runtime.get_signals()
    if hype_available and hype.signal then
        return hype.signal
    end
    
    -- Return stub implementation for non-Hype environments
    return {
        on = function(signal, handler) end,
        off = function(signal, handler) end,
        emit = function(signal, data) end
    }
end

-- Get ANS-104 plugin capabilities
function runtime.get_ans104()
    local success, ans104 = pcall(require, 'ans104')
    if success then
        return ans104
    end
    return nil
end

-- Validate Hype runtime environment
function runtime.validate_hype_environment()
    if not hype_available then
        return false, "Hype runtime not available"
    end
    
    local required_modules = {'http', 'json', 'crypto'}
    local missing = {}
    
    for _, module_name in ipairs(required_modules) do
        if not pcall(require, module_name) then
            table.insert(missing, module_name)
        end
    end
    
    if #missing > 0 then
        return false, "Missing required modules: " .. table.concat(missing, ", ")
    end
    
    return true, "Hype environment validated"
end

return runtime