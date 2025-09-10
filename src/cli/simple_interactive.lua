-- simple_interactive.lua
-- Simplified interactive mode for testing the configuration system

local simple_interactive = {}

function simple_interactive.start(config)
    print("Entering interactive mode...")
    print("Type 'help' for available commands or 'exit' to quit.")
    print()
    
    local running = true
    local prompt = "hbos> "
    
    while running do
        io.write(prompt)
        local input = io.read("*line")
        
        if not input then
            -- EOF reached (Ctrl+D)
            print("\nGoodbye!")
            break
        end
        
        input = input:match("^%s*(.-)%s*$") -- trim whitespace
        
        if input == "" then
            -- Empty input, continue
        elseif input == "help" then
            print("Available commands:")
            print("  help     - Show this help")
            print("  config   - Show current configuration")
            print("  version  - Show version information")
            print("  debug    - Toggle debug mode")
            print("  exit     - Exit the CLI")
        elseif input == "config" then
            print()
            if config then
                for k, v in pairs(config) do
                    if type(v) ~= "table" then
                        print(string.format("  %s: %s", k, tostring(v)))
                    end
                end
            else
                print("No configuration available")
            end
            print()
        elseif input == "version" then
            local version_mod = require('cli.version')
            version_mod.show_version()
        elseif input == "debug" then
            config.debug = not config.debug
            print("Debug mode: " .. (config.debug and "enabled" or "disabled"))
        elseif input == "exit" or input == "quit" then
            print("Goodbye!")
            running = false
        else
            print("Unknown command: " .. input)
            print("Type 'help' for available commands.")
        end
    end
    
    return 0
end

return simple_interactive