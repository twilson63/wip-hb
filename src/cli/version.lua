-- version.lua
-- Version information and display for Hyperbeam AO CLI Client
--
-- This module provides version information, build details, and system
-- information display functionality for the CLI application.

local config = require('config.defaults')

local version = {}

-- Build and version information
local version_info = {
    name = config.name,
    version = config.version,
    build_date = "2024-01-01",  -- TODO: Set during build process
    git_commit = "dev",         -- TODO: Set during build process  
    git_branch = "main",        -- TODO: Set during build process
    lua_version = _VERSION,
    platform = nil              -- Will be detected at runtime
}

-- Detect platform information
local function detect_platform()
    if version_info.platform then
        return version_info.platform
    end
    
    -- Try to detect platform using various methods
    local platform = "unknown"
    
    -- Check for common OS indicators
    local handle = io.popen("uname -s 2>/dev/null")
    if handle then
        local result = handle:read("*a")
        handle:close()
        
        if result then
            result = result:gsub("%s+", "")  -- Remove whitespace
            if result == "Darwin" then
                platform = "macOS"
            elseif result == "Linux" then
                platform = "Linux"
            elseif result:match("MINGW") or result:match("CYGWIN") then
                platform = "Windows"
            else
                platform = result
            end
        end
    end
    
    -- Fallback: check environment variables
    if platform == "unknown" then
        if os.getenv("WINDIR") or os.getenv("windir") then
            platform = "Windows"
        elseif os.getenv("HOME") then
            platform = "Unix-like"
        end
    end
    
    version_info.platform = platform
    return platform
end

-- Get system architecture
local function get_architecture()
    local handle = io.popen("uname -m 2>/dev/null")
    if handle then
        local result = handle:read("*a")
        handle:close()
        
        if result then
            return result:gsub("%s+", "")
        end
    end
    
    return "unknown"
end

-- Show basic version information
function version.show_version()
    print(string.format("%s v%s", version_info.name, version_info.version))
end

-- Show detailed version information
function version.show_detailed_version()
    print(string.format("=== %s ===", version_info.name))
    print(string.format("Version: %s", version_info.version))
    print(string.format("Build Date: %s", version_info.build_date))
    print(string.format("Git Commit: %s", version_info.git_commit))
    print(string.format("Git Branch: %s", version_info.git_branch))
    print()
    print("Runtime Information:")
    print(string.format("  Lua Version: %s", version_info.lua_version))
    print(string.format("  Platform: %s", detect_platform()))
    print(string.format("  Architecture: %s", get_architecture()))
    
    -- Show Hype runtime information if available
    local hype_version = "unknown"
    -- TODO: Get actual Hype version from runtime
    print(string.format("  Hype Runtime: %s", hype_version))
end

-- Show version with component information
function version.show_component_versions()
    print(string.format("%s v%s", version_info.name, version_info.version))
    print()
    print("Component Versions:")
    print(string.format("  CLI Core: %s", version_info.version))
    print(string.format("  Lua: %s", version_info.lua_version))
    
    -- TODO: Add actual component versions when available
    print("  Hype Runtime: unknown")
    print("  ANS104 Plugin: unknown")
    print("  HTTP Client: builtin")
    print("  Wallet System: builtin")
end

-- Get version information for programmatic use
function version.get_version_info()
    return {
        name = version_info.name,
        version = version_info.version,
        build_date = version_info.build_date,
        git_commit = version_info.git_commit,
        git_branch = version_info.git_branch,
        lua_version = version_info.lua_version,
        platform = detect_platform(),
        architecture = get_architecture()
    }
end

-- Check if this version is newer than another version
function version.is_newer_than(other_version)
    if not other_version then
        return true
    end
    
    local function parse_version(v)
        local major, minor, patch = v:match("^(%d+)%.(%d+)%.(%d+)")
        return {
            major = tonumber(major) or 0,
            minor = tonumber(minor) or 0,
            patch = tonumber(patch) or 0
        }
    end
    
    local current = parse_version(version_info.version)
    local other = parse_version(other_version)
    
    if current.major > other.major then return true end
    if current.major < other.major then return false end
    
    if current.minor > other.minor then return true end
    if current.minor < other.minor then return false end
    
    return current.patch > other.patch
end

-- Generate version string for HTTP User-Agent headers
function version.get_user_agent()
    return string.format("%s/%s (%s; %s) Lua/%s",
        version_info.name:gsub("%s+", "-"),
        version_info.version,
        detect_platform(),
        get_architecture(),
        version_info.lua_version:match("Lua%s+(.+)") or version_info.lua_version
    )
end

-- Show copyright and license information
function version.show_license()
    print(string.format("=== %s v%s ===", version_info.name, version_info.version))
    print()
    print("Copyright (c) 2024 Hyperbeam AO CLI Contributors")
    print()
    print("Licensed under the MIT License")
    print("https://opensource.org/licenses/MIT")
    print()
    print("This software is provided 'as is', without warranty of any kind.")
end

-- Show build information
function version.show_build_info()
    print("Build Information:")
    print(string.format("  Version: %s", version_info.version))
    print(string.format("  Build Date: %s", version_info.build_date))
    print(string.format("  Git Commit: %s", version_info.git_commit))
    print(string.format("  Git Branch: %s", version_info.git_branch))
    print(string.format("  Built on: %s %s", detect_platform(), get_architecture()))
end

-- Update build information (called during build process)
function version.set_build_info(build_date, git_commit, git_branch)
    if build_date then
        version_info.build_date = build_date
    end
    
    if git_commit then
        version_info.git_commit = git_commit
    end
    
    if git_branch then
        version_info.git_branch = git_branch
    end
end

-- Check for updates (placeholder)
function version.check_for_updates()
    print("Checking for updates...")
    print("Update checking not yet implemented")
    
    -- TODO: Implement update checking
    -- Could check GitHub releases API or similar
    return false, "Update checking not implemented"
end

return version