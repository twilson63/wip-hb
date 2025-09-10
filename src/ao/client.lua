--[[
AO Client
High-level interface for AO process interactions
]]

local hyperbeam = require("hyperbeam.client")
local ans104 = require("ao.ans104")
local utils = require("utils.logger")

local AOClient = {}
AOClient.__index = AOClient

-- Create new AO client
function AOClient.new(config)
    local self = setmetatable({}, AOClient)
    self.config = config or {}
    self.logger = utils.get_logger("ao.client")
    self.hyperbeam_client = hyperbeam.new(config.hyperbeam or {})
    self.ans104_client = ans104.new(config.ans104 or {})
    self.current_process = nil
    self.connected_processes = {}
    
    return self
end

-- Connect to AO process
function AOClient:connect(process_id)
    if not process_id or process_id == "" then
        return false, "Process ID required"
    end
    
    self.logger.info("Connecting to AO process: " .. process_id)
    
    -- Verify process exists and is accessible
    local info, err = self:get_process_info(process_id)
    if not info then
        return false, "Failed to connect: " .. (err or "process not found")
    end
    
    self.current_process = process_id
    self.connected_processes[process_id] = {
        id = process_id,
        info = info,
        connected_at = os.time()
    }
    
    self.logger.info("Successfully connected to process: " .. process_id)
    return true
end

-- Disconnect from current process
function AOClient:disconnect()
    if self.current_process then
        self.logger.info("Disconnecting from process: " .. self.current_process)
        self.current_process = nil
        return true
    end
    return false, "No active connection"
end

-- Send message to AO process
function AOClient:send_message(message, target_process, options)
    local process_id = target_process or self.current_process
    if not process_id then
        return false, "No target process specified"
    end
    
    self.logger.info("Sending message to process: " .. process_id)
    
    -- Create ANS-104 message
    local ans104_message, err = self.ans104_client:create_message({
        target = process_id,
        data = message,
        tags = options and options.tags or {}
    })
    
    if not ans104_message then
        return false, "Failed to create ANS-104 message: " .. (err or "unknown error")
    end
    
    -- Send via Hyperbeam
    local result, send_err = self.hyperbeam_client:send_ao_message(
        process_id, ans104_message, options)
    
    if not result then
        return false, "Failed to send message: " .. (send_err or "unknown error")
    end
    
    self.logger.info("Message sent successfully")
    return true, result
end

-- Evaluate Lua expression in AO process
function AOClient:evaluate(expression, target_process, options)
    local process_id = target_process or self.current_process
    if not process_id then
        return false, "No target process specified"
    end
    
    self.logger.info("Evaluating expression in process: " .. process_id)
    
    local result, err = self.hyperbeam_client:evaluate_ao_expression(
        process_id, expression, options)
    
    if not result then
        return false, "Failed to evaluate expression: " .. (err or "unknown error")
    end
    
    return true, result
end

-- Get process information
function AOClient:get_process_info(process_id)
    local target = process_id or self.current_process
    if not target then
        return nil, "No process specified"
    end
    
    self.logger.debug("Getting process info: " .. target)
    
    local info, err = self.hyperbeam_client:get_ao_process_info(target)
    if not info then
        return nil, "Failed to get process info: " .. (err or "unknown error")
    end
    
    return info
end

-- List AO processes
function AOClient:list_processes(filter)
    self.logger.debug("Listing AO processes")
    
    local processes, err = self.hyperbeam_client:list_ao_processes(filter)
    if not processes then
        return nil, "Failed to list processes: " .. (err or "unknown error")
    end
    
    return processes
end

-- Get current process ID
function AOClient:get_current_process()
    return self.current_process
end

-- Check if connected to a process
function AOClient:is_connected(process_id)
    if process_id then
        return self.connected_processes[process_id] ~= nil
    else
        return self.current_process ~= nil
    end
end

-- Get connection info
function AOClient:get_connection_info(process_id)
    local target = process_id or self.current_process
    if not target then
        return nil
    end
    
    return self.connected_processes[target]
end

-- Send raw data to process
function AOClient:send_raw_data(data, target_process, content_type, options)
    local process_id = target_process or self.current_process
    if not process_id then
        return false, "No target process specified"
    end
    
    self.logger.info("Sending raw data to process: " .. process_id)
    
    -- Create ANS-104 message with raw data
    local ans104_message, err = self.ans104_client:create_data_message({
        target = process_id,
        data = data,
        content_type = content_type or "application/octet-stream",
        tags = options and options.tags or {}
    })
    
    if not ans104_message then
        return false, "Failed to create ANS-104 data message: " .. (err or "unknown error")
    end
    
    -- Send via Hyperbeam
    local result, send_err = self.hyperbeam_client:send_ao_message(
        process_id, ans104_message, options)
    
    if not result then
        return false, "Failed to send data: " .. (send_err or "unknown error")
    end
    
    return true, result
end

-- Cleanup client
function AOClient:cleanup()
    self.logger.info("AO client cleanup")
    if self.hyperbeam_client then
        self.hyperbeam_client:cleanup()
    end
    if self.ans104_client then
        self.ans104_client:cleanup()
    end
    self.connected_processes = {}
    self.current_process = nil
end

return AOClient