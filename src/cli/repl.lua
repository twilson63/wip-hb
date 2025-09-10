--[[
REPL Interface
Interactive Read-Eval-Print Loop for CLI
]]

local readline = require("utils.readline")
local utils = require("utils.logger")

local REPL = {}
REPL.__index = REPL

-- Create new REPL instance
function REPL.new(config, commands)
    local self = setmetatable({}, REPL)
    self.config = config or {}
    self.commands = commands
    self.logger = utils.get_logger("cli.repl")
    self.running = false
    self.history = {}
    self.current_process = nil
    return self
end

-- Start REPL loop
function REPL:start()
    self.running = true
    self.logger.info("REPL started")
    
    while self.running do
        local prompt = self:get_prompt()
        local input = readline.read(prompt)
        
        if input then
            table.insert(self.history, input)
            self:process_input(input)
        else
            -- EOF received (Ctrl+D)
            self:quit()
        end
    end
end

-- Generate prompt string
function REPL:get_prompt()
    if self.current_process then
        return string.format("hbos[%s]> ", self.current_process:sub(1, 8))
    else
        return "hbos> "
    end
end

-- Process user input
function REPL:process_input(input)
    -- Trim whitespace
    input = input:match("^%s*(.-)%s*$")
    
    -- Skip empty input
    if input == "" then
        return
    end
    
    -- Handle built-in REPL commands
    if self:handle_builtin_commands(input) then
        return
    end
    
    -- Parse and execute command
    local args = self:parse_input(input)
    if #args > 0 then
        local success, result = self.commands:execute(args[1], 
            {unpack(args, 2)}, {})
        
        if success then
            if result and result ~= "" then
                print(result)
            end
        else
            print("Error: " .. tostring(result))
        end
    end
end

-- Handle built-in REPL commands
function REPL:handle_builtin_commands(input)
    if input == "quit" or input == "exit" or input == "q" then
        self:quit()
        return true
    elseif input == "help" or input == "?" then
        self:show_help()
        return true
    elseif input == "history" then
        self:show_history()
        return true
    elseif input == "clear" then
        self:clear_screen()
        return true
    elseif input:match("^connect%s+") then
        local process_id = input:match("^connect%s+(.+)$")
        self:connect_to_process(process_id)
        return true
    elseif input == "disconnect" then
        self:disconnect()
        return true
    end
    
    return false
end

-- Parse input into command and arguments
function REPL:parse_input(input)
    local args = {}
    for arg in input:gmatch("%S+") do
        table.insert(args, arg)
    end
    return args
end

-- Connect to AO process
function REPL:connect_to_process(process_id)
    if not process_id or process_id == "" then
        print("Error: Process ID required")
        return
    end
    
    self.current_process = process_id
    print("Connected to process: " .. process_id)
end

-- Disconnect from current process
function REPL:disconnect()
    if self.current_process then
        print("Disconnected from process: " .. self.current_process)
        self.current_process = nil
    else
        print("No active process connection")
    end
end

-- Show help information
function REPL:show_help()
    print("HBOS Commands:")
    print("  help, ?        - Show this help")
    print("  quit, exit, q  - Exit HBOS")
    print("  history        - Show command history")
    print("  clear          - Clear screen")
    print("  connect <id>   - Connect to AO process")
    print("  disconnect     - Disconnect from current process")
    print("")
    print("Available commands:")
    local commands = self.commands:list()
    for _, cmd in ipairs(commands) do
        print(string.format("  %-12s - %s", cmd.name, cmd.description))
    end
end

-- Show command history
function REPL:show_history()
    print("Command History:")
    for i, cmd in ipairs(self.history) do
        print(string.format("%3d: %s", i, cmd))
    end
end

-- Clear screen
function REPL:clear_screen()
    os.execute("clear")
end

-- Quit REPL
function REPL:quit()
    print("Goodbye!")
    self.running = false
end

return REPL