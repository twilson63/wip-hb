--[[
Retry Mechanism with Exponential Backoff
Handles retry logic for network operations with configurable policies.
]]--

local retry = {}

-- Default retry configuration
local DEFAULT_CONFIG = {
    max_attempts = 6,
    base_delay = 2,        -- seconds
    max_delay = 64,        -- seconds
    jitter = true,         -- Add random jitter to prevent thundering herd
    backoff_factor = 2,    -- Exponential backoff multiplier
}

-- Retry handler constructor
function retry.new(config)
    config = config or {}
    
    -- Merge with defaults
    for k, v in pairs(DEFAULT_CONFIG) do
        if config[k] == nil then
            config[k] = v
        end
    end
    
    local handler = {
        config = config,
        stats = {
            total_attempts = 0,
            total_retries = 0,
            max_attempts_reached = 0
        }
    }
    
    setmetatable(handler, { __index = retry })
    return handler
end

-- Calculate delay with exponential backoff and optional jitter
function retry:_calculate_delay(attempt)
    local delay = self.config.base_delay * (self.config.backoff_factor ^ (attempt - 1))
    
    -- Apply maximum delay limit
    delay = math.min(delay, self.config.max_delay)
    
    -- Add jitter if enabled
    if self.config.jitter then
        local jitter_range = delay * 0.1  -- 10% jitter
        local jitter = (math.random() - 0.5) * 2 * jitter_range
        delay = delay + jitter
    end
    
    return math.max(delay, 0)
end

-- Sleep function (platform-independent)
function retry:_sleep(seconds)
    -- Use Hype runtime sleep if available
    if hype and hype.sleep then
        hype.sleep(seconds * 1000) -- Hype expects milliseconds
    else
        -- Fallback to os.execute sleep
        local sleep_cmd
        if package.config:sub(1,1) == '\\' then
            -- Windows
            sleep_cmd = "timeout /t " .. math.ceil(seconds) .. " >nul"
        else
            -- Unix-like systems
            sleep_cmd = "sleep " .. seconds
        end
        os.execute(sleep_cmd)
    end
end

-- Execute operation with retry logic
function retry:execute(operation, should_retry_fn)
    should_retry_fn = should_retry_fn or function() return true end
    
    local attempt = 1
    local last_error = nil
    
    while attempt <= self.config.max_attempts do
        self.stats.total_attempts = self.stats.total_attempts + 1
        
        local success, result = pcall(operation)
        
        if success then
            return {
                success = true,
                result = result,
                attempts = attempt,
                total_delay = self:_get_total_delay(attempt - 1)
            }
        else
            last_error = result
            
            -- Check if we should retry
            local should_retry = should_retry_fn(last_error, attempt)
            
            if not should_retry or attempt >= self.config.max_attempts then
                if attempt >= self.config.max_attempts then
                    self.stats.max_attempts_reached = self.stats.max_attempts_reached + 1
                end
                
                return self:_create_promise():reject({
                    error = last_error,
                    attempts = attempt,
                    max_attempts_reached = attempt >= self.config.max_attempts,
                    total_delay = self:_get_total_delay(attempt - 1)
                })
            end
            
            -- Calculate and apply delay before retry
            local delay = self:_calculate_delay(attempt)
            self:_sleep(delay)
            
            self.stats.total_retries = self.stats.total_retries + 1
            attempt = attempt + 1
        end
    end
    
    -- Should never reach here, but handle it gracefully
    return self:_create_promise():reject({
        error = last_error or "Unknown error",
        attempts = attempt,
        max_attempts_reached = true,
        total_delay = self:_get_total_delay(attempt - 1)
    })
end

-- Calculate total delay for given number of retries
function retry:_get_total_delay(retries)
    local total = 0
    for i = 1, retries do
        total = total + self:_calculate_delay(i)
    end
    return total
end

-- Simple Promise-like implementation for consistent API
function retry:_create_promise()
    local promise = {}
    
    function promise:catch(error_handler)
        return {
            success = false,
            catch = function(self, handler)
                return handler(self.error)
            end
        }
    end
    
    function promise:reject(error_data)
        return {
            success = false,
            error = error_data.error,
            attempts = error_data.attempts,
            max_attempts_reached = error_data.max_attempts_reached,
            total_delay = error_data.total_delay,
            catch = function(self, handler)
                return handler(self.error)
            end
        }
    end
    
    return promise
end

-- Execute with timeout
function retry:execute_with_timeout(operation, timeout_seconds, should_retry_fn)
    local start_time = os.clock()
    
    local timed_operation = function()
        local operation_start = os.clock()
        local result = operation()
        local elapsed = os.clock() - operation_start
        
        -- Check if total time (including retries) has exceeded timeout
        if os.clock() - start_time > timeout_seconds then
            error("Operation timeout exceeded after " .. timeout_seconds .. " seconds")
        end
        
        return result
    end
    
    return self:execute(timed_operation, should_retry_fn)
end

-- Retry with custom backoff strategy
function retry:execute_custom_backoff(operation, delays, should_retry_fn)
    should_retry_fn = should_retry_fn or function() return true end
    
    local attempt = 1
    local last_error = nil
    
    for _, delay in ipairs(delays) do
        self.stats.total_attempts = self.stats.total_attempts + 1
        
        local success, result = pcall(operation)
        
        if success then
            return {
                success = true,
                result = result,
                attempts = attempt,
                total_delay = attempt > 1 and delays[attempt - 1] or 0
            }
        else
            last_error = result
            
            -- Check if we should retry
            local should_retry = should_retry_fn(last_error, attempt)
            
            if not should_retry then
                break
            end
            
            -- Apply delay
            self:_sleep(delay)
            self.stats.total_retries = self.stats.total_retries + 1
            attempt = attempt + 1
        end
    end
    
    -- Final attempt without delay
    if attempt <= #delays + 1 then
        self.stats.total_attempts = self.stats.total_attempts + 1
        
        local success, result = pcall(operation)
        if success then
            return {
                success = true,
                result = result,
                attempts = attempt,
                total_delay = #delays > 0 and delays[#delays] or 0
            }
        else
            last_error = result
        end
    end
    
    return self:_create_promise():reject({
        error = last_error or "Unknown error",
        attempts = attempt,
        max_attempts_reached = true,
        total_delay = #delays > 0 and delays[#delays] or 0
    })
end

-- Get retry statistics
function retry:get_stats()
    return {
        total_attempts = self.stats.total_attempts,
        total_retries = self.stats.total_retries,
        max_attempts_reached = self.stats.max_attempts_reached,
        retry_rate = self.stats.total_attempts > 0 and 
                    self.stats.total_retries / self.stats.total_attempts or 0,
        config = self.config
    }
end

-- Reset statistics
function retry:reset_stats()
    self.stats = {
        total_attempts = 0,
        total_retries = 0,
        max_attempts_reached = 0
    }
end

-- Predefined retry policies
retry.POLICIES = {
    -- Conservative: fewer retries, longer delays
    CONSERVATIVE = {
        max_attempts = 3,
        base_delay = 5,
        max_delay = 30,
        jitter = true
    },
    
    -- Aggressive: more retries, shorter delays
    AGGRESSIVE = {
        max_attempts = 10,
        base_delay = 1,
        max_delay = 16,
        jitter = true
    },
    
    -- Network: optimized for network operations
    NETWORK = {
        max_attempts = 6,
        base_delay = 2,
        max_delay = 64,
        jitter = true
    },
    
    -- Fast: minimal delays for quick operations
    FAST = {
        max_attempts = 3,
        base_delay = 0.5,
        max_delay = 4,
        jitter = false
    }
}

-- Create retry handler with predefined policy
function retry.with_policy(policy_name)
    local policy = retry.POLICIES[policy_name]
    if not policy then
        error("Unknown retry policy: " .. tostring(policy_name))
    end
    
    return retry.new(policy)
end

return retry