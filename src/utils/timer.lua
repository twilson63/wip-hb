-- timer.lua - Performance timing utilities for Hyperbeam AO CLI Client
-- Provides high-precision timing, performance measurement, and timing statistics

local timer = {}

-- Timer storage
local active_timers = {}
local completed_timers = {}

-- Platform-specific time functions
local get_time_func
local time_precision = "ms" -- "ms" for milliseconds, "us" for microseconds

-- Initialize timing system based on available functions
local function init_timing_system()
    -- Try to use high-precision timing if available
    if os.clock then
        -- os.clock() provides CPU time in seconds with high precision
        get_time_func = function()
            return os.clock() * 1000 -- Convert to milliseconds
        end
        time_precision = "ms"
    elseif socket and socket.gettime then
        -- socket.gettime() provides wall clock time with high precision
        get_time_func = function()
            return socket.gettime() * 1000 -- Convert to milliseconds
        end
        time_precision = "ms"
    else
        -- Fallback to os.time() (second precision)
        get_time_func = function()
            return os.time() * 1000 -- Convert to milliseconds
        end
        time_precision = "s"
    end
end

-- Initialize on module load
init_timing_system()

-- Get current time in milliseconds
function timer.get_current_time_ms()
    return get_time_func()
end

-- Get current time in microseconds (if supported)
function timer.get_current_time_us()
    if time_precision == "us" then
        return get_time_func()
    else
        return get_time_func() * 1000 -- Convert ms to us
    end
end

-- Start a named timer
function timer.start(name)
    if not name then
        error("Timer name is required")
    end
    
    active_timers[name] = {
        name = name,
        start_time = get_time_func(),
        start_timestamp = os.time()
    }
    
    return active_timers[name]
end

-- Stop a named timer and return elapsed time
function timer.stop(name)
    if not name then
        error("Timer name is required")
    end
    
    local timer_data = active_timers[name]
    if not timer_data then
        return nil, "Timer '" .. name .. "' was not started"
    end
    
    local end_time = get_time_func()
    local elapsed = end_time - timer_data.start_time
    
    -- Move to completed timers
    timer_data.end_time = end_time
    timer_data.elapsed_ms = elapsed
    timer_data.end_timestamp = os.time()
    
    completed_timers[name] = timer_data
    active_timers[name] = nil
    
    return elapsed
end

-- Get elapsed time for an active timer without stopping it
function timer.get_elapsed(name)
    if not name then
        error("Timer name is required")
    end
    
    local timer_data = active_timers[name]
    if not timer_data then
        return nil, "Timer '" .. name .. "' is not active"
    end
    
    local current_time = get_time_func()
    return current_time - timer_data.start_time
end

-- Check if a timer is active
function timer.is_active(name)
    return active_timers[name] ~= nil
end

-- Get all active timer names
function timer.get_active_timers()
    local names = {}
    for name, _ in pairs(active_timers) do
        table.insert(names, name)
    end
    return names
end

-- Get timer data for a completed timer
function timer.get_timer_data(name)
    return completed_timers[name] or active_timers[name]
end

-- Benchmark a function
function timer.benchmark(func, iterations, name)
    iterations = iterations or 1
    name = name or "benchmark"
    
    if type(func) ~= "function" then
        error("First argument must be a function")
    end
    
    local results = {
        name = name,
        iterations = iterations,
        total_time = 0,
        min_time = math.huge,
        max_time = 0,
        times = {}
    }
    
    for i = 1, iterations do
        local start_time = get_time_func()
        
        local success, result = pcall(func)
        
        local end_time = get_time_func()
        local elapsed = end_time - start_time
        
        results.total_time = results.total_time + elapsed
        results.min_time = math.min(results.min_time, elapsed)
        results.max_time = math.max(results.max_time, elapsed)
        table.insert(results.times, elapsed)
        
        if not success then
            results.error = result
            results.failed_iteration = i
            break
        end
    end
    
    results.avg_time = results.total_time / #results.times
    results.completed_iterations = #results.times
    
    -- Calculate standard deviation
    local variance = 0
    for _, time in ipairs(results.times) do
        variance = variance + (time - results.avg_time) ^ 2
    end
    results.std_dev = math.sqrt(variance / #results.times)
    
    return results
end

-- Time a single function execution
function timer.time_function(func, name)
    name = name or "function"
    
    if type(func) ~= "function" then
        error("First argument must be a function")
    end
    
    timer.start(name)
    local success, result = pcall(func)
    local elapsed = timer.stop(name)
    
    if success then
        return elapsed, result
    else
        return elapsed, nil, result -- elapsed, result, error
    end
end

-- Create a timer context for automatic timing
function timer.create_context(name)
    local context = {
        name = name,
        start_time = get_time_func(),
        checkpoints = {}
    }
    
    function context:checkpoint(checkpoint_name)
        local current_time = get_time_func()
        local elapsed = current_time - self.start_time
        
        table.insert(self.checkpoints, {
            name = checkpoint_name,
            elapsed_ms = elapsed,
            timestamp = os.time()
        })
        
        return elapsed
    end
    
    function context:finish()
        local total_elapsed = get_time_func() - self.start_time
        
        return {
            name = self.name,
            total_elapsed_ms = total_elapsed,
            checkpoints = self.checkpoints,
            start_time = self.start_time
        }
    end
    
    return context
end

-- Performance profiler
local profiler = {
    enabled = false,
    profiles = {}
}

function timer.start_profiler()
    profiler.enabled = true
    profiler.profiles = {}
end

function timer.stop_profiler()
    profiler.enabled = false
    return profiler.profiles
end

function timer.profile(name, func)
    if not profiler.enabled then
        return func()
    end
    
    local start_time = get_time_func()
    local success, result = pcall(func)
    local end_time = get_time_func()
    local elapsed = end_time - start_time
    
    if not profiler.profiles[name] then
        profiler.profiles[name] = {
            name = name,
            call_count = 0,
            total_time = 0,
            min_time = math.huge,
            max_time = 0,
            avg_time = 0
        }
    end
    
    local profile = profiler.profiles[name]
    profile.call_count = profile.call_count + 1
    profile.total_time = profile.total_time + elapsed
    profile.min_time = math.min(profile.min_time, elapsed)
    profile.max_time = math.max(profile.max_time, elapsed)
    profile.avg_time = profile.total_time / profile.call_count
    
    if success then
        return result
    else
        error(result)
    end
end

-- Timing statistics
function timer.get_statistics()
    local stats = {
        active_timers_count = 0,
        completed_timers_count = 0,
        total_measured_time = 0,
        avg_timer_duration = 0,
        longest_timer = nil,
        shortest_timer = nil
    }
    
    -- Count active timers
    for _ in pairs(active_timers) do
        stats.active_timers_count = stats.active_timers_count + 1
    end
    
    -- Analyze completed timers
    local total_time = 0
    local count = 0
    local longest_time = 0
    local shortest_time = math.huge
    
    for name, timer_data in pairs(completed_timers) do
        count = count + 1
        total_time = total_time + timer_data.elapsed_ms
        
        if timer_data.elapsed_ms > longest_time then
            longest_time = timer_data.elapsed_ms
            stats.longest_timer = {name = name, elapsed_ms = timer_data.elapsed_ms}
        end
        
        if timer_data.elapsed_ms < shortest_time then
            shortest_time = timer_data.elapsed_ms
            stats.shortest_timer = {name = name, elapsed_ms = timer_data.elapsed_ms}
        end
    end
    
    stats.completed_timers_count = count
    stats.total_measured_time = total_time
    
    if count > 0 then
        stats.avg_timer_duration = total_time / count
    end
    
    return stats
end

-- Utility functions
function timer.format_duration(milliseconds)
    if milliseconds < 1 then
        return string.format("%.3fms", milliseconds)
    elseif milliseconds < 1000 then
        return string.format("%.2fms", milliseconds)
    elseif milliseconds < 60000 then
        return string.format("%.2fs", milliseconds / 1000)
    else
        local minutes = math.floor(milliseconds / 60000)
        local seconds = (milliseconds % 60000) / 1000
        return string.format("%dm %.2fs", minutes, seconds)
    end
end

function timer.sleep(milliseconds)
    if milliseconds <= 0 then return end
    
    -- Use platform-specific sleep if available
    if os.execute then
        if package.config:sub(1,1) == '\\' then
            -- Windows
            os.execute("timeout /t " .. math.ceil(milliseconds / 1000) .. " /nobreak > nul")
        else
            -- Unix-like systems
            os.execute("sleep " .. (milliseconds / 1000))
        end
    else
        -- Fallback busy wait (not recommended for long sleeps)
        local target_time = get_time_func() + milliseconds
        while get_time_func() < target_time do
            -- Busy wait
        end
    end
end

-- Cleanup function
function timer.cleanup()
    -- Stop all active timers
    for name in pairs(active_timers) do
        timer.stop(name)
    end
    
    -- Clear all timer data
    active_timers = {}
    completed_timers = {}
    profiler.profiles = {}
    profiler.enabled = false
end

-- Reset all timers
function timer.reset()
    timer.cleanup()
end

-- Get timing precision information
function timer.get_precision_info()
    return {
        precision = time_precision,
        available_functions = {
            os_clock = os.clock ~= nil,
            socket_gettime = socket and socket.gettime ~= nil,
            os_time = os.time ~= nil
        }
    }
end

return timer