--[[
Connection Pool and Management
Handles HTTP connection pooling, reuse, and lifecycle management.
]]--

local connection_pool = {}

-- Default pool configuration
local DEFAULT_CONFIG = {
    max_connections = 10,
    max_connections_per_host = 5,
    keep_alive = true,
    timeout = 30,           -- seconds
    idle_timeout = 300,     -- seconds before closing idle connections
    cleanup_interval = 60   -- seconds between cleanup runs
}

-- Connection states
local CONNECTION_STATES = {
    IDLE = "idle",
    ACTIVE = "active",
    CLOSING = "closing",
    CLOSED = "closed",
    FAILED = "failed"
}

-- Connection pool constructor
function connection_pool.new(config)
    config = config or {}
    
    -- Merge with defaults
    for k, v in pairs(DEFAULT_CONFIG) do
        if config[k] == nil then
            config[k] = v
        end
    end
    
    local pool = {
        config = config,
        connections = {},      -- { host -> { connection1, connection2, ... } }
        connection_count = {}, -- { host -> count }
        total_connections = 0,
        stats = {
            created = 0,
            reused = 0,
            closed = 0,
            failed = 0,
            timeouts = 0,
            active_connections = 0
        },
        last_cleanup = os.time()
    }
    
    setmetatable(pool, { __index = connection_pool })
    return pool
end

-- Extract host from URL
function connection_pool:_get_host(url)
    local host = url:match("https?://([^/]+)")
    return host or url
end

-- Create new connection
function connection_pool:_create_connection(host)
    local connection = {
        host = host,
        state = CONNECTION_STATES.IDLE,
        created_at = os.time(),
        last_used = os.time(),
        request_count = 0,
        bytes_sent = 0,
        bytes_received = 0,
        id = self:_generate_connection_id()
    }
    
    -- Initialize connection with Hype runtime HTTP support
    if hype and hype.http then
        connection.hype_conn = hype.http.connect(host, {
            timeout = self.config.timeout,
            keep_alive = self.config.keep_alive,
            ssl_verify = true
        })
    else
        -- Fallback implementation
        connection.socket = self:_create_socket_connection(host)
    end
    
    self.stats.created = self.stats.created + 1
    return connection
end

-- Generate unique connection ID
function connection_pool:_generate_connection_id()
    return string.format("conn_%d_%d", os.time(), math.random(1000, 9999))
end

-- Create socket connection (fallback)
function connection_pool:_create_socket_connection(host)
    -- This would be implemented with actual socket libraries
    -- For now, return a mock connection
    return {
        host = host,
        connected = true,
        send_request = function(self, request)
            -- Mock HTTP request sending
            return {
                status = 200,
                headers = { ["content-type"] = "application/json" },
                body = '{"mock": true}'
            }
        end,
        close = function(self)
            self.connected = false
        end
    }
end

-- Get connection from pool or create new one
function connection_pool:get_connection(url)
    local host = self:_get_host(url)
    
    -- Run cleanup if needed
    self:_maybe_cleanup()
    
    -- Check if we have available connections for this host
    if self.connections[host] then
        for i, conn in ipairs(self.connections[host]) do
            if conn.state == CONNECTION_STATES.IDLE then
                conn.state = CONNECTION_STATES.ACTIVE
                conn.last_used = os.time()
                self.stats.reused = self.stats.reused + 1
                self.stats.active_connections = self.stats.active_connections + 1
                return conn
            end
        end
    end
    
    -- Check connection limits
    local host_count = self.connection_count[host] or 0
    if host_count >= self.config.max_connections_per_host then
        return nil, "Maximum connections per host exceeded"
    end
    
    if self.total_connections >= self.config.max_connections then
        return nil, "Maximum total connections exceeded"
    end
    
    -- Create new connection
    local conn = self:_create_connection(host)
    if not conn then
        return nil, "Failed to create connection"
    end
    
    -- Add to pool
    if not self.connections[host] then
        self.connections[host] = {}
        self.connection_count[host] = 0
    end
    
    table.insert(self.connections[host], conn)
    self.connection_count[host] = self.connection_count[host] + 1
    self.total_connections = self.total_connections + 1
    
    conn.state = CONNECTION_STATES.ACTIVE
    self.stats.active_connections = self.stats.active_connections + 1
    
    return conn
end

-- Release connection back to pool
function connection_pool:release_connection(url, connection, keep_alive)
    local host = self:_get_host(url)
    
    if not connection then
        return
    end
    
    -- Update connection stats
    connection.last_used = os.time()
    connection.request_count = connection.request_count + 1
    self.stats.active_connections = self.stats.active_connections - 1
    
    if keep_alive and self.config.keep_alive then
        connection.state = CONNECTION_STATES.IDLE
    else
        self:_close_connection(host, connection)
    end
end

-- Close specific connection
function connection_pool:_close_connection(host, connection)
    if not connection or connection.state == CONNECTION_STATES.CLOSED then
        return
    end
    
    connection.state = CONNECTION_STATES.CLOSING
    
    -- Close underlying connection
    if connection.hype_conn and connection.hype_conn.close then
        connection.hype_conn:close()
    elseif connection.socket and connection.socket.close then
        connection.socket:close()
    end
    
    connection.state = CONNECTION_STATES.CLOSED
    
    -- Remove from pool
    if self.connections[host] then
        for i, conn in ipairs(self.connections[host]) do
            if conn.id == connection.id then
                table.remove(self.connections[host], i)
                break
            end
        end
        
        self.connection_count[host] = self.connection_count[host] - 1
        if self.connection_count[host] <= 0 then
            self.connections[host] = nil
            self.connection_count[host] = nil
        end
    end
    
    self.total_connections = self.total_connections - 1
    self.stats.closed = self.stats.closed + 1
end

-- Close all connections for a host
function connection_pool:close_host_connections(host)
    if not self.connections[host] then
        return
    end
    
    local connections = {}
    for _, conn in ipairs(self.connections[host]) do
        table.insert(connections, conn)
    end
    
    for _, conn in ipairs(connections) do
        self:_close_connection(host, conn)
    end
end

-- Close all connections
function connection_pool:close_all()
    for host, _ in pairs(self.connections) do
        self:close_host_connections(host)
    end
end

-- Clean up idle connections
function connection_pool:_cleanup_idle_connections()
    local current_time = os.time()
    local hosts_to_check = {}
    
    -- Collect hosts that have connections
    for host, _ in pairs(self.connections) do
        table.insert(hosts_to_check, host)
    end
    
    for _, host in ipairs(hosts_to_check) do
        if self.connections[host] then
            local connections_to_close = {}
            
            for _, conn in ipairs(self.connections[host]) do
                if conn.state == CONNECTION_STATES.IDLE then
                    local idle_time = current_time - conn.last_used
                    if idle_time > self.config.idle_timeout then
                        table.insert(connections_to_close, conn)
                    end
                end
            end
            
            for _, conn in ipairs(connections_to_close) do
                self:_close_connection(host, conn)
            end
        end
    end
    
    self.last_cleanup = current_time
end

-- Maybe run cleanup (based on interval)
function connection_pool:_maybe_cleanup()
    local current_time = os.time()
    if current_time - self.last_cleanup >= self.config.cleanup_interval then
        self:_cleanup_idle_connections()
    end
end

-- Force cleanup
function connection_pool:cleanup()
    self:_cleanup_idle_connections()
end

-- Get pool statistics
function connection_pool:get_stats()
    local host_stats = {}
    local total_idle = 0
    local total_active = 0
    
    for host, connections in pairs(self.connections) do
        local idle_count = 0
        local active_count = 0
        
        for _, conn in ipairs(connections) do
            if conn.state == CONNECTION_STATES.IDLE then
                idle_count = idle_count + 1
                total_idle = total_idle + 1
            elseif conn.state == CONNECTION_STATES.ACTIVE then
                active_count = active_count + 1
                total_active = total_active + 1
            end
        end
        
        host_stats[host] = {
            total = #connections,
            idle = idle_count,
            active = active_count
        }
    end
    
    return {
        total_connections = self.total_connections,
        connections_by_host = host_stats,
        totals = {
            idle = total_idle,
            active = total_active
        },
        limits = {
            max_total = self.config.max_connections,
            max_per_host = self.config.max_connections_per_host
        },
        counters = {
            created = self.stats.created,
            reused = self.stats.reused,
            closed = self.stats.closed,
            failed = self.stats.failed,
            timeouts = self.stats.timeouts
        },
        efficiency = {
            reuse_rate = self.stats.created > 0 and 
                        self.stats.reused / (self.stats.created + self.stats.reused) or 0,
            failure_rate = (self.stats.created + self.stats.reused) > 0 and
                          self.stats.failed / (self.stats.created + self.stats.reused) or 0
        }
    }
end

-- Reset statistics
function connection_pool:reset_stats()
    self.stats = {
        created = 0,
        reused = 0,
        closed = 0,
        failed = 0,
        timeouts = 0,
        active_connections = 0
    }
end

-- Get connection details for debugging
function connection_pool:get_connection_details()
    local details = {}
    
    for host, connections in pairs(self.connections) do
        details[host] = {}
        
        for _, conn in ipairs(connections) do
            table.insert(details[host], {
                id = conn.id,
                state = conn.state,
                created_at = conn.created_at,
                last_used = conn.last_used,
                request_count = conn.request_count,
                idle_time = os.time() - conn.last_used,
                age = os.time() - conn.created_at
            })
        end
    end
    
    return details
end

-- Health check for the pool
function connection_pool:health_check()
    local stats = self:get_stats()
    local current_time = os.time()
    
    local health = {
        healthy = true,
        issues = {},
        stats = stats,
        timestamp = current_time
    }
    
    -- Check for too many total connections
    if stats.total_connections >= self.config.max_connections * 0.9 then
        health.healthy = false
        table.insert(health.issues, "Approaching maximum connection limit")
    end
    
    -- Check for failed connections
    if stats.counters.failed > stats.counters.created * 0.1 then
        health.healthy = false
        table.insert(health.issues, "High connection failure rate")
    end
    
    -- Check for stale connections
    local stale_threshold = self.config.idle_timeout * 2
    local stale_count = 0
    
    for host, connections in pairs(self.connections) do
        for _, conn in ipairs(connections) do
            if current_time - conn.last_used > stale_threshold then
                stale_count = stale_count + 1
            end
        end
    end
    
    if stale_count > 0 then
        health.healthy = false
        table.insert(health.issues, string.format("Found %d stale connections", stale_count))
    end
    
    return health
end

return connection_pool