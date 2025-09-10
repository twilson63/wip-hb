--[[
ANS-104 Integration
ANS-104 data item creation and signing using hype-plugin-ans104
]]

local crypto = require("crypto")
local json = require("json")
local utils = require("utils.logger")

-- Use hype-plugin-ans104 if available
local has_ans104, ans104_plugin = pcall(require, "ans104")

local ANS104 = {}
ANS104.__index = ANS104

-- Create new ANS-104 client
function ANS104.new(config)
    local self = setmetatable({}, ANS104)
    self.config = config or {}
    self.logger = utils.get_logger("ao.ans104")
    self.has_plugin = has_ans104
    
    if not has_ans104 then
        self.logger.warn("ANS-104 plugin not available, using fallback implementation")
    end
    
    return self
end

-- Create ANS-104 message
function ANS104:create_message(options)
    if not options or not options.target then
        return nil, "Target process required"
    end
    
    local message_data = {
        target = options.target,
        data = options.data or "",
        tags = self:prepare_tags(options.tags or {})
    }
    
    if self.has_plugin then
        return self:create_message_with_plugin(message_data)
    else
        return self:create_message_fallback(message_data)
    end
end

-- Create ANS-104 data message
function ANS104:create_data_message(options)
    if not options or not options.target then
        return nil, "Target process required"
    end
    
    local message_data = {
        target = options.target,
        data = options.data or "",
        content_type = options.content_type or "application/octet-stream",
        tags = self:prepare_tags(options.tags or {})
    }
    
    -- Add content type tag
    table.insert(message_data.tags, {
        name = "Content-Type",
        value = message_data.content_type
    })
    
    if self.has_plugin then
        return self:create_message_with_plugin(message_data)
    else
        return self:create_message_fallback(message_data)
    end
end

-- Create message using ANS-104 plugin
function ANS104:create_message_with_plugin(message_data)
    self.logger.debug("Creating ANS-104 message with plugin")
    
    local success, result = pcall(ans104_plugin.create_data_item, {
        data = message_data.data,
        tags = message_data.tags,
        target = message_data.target
    })
    
    if not success then
        return nil, "Plugin error: " .. tostring(result)
    end
    
    return result
end

-- Fallback ANS-104 message creation (simplified)
function ANS104:create_message_fallback(message_data)
    self.logger.debug("Creating ANS-104 message with fallback implementation")
    
    -- This is a simplified fallback - in production you'd want
    -- proper ANS-104 implementation with signing
    local data_item = {
        id = self:generate_id(),
        signature = "",  -- Would need proper signing
        owner = "",      -- Would need wallet public key
        target = message_data.target,
        anchor = "",
        tags = message_data.tags,
        data = message_data.data,
        timestamp = os.time()
    }
    
    -- Sign the data item (simplified)
    local signature, err = self:sign_data_item(data_item)
    if not signature then
        return nil, "Failed to sign data item: " .. (err or "unknown error")
    end
    
    data_item.signature = signature
    
    return data_item
end

-- Prepare tags for ANS-104 format
function ANS104:prepare_tags(tags)
    local prepared = {}
    
    -- Add default AO tags
    table.insert(prepared, {
        name = "Data-Protocol",
        value = "ao"
    })
    
    table.insert(prepared, {
        name = "Type",
        value = "Message"
    })
    
    table.insert(prepared, {
        name = "Variant",
        value = "ao.TN.1"
    })
    
    -- Add custom tags
    for _, tag in ipairs(tags) do
        if type(tag) == "table" and tag.name and tag.value then
            table.insert(prepared, {
                name = tostring(tag.name),
                value = tostring(tag.value)
            })
        end
    end
    
    return prepared
end

-- Generate unique ID
function ANS104:generate_id()
    -- Simple ID generation - in production use proper crypto
    local random_bytes = {}
    for i = 1, 32 do
        table.insert(random_bytes, math.random(0, 255))
    end
    
    return self:bytes_to_base64url(random_bytes)
end

-- Sign data item (simplified fallback)
function ANS104:sign_data_item(data_item)
    -- This would need proper JWK signing in production
    -- For now, return a placeholder signature
    self.logger.warn("Using placeholder signature - implement proper signing")
    
    local data_to_sign = json.encode(data_item)
    local hash = crypto.sha256(data_to_sign)
    
    return self:bytes_to_base64url(hash), nil
end

-- Convert bytes to base64url
function ANS104:bytes_to_base64url(bytes)
    -- Simple base64url encoding
    local b64chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
    local result = ""
    
    -- This is a simplified implementation
    for i = 1, #bytes, 3 do
        local b1, b2, b3 = bytes[i], bytes[i+1] or 0, bytes[i+2] or 0
        local n = b1 * 65536 + b2 * 256 + b3
        
        result = result .. b64chars:sub((n // 262144) + 1, (n // 262144) + 1)
        result = result .. b64chars:sub(((n // 4096) % 64) + 1, ((n // 4096) % 64) + 1)
        result = result .. (i + 1 <= #bytes and b64chars:sub(((n // 64) % 64) + 1, ((n // 64) % 64) + 1) or "")
        result = result .. (i + 2 <= #bytes and b64chars:sub((n % 64) + 1, (n % 64) + 1) or "")
    end
    
    return result
end

-- Verify ANS-104 signature
function ANS104:verify_signature(data_item, public_key)
    if self.has_plugin then
        return ans104_plugin.verify_signature(data_item, public_key)
    else
        -- Fallback verification (simplified)
        self.logger.warn("Using fallback signature verification")
        return true  -- Placeholder
    end
end

-- Cleanup
function ANS104:cleanup()
    self.logger.info("ANS-104 client cleanup")
end

return ANS104