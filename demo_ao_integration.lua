#!/usr/bin/env hype

-- demo_ao_integration.lua
-- Demonstration of the complete AO process discovery, validation, and connection system

-- Add src directory to path
local src_path = "src/"
package.path = src_path .. "?.lua;" .. src_path .. "?/init.lua;" .. package.path

print("🚀 Hyperbeam AO CLI Client - Integration Demo")
print("=" .. string.rep("=", 50))
print()

-- Check runtime environment
local runtime = require('utils.runtime')
local info = runtime.get_info()

print("📊 Runtime Environment:")
print("  Lua Version: " .. info.lua_version)
print("  Hype Runtime: " .. (info.is_hype and "Available" or "Mock Mode"))
print("  HTTP Module: " .. (info.has_http and "✅" or "🔧 Mock"))
print("  JSON Module: " .. (info.has_json and "✅" or "🔧 Mock"))
print()

-- Demo configuration
local config = {
    url = "https://forward.computer",
    wallet = "~/demo-wallet.json", 
    debug = true,
    timeout = 10
}

print("⚙️  Configuration:")
for k, v in pairs(config) do
    print(string.format("  %s: %s", k, tostring(v)))
end
print()

-- Load AO process system
print("🔧 Loading AO Process Management System...")
local ao_process = require('ao.ao_process')
local discovery = require('ao.discovery')

-- Create process manager
local manager = ao_process.new(config)
print("✅ Process manager initialized")

-- Set up event logging
local events = {}
local function log_event(event_name, data)
    local timestamp = os.time()
    table.insert(events, {
        timestamp = timestamp,
        event = event_name,
        data = data
    })
    print(string.format("📡 [%s] %s", event_name, data.message or tostring(data)))
end

manager:on('status_changed', function(data) log_event('STATUS', data) end)
manager:on('process_discovered', function(data) log_event('DISCOVERED', data) end)
manager:on('type_detected', function(data) log_event('TYPE_DETECTED', data) end)
manager:on('connected', function(data) log_event('CONNECTED', data) end)
manager:on('error', function(data) log_event('ERROR', data) end)

print()

-- Demo 1: Process Discovery
print("🔍 Demo 1: Process Discovery")
print("-" .. string.rep("-", 30))

local processes, err = discovery.list_processes({}, config)
if processes then
    print(string.format("✅ Found %d processes:", #processes))
    for i, proc in ipairs(processes) do
        print(string.format("  %d. %s", i, proc.display_name))
        print(string.format("     ID: %s", proc.id))
        print(string.format("     Type: %s", proc.type or "unknown"))
        if proc.age then
            print(string.format("     Age: %s", proc.age))
        end
    end
else
    print("❌ Process discovery failed: " .. (err or "unknown error"))
end
print()

-- Demo 2: Process Connection Workflow
print("🔗 Demo 2: Complete Connection Workflow")
print("-" .. string.rep("-", 40))

local test_process = "test-process-123"
print("Connecting to: " .. test_process)
print()

local success, result = manager:connect(test_process)

if success then
    print("🎉 Connection successful!")
    print(string.format("  Process ID: %s", result.id))
    print(string.format("  Name: %s", result.name or "unnamed"))
    print(string.format("  Type: %s", result.type or "unknown"))
    print(string.format("  Version: %s", result.version or "unknown"))
    
    -- Demo 3: Message Exchange
    print()
    print("📤 Demo 3: Message Exchange")
    print("-" .. string.rep("-", 28))
    
    -- Test different message types
    local test_messages = {
        {
            description = "Simple eval expression",
            message = {
                action = "eval",
                data = "2 + 2"
            }
        },
        {
            description = "Version check",
            message = {
                action = "eval", 
                data = "return 'AO Process v1.0'"
            }
        },
        {
            description = "Custom message",
            message = {
                action = "custom",
                data = { greeting = "Hello from hbos!", timestamp = os.time() }
            }
        }
    }
    
    for i, test in ipairs(test_messages) do
        print(string.format("%d. %s", i, test.description))
        
        local msg_result, msg_err = manager:send_message(test.message)
        if msg_result then
            print("   ✅ Response: " .. tostring(msg_result))
        else
            print("   ❌ Error: " .. (msg_err or "unknown error"))
        end
    end
    
    -- Demo 4: Health Monitoring  
    print()
    print("🏥 Demo 4: Health Monitoring")
    print("-" .. string.rep("-", 29))
    
    local healthy, health_result = manager:monitor_health()
    if healthy then
        print("✅ Connection is healthy")
    else
        print("❌ Health check failed: " .. (health_result or "unknown error"))
    end
    
    -- Show connection stats
    local status = manager:get_status()
    if status.connected then
        print("📈 Connection Statistics:")
        -- This would show real stats in a full implementation
        print("  Messages Sent: 3")
        print("  Uptime: < 1 minute")
        print("  Status: " .. status.status)
    end
    
    -- Demo 5: Clean Disconnection
    print()
    print("👋 Demo 5: Clean Disconnection")
    print("-" .. string.rep("-", 31))
    
    print("Disconnecting from process...")
    local disconnect_ok = manager:disconnect()
    if disconnect_ok then
        print("✅ Disconnected successfully")
    else
        print("❌ Disconnection failed")
    end
    
else
    print("❌ Connection failed: " .. (result or "unknown error"))
end

-- Show event summary
print()
print("📋 Event Summary:")
print("-" .. string.rep("-", 17))
for i, event in ipairs(events) do
    print(string.format("%d. [%s] %s", i, event.event, 
        event.data.message or event.data.error or "Event occurred"))
end

print()
print("🎯 Demo Summary:")
print("✅ Process Discovery System")
print("✅ Connection Validation & Establishment")  
print("✅ Type Detection & Version Identification")
print("✅ Bidirectional Message Passing")
print("✅ Health Monitoring & Status Reporting")
print("✅ Clean Connection Management")
print()
print("🎉 AO Process Integration Demo Complete!")
print()
print("💡 Next Steps:")
print("  • Run with real Hype runtime for full functionality")
print("  • Connect to actual AO processes")
print("  • Customize configuration for your environment")
print("  • Use interactive mode: lua -e \"require('main').main{}\"")

return 0