-- error_handler.lua - Error handling and recovery system for Hyperbeam AO CLI Client
-- Provides comprehensive error handling, recovery mechanisms, and user-friendly error messages

local logger = require('src.utils.logger')
local formatter = require('src.utils.formatter')

local error_handler = {}

-- Error categories
error_handler.ERROR_CATEGORIES = {
    NETWORK = "NETWORK",
    AUTHENTICATION = "AUTH",
    VALIDATION = "VALIDATION",
    PROCESS = "PROCESS",
    WALLET = "WALLET",
    SYSTEM = "SYSTEM",
    USER_INPUT = "INPUT"
}

-- Error severity levels
error_handler.SEVERITY_LEVELS = {
    FATAL = 1,      -- Application cannot continue
    CRITICAL = 2,   -- Major functionality broken
    ERROR = 3,      -- Operation failed but app can continue
    WARNING = 4,    -- Potential issue detected
    INFO = 5        -- Informational message
}

-- Error templates for consistent messaging
local error_templates = {
    [error_handler.ERROR_CATEGORIES.NETWORK] = {
        connection_failed = {
            message = "Failed to connect to Hyperbeam node at {url}",
            suggestion = "Check your internet connection and verify the node URL is correct",
            recovery_actions = {"retry_with_backoff", "try_different_node"}
        },
        timeout = {
            message = "Request to {url} timed out after {timeout}s",
            suggestion = "The node may be experiencing high load. Try again in a few moments",
            recovery_actions = {"retry_with_backoff", "increase_timeout"}
        },
        http_error = {
            message = "HTTP {status_code} error from {url}: {error_message}",
            suggestion = "Check the request parameters and node status",
            recovery_actions = {"log_details", "retry_with_different_params"}
        }
    },
    
    [error_handler.ERROR_CATEGORIES.AUTHENTICATION] = {
        wallet_not_found = {
            message = "Wallet file not found at {wallet_path}",
            suggestion = "Create a wallet file using: openssl genrsa -out {wallet_path} 2048",
            recovery_actions = {"prompt_wallet_creation", "use_default_wallet"}
        },
        invalid_wallet = {
            message = "Invalid wallet format in {wallet_path}",
            suggestion = "Ensure the wallet file contains valid RSA or ECDSA keys in JWK format",
            recovery_actions = {"validate_wallet_format", "regenerate_wallet"}
        },
        signing_failed = {
            message = "Failed to sign message with wallet {wallet_path}",
            suggestion = "Verify the wallet file is readable and contains valid keys",
            recovery_actions = {"check_wallet_permissions", "retry_signing"}
        }
    },
    
    [error_handler.ERROR_CATEGORIES.VALIDATION] = {
        invalid_process_id = {
            message = "Invalid process ID format: {process_id}",
            suggestion = "Process ID should be a valid 43-character base64url string",
            recovery_actions = {"validate_input", "suggest_valid_format"}
        },
        invalid_lua_expression = {
            message = "Invalid Lua expression: {expression}",
            suggestion = "Check your Lua syntax. Use .help for command reference",
            recovery_actions = {"show_syntax_help", "suggest_correction"}
        }
    },
    
    [error_handler.ERROR_CATEGORIES.PROCESS] = {
        process_not_found = {
            message = "Process {process_id} not found or not accessible",
            suggestion = "Verify the process ID and ensure it's running on the connected node",
            recovery_actions = {"search_process", "list_available_processes"}
        },
        process_type_detection_failed = {
            message = "Could not determine process type for {process_id}",
            suggestion = "The process may not be responding or may not support version detection",
            recovery_actions = {"retry_detection", "assume_default_type"}
        }
    },
    
    [error_handler.ERROR_CATEGORIES.SYSTEM] = {
        file_not_found = {
            message = "File not found: {file_path}",
            suggestion = "Check the file path and ensure the file exists",
            recovery_actions = {"check_file_exists", "suggest_similar_files"}
        },
        permission_denied = {
            message = "Permission denied accessing: {resource}",
            suggestion = "Check file permissions or run with appropriate privileges",
            recovery_actions = {"check_permissions", "suggest_permission_fix"}
        }
    }
}

-- Recovery strategies
local recovery_strategies = {
    retry_with_backoff = function(context, max_attempts)
        max_attempts = max_attempts or 6
        local backoff_intervals = {2, 4, 8, 16, 32, 64}
        
        for attempt = 1, max_attempts do
            logger.info("Retrying operation", {
                attempt = attempt,
                max_attempts = max_attempts,
                backoff_seconds = backoff_intervals[attempt]
            })
            
            -- Sleep with backoff
            if attempt > 1 then
                local sleep_time = backoff_intervals[attempt - 1]
                os.execute("sleep " .. sleep_time)
            end
            
            -- Attempt recovery action if provided
            if context.recovery_function then
                local success, result = pcall(context.recovery_function)
                if success then
                    logger.info("Recovery successful", { attempt = attempt })
                    return true, result
                end
            end
        end
        
        logger.error("All retry attempts failed", { max_attempts = max_attempts })
        return false, "Maximum retry attempts exceeded"
    end,
    
    try_different_node = function(context)
        if context.alternative_nodes then
            for _, node_url in ipairs(context.alternative_nodes) do
                logger.info("Trying alternative node", { url = node_url })
                
                if context.test_node_function then
                    local success, result = pcall(context.test_node_function, node_url)
                    if success then
                        logger.info("Alternative node working", { url = node_url })
                        return true, { url = node_url, result = result }
                    end
                end
            end
        end
        
        return false, "No working alternative nodes found"
    end,
    
    prompt_wallet_creation = function(context)
        local wallet_path = context.wallet_path or "~/hbos.json"
        
        print(formatter.format_error_message({
            category = "WALLET",
            message = "No wallet found. Create one with the following commands:",
            details = {
                "# Generate RSA private key:",
                "openssl genrsa -out temp_key.pem 2048",
                "",
                "# Convert to JWK format (requires additional tooling)",
                "# Or use an existing JWK wallet file"
            }
        }))
        
        return false, "Wallet creation required"
    end,
    
    validate_wallet_format = function(context)
        local wallet_path = context.wallet_path
        if not wallet_path then
            return false, "No wallet path provided"
        end
        
        local file = io.open(wallet_path, "r")
        if not file then
            return false, "Cannot read wallet file"
        end
        
        local content = file:read("*all")
        file:close()
        
        -- Basic JWK validation
        local json_ok = content:match('^%s*{') and content:match('}%s*$')
        local has_kty = content:match('"kty"%s*:')
        
        if json_ok and has_kty then
            return true, "Wallet format appears valid"
        else
            return false, "Wallet does not appear to be valid JWK format"
        end
    end
}

-- Create structured error object
function error_handler.create_error(category, error_type, context, original_error)
    context = context or {}
    
    local template = error_templates[category] and error_templates[category][error_type]
    if not template then
        template = {
            message = "Unknown error of type {error_type} in category {category}",
            suggestion = "Check logs for more details",
            recovery_actions = {}
        }
        context.error_type = error_type
        context.category = category
    end
    
    -- Format message with context
    local message = formatter.substitute_variables(template.message, context)
    
    local error_obj = {
        id = os.time() .. "-" .. math.random(1000, 9999),
        timestamp = os.time(),
        category = category,
        type = error_type,
        message = message,
        suggestion = template.suggestion,
        context = context,
        original_error = original_error,
        recovery_actions = template.recovery_actions or {},
        severity = error_handler.SEVERITY_LEVELS.ERROR
    }
    
    -- Log the error
    logger.error("Error created", {
        error_id = error_obj.id,
        category = category,
        type = error_type,
        message = message
    }, original_error)
    
    return error_obj
end

-- Handle and potentially recover from errors
function error_handler.handle_error(error_obj, recovery_context)
    recovery_context = recovery_context or {}
    
    -- Display user-friendly error message
    local formatted_error = formatter.format_error_message(error_obj)
    io.stderr:write(formatted_error)
    io.stderr:flush()
    
    -- Attempt recovery if strategies are available
    for _, action in ipairs(error_obj.recovery_actions) do
        local strategy = recovery_strategies[action]
        if strategy then
            logger.debug("Attempting recovery strategy", { strategy = action })
            
            local success, result = pcall(strategy, recovery_context)
            if success and result then
                logger.info("Recovery successful", { strategy = action })
                return true, result
            else
                logger.debug("Recovery strategy failed", { 
                    strategy = action, 
                    error = result 
                })
            end
        end
    end
    
    -- No recovery possible
    logger.error("Error handling completed with no recovery", {
        error_id = error_obj.id
    })
    
    return false, error_obj
end

-- Wrap functions with error handling
function error_handler.wrap_with_error_handling(func, category, error_type, context)
    return function(...)
        local success, result = pcall(func, ...)
        
        if success then
            return result
        else
            local error_obj = error_handler.create_error(
                category, 
                error_type, 
                context, 
                result
            )
            
            return nil, error_obj
        end
    end
end

-- Safe function execution with error handling
function error_handler.safe_execute(func, error_context, recovery_context)
    error_context = error_context or {}
    
    local success, result = pcall(func)
    
    if success then
        return true, result
    else
        local error_obj = error_handler.create_error(
            error_context.category or error_handler.ERROR_CATEGORIES.SYSTEM,
            error_context.type or "execution_failed",
            error_context.context or {},
            result
        )
        
        -- Attempt to handle and recover
        local recovered, recovery_result = error_handler.handle_error(error_obj, recovery_context)
        
        if recovered then
            return true, recovery_result
        else
            return false, error_obj
        end
    end
end

-- Validate user input with error handling
function error_handler.validate_process_id(process_id)
    if not process_id or type(process_id) ~= "string" then
        return false, error_handler.create_error(
            error_handler.ERROR_CATEGORIES.VALIDATION,
            "invalid_process_id",
            { process_id = process_id or "nil" }
        )
    end
    
    -- Basic validation: should be 43 characters, base64url
    if #process_id ~= 43 or not process_id:match("^[A-Za-z0-9_-]+$") then
        return false, error_handler.create_error(
            error_handler.ERROR_CATEGORIES.VALIDATION,
            "invalid_process_id",
            { process_id = process_id }
        )
    end
    
    return true, process_id
end

-- Validate Lua expression
function error_handler.validate_lua_expression(expression)
    if not expression or type(expression) ~= "string" or #expression == 0 then
        return false, error_handler.create_error(
            error_handler.ERROR_CATEGORIES.VALIDATION,
            "invalid_lua_expression",
            { expression = expression or "empty" }
        )
    end
    
    -- Try to load as Lua code (syntax check only)
    local chunk, err = load(expression, "user_input", "t")
    if not chunk then
        return false, error_handler.create_error(
            error_handler.ERROR_CATEGORIES.VALIDATION,
            "invalid_lua_expression",
            { expression = expression, syntax_error = err }
        )
    end
    
    return true, expression
end

-- Get error statistics for debugging
function error_handler.get_error_stats()
    -- This would typically be implemented with persistent storage
    return {
        total_errors = 0,
        by_category = {},
        by_severity = {},
        recovery_success_rate = 0
    }
end

-- Cleanup function
function error_handler.cleanup()
    -- Clear any cached error state
    logger.debug("Error handler cleanup completed")
end

return error_handler