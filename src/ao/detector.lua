-- detector.lua
-- Process type and version detection module
--
-- This module detects AO process types (hyper-aos vs hyper) and versions
-- by analyzing process responses and calling specific detection methods.

local runtime = require('utils.runtime')
local http = runtime.get_http()
local json = runtime.get_json()

local detector = {}

-- Process type constants
detector.TYPES = {
    HYPER_AOS = "hyper-aos",
    HYPER = "hyper", 
    UNKNOWN = "unknown"
}

-- Version detection strategies
detector.STRATEGIES = {
    VERSION_CALL = "version_call",
    EVAL_RESPONSE = "eval_response", 
    INFO_ENDPOINT = "info_endpoint",
    PROCESS_METADATA = "process_metadata"
}

-- Detect process type and version
function detector.detect(process_info, config)
    config = config or {}
    
    if not process_info or not process_info.id then
        return nil, "Process information is required"
    end
    
    local detection_result = {
        type = detector.TYPES.UNKNOWN,
        version = nil,
        capabilities = {},
        detection_strategy = nil,
        confidence = 0.0,
        metadata = {}
    }
    
    -- Try multiple detection strategies in order of preference
    local strategies = {
        detector._detect_via_version_call,
        detector._detect_via_info_endpoint,
        detector._detect_via_eval_response,
        detector._detect_via_process_metadata
    }
    
    for _, strategy in ipairs(strategies) do
        local result, err = strategy(process_info, config)
        if result and result.confidence > detection_result.confidence then
            detection_result = result
            
            -- If we have high confidence, stop trying other strategies
            if result.confidence >= 0.8 then
                break
            end
        elseif config.debug and err then
            print("Detection strategy failed: " .. err)
        end
    end
    
    -- Enhance detection with additional metadata
    detector._enhance_detection_result(detection_result, process_info)
    
    if detection_result.confidence < 0.1 then
        return nil, "Unable to detect process type with sufficient confidence"
    end
    
    return detection_result, nil
end

-- Internal detection strategies

function detector._detect_via_version_call(process_info, config)
    local result = {
        type = detector.TYPES.UNKNOWN,
        version = nil,
        capabilities = {},
        detection_strategy = detector.STRATEGIES.VERSION_CALL,
        confidence = 0.0,
        metadata = {}
    }
    
    -- Try to call require('process')._version() on the process
    local version_code = "return require('process')._version()"
    local response, err = detector._send_eval_message(process_info, version_code, config)
    
    if not response then
        return nil, "Version call failed: " .. (err or "unknown error")
    end
    
    -- Parse version response
    local version_info = detector._parse_version_response(response)
    if version_info then
        result.version = version_info.version
        result.type = version_info.type or detector.TYPES.HYPER_AOS
        result.confidence = 0.9
        result.metadata.raw_version = response
        
        -- Detect capabilities from version info
        if version_info.capabilities then
            result.capabilities = version_info.capabilities
        end
        
        return result, nil
    end
    
    return nil, "Could not parse version response"
end

function detector._detect_via_info_endpoint(process_info, config)
    local result = {
        type = detector.TYPES.UNKNOWN,
        version = nil,
        capabilities = {},
        detection_strategy = detector.STRATEGIES.INFO_ENDPOINT,
        confidence = 0.0,
        metadata = {}
    }
    
    local endpoint = config.url or require('config.defaults').url
    local url = endpoint .. "/processes/" .. process_info.id .. "/info"
    
    local response, err = detector._make_http_request(url, "GET", nil, config)
    if not response then
        return nil, "Info endpoint request failed: " .. (err or "unknown error")
    end
    
    -- Parse process info
    if response.type then
        result.type = response.type
        result.confidence = 0.7
    end
    
    if response.version then
        result.version = response.version
        result.confidence = math.max(result.confidence, 0.7)
    end
    
    if response.capabilities then
        result.capabilities = response.capabilities
    end
    
    result.metadata.endpoint_info = response
    
    return result.confidence > 0 and result or nil, nil
end

function detector._detect_via_eval_response(process_info, config)
    local result = {
        type = detector.TYPES.UNKNOWN,
        version = nil,
        capabilities = {},
        detection_strategy = detector.STRATEGIES.EVAL_RESPONSE,
        confidence = 0.0,
        metadata = {}
    }
    
    -- Try a simple eval to see how the process responds
    local test_code = "return 'hbos-detection-test'"
    local response, err = detector._send_eval_message(process_info, test_code, config)
    
    if not response then
        return nil, "Eval test failed: " .. (err or "unknown error")
    end
    
    -- Analyze response format to infer process type
    local analysis = detector._analyze_eval_response(response)
    
    result.type = analysis.type
    result.confidence = analysis.confidence
    result.metadata.eval_response = response
    result.metadata.analysis = analysis
    
    return result.confidence > 0 and result or nil, nil
end

function detector._detect_via_process_metadata(process_info, config)
    local result = {
        type = detector.TYPES.UNKNOWN,
        version = nil,
        capabilities = {},
        detection_strategy = detector.STRATEGIES.PROCESS_METADATA,
        confidence = 0.0,
        metadata = {}
    }
    
    -- Analyze existing process metadata for clues
    if process_info.process_type then
        result.type = process_info.process_type
        result.confidence = 0.5
    elseif process_info.runtime then
        if string.find(process_info.runtime:lower(), "aos") then
            result.type = detector.TYPES.HYPER_AOS
            result.confidence = 0.6
        elseif string.find(process_info.runtime:lower(), "hyper") then
            result.type = detector.TYPES.HYPER
            result.confidence = 0.6
        end
    end
    
    if process_info.version then
        result.version = process_info.version
        result.confidence = math.max(result.confidence, 0.4)
    end
    
    result.metadata.process_info = process_info
    
    return result.confidence > 0 and result or nil, nil
end

-- Helper functions

function detector._send_eval_message(process_info, code, config)
    local endpoint = config.url or require('config.defaults').url
    local url = endpoint .. "/processes/" .. process_info.id .. "/eval"
    
    local body = {
        code = code,
        timeout = 5000 -- 5 second timeout for detection
    }
    
    return detector._make_http_request(url, "POST", body, config)
end

function detector._parse_version_response(response)
    if type(response) == "string" then
        -- Try to parse as JSON first
        local ok, parsed = pcall(json.decode, response)
        if ok and type(parsed) == "table" then
            return {
                version = parsed.version,
                type = parsed.type,
                capabilities = parsed.capabilities
            }
        end
        
        -- Try to extract version from string response
        local version = string.match(response, "version[\"':%s]*([%d%.%-_%w]+)")
        if version then
            return {
                version = version,
                type = detector.TYPES.HYPER_AOS -- Assume hyper-aos if version call works
            }
        end
    elseif type(response) == "table" then
        return {
            version = response.version,
            type = response.type or detector.TYPES.HYPER_AOS,
            capabilities = response.capabilities
        }
    end
    
    return nil
end

function detector._analyze_eval_response(response)
    local analysis = {
        type = detector.TYPES.UNKNOWN,
        confidence = 0.0,
        features = {}
    }
    
    if type(response) == "string" then
        -- Check for AOS-specific response patterns
        if string.find(response, "hbos%-detection%-test") then
            analysis.type = detector.TYPES.HYPER_AOS
            analysis.confidence = 0.6
            table.insert(analysis.features, "string_return")
        elseif string.find(response, "error") or string.find(response, "Error") then
            analysis.type = detector.TYPES.HYPER
            analysis.confidence = 0.4
            table.insert(analysis.features, "error_response")
        end
    elseif type(response) == "table" then
        -- Table responses suggest more structured output
        if response.result == "hbos-detection-test" then
            analysis.type = detector.TYPES.HYPER_AOS
            analysis.confidence = 0.7
            table.insert(analysis.features, "structured_return")
        elseif response.error then
            analysis.type = detector.TYPES.HYPER
            analysis.confidence = 0.5
            table.insert(analysis.features, "structured_error")
        end
    end
    
    return analysis
end

function detector._enhance_detection_result(result, process_info)
    -- Add process-specific capabilities based on type
    if result.type == detector.TYPES.HYPER_AOS then
        result.capabilities = result.capabilities or {}
        table.insert(result.capabilities, "lua_eval")
        table.insert(result.capabilities, "message_passing")
        table.insert(result.capabilities, "state_management")
    elseif result.type == detector.TYPES.HYPER then
        result.capabilities = result.capabilities or {}
        table.insert(result.capabilities, "message_passing")
    end
    
    -- Add node information if available
    if process_info.node then
        result.metadata.node = process_info.node
    end
    
    -- Add owner information
    if process_info.owner then
        result.metadata.owner = process_info.owner
    end
end

function detector._make_http_request(url, method, body, config)
    local timeout = (config.timeout or require('config.defaults').timeout) * 1000
    
    local headers = {
        ["Content-Type"] = "application/json",
        ["Accept"] = "application/json",
        ["User-Agent"] = "hbos/1.0.0"
    }
    
    -- Add authentication if available
    if config.auth_token then
        headers["Authorization"] = "Bearer " .. config.auth_token
    end
    
    local options = {
        method = method,
        headers = headers,
        timeout = timeout,
        body = body and json.encode(body) or nil
    }
    
    local response, err = http.request(url, options)
    
    if not response then
        return nil, err or "Request failed"
    end
    
    if response.status < 200 or response.status >= 300 then
        return nil, string.format("HTTP %d: %s", response.status, response.body or "unknown error")
    end
    
    if response.body then
        local ok, parsed = pcall(json.decode, response.body)
        if ok then
            return parsed, nil
        else
            return response.body, nil -- Return raw body if not JSON
        end
    end
    
    return {}, nil
end

-- Utility function to format detection results
function detector.format_result(result)
    if not result then
        return "Detection failed"
    end
    
    local lines = {}
    
    table.insert(lines, string.format("Type: %s", result.type))
    
    if result.version then
        table.insert(lines, string.format("Version: %s", result.version))
    end
    
    if result.capabilities and #result.capabilities > 0 then
        table.insert(lines, "Capabilities: " .. table.concat(result.capabilities, ", "))
    end
    
    table.insert(lines, string.format("Confidence: %.1f%%", result.confidence * 100))
    table.insert(lines, string.format("Strategy: %s", result.detection_strategy))
    
    return table.concat(lines, "\n")
end

-- Quick type check function
function detector.is_hyper_aos(process_info, config)
    local result = detector.detect(process_info, config)
    return result and result.type == detector.TYPES.HYPER_AOS
end

return detector