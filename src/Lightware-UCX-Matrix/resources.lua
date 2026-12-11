-- Once you've drawn your plugin in Designer, you can determine what colors you use a lot. Save yourself some time by putting them in a table, and then simply calling them later.
local Colors = {
    lightware_red = {157, 11, 14},
    lightware_black = {28, 40, 52},
    White = {255, 255, 255},
    Black = {0, 0, 0},
    Red = {255, 0, 0},
    Green = {0, 255, 0}
}

-- Supported models. The "NxM" in each name is its video input x output count,
-- matching the LW3 port numbers I1..IN and O1..OM. The welcome screen generator
-- (I(N+1) on every model) is deliberately not exposed as a route.
--   UCX-2x1: UCX-2x1-TPX-TX20 (I1 USB-C, I2 HDMI; O1 TPX out)
--   UCX-3x1: UCX-3x1-TPX-TX10 (I1 USB-C, I2-I3 HDMI; O1 TPX out)
--   UCX-3x3: UCX-3x3-TPX-RX20 (I1 TPX in, I2-I3 HDMI; O1-O3 HDMI)
--   UCX-4x3: UCX-4x3-TPX-TX20 (I1-I2 USB-C, I3-I4 HDMI; O1 TPX out, O2-O3 HDMI)
ModelChoices = {"UCX-2x1", "UCX-3x1", "UCX-3x3", "UCX-4x3"}
DefaultModel = "UCX-4x3"

-- Input and output counts for a model name. Called by GetControls, GetControlLayout
-- and the runtime alike, because Designer runs each callback independently and a
-- global set in one of them is not visible in the others.
function GetCounts(model)
    local inputs, outputs = string.match(model or "", "(%d+)x(%d+)")
    inputs, outputs = tonumber(inputs), tonumber(outputs)
    if inputs == nil or outputs == nil then
        inputs, outputs = 4, 3 -- DefaultModel
    end
    return inputs, outputs
end

connMethod = "LW3"
