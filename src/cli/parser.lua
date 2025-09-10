--[[
Command Parser
Parses command line arguments and flags
]]

local Parser = {}
Parser.__index = Parser

-- Create new parser instance
function Parser.new()
    local self = setmetatable({}, Parser)
    return self
end

-- Parse command line arguments
function Parser:parse(args)
    if not args or #args == 0 then
        return nil
    end
    
    local command = args[1]
    local parsed_args = {}
    local flags = {}
    
    local i = 2
    while i <= #args do
        local arg = args[i]
        
        if arg:match("^%-%-") then
            -- Long flag (--flag value)
            local flag_name = arg:sub(3)
            local flag_value = true
            
            if i + 1 <= #args and not args[i + 1]:match("^%-") then
                flag_value = args[i + 1]
                i = i + 1
            end
            
            flags[flag_name] = flag_value
            
        elseif arg:match("^%-") then
            -- Short flag (-f value)
            local flag_name = arg:sub(2)
            local flag_value = true
            
            if i + 1 <= #args and not args[i + 1]:match("^%-") then
                flag_value = args[i + 1]
                i = i + 1
            end
            
            flags[flag_name] = flag_value
            
        else
            -- Regular argument
            table.insert(parsed_args, arg)
        end
        
        i = i + 1
    end
    
    return {
        command = command,
        args = parsed_args,
        flags = flags
    }
end

-- Parse quoted strings and escape sequences
function Parser:parse_quoted_string(str)
    -- Handle double-quoted strings
    if str:match('^".*"$') then
        return str:sub(2, -2):gsub('\\"', '"'):gsub('\\\\', '\\')
    end
    
    -- Handle single-quoted strings
    if str:match("^'.*'$") then
        return str:sub(2, -2):gsub("\\'", "'"):gsub('\\\\', '\\')
    end
    
    return str
end

-- Validate command syntax
function Parser:validate(parsed)
    if not parsed or not parsed.command then
        return false, "No command specified"
    end
    
    -- Add command-specific validation here
    return true, nil
end

return Parser