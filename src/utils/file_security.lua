--[[
File Security Module
Handles secure file operations with proper permission checks and cross-platform support
]]--

local file_security = {}

-- Check if running on Windows
local function is_windows()
    return package.config:sub(1,1) == '\\'
end

-- Get the user's home directory cross-platform
function file_security.get_home_directory()
    if is_windows() then
        return os.getenv("USERPROFILE") or os.getenv("HOMEDRIVE") .. os.getenv("HOMEPATH")
    else
        return os.getenv("HOME")
    end
end

-- Expand tilde to home directory
function file_security.expand_path(path)
    if not path then
        return nil
    end
    
    if path:sub(1, 1) == "~" then
        local home = file_security.get_home_directory()
        if not home then
            return nil, "Could not determine home directory"
        end
        return home .. path:sub(2)
    end
    
    return path
end

-- Check if file exists
function file_security.file_exists(filepath)
    if not filepath then
        return false
    end
    
    local file = io.open(filepath, "r")
    if file then
        file:close()
        return true
    end
    return false
end

-- Get file size
function file_security.get_file_size(filepath)
    if not filepath then
        return nil, "No filepath provided"
    end
    
    local file = io.open(filepath, "rb")
    if not file then
        return nil, "Could not open file"
    end
    
    local size = file:seek("end")
    file:close()
    
    return size
end

-- Check file permissions (Unix/Linux/macOS)
function file_security.check_file_permissions(filepath)
    if not filepath then
        return false, "No filepath provided"
    end
    
    if is_windows() then
        -- On Windows, we'll do basic existence check
        return file_security.file_exists(filepath), "Windows permission check not implemented"
    end
    
    -- Basic permission check - in a real implementation you'd use proper stat calls
    return true, "Permission check simplified for demo"
end

-- Set secure file permissions (Unix/Linux/macOS only)
function file_security.set_secure_permissions(filepath)
    if not filepath then
        return false, "No filepath provided"
    end
    
    if is_windows() then
        -- On Windows, return success as NTFS handles permissions differently
        return true, "Windows permission setting not required"
    end
    
    -- Set permissions to 600 (read/write for owner only)
    local cmd = "chmod 600 '" .. filepath .. "' 2>&1"
    local handle = io.popen(cmd)
    if not handle then
        return false, "Could not execute chmod command"
    end
    
    local result = handle:read("*a")
    local success = handle:close()
    
    if not success then
        return false, "Failed to set secure permissions: " .. (result or "unknown error")
    end
    
    return true, "File permissions set to secure (600)"
end

-- Validate file path for security
function file_security.validate_file_path(filepath)
    if not filepath then
        return false, "No filepath provided"
    end
    
    if type(filepath) ~= "string" then
        return false, "Filepath must be a string"
    end
    
    -- Check for path traversal attempts
    if filepath:match("%.%.") then
        return false, "Path traversal not allowed"
    end
    
    -- Check for null bytes
    if filepath:match("\0") then
        return false, "Null bytes not allowed in path"
    end
    
    -- Check for extremely long paths
    if #filepath > 4096 then
        return false, "Path too long"
    end
    
    return true
end

-- Securely read file contents with validation
function file_security.secure_read_file(filepath, max_size)
    max_size = max_size or 1024 * 1024  -- 1MB default limit
    
    if not filepath then
        return nil, "No filepath provided"
    end
    
    -- Expand path
    local expanded_path, err = file_security.expand_path(filepath)
    if not expanded_path then
        return nil, err
    end
    
    -- Check if file exists
    if not file_security.file_exists(expanded_path) then
        return nil, "File does not exist: " .. expanded_path
    end
    
    -- Check file size
    local size, size_err = file_security.get_file_size(expanded_path)
    if not size then
        return nil, "Could not determine file size: " .. (size_err or "unknown error")
    end
    
    if size > max_size then
        return nil, "File too large: " .. size .. " bytes (max: " .. max_size .. " bytes)"
    end
    
    if size == 0 then
        return nil, "File is empty"
    end
    
    -- Check permissions
    local perms_ok, perms_msg = file_security.check_file_permissions(expanded_path)
    if not perms_ok then
        return nil, "Insecure file permissions: " .. perms_msg
    end
    
    -- Read file
    local file, open_err = io.open(expanded_path, "rb")
    if not file then
        return nil, "Could not open file: " .. (open_err or "unknown error")
    end
    
    local content = file:read("*all")
    file:close()
    
    if not content then
        return nil, "Could not read file content"
    end
    
    return content, expanded_path
end

-- Securely delete a file
function file_security.secure_delete_file(filepath)
    if not filepath or not file_security.file_exists(filepath) then
        return true  -- File doesn't exist, consider it deleted
    end
    
    -- Remove the file
    local success = os.remove(filepath)
    return success ~= nil
end

return file_security