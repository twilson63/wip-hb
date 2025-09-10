-- message_builder.lua
-- ANS104 message construction module
--
-- This module handles the construction of ANS104 messages with proper
-- formatting, headers, and payload preparation. It ensures compliance
-- with ANS104 specification requirements.

local json = require('json')
local crypto = require('crypto')

local message_builder = {}

-- Initialize message builder
-- @param config Configuration object
-- @param debug Debug mode flag
-- @return Message builder instance
function message_builder.new(config, debug)
    local self = {
        config = config or {},
        debug = debug or false,
        default_tags = {
            { name = "Data-Protocol", value = "ao" },
            { name = "Variant", value = "ao.TN.1" },
            { name = "Type", value = "Message" },
            { name = "Content-Type", value = "text/plain" }
        }
    }
    
    setmetatable(self, { __index = message_builder })
    return self
end

-- Build an ANS104 message structure
-- @param payload Lua code or expression to include
-- @param options Optional parameters for message construction
-- @return ANS104 message structure or nil, error
function message_builder:build(payload, options)
    if self.debug then
        print("[DEBUG] Building ANS104 message with payload type:", type(payload))
    end
    
    -- Validate payload
    if not payload then
        return nil, "Payload is required"
    end
    
    if type(payload) ~= 'string' then
        return nil, "Payload must be a string"
    end
    
    options = options or {}
    
    -- Prepare message structure
    local message = {
        format = 2, -- ANS104 format version
        id = self:generate_message_id(),
        timestamp = os.time() * 1000, -- Unix timestamp in milliseconds
        nonce = self:generate_nonce(),
        tags = self:build_tags(options.tags),
        data = payload,
        target = options.target or "",
        anchor = options.anchor or "",
        signature_type = options.signature_type or 1, -- Default to RSA-PSS
        owner = "", -- Will be set during signing
        signature = "" -- Will be set during signing
    }
    
    -- Add custom tags if provided
    if options.process_id then
        table.insert(message.tags, { name = "Process", value = options.process_id })
    end
    
    if options.action then
        table.insert(message.tags, { name = "Action", value = options.action })
    end
    
    -- Add timestamp tag for AO compatibility
    table.insert(message.tags, { 
        name = "Timestamp", 
        value = tostring(message.timestamp) 
    })
    
    -- Format payload for ANS104
    local formatted_payload, format_err = self:format_payload(payload, options)
    if not formatted_payload then
        return nil, "Payload formatting failed: " .. tostring(format_err)
    end
    
    message.data = formatted_payload
    
    if self.debug then
        print("[DEBUG] Message built successfully:")
        print("  - ID:", message.id)
        print("  - Timestamp:", message.timestamp)
        print("  - Tags count:", #message.tags)
        print("  - Data length:", #message.data)
    end
    
    return message, nil
end

-- Generate a unique message ID
-- @return String message ID
function message_builder:generate_message_id()
    local random_bytes = crypto.random_bytes(32)
    return crypto.base64_url_encode(random_bytes)
end

-- Generate a cryptographic nonce
-- @return String nonce value
function message_builder:generate_nonce()
    local nonce_bytes = crypto.random_bytes(16)
    return crypto.base64_url_encode(nonce_bytes)
end

-- Build message tags array
-- @param custom_tags Optional array of custom tags
-- @return Array of tag objects
function message_builder:build_tags(custom_tags)
    local tags = {}
    
    -- Add default tags
    for _, tag in ipairs(self.default_tags) do
        table.insert(tags, {
            name = tag.name,
            value = tag.value
        })
    end
    
    -- Add custom tags
    if custom_tags and type(custom_tags) == 'table' then
        for _, tag in ipairs(custom_tags) do
            if tag.name and tag.value then
                table.insert(tags, {
                    name = tostring(tag.name),
                    value = tostring(tag.value)
                })
            end
        end
    end
    
    return tags
end

-- Format payload according to ANS104 requirements
-- @param payload Raw payload data
-- @param options Formatting options
-- @return Formatted payload or nil, error
function message_builder:format_payload(payload, options)
    options = options or {}
    
    -- Handle Lua expression formatting
    if options.format == "lua_expression" or not options.format then
        -- Ensure proper Lua syntax
        local formatted = payload
        
        -- Add return statement if it's an expression
        if not formatted:match("^%s*return%s") and 
           not formatted:match("^%s*local%s") and 
           not formatted:match("^%s*function%s") and
           not formatted:match("^%s*if%s") and
           not formatted:match("^%s*for%s") and
           not formatted:match("^%s*while%s") then
            -- This appears to be an expression, wrap it with return
            formatted = "return " .. formatted
        end
        
        return formatted, nil
    end
    
    -- Handle JSON formatting
    if options.format == "json" then
        local success, encoded = pcall(json.encode, payload)
        if not success then
            return nil, "JSON encoding failed: " .. tostring(encoded)
        end
        return encoded, nil
    end
    
    -- Handle raw text formatting
    if options.format == "text" then
        return tostring(payload), nil
    end
    
    -- Default to text formatting
    return tostring(payload), nil
end

-- Validate message structure
-- @param message Message structure to validate
-- @return Boolean validity, error message if invalid
function message_builder:validate_structure(message)
    if not message then
        return false, "Message is nil"
    end
    
    -- Required fields
    local required_fields = { "format", "id", "timestamp", "tags", "data" }
    for _, field in ipairs(required_fields) do
        if message[field] == nil then
            return false, "Missing required field: " .. field
        end
    end
    
    -- Format validation
    if type(message.format) ~= 'number' or message.format ~= 2 then
        return false, "Invalid format version (must be 2)"
    end
    
    -- ID validation
    if type(message.id) ~= 'string' or #message.id == 0 then
        return false, "Invalid message ID"
    end
    
    -- Timestamp validation
    if type(message.timestamp) ~= 'number' or message.timestamp <= 0 then
        return false, "Invalid timestamp"
    end
    
    -- Tags validation
    if type(message.tags) ~= 'table' then
        return false, "Tags must be an array"
    end
    
    for i, tag in ipairs(message.tags) do
        if type(tag) ~= 'table' or not tag.name or not tag.value then
            return false, "Invalid tag at index " .. i
        end
    end
    
    -- Data validation
    if type(message.data) ~= 'string' then
        return false, "Message data must be a string"
    end
    
    if self.debug then
        print("[DEBUG] Message structure validation passed")
    end
    
    return true, nil
end

-- Convert message to wire format for transmission
-- @param message Message structure
-- @return Wire format bytes or nil, error
function message_builder:to_wire_format(message)
    local valid, err = self:validate_structure(message)
    if not valid then
        return nil, "Invalid message structure: " .. tostring(err)
    end
    
    -- Create ANS104 binary format
    local wire_format = {
        signature_type = message.signature_type or 1,
        signature = message.signature or "",
        owner = message.owner or "",
        target = message.target or "",
        anchor = message.anchor or "",
        tags = self:encode_tags(message.tags),
        data = message.data
    }
    
    if self.debug then
        print("[DEBUG] Message converted to wire format")
        print("  - Signature type:", wire_format.signature_type)
        print("  - Tags encoded length:", #wire_format.tags)
        print("  - Data length:", #wire_format.data)
    end
    
    return wire_format, nil
end

-- Encode tags for ANS104 wire format
-- @param tags Array of tag objects
-- @return Encoded tags string
function message_builder:encode_tags(tags)
    local encoded_tags = {}
    
    for _, tag in ipairs(tags) do
        table.insert(encoded_tags, {
            name = crypto.base64_url_encode(tag.name),
            value = crypto.base64_url_encode(tag.value)
        })
    end
    
    return json.encode(encoded_tags)
end

-- Create a signing data buffer for the message
-- @param message Message structure
-- @return Signing buffer or nil, error
function message_builder:create_signing_buffer(message)
    local valid, err = self:validate_structure(message)
    if not valid then
        return nil, "Invalid message structure: " .. tostring(err)
    end
    
    -- Create the data to be signed according to ANS104 spec
    local signing_data = {
        format = message.format,
        target = message.target or "",
        anchor = message.anchor or "",
        tags = message.tags,
        data = message.data,
        timestamp = message.timestamp,
        nonce = message.nonce or ""
    }
    
    local success, encoded = pcall(json.encode, signing_data)
    if not success then
        return nil, "Failed to encode signing data: " .. tostring(encoded)
    end
    
    if self.debug then
        print("[DEBUG] Created signing buffer with length:", #encoded)
    end
    
    return encoded, nil
end

-- Set debug mode
-- @param enabled Boolean to enable/disable debug mode
function message_builder:set_debug(enabled)
    self.debug = enabled
end

return message_builder