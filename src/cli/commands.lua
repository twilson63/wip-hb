--[[
Command Registry
Central registry for all CLI commands
]]

local ao = require("ao.client")
local wallet = require("wallet.manager")
local hyperbeam = require("hyperbeam.client")
local utils = require("utils.logger")

local Commands = {}
Commands.__index = Commands

-- Create new command registry
function Commands.new(config)
    local self = setmetatable({}, Commands)
    self.config = config or {}
    self.logger = utils.get_logger("cli.commands")
    self.ao_client = ao.new(config.ao or {})
    self.wallet_manager = wallet.new(config.wallet or {})
    self.hyperbeam_client = hyperbeam.new(config.hyperbeam or {})
    
    -- Register all commands
    self.registry = {}
    self:register_commands()
    
    return self
end

-- Register all available commands
function Commands:register_commands()
    -- Process commands
    self:register("connect", self.cmd_connect, "Connect to AO process")
    self:register("send", self.cmd_send, "Send message to process")
    self:register("eval", self.cmd_eval, "Evaluate Lua expression")
    self:register("info", self.cmd_info, "Show process information")
    self:register("list", self.cmd_list, "List processes")
    
    -- Wallet commands
    self:register("wallet", self.cmd_wallet, "Wallet management")
    self:register("balance", self.cmd_balance, "Check wallet balance")
    self:register("sign", self.cmd_sign, "Sign message")
    
    -- Hyperbeam commands
    self:register("nodes", self.cmd_nodes, "List Hyperbeam nodes")
    self:register("status", self.cmd_status, "Check node status")
    
    -- Utility commands
    self:register("config", self.cmd_config, "Configuration management")
    self:register("version", self.cmd_version, "Show version information")
end

-- Register a command
function Commands:register(name, handler, description)
    self.registry[name] = {
        name = name,
        handler = handler,
        description = description or ""
    }
end

-- Execute a command
function Commands:execute(command, args, flags)
    local cmd = self.registry[command]
    if not cmd then
        return false, "Unknown command: " .. command
    end
    
    self.logger.debug("Executing command: " .. command)
    
    local success, result = pcall(cmd.handler, self, args, flags)
    if not success then
        self.logger.error("Command error: " .. tostring(result))
        return false, result
    end
    
    return true, result
end

-- List all commands
function Commands:list()
    local commands = {}
    for name, cmd in pairs(self.registry) do
        table.insert(commands, {
            name = name,
            description = cmd.description
        })
    end
    table.sort(commands, function(a, b) return a.name < b.name end)
    return commands
end

-- Command: connect
function Commands:cmd_connect(args, flags)
    if #args < 1 then
        return "Usage: connect <process-id>"
    end
    
    local process_id = args[1]
    local success, err = self.ao_client:connect(process_id)
    
    if success then
        return "Connected to process: " .. process_id
    else
        return "Failed to connect: " .. (err or "unknown error")
    end
end

-- Command: send
function Commands:cmd_send(args, flags)
    if #args < 1 then
        return "Usage: send <message> [--to <process-id>]"
    end
    
    local message = args[1]
    local target = flags.to or self.ao_client.current_process
    
    if not target then
        return "Error: No target process specified. Use --to or connect first."
    end
    
    local success, result = self.ao_client:send_message(message, target)
    
    if success then
        return "Message sent successfully"
    else
        return "Failed to send message: " .. (result or "unknown error")
    end
end

-- Command: eval
function Commands:cmd_eval(args, flags)
    if #args < 1 then
        return "Usage: eval <expression> [--process <process-id>]"
    end
    
    local expression = args[1]
    local target = flags.process or self.ao_client.current_process
    
    if not target then
        return "Error: No target process specified. Use --process or connect first."
    end
    
    local success, result = self.ao_client:evaluate(expression, target)
    
    if success then
        return result
    else
        return "Evaluation failed: " .. (result or "unknown error")
    end
end

-- Command: info
function Commands:cmd_info(args, flags)
    local process_id = args[1] or self.ao_client.current_process
    
    if not process_id then
        return "Usage: info [process-id]"
    end
    
    local success, info = self.ao_client:get_process_info(process_id)
    
    if success then
        return self:format_process_info(info)
    else
        return "Failed to get process info: " .. (info or "unknown error")
    end
end

-- Command: wallet
function Commands:cmd_wallet(args, flags)
    if #args < 1 then
        return "Usage: wallet <load|create|info> [args...]"
    end
    
    local action = args[1]
    
    if action == "load" then
        if #args < 2 then
            return "Usage: wallet load <path>"
        end
        local success, err = self.wallet_manager:load(args[2])
        return success and "Wallet loaded successfully" or ("Failed to load wallet: " .. err)
    
    elseif action == "create" then
        local success, path = self.wallet_manager:create()
        return success and ("Wallet created: " .. path) or ("Failed to create wallet: " .. path)
    
    elseif action == "info" then
        local info = self.wallet_manager:get_info()
        return info and self:format_wallet_info(info) or "No wallet loaded"
    
    else
        return "Unknown wallet action: " .. action
    end
end

-- Command: version
function Commands:cmd_version(args, flags)
    local package = require("package")
    return string.format("HBOS v%s\nHype Runtime: %s\nLua: %s", 
        package.version or "0.1.0",
        package.hype_version or "unknown",
        _VERSION)
end

-- Format process information
function Commands:format_process_info(info)
    local output = {}
    table.insert(output, "Process Information:")
    table.insert(output, "  ID: " .. (info.id or "unknown"))
    table.insert(output, "  Owner: " .. (info.owner or "unknown"))
    table.insert(output, "  Tags: " .. (info.tags and table.concat(info.tags, ", ") or "none"))
    return table.concat(output, "\n")
end

-- Format wallet information
function Commands:format_wallet_info(info)
    local output = {}
    table.insert(output, "Wallet Information:")
    table.insert(output, "  Address: " .. (info.address or "unknown"))
    table.insert(output, "  Type: " .. (info.type or "unknown"))
    table.insert(output, "  Loaded: " .. (info.loaded and "yes" or "no"))
    return table.concat(output, "\n")
end

-- Cleanup resources
function Commands:cleanup()
    if self.ao_client then
        self.ao_client:cleanup()
    end
    if self.hyperbeam_client then
        self.hyperbeam_client:cleanup()
    end
end

return Commands