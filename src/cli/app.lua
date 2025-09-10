--[[
CLI Application
Main CLI interface with REPL and command handling
]]

local repl = require("cli.repl")
local commands = require("cli.commands")
local parser = require("cli.parser")
local utils = require("utils.logger")

local App = {}
App.__index = App

-- Create new CLI application instance
function App.new(config)
    local self = setmetatable({}, App)
    self.config = config or {}
    self.logger = utils.get_logger("cli.app")
    self.commands = commands.new(self.config)
    self.parser = parser.new()
    return self
end

-- Start interactive REPL mode
function App:start_repl()
    self.logger.info("Starting interactive REPL")
    
    print("HBOS - Hyperbeam AO CLI Client v0.1.0")
    print("Type 'help' for available commands or 'quit' to exit")
    print("")
    
    local repl_instance = repl.new(self.config, self.commands)
    repl_instance:start()
end

-- Execute single command
function App:execute_command(args)
    self.logger.debug("Parsing command: " .. table.concat(args, " "))
    
    local parsed = self.parser:parse(args)
    if not parsed then
        return false, "Invalid command syntax"
    end
    
    return self.commands:execute(parsed.command, parsed.args, parsed.flags)
end

-- Get available commands
function App:get_commands()
    return self.commands:list()
end

-- Shutdown gracefully
function App:shutdown()
    self.logger.info("Shutting down CLI application")
    if self.commands then
        self.commands:cleanup()
    end
end

return App