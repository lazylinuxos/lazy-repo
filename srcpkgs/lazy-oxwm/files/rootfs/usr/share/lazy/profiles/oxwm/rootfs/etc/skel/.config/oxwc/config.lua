-- oxwc (Wayland) session adapter for the shared oxwm configuration.
-- Keeps ~/.config/oxwm/config.lua as the single source of truth.
local home = os.getenv("HOME")
package.path = home .. "/.config/oxwm/?.lua;" .. package.path

local api = oxwc

local function color(value)
    if type(value) == "number" then
        return string.format("#%06x", value)
    end
    return value
end

local function wrap_colors(fn)
    return function(...)
        local args = table.pack(...)
        for i = 1, args.n do
            args[i] = color(args[i])
        end
        return fn(table.unpack(args, 1, args.n))
    end
end

local compat = {}
for k, v in pairs(api) do compat[k] = v end

compat.border = {}
for k, v in pairs(api.border) do compat.border[k] = v end
compat.border.set_focused_color = wrap_colors(api.border.set_focused_color)
compat.border.set_unfocused_color = wrap_colors(api.border.set_unfocused_color)

compat.bar = {}
for k, v in pairs(api.bar) do compat.bar[k] = v end
for _, name in ipairs({
    "set_scheme_normal",
    "set_scheme_selected",
    "set_scheme_occupied",
    "set_scheme_urgent",
}) do
    compat.bar[name] = wrap_colors(api.bar[name])
end

local function wrap_block(kind)
    return function(opts)
        local out = {}
        for k, v in pairs(opts or {}) do out[k] = v end
        if out.color ~= nil then out.color = color(out.color) end
        if kind == "static" and (out.format == nil or out.format == "") then
            out.format = "{}"
        end
        return api.bar.block[kind](out)
    end
end
compat.bar.block = {}
for _, kind in ipairs({ "static", "datetime", "ram", "battery", "cpu_temp", "shell" }) do
    compat.bar.block[kind] = wrap_block(kind)
end
compat.bar.block.systray = function(_)
    return api.bar.block.static({ text = "", format = "", interval = 999999999 })
end

compat.bar.set_blocks = function(blocks)
    local out = {}
    for i, block in ipairs(blocks) do out[i] = block end
    local function filler(block)
        if type(block) ~= "table" or block.__block ~= "static" then return false end
        local text = block.text or ""
        return text == "" or text:match("^%s*|%s*$") ~= nil
    end
    while #out > 16 do
        local drop = nil
        for i = #out, 1, -1 do
            if filler(out[i]) then drop = i; break end
        end
        if not drop then break end
        table.remove(out, drop)
    end
    return api.bar.set_blocks(out)
end


local function layout_name(name)
    if name == "scrolling" or name == "scroll" or name == "tiling" or name == "tile" then
        return name
    end
    return "tiling"
end
compat.set_layout = function(name) return api.set_layout(layout_name(name)) end
compat.layout = {}
for k, v in pairs(api.layout) do compat.layout[k] = v end
compat.layout.set = function(name) return api.layout.set(layout_name(name)) end
compat.layout.scroll_left = function() return function() end end
compat.layout.scroll_right = function() return function() end end

compat.tag = {}
for k, v in pairs(api.tag) do compat.tag[k] = v end
compat.tag.view_previous = api.tag.view_prev
compat.tag.toggleview = api.tag.toggle_view
compat.tag.toggletag = api.tag.toggle

local spawn = api.spawn
compat.spawn = function(cmd)
    if type(cmd) == "table" and #cmd == 1 and type(cmd[1]) == "string" then
        return spawn(cmd[1])
    end
    return spawn(cmd)
end

oxwm = compat

api.input.keyboard({
    layout = "us,am,ru",
    variant = ",phonetic,phonetic",
    options = "grp:alt_shift_toggle",
})

dofile(home .. "/.config/oxwm/config.lua")
api.autostart("oxwc-bar")
