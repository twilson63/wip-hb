#!/usr/bin/env hype
-- scripts/generate_perf_report.lua - Generate comprehensive performance report

package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")
local json = runtime.get_json()
local fs = runtime.get_fs()

-- Performance data collection
local perf_data = {
    timestamp = os.time(),
    runtime_info = runtime.get_capabilities(),
    benchmarks = {},
    system_info = {
        platform = os.getenv("OS") or "unknown",
        lua_version = _VERSION,
        memory_baseline = collectgarbage("count")
    }
}

-- Collect performance benchmarks
local function collect_benchmarks()
    local timer = runtime.get_timer()
    
    -- Runtime detection benchmark
    local iterations = 1000
    local start_time = timer.now()
    for i = 1, iterations do
        runtime.detect()
    end
    local end_time = timer.now()
    
    perf_data.benchmarks.runtime_detection = {
        iterations = iterations,
        total_time = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000),
        avg_time = ((timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)) / iterations)
    }
    
    -- JSON performance benchmark
    local test_obj = {
        id = 123,
        name = "performance test",
        data = string.rep("test", 100),
        nested = {a = 1, b = 2, c = {d = 3}}
    }
    
    iterations = 1000
    start_time = timer.now()
    for i = 1, iterations do
        local encoded = (json.encode or json.stringify)(test_obj)
        local decoded = (json.decode or json.parse)(encoded)
    end
    end_time = timer.now()
    
    perf_data.benchmarks.json_operations = {
        iterations = iterations,
        total_time = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000),
        avg_time = ((timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)) / iterations)
    }
    
    -- HTTP client initialization
    iterations = 100
    start_time = timer.now()
    for i = 1, iterations do
        runtime.get_http()
    end
    end_time = timer.now()
    
    perf_data.benchmarks.http_init = {
        iterations = iterations,
        total_time = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000),
        avg_time = ((timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)) / iterations)
    }
end

-- Generate performance report
local function generate_report()
    collect_benchmarks()
    
    -- JSON report
    local json_report = (json.encode or json.stringify)(perf_data)
    fs.write("performance-report.json", json_report)
    
    -- HTML report
    local html_report = [[
<!DOCTYPE html>
<html>
<head>
    <title>HBOS Performance Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        .header { background: #f0f0f0; padding: 20px; border-radius: 5px; }
        .benchmark { margin: 20px 0; padding: 15px; border: 1px solid #ddd; }
        .metric { margin: 10px 0; }
        .value { font-weight: bold; color: #2196F3; }
        .good { color: #4CAF50; }
        .warning { color: #FF9800; }
        .error { color: #F44336; }
    </style>
</head>
<body>
    <div class="header">
        <h1>HBOS Performance Report</h1>
        <p>Generated: ]] .. os.date("%Y-%m-%d %H:%M:%S", perf_data.timestamp) .. [[</p>
        <p>Runtime: ]] .. (perf_data.runtime_info.hype_available and "Hype" or "Fallback") .. [[</p>
    </div>
    
    <div class="benchmark">
        <h2>Runtime Detection</h2>
        <div class="metric">Iterations: <span class="value">]] .. perf_data.benchmarks.runtime_detection.iterations .. [[</span></div>
        <div class="metric">Average Time: <span class="value">]] .. string.format("%.3f", perf_data.benchmarks.runtime_detection.avg_time) .. [[ms</span></div>
        <div class="metric">Total Time: <span class="value">]] .. string.format("%.2f", perf_data.benchmarks.runtime_detection.total_time) .. [[ms</span></div>
    </div>
    
    <div class="benchmark">
        <h2>JSON Operations</h2>
        <div class="metric">Iterations: <span class="value">]] .. perf_data.benchmarks.json_operations.iterations .. [[</span></div>
        <div class="metric">Average Time: <span class="value">]] .. string.format("%.3f", perf_data.benchmarks.json_operations.avg_time) .. [[ms</span></div>
        <div class="metric">Total Time: <span class="value">]] .. string.format("%.2f", perf_data.benchmarks.json_operations.total_time) .. [[ms</span></div>
    </div>
    
    <div class="benchmark">
        <h2>HTTP Client Initialization</h2>
        <div class="metric">Iterations: <span class="value">]] .. perf_data.benchmarks.http_init.iterations .. [[</span></div>
        <div class="metric">Average Time: <span class="value">]] .. string.format("%.3f", perf_data.benchmarks.http_init.avg_time) .. [[ms</span></div>
        <div class="metric">Total Time: <span class="value">]] .. string.format("%.2f", perf_data.benchmarks.http_init.total_time) .. [[ms</span></div>
    </div>
    
    <div class="benchmark">
        <h2>System Information</h2>
        <div class="metric">Platform: <span class="value">]] .. perf_data.system_info.platform .. [[</span></div>
        <div class="metric">Lua Version: <span class="value">]] .. perf_data.system_info.lua_version .. [[</span></div>
        <div class="metric">Memory Baseline: <span class="value">]] .. string.format("%.2f", perf_data.system_info.memory_baseline) .. [[KB</span></div>
    </div>
</body>
</html>]]
    
    fs.write("performance-report.html", html_report)
    
    print("Performance reports generated:")
    print("  performance-report.json")
    print("  performance-report.html")
end

-- Main execution
if not pcall(debug.getlocal, 4, 1) then
    generate_report()
end

return {
    generate = generate_report,
    collect_benchmarks = collect_benchmarks
}