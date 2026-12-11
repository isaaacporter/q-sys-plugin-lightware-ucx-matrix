-- Port counts come from the Model property (see GetCounts in resources.lua)
input_count, output_count = GetCounts(Properties and Properties["Model"].Value)

-- Local Structure for holding State
LW3 = {
    Host = "",
    Port = 6107,
    Rx = ""
}

-- Last routed input and mute state per output, as reported by the device
-- (input 0 = disconnected, nil = not reported yet)
Routes = {}
Mutes = {}
for o = 1, output_count do
    Mutes[o] = false
end

-- Feedback writes fire the written control's EventHandler, so command handlers
-- ignore events while this depth counter is above zero. Q-SYS may deliver the
-- event after the counter is back to zero, so every handler also compares the
-- request with the device state above and sends nothing when they already match.
Suppress = 0

-- Build a Client
conn = TcpSocket.New()
conn.ReadTimeout = 0
conn.WriteTimeout = 0
conn.ReconnectTimeout = 5

-- Communications watchdog: any line from the device restarts it
COMMS_TIMEOUT = 30
POLL_INTERVAL = 10

function SetOnline(state)
    if Controls.online and Controls.online.Boolean ~= state then -- Check for when developing in a Control Script block
        Controls.online.Boolean = state
    end
end

timerComms = Timer.New()
timerComms.EventHandler = function(timer)
    timer:Stop()
    SetOnline(false)
    print("Connection Timed Out")
    conn:Disconnect()
    fnConnect()
end

function fnKickComms()
    timerComms:Stop()
    timerComms:Start(COMMS_TIMEOUT)
end

-- Create and setup Polling
timerPoll = Timer.New()

timerPoll.EventHandler = function(timer)
    fnPoll()
end

function fnInitPoll()
    timerPoll:Stop()
    timerPoll:Start(POLL_INTERVAL)
end

function fnPoll()
    -- UCX-TPX devices do not push an Uptime counter, so poll a cheap documented
    -- property to keep the watchdog fed (the reply also refreshes the firmware field)
    fnSend("GET", "/V1/MANAGEMENT/UID/PACKAGE.Version")
end

-- Data Sending Helper Function
function fnSend(cmd, arg)
    -- Build Packet
    local toSend = cmd .. " " .. arg
    -- Send to device
    print("-->LW::" .. toSend)
    conn:Write(toSend .. "\x0D\x0A")
    -- Reset Polling
    fnInitPoll()
end

-- Feedback helpers: write only when the value changes, under suppression
function SetBoolean(ctl, state)
    if ctl and ctl.Boolean ~= state then
        Suppress = Suppress + 1
        ctl.Boolean = state
        Suppress = Suppress - 1
    end
end

function SetString(ctl, str)
    if ctl and ctl.String ~= str then
        Suppress = Suppress + 1
        ctl.String = str
        Suppress = Suppress - 1
    end
end

-- Show the authoritative route for one output on its text field and buttons
function ShowRoute(outp)
    local inp = Routes[outp]
    SetString(Controls["output_" .. outp], inp and tostring(inp) or "")
    for i = 1, input_count do
        SetBoolean(Controls["input_" .. i .. "-output_" .. outp], i == inp)
    end
end

function ShowAllRoutes()
    for o = 1, output_count do
        ShowRoute(o)
    end
end

function matrix_feedback(inp, outp)
    if outp < 1 or outp > output_count then
        return
    end
    Routes[outp] = inp
    ShowRoute(outp)
end

-- inp 0 disconnects the output
function tie_command(inp, outp)
    if inp == nil or inp < 0 or inp > input_count or outp < 1 or outp > output_count then
        print("Ignoring invalid route: input " .. tostring(inp) .. " to output " .. tostring(outp))
        ShowRoute(outp)
        return
    end
    fnSend("CALL", string.format("/V1/MEDIA/VIDEO/XP:switch(I%d:O%d)", inp, outp))
end

-- Setup Utility Callbacks as required
conn.Connected = function(conn)
    print("Plugin is connected")
    fnKickComms()

    -- Get Meta Data
    fnSend("GETALL", "/")
    fnSend("GET", "/V1/.SerialNumber")
    fnSend("GET", "/V1/MANAGEMENT/UID/PACKAGE.Version")

    -- Subscribe to the video port nodes (signal presence) and the crosspoint (routing, mute)
    fnSend("OPEN", "/V1/MEDIA/VIDEO/*")
    fnSend("OPEN", "/V1/MEDIA/VIDEO/XP/*")

    -- Get current state
    for i = 1, output_count do
        fnSend("GETALL", string.format("/V1/MEDIA/VIDEO/XP/O%d", i))
    end
    for i = 1, input_count do
        fnSend("GET", string.format("/V1/MEDIA/VIDEO/I%d.SignalPresent", i))
    end
end
conn.Closed = function(conn)
    print("Plugin was closed by the remote end")
    SetOnline(false)
end
conn.Error = function(conn, err)
    print("Plugin had an error:" .. err)
    SetOnline(false)
end

-- Helper Function - Open TCP Connection
function fnConnect()
    print("Plugin Connecting")
    -- Open Connection
    conn:Connect(LW3.Host, LW3.Port)
    -- Set IP address value
    if Controls.ip_address then
        Controls.ip_address.String = LW3.Host .. ":" .. LW3.Port
    end
end

-- Handle one property line, e.g. "pr /V1/MEDIA/VIDEO/I1.SignalPresent=false"
-- or "CHG /V1/MEDIA/VIDEO/XP/O2.ConnectedSource=I3"
function ParseProperty(path, func, val)
    if path == "/" or path == "/V1/" then -- Root / device information
        if func == "SerialNumber" then
            SetString(Controls.serial_number, val)
        elseif func == "ProductName" then
            SetString(Controls.model, val)
        elseif func == "PackageVersion" then
            SetString(Controls.firmware_version, val)
        end
        return
    end

    if path == "/V1/MANAGEMENT/UID/PACKAGE" then -- Firmware
        if func == "Version" then
            SetString(Controls.firmware_version, val)
        end
        return
    end

    -- Signal presence lives on the port node (/V1/MEDIA/VIDEO/I1); some firmware
    -- also reports it on the crosspoint node (/V1/MEDIA/VIDEO/XP/I1)
    if func == "SignalPresent" then
        local inp = tonumber(path:match("^/V1/MEDIA/VIDEO/I(%d+)$") or path:match("^/V1/MEDIA/VIDEO/XP/I(%d+)$"))
        if inp and inp <= input_count then
            SetBoolean(Controls["input_signal"][inp], val == "true")
        end
        return
    end

    local outp = tonumber(path:match("^/V1/MEDIA/VIDEO/XP/O(%d+)$"))
    if outp then -- Video crosspoint output
        if func == "ConnectedSource" then
            matrix_feedback(tonumber(val:match("^I(%d+)")) or 0, outp)
        elseif func == "Mute" and outp <= output_count then
            Mutes[outp] = (val == "true")
            SetBoolean(Controls["video_mute_" .. outp], Mutes[outp])
        end
    end
end

-- Setup Data Callbacks as required
conn.Data = function(conn)
    -- Read out lines from the buffer
    local line = conn:ReadLine(TcpSocket.EOL.Any)
    while (line ~= nil) do
        if line ~= "" then
            fnKickComms()
            SetOnline(true)
        end
        -- "<prefix> <path>.<property>=<value>"
        local path, func, val = line:match("^%S+%s+([^%.=%s]+)%.([^=]+)=(.*)")
        if path then
            ParseProperty(path, func, val)
        elseif line:match("^mE") and line:find("XP:switch", 1, true) then
            -- Switch refused: put the buttons back to the real routes
            print("Switch failed: " .. line)
            ShowAllRoutes()
        end
        -- Read a new line
        line = conn:ReadLine(TcpSocket.EOL.Any)
    end
end

for i = 1, output_count do
    Controls["output_" .. i].EventHandler = function(ctl)
        if Suppress > 0 then
            return
        end
        local inp = tonumber(ctl.String)
        if inp == Routes[i] then -- already routed (or our own feedback write)
            return
        end
        tie_command(inp, i)
    end
    Controls["video_mute_" .. i].EventHandler = function(ctl)
        if Suppress > 0 or ctl.Boolean == Mutes[i] then
            return
        end
        fnSend("SET", string.format("/V1/MEDIA/VIDEO/XP/O%d.Mute=%s", i, tostring(ctl.Boolean)))
    end
    for p = 1, input_count do
        Controls["input_" .. p .. "-output_" .. i].EventHandler = function(ctl)
            if Suppress > 0 then
                return
            end
            -- Only a button going high is a request; a low edge just re-shows the real route
            if not ctl.Boolean then
                ShowRoute(i)
                return
            end
            if p == Routes[i] then -- already routed (or our own feedback write)
                return
            end
            tie_command(p, i)
        end
    end
end

ShowAllRoutes()

-- Set IP address from Properties if present
if Properties then
    if Properties["IP Address"].Value ~= "" then
        LW3.Host = Properties["IP Address"].Value
        fnConnect()
    else
        print("IP Address Property Not Set")
    end
end
