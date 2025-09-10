-- interactive.lua
-- Interactive mode handling for Hyperbeam AO CLI Client
--
-- This module provides the interactive REPL-style interface for process
-- selection and communication. It handles user input, process discovery,
-- and the main interaction loop.

-- Import AO process management modules
local runtime = require('utils.runtime')
local ao_process = require('ao.ao_process')
local discovery = require('ao.discovery')
local detector = require('ao.detector')
local validator = require('ao.validator')
local connection = require('ao.connection')

local interactive = {
    process_manager = nil,
    current_connection = nil
}

-- REPL command definitions
local repl_commands = {
    [".help"] = {
        description = "Display help information and available commands",
        handler = function()
            print("Available REPL commands:")
            print("  .help          - Show this help message")
            print("  .load <file>   - Load and send Lua file as ANS104 message")
            print("  .pad           - Open text editor for multi-line input")
            print("  .processes     - List available AO processes")
            print("  .connect <id>  - Connect to specific process")
            print("  .disconnect    - Disconnect from current process")
            print("  .status        - Show connection status")
            print("  .exit, .quit   - Exit the REPL")
            print()
            print("Lua expressions are evaluated directly:")
            print("  > 2 + 2")
            print("  > require('process')._version()")
            print("  > print('Hello, AO!')")
        end
    },
    [".load"] = {
        description = "Load and execute Lua file",
        handler = function(filename)
            if not filename then
                print("Error: .load requires a filename")
                print("Usage: .load <filename.lua>")
                return
            end
            
            local file = io.open(filename, "r")
            if not file then
                print("Error: Could not open file: " .. filename)
                return
            end
            
            local content = file:read("*all")
            file:close()
            
            print("Loading file: " .. filename)
            print("Content length: " .. #content .. " characters")
            
            -- TODO: Send content as ANS104 message
            print("File loading not yet implemented")
        end
    },
    [".pad"] = {
        description = "Multi-line expression editor",
        handler = function()
            print("Multi-line editor mode (not yet implemented)")
            print("This will open a text editor for composing longer expressions")
            
            -- TODO: Implement text editor integration
            -- Could use temporary files and $EDITOR environment variable
        end
    },
    [".processes"] = {
        description = "List available processes",
        handler = function()
            print("Discovering available AO processes...")
            
            if not interactive.process_manager then
                print("Error: Process manager not initialized")
                return
            end
            
            local processes, err = interactive.process_manager:list_processes()
            if not processes then
                print("Error discovering processes: " .. (err or "unknown error"))
                return
            end
            
            if #processes == 0 then
                print("No processes found")
                return
            end
            
            print("\nAvailable processes:")
            print("ID\t\tName\t\tType\t\tAge\tOwner")
            print("--\t\t----\t\t----\t\t---\t-----")
            
            for i, proc in ipairs(processes) do
                local id_short = string.sub(proc.id, 1, 8) .. "..."
                local name = proc.name or "unnamed"
                local type_str = proc.type or "unknown"
                local age = proc.age or "?"
                local owner_short = proc.owner and (string.sub(proc.owner, 1, 8) .. "...") or "unknown"
                
                print(string.format("%d.\t%s\t%s\t\t%s\t\t%s\t%s", 
                    i, id_short, name, type_str, age, owner_short))
            end
            print()
        end
    },
    [".connect"] = {
        description = "Connect to specific process",
        handler = function(process_id)
            if not process_id then
                print("Error: .connect requires a process ID or name")
                print("Usage: .connect <process_id_or_name>")
                return
            end
            
            if not interactive.process_manager then
                print("Error: Process manager not initialized")
                return
            end
            
            print("Connecting to process: " .. process_id)
            
            local success, result = interactive.process_manager:connect(process_id)
            if success then
                interactive.current_connection = interactive.process_manager.connection
                print("✓ Successfully connected to " .. process_id)
                if result.type then
                    print("Process type: " .. result.type .. " v" .. (result.version or "unknown"))
                end
            else
                print("✗ Connection failed: " .. (result or "unknown error"))
            end
        end
    },
    [".disconnect"] = {
        description = "Disconnect from current process",
        handler = function()
            if not interactive.process_manager then
                print("Error: Process manager not initialized")
                return
            end
            
            if not interactive.process_manager:is_connected() then
                print("Not connected to any process")
                return
            end
            
            print("Disconnecting from current process...")
            local success = interactive.process_manager:disconnect()
            
            if success then
                interactive.current_connection = nil
                print("✓ Disconnected")
            else
                print("✗ Disconnection failed")
            end
        end
    },
    [".status"] = {
        description = "Show connection status",
        handler = function()
            if not interactive.process_manager then
                print("Error: Process manager not initialized")
                return
            end
            
            local status = interactive.process_manager:get_status()
            print("Connection Status:")
            
            if status.connected then
                print("  Status: " .. (status.status or "unknown"))
                if status.process then
                    print("  Process ID: " .. status.process.id)
                    if status.process.name then
                        print("  Process Name: " .. status.process.name)
                    end
                    if status.process.type then
                        print("  Process Type: " .. status.process.type)
                    end
                    if status.process.version then
                        print("  Process Version: " .. status.process.version)
                    end
                    if status.process.node then
                        print("  Hyperbeam Node: " .. status.process.node)
                    end
                end
                
                -- Show connection health if available
                local health_ok, health_result = interactive.process_manager:monitor_health()
                if health_result then
                    print("  Health: " .. (health_ok and "Healthy" or "Unhealthy"))
                end
            else
                print("  Status: Not connected")
                print("  Use .connect <process_id> to connect to a process")
            end
            
            if status.last_error then
                print("  Last Error: " .. status.last_error)
            end
        end
    },
    [".exit"] = {
        description = "Exit the REPL",
        handler = function()
            return "exit"
        end
    },
    [".quit"] = {
        description = "Exit the REPL",
        handler = function()
            return "exit"
        end
    }
}

-- Read user input with prompt
local function read_input(prompt)
    io.write(prompt)
    io.flush()
    return io.read("*line")
end

-- Check if input is a REPL command
local function is_repl_command(input)
    if not input then return false end
    return string.sub(input, 1, 1) == "."
end

-- Parse REPL command and arguments
local function parse_repl_command(input)
    local parts = {}
    for part in string.gmatch(input, "%S+") do
        table.insert(parts, part)
    end
    
    if #parts == 0 then
        return nil, {}
    end
    
    local command = parts[1]
    local args = {}
    for i = 2, #parts do
        table.insert(args, parts[i])
    end
    
    return command, args
end

-- Execute REPL command
local function execute_repl_command(input)
    local command, args = parse_repl_command(input)
    
    if not command then
        return
    end
    
    local cmd_spec = repl_commands[command]
    if not cmd_spec then
        print("Unknown command: " .. command)
        print("Type .help for available commands")
        return
    end
    
    local result = cmd_spec.handler(table.unpack(args))
    return result
end

-- Execute Lua expression
local function execute_lua_expression(expression, config)
    if not interactive.process_manager or not interactive.process_manager:is_connected() then
        print("✗ Not connected to any process. Use .connect <process_id> first.")
        return
    end
    
    if config.debug then
        print(string.format("[DEBUG] Executing Lua expression: %s", expression))
    end
    
    local result, err = interactive.process_manager:send_message({
        action = "eval",
        data = expression
    })
    
    if result then
        -- Format and display result
        if type(result) == "table" then
            print(interactive._format_table(result))
        elseif type(result) == "string" and result:find("\n") then
            -- Multi-line string output
            print(result)
        else
            print(tostring(result))
        end
    else
        print("✗ Execution error: " .. (err or "unknown error"))
    end
end

-- Interactive process selection
local function select_process(config)
    print("=== Process Selection ===")
    print()
    
    -- Try to auto-discover processes and present a selection menu
    if interactive.process_manager then
        print("Discovering available processes...")
        local processes, err = interactive.process_manager:list_processes()
        
        if processes and #processes > 0 then
            print("\nAvailable processes:")
            print("ID\t\tName\t\tType\t\tAge")
            print("--\t\t----\t\t----\t\t---")
            
            for i, proc in ipairs(processes) do
                local id_short = string.sub(proc.id, 1, 8) .. "..."
                local name = proc.name or "unnamed"
                local type_str = proc.type or "unknown"
                local age = proc.age or "?"
                
                print(string.format("%d.\t%s\t%s\t\t%s\t\t%s", 
                    i, id_short, name, type_str, age))
            end
            print()
            print("Enter process number (1-" .. #processes .. "), process ID/name, or .help:")
        else
            print("No processes auto-discovered. Enter process ID/name directly:")
        end
    end
    
    while true do
        local input = read_input("> ")
        
        if not input or input == "" then
            print("Please enter a process ID/name, number, or use .help for assistance")
            goto continue
        end
        
        if is_repl_command(input) then
            local result = execute_repl_command(input)
            if result == "exit" then
                return nil
            end
            goto continue
        end
        
        -- Check if input is a number (process selection)
        local num = tonumber(input)
        if num and interactive.process_manager then
            local processes, _ = interactive.process_manager:list_processes()
            if processes and num >= 1 and num <= #processes then
                local selected = processes[num]
                print("Selected: " .. selected.display_name)
                return selected.id
            else
                print("Invalid process number")
                goto continue
            end
        end
        
        -- Try to connect to process directly
        if interactive.process_manager then
            print("Connecting to: " .. input)
            local success, result = interactive.process_manager:connect(input)
            
            if success then
                print("✓ Successfully connected!")
                return input
            else
                print("✗ Connection failed: " .. (result or "unknown error"))
                print("Please try another process or use .help")
            end
        else
            -- Fallback for when process manager isn't available
            if #input > 0 then
                print("Process selected: " .. input)
                return input
            else
                print("Invalid process ID/name")
            end
        end
        
        ::continue::
    end
end

-- Main REPL loop for process interaction
local function repl_loop(process_id, config)
    print()
    print(string.format("=== Connected to Process: %s ===", process_id))
    print("Type Lua expressions or .help for commands")
    print("Use .exit or Ctrl+C to quit")
    print()
    
    local prompt = string.format("aos[%s]> ", string.sub(process_id, 1, 8))
    
    while true do
        local input = read_input(prompt)
        
        if not input then
            -- EOF (Ctrl+D)
            print()
            print("Goodbye!")
            break
        end
        
        -- Skip empty input
        if input == "" then
            goto continue
        end
        
        -- Handle REPL commands
        if is_repl_command(input) then
            local result = execute_repl_command(input)
            if result == "exit" then
                print("Goodbye!")
                break
            end
        else
            -- Execute as Lua expression
            execute_lua_expression(input, config)
        end
        
        ::continue::
    end
    
    return 0
end

-- Start interactive mode
function interactive.start(config)
    if config.debug then
        print("[DEBUG] Starting interactive mode")
    end
    
    -- Initialize process manager
    interactive.process_manager = ao_process.new(config)
    
    -- Set up event handlers for user feedback
    interactive.process_manager:on('status_changed', function(data)
        if config.debug or not data.status:match('discovering') then
            print(data.message)
        end
    end)
    
    interactive.process_manager:on('process_discovered', function(data)
        if config.debug then
            print(string.format("✓ Discovered: %s (%s)", 
                data.process.id, data.process.name or "unnamed"))
        end
    end)
    
    interactive.process_manager:on('type_detected', function(data)
        print(string.format("✓ Detected %s v%s", 
            data.process.type or "unknown", 
            data.process.version or "unknown"))
    end)
    
    interactive.process_manager:on('connected', function(data)
        interactive.current_connection = interactive.process_manager.connection
        print(string.format("✓ Connected to %s", data.process.display_name or data.process.id))
    end)
    
    interactive.process_manager:on('error', function(data)
        print("✗ " .. data.error)
    end)
    
    -- Process selection phase
    local process_id = select_process(config)
    if not process_id then
        print("No process selected. Exiting.")
        return 0
    end
    
    if config.debug then
        print(string.format("[DEBUG] Selected process: %s", process_id))
    end
    
    -- Enter REPL loop
    return repl_loop(process_id, config)
end

-- Get available REPL commands for external reference
function interactive.get_repl_commands()
    local commands = {}
    for cmd, spec in pairs(repl_commands) do
        table.insert(commands, {
            command = cmd,
            description = spec.description
        })
    end
    
    table.sort(commands, function(a, b) return a.command < b.command end)
    return commands
end

-- Handle interrupt signal (Ctrl+C) gracefully
function interactive.handle_interrupt()
    print()
    print("Interrupt received. Use .exit to quit gracefully.")
    return true  -- Continue running
end

-- Utility function to format tables for display
function interactive._format_table(tbl, indent)
    indent = indent or 0
    local indent_str = string.rep("  ", indent)
    local lines = {}
    
    if indent == 0 then
        table.insert(lines, "{")
    end
    
    for k, v in pairs(tbl) do
        local key_str = type(k) == "string" and ('"' .. k .. '"') or tostring(k)
        
        if type(v) == "table" then
            table.insert(lines, indent_str .. "  " .. key_str .. ": {")
            table.insert(lines, interactive._format_table(v, indent + 1))
            table.insert(lines, indent_str .. "  }")
        else
            local value_str = type(v) == "string" and ('"' .. tostring(v) .. '"') or tostring(v)
            table.insert(lines, indent_str .. "  " .. key_str .. ": " .. value_str)
        end
    end
    
    if indent == 0 then
        table.insert(lines, "}")
    end
    
    return table.concat(lines, "\n")
end

-- Cleanup function called on exit
function interactive.cleanup()
    if interactive.process_manager and interactive.process_manager:is_connected() then
        print("Disconnecting...")
        interactive.process_manager:disconnect()
    end
    interactive.process_manager = nil
    interactive.current_connection = nil
end

return interactive