local home = os.getenv("HOME") or "/root"
local confdir = os.getenv("XDG_CONFIG_HOME")
if not confdir or confdir == "" then confdir = home .. "/.config" end

local SHIM = "/usr/lib/bite-os/compat"
local LIVE = "/usr/share/bite-os/live/hyprland.conf"
local FALLBACK = "/usr/share/bite-os/hypr/fallback.conf"

local vars, problems, startup = {}, {}, {}
local submap
local where = "?"
local line_handler

local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

local function problem(msg)
    problems[#problems + 1] = where .. ": " .. tostring(msg)
end

local function try(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then problem(err) end
    return ok
end

local function split(s, sep, max)
    local out, from = {}, 1
    while true do
        local at = (not max or #out < max - 1) and s:find(sep, from, true)
        if not at then
            out[#out + 1] = trim(s:sub(from))
            return out
        end
        out[#out + 1] = trim(s:sub(from, at - 1))
        from = at + #sep
    end
end

local function words(s)
    local out = {}
    for w in s:gmatch("%S+") do out[#out + 1] = w end
    return out
end

local function strip_comment(s)
    local out, i = {}, 1
    while i <= #s do
        local c = s:sub(i, i)
        if c == "#" then
            if s:sub(i + 1, i + 1) ~= "#" then break end
            i = i + 1
        end
        out[#out + 1] = c
        i = i + 1
    end
    return trim(table.concat(out))
end

local function expand(s)
    return (s:gsub("%$([%w_]+)", function(name)
        for n = #name, 1, -1 do
            local v = vars[name:sub(1, n)]
            if v then return v .. name:sub(n + 1) end
        end
    end))
end

local TRUE = { ["true"] = true, yes = true, on = true, ["1"] = true }
local FALSE = { ["false"] = true, no = true, off = true, ["0"] = true }

local function bool(v)
    local l = v:lower()
    if TRUE[l] then return true end
    if FALSE[l] then return false end
end

local function gradient(v)
    local colors, angle = {}, nil
    for _, w in ipairs(words(v)) do
        local deg = w:match("^(-?[%d.]+)deg$")
        if deg then angle = tonumber(deg) else colors[#colors + 1] = w end
    end
    return { colors = colors, angle = angle }
end

local function gaps(v)
    local n = {}
    for w in v:gmatch("[^%s,]+") do
        n[#n + 1] = math.tointeger(tonumber(w)) or tonumber(w)
    end
    if #n == 0 then return v end
    if #n == 1 then return n[1] end
    return { top = n[1], right = n[2], bottom = n[3] or n[1], left = n[4] or n[2] }
end

local function number(v)
    local n = tonumber(v)
    return n and (math.tointeger(n) or n)
end

local function scalar(v)
    local n = number(v)
    if n then return n end
    local b = bool(v)
    if b ~= nil then return b end
    return v
end

local function coerce(cur, v)
    if v == "[[EMPTY]]" then v = "" end
    local t = type(cur)
    if t == "boolean" then
        local b = bool(v)
        if b == nil then return v end
        return b
    elseif t == "number" then
        if v:match("^0x") then return v end
        local n = number(v)
        if n then return n end
        local b = bool(v)
        if b ~= nil then return b and 1 or 0 end
        return v
    elseif t == "table" then
        if cur.colors then return gradient(v) end
        if cur.top or cur.left then return gaps(v) end
        local w = {}
        for x in v:gmatch("[^%s,]+") do w[#w + 1] = number(x) or x end
        return w
    end
    return v
end

local function set_option(key, v)
    key = key:gsub(":", ".")
    local ok, cur = pcall(hl.get_config, key)
    if not ok or cur == nil then
        problem("unknown option " .. key)
        return false
    end
    return try(hl.config, { [key] = coerce(cur, v) })
end

local function pixels(axis, v)
    local monitor = "monitor_" .. axis
    v = v:gsub("(%d+%.?%d*)%%", function(n) return "(" .. monitor .. "*" .. n .. "/100)" end)
    v = v:gsub("%f[%w_]([wh])%f[^%w_]", "window_%1")
    return v
end

local function vec(v)
    local x, y = v:match("^(%S+)%s+(.+)$")
    if not x then return v end
    return { pixels("w", x), pixels("h", trim(y)) }
end

local RULE_TEXT = { fullscreen_state = 1, monitor = 1, workspace = 1, group = 1, suppress_event = 1,
    content = 1, animation = 1, idle_inhibit = 1, opacity = 1, tag = 1, tonemap = 1 }
local RULE_NUM = { no_close_for = 1, scrolling_width = 1, rounding = 1, border_size = 1, rounding_power = 1,
    scroll_mouse = 1, scroll_touchpad = 1, ignore_alpha = 1, order = 1, above_lock = 1 }
local RULE_VEC = { move = 1, size = 1, max_size = 1, min_size = 1 }

local function rule_value(k, v)
    if RULE_TEXT[k] then return v end
    if RULE_NUM[k] then return number(v) or v end
    if RULE_VEC[k] then return vec(v) end
    if k == "border_color" then return gradient(v) end
    if v == "" then return true end
    local b = bool(v)
    if b == nil then return v end
    return b
end

local function rule_table(pairs_list)
    local rule = { match = {} }
    for _, kv in ipairs(pairs_list) do
        local k, v = kv[1], kv[2]
        local m = k:match("^match:(.+)$")
        if m then rule.match[m] = v
        elseif k == "name" then rule.name = v
        elseif k == "enable" or k == "enabled" then rule.enabled = bool(v)
        else rule[k] = rule_value(k, v) end
    end
    return rule
end

local function inline_rule(v)
    local list = {}
    for _, part in ipairs(split(v, ",")) do
        if part ~= "" then
            local k, rest = part:match("^(%S+)%s*(.*)$")
            list[#list + 1] = { k, rest }
        end
    end
    return rule_table(list)
end

local function monitor_line(v)
    local a = split(v, ",")
    local m = { output = a[1] or "" }
    if a[2] == "disable" or a[2] == "disabled" then
        m.disabled = true
        return hl.monitor(m)
    end
    local i = 5
    if a[2] == "transform" or a[2] == "addreserved" then
        i = 2
    else
        m.disabled = false
        m.mode = a[2] ~= "" and a[2] or nil
        m.position = a[3] ~= "" and a[3] or nil
        m.scale = a[4] ~= "" and a[4] or nil
    end
    while a[i] do
        local k = a[i]
        if k == "addreserved" then
            m.reserved = { top = number(a[i + 1]), bottom = number(a[i + 2]), left = number(a[i + 3]), right = number(a[i + 4]) }
            i = i + 5
        else
            if k ~= "" and a[i + 1] then
                m[k] = (k == "mirror" or k == "cm") and a[i + 1] or scalar(a[i + 1])
            end
            i = i + 2
        end
    end
    hl.monitor(m)
end

local WS_KEY = { gapsin = "gaps_in", gapsout = "gaps_out", floatgaps = "float_gaps", bordersize = "border_size",
    defaultName = "default_name", ["on-created-empty"] = "on_created_empty" }
local WS_NEGATED = { border = "no_border", rounding = "no_rounding", shadow = "no_shadow" }

local function workspace_line(v)
    local a = split(v, ",")
    local r = { workspace = a[1] }
    for i = 2, #a do
        local k, val = a[i]:match("^([%w_-]+):(.*)$")
        if k then
            val = trim(val)
            if WS_NEGATED[k] then
                r[WS_NEGATED[k]] = not bool(val)
            elseif k == "layoutopt" then
                local ok, ov = val:match("^([^:]+):(.*)$")
                if ok then
                    r.layout_opts = r.layout_opts or {}
                    r.layout_opts[ok] = ov
                end
            else
                k = WS_KEY[k] or k
                if k:match("gaps") then
                    r[k] = gaps(val)
                elseif k == "border_size" then
                    r[k] = number(val)
                elseif k == "default" or k == "persistent" or k == "decorate" then
                    r[k] = bool(val)
                else
                    r[k] = val
                end
            end
        end
    end
    hl.workspace_rule(r)
end

local function rel_resize(arg, target)
    local exact, x, y = false, nil, nil
    local w = words(arg)
    if w[1] == "exact" then
        exact = true
        table.remove(w, 1)
    end
    x, y = w[1] or "0", w[2] or "0"
    if not x:find("%%") and not y:find("%%") then
        return { x = tonumber(x) or 0, y = tonumber(y) or 0, relative = not exact, window = target }
    end
    local win = target and hl.get_window(target) or hl.get_active_window()
    local mon = hl.get_active_monitor()
    if not win or not mon then return nil end
    local bw, bh = win.size.x or win.size[1], win.size.y or win.size[2]
    if exact then
        bw, bh = mon.width / mon.scale, mon.height / mon.scale
    end
    local function px(v, base)
        local p = v:match("^(-?[%d.]+)%%$")
        return math.floor(p and base * tonumber(p) / 100 or tonumber(v) or 0)
    end
    return { x = px(x, bw), y = px(y, bh), relative = not exact, window = target }
end

local function some(s)
    if s and s ~= "" then return s end
end

local function toggle(v)
    if v == "lock" or v == "on" or v == "enable" then return { action = "enable" } end
    if v == "unlock" or v == "off" or v == "disable" then return { action = "disable" } end
    return { action = "toggle" }
end

local function exec_rules(cmd)
    local inside, rest = cmd:match("^%[([^%]]*)%]%s*(.+)$")
    if not inside or not inside:match("^%s*%l[%l_]+") then return cmd end
    local r = {}
    for _, part in ipairs(split(inside, ";")) do
        local k, v = part:match("^(%S+)%s*(.*)$")
        if k then r[k] = rule_value(k, v) end
    end
    return rest, r
end

local D = {}
local dsp = hl.dsp

function D.exec(a) return dsp.exec_cmd(exec_rules(a)) end
function D.execr(a) return dsp.exec_raw(a) end
function D.workspace(a) return dsp.focus({ workspace = a }) end
function D.focusworkspaceoncurrentmonitor(a) return dsp.focus({ workspace = a, on_current_monitor = true }) end
function D.movetoworkspace(a)
    local p = split(a, ",", 2)
    return dsp.window.move({ workspace = p[1], window = some(p[2]) })
end
function D.movetoworkspacesilent(a)
    local p = split(a, ",", 2)
    return dsp.window.move({ workspace = p[1], window = some(p[2]), follow = false })
end
function D.togglespecialworkspace(a) return dsp.workspace.toggle_special(a) end
function D.movefocus(a) return dsp.focus({ direction = a }) end
function D.focuswindow(a) return dsp.focus({ window = a }) end
function D.focusmonitor(a) return dsp.focus({ monitor = a }) end
function D.focusurgentorlast() return dsp.focus({ urgent_or_last = true }) end
function D.focuscurrentorlast() return dsp.focus({ last = true }) end
function D.movewindow(a)
    a = a:gsub("%s+silent$", "")
    local mon = a:match("^mon:(.+)$")
    if mon then return dsp.window.move({ monitor = mon }) end
    return dsp.window.move({ direction = a })
end
function D.movewindoworgroup(a) return dsp.window.move({ direction = a, group_aware = true }) end
function D.swapwindow(a) return dsp.window.swap({ direction = a }) end
function D.swapnext(a) return dsp.window.swap(a == "prev" and { prev = true } or { next = true }) end
function D.killactive() return dsp.window.close() end
function D.forcekillactive() return dsp.window.kill() end
function D.closewindow(a) return dsp.window.close({ window = some(a) }) end
function D.killwindow(a) return dsp.window.kill({ window = some(a) }) end
function D.togglefloating(a) return dsp.window.float({ action = "toggle", window = a ~= "active" and some(a) or nil }) end
function D.setfloating(a) return dsp.window.float({ action = "enable", window = a ~= "active" and some(a) or nil }) end
function D.settiled(a) return dsp.window.float({ action = "disable", window = a ~= "active" and some(a) or nil }) end
function D.fullscreen(a) return dsp.window.fullscreen({ mode = a:match("^1") and "maximized" or "fullscreen" }) end
function D.fullscreenstate(a)
    local w = words(a)
    return dsp.window.fullscreen_state({ internal = number(w[1] or "0"), client = number(w[2] or "0") })
end
function D.pin(a) return dsp.window.pin({ action = "toggle", window = a ~= "active" and some(a) or nil }) end
function D.pseudo() return dsp.window.pseudo() end
function D.centerwindow() return dsp.window.center() end
function D.cyclenext(a)
    local o = { next = not a:find("prev") }
    if a:find("tiled") then o.tiled = true end
    if a:find("floating") then o.floating = true end
    return dsp.window.cycle_next(o)
end
function D.resizeactive(a)
    if not a:find("%%") then return dsp.window.resize(rel_resize(a)) end
    return function()
        local r = rel_resize(a)
        if r then hl.dispatch(dsp.window.resize(r)) end
    end
end
function D.moveactive(a)
    if not a:find("%%") then return dsp.window.move(rel_resize(a)) end
    return function()
        local r = rel_resize(a)
        if r then hl.dispatch(dsp.window.move(r)) end
    end
end
function D.resizewindowpixel(a)
    local p = split(a, ",", 2)
    return function()
        local r = rel_resize(p[1], some(p[2]))
        if r then hl.dispatch(dsp.window.resize(r)) end
    end
end
function D.movewindowpixel(a)
    local p = split(a, ",", 2)
    return function()
        local r = rel_resize(p[1], some(p[2]))
        if r then hl.dispatch(dsp.window.move(r)) end
    end
end
function D.togglegroup() return dsp.group.toggle() end
function D.changegroupactive(a)
    if a == "b" or a == "prev" then return dsp.group.prev() end
    if number(a) then return dsp.group.active({ index = number(a) }) end
    return dsp.group.next()
end
function D.movegroupwindow(a) return dsp.group.move_window({ forward = a ~= "b" and a ~= "prev" }) end
function D.moveintogroup(a) return dsp.window.move({ into_group = a }) end
function D.moveoutofgroup(a) return dsp.window.move({ out_of_group = true, window = some(a) }) end
function D.lockactivegroup(a) return dsp.group.lock(toggle(a)) end
function D.lockgroups(a)
    local o = toggle(a)
    o.all = true
    return dsp.group.lock(o)
end
function D.denywindowfromgroup(a) return dsp.window.deny_from_group(toggle(a)) end
function D.submap(a) return dsp.submap(a) end
function D.global(a) return dsp.global(a) end
function D.exit() return dsp.exit() end
function D.dpms(a)
    local w = words(a)
    local o = toggle(w[1])
    o.monitor = w[2]
    return dsp.dpms(o)
end
function D.layoutmsg(a) return dsp.layout(a) end
function D.togglesplit() return dsp.layout("togglesplit") end
function D.swapsplit() return dsp.layout("swapsplit") end
function D.splitratio(a) return dsp.layout("splitratio " .. a) end
function D.movecursor(a)
    local w = words(a)
    return dsp.cursor.move({ x = tonumber(w[1]), y = tonumber(w[2]) })
end
function D.movecursortocorner(a) return dsp.cursor.move_to_corner({ corner = number(a) }) end
function D.movecurrentworkspacetomonitor(a) return dsp.workspace.move({ monitor = a }) end
function D.moveworkspacetomonitor(a)
    local w = words(a)
    return dsp.workspace.move({ workspace = w[1], monitor = w[2] })
end
function D.swapactiveworkspaces(a)
    local w = words(a)
    return dsp.workspace.swap_monitors({ monitor1 = w[1], monitor2 = w[2] })
end
function D.renameworkspace(a)
    local id, name = a:match("^(%S+)%s*(.*)$")
    return dsp.workspace.rename({ workspace = id, name = name })
end
function D.bringactivetotop() return dsp.window.bring_to_top() end
function D.alterzorder(a)
    local p = split(a, ",", 2)
    return dsp.window.alter_zorder({ mode = p[1], window = some(p[2]) })
end
function D.tagwindow(a)
    local tag, win = a:match("^(%S+)%s*(.*)$")
    return dsp.window.tag({ tag = tag, window = some(win) })
end
function D.setprop(a)
    local win, prop, value = a:match("^(%S+)%s+(%S+)%s+(.+)$")
    return dsp.window.set_prop({ window = win ~= "active" and win or nil, prop = prop, value = value })
end
function D.pass(a) return dsp.pass({ window = a }) end
function D.sendshortcut(a)
    local p = split(a, ",", 3)
    return dsp.send_shortcut({ mods = p[1], key = p[2], window = some(p[3]) })
end
function D.event(a) return dsp.event(a) end
function D.forcerendererreload() return dsp.force_renderer_reload() end
function D.toggleswallow() return dsp.window.toggle_swallow() end

local function dispatcher(name, arg)
    local f = D[name:lower()]
    if not f then error("unknown dispatcher " .. name, 0) end
    return f(trim(arg or ""))
end

local function run(action)
    if type(action) == "function" then return action() end
    return hl.dispatch(action)
end

local MODS = { { "SHIFT", "SHIFT" }, { "CAPS", "CAPS" }, { "CTRL", "CTRL" }, { "CONTROL", "CTRL" }, { "ALT", "ALT" },
    { "MOD1", "ALT" }, { "MOD2", "MOD2" }, { "MOD3", "MOD3" }, { "SUPER", "SUPER" }, { "WIN", "SUPER" },
    { "LOGO", "SUPER" }, { "MOD4", "SUPER" }, { "META", "SUPER" }, { "MOD5", "MOD5" } }

local function keys(mods, key)
    if key:lower() == "catchall" then return "catchall" end
    mods = mods:upper()
    local out, seen = {}, {}
    for _, m in ipairs(MODS) do
        if mods:find(m[1], 1, true) and not seen[m[2]] then
            seen[m[2]] = true
            out[#out + 1] = m[2]
        end
    end
    out[#out + 1] = key
    return table.concat(out, " + ")
end

local FLAGS = { l = "locked", r = "release", c = "click", g = "drag", o = "long_press", e = "repeating",
    n = "non_consuming", t = "transparent", i = "ignore_mods", p = "dont_inhibit", u = "submap_universal", m = "mouse" }

local major, minor = tostring(hl.version()):match("(%d+)%.(%d+)")
local since57 = (tonumber(major) or 0) > 0 or (tonumber(minor) or 57) >= 57

local function watch_keys(b)
    local action, map = dispatcher(b.name, b.arg), b.submap or ""
    hl.on("input.keyboard.key", function(code, _, state)
        if state ~= 1 or code == 133 or code == 134 then return end
        local current = hl.get_current_submap()
        if current == "default" then current = "" end
        if current == map then hl.dispatch(action) end
    end)
end

local function interrupts(b)
    return b.keys == "catchall" and b.opts.non_consuming == true and b.name == "global"
end

local function add_bind(b)
    where = b.where
    try(function()
        if since57 and interrupts(b) then
            return watch_keys(b)
        end
        local action
        if b.opts.mouse then
            action = b.name:lower() == "resizewindow"
                and (b.arg == "1" and dsp.window.resize({ keep_aspect_ratio = true }) or dsp.window.resize())
                or dsp.window.drag()
            b.opts = { mouse = true, description = b.opts.description }
        else
            action = dispatcher(b.name, b.arg)
        end
        hl.bind(b.keys, action, b.opts)
    end)
end

local function close_submap()
    local s = submap
    submap = nil
    if not s or #s.binds == 0 then return end
    local function fill()
        for _, first in ipairs({ true, false }) do
            for _, b in ipairs(s.binds) do
                if interrupts(b) == first then add_bind(b) end
            end
        end
    end
    if s.reset then hl.define_submap(s.name, s.reset, fill) else hl.define_submap(s.name, fill) end
end

local function bind_line(flags, v)
    local opts = {}
    for f in flags:gmatch(".") do
        if FLAGS[f] then opts[FLAGS[f]] = true end
    end
    local described = flags:find("d", 1, true)
    local a = split(v, ",", described and 5 or 4)
    if #a < (described and 4 or 3) then return problem("bad bind: " .. v) end
    if described then opts.description = table.remove(a, 3) end
    if opts.repeating and (opts.release or opts.long_press) then opts.repeating = nil end
    local b = { keys = keys(a[1], a[2]), name = a[3], arg = a[4] or "", opts = opts, where = where, submap = submap and submap.name }
    if submap then submap.binds[#submap.binds + 1] = b else add_bind(b) end
end

local function gesture_line(v)
    local a = split(v, ",")
    local g = { fingers = number(a[1]), direction = a[2] }
    local i = 3
    while a[i] do
        local mod = a[i]:match("^mod:%s*(.+)$")
        local scale = a[i]:match("^scale:%s*(.+)$")
        if mod then g.mods = mod elseif scale then g.scale = tonumber(scale) else break end
        i = i + 1
    end
    local action = a[i]
    if action == "dispatcher" then
        local d = dispatcher(a[i + 1], table.concat(a, ",", i + 2))
        g.action = function() run(d) end
    else
        g.action = action
        if action == "special" then g.workspace_name = a[i + 1]
        elseif action == "cursorZoom" then
            g.zoom_level = a[i + 1]
            g.mode = a[i + 2]
        else
            g.mode = a[i + 1]
        end
    end
    hl.gesture(g)
end

local function spawn(cmd)
    local map = cmd:match("^hyprctl%s+dispatch%s+submap%s+([%w_-]+)$")
    if map then return hl.dispatch(dsp.submap(map)) end
    local c, rules = exec_rules(cmd)
    if rules then hl.exec_cmd(c, rules) else hl.exec_cmd(c) end
end

local function exists(path)
    local f = io.open(path, "r")
    if f then f:close() end
    return f ~= nil
end

local load_file

local function source_line(v, dir, depth)
    v = v:gsub("^~", home):gsub("%$HOME", home):gsub("%$XDG_CONFIG_HOME", confdir)
    if v:sub(1, 1) ~= "/" then v = dir .. "/" .. v end
    if v:find("[%*%?%[]") then
        local p = io.popen("for f in " .. v:gsub("[^%w%*%?%[%]/%._~-]", "\\%0") .. "; do [ -f \"$f\" ] && echo \"$f\"; done")
        if not p then return end
        local list = {}
        for f in p:lines() do list[#list + 1] = f end
        p:close()
        for _, f in ipairs(list) do load_file(f, depth + 1) end
        return
    end
    if not exists(v) then
        local spare = v:gsub("[^/]+$", "default.conf")
        if not exists(spare) then return end
        v = spare
    end
    load_file(v, depth + 1)
end

local BLOCKS = { windowrule = 1, layerrule = 1, device = 1, monitorv2 = 1 }

local function close_block(b)
    where = b.where
    if b.kind == "windowrule" then
        try(hl.window_rule, rule_table(b.items))
    elseif b.kind == "layerrule" then
        try(hl.layer_rule, rule_table(b.items))
    else
        local t = {}
        for _, kv in ipairs(b.items) do
            local k, v = kv[1], kv[2]
            if k == "name" or k == "output" or k == "mode" or k == "position" or k == "mirror" then
                t[k] = v
            elseif k:match("^kb_") then
                t[k] = v
            else
                t[k] = scalar(v)
            end
        end
        try(b.kind == "device" and hl.device or hl.monitor, t)
    end
end

local KEYWORDS = {
    monitor = monitor_line,
    workspace = workspace_line,
    gesture = gesture_line,
    windowrule = function(v) hl.window_rule(inline_rule(v)) end,
    layerrule = function(v) hl.layer_rule(inline_rule(v)) end,
    env = function(v)
        local a = split(v, ",", 2)
        hl.env(a[1], a[2] or "")
    end,
    bezier = function(v)
        local a = split(v, ",")
        hl.curve(a[1], { type = "bezier", points = { { tonumber(a[2]), tonumber(a[3]) }, { tonumber(a[4]), tonumber(a[5]) } } })
    end,
    animation = function(v)
        local a = split(v, ",", 5)
        local on = bool(a[2] or "1")
        if on == false then return hl.animation({ leaf = a[1], enabled = false, speed = 1, bezier = "default" }) end
        hl.animation({ leaf = a[1], enabled = true, speed = tonumber(a[3]) or 1, bezier = some(a[4]) or "default", style = some(a[5]) })
    end,
    unbind = function(v)
        local a = split(v, ",")
        hl.unbind(keys(a[1], a[2]))
    end,
    permission = function(v)
        local a = split(v, ",")
        hl.permission({ binary = a[1], type = a[2], mode = a[3] })
    end,
    plugin = function(v) hl.plugin.load(v) end,
    submap = function(v)
        close_submap()
        if v == "reset" then return end
        local a = split(v, ",")
        submap = { name = a[1], reset = some(a[2]), binds = {} }
    end,
    exec = function(v) startup[#startup + 1] = { v, true } end,
    ["exec-once"] = function(v) startup[#startup + 1] = { v, false } end,
    ["exec-shutdown"] = function(v) hl.on("hyprland.shutdown", function() hl.exec_cmd(v) end) end,
}
KEYWORDS.envd = KEYWORDS.env

function line_handler(section, k, v)
    if section == "" or section == "animations" then
        local f = KEYWORDS[k]
        if f then return try(f, v) end
        local flags = k:match("^bind(%l*)$")
        if flags and section == "" then return bind_line(flags, v) end
    end
    return set_option(section == "" and k or section .. "." .. k, v)
end

function load_file(path, depth)
    if depth > 24 then return problem("too many nested sources: " .. path) end
    local f = io.open(path, "r")
    if not f then return problem("cannot read " .. path) end
    local dir = path:match("^(.*)/") or "."
    local short = path:gsub("^" .. home:gsub("%p", "%%%0"), "~")
    local stack, block, n = {}, nil, 0
    for raw in f:lines() do
        n = n + 1
        where = short .. ":" .. n
        local line = strip_comment(raw)
        if line ~= "" then
            local open = line:match("^([%w_.:-]+)%s*{$")
            if open then
                if #stack == 0 and BLOCKS[open] then block = { kind = open, items = {}, where = where } end
                stack[#stack + 1] = open
            elseif line == "}" then
                if block and #stack == 1 then
                    close_block(block)
                    block = nil
                end
                if #stack == 0 then problem("stray }") end
                stack[#stack] = nil
            else
                local k, v = line:match("^([^=]-)%s*=%s*(.*)$")
                if not k then
                    problem("can't read: " .. line)
                else
                    v = expand(v)
                    local name = k:match("^%$([%w_]+)$")
                    if name then
                        vars[name] = v
                    elseif block then
                        block.items[#block.items + 1] = { k, v }
                    elseif k == "source" then
                        source_line(v, dir, depth)
                    else
                        line_handler(table.concat(stack, "."), k, v)
                    end
                end
            end
        end
    end
    f:close()
    if #stack > 0 then problem("missing } at the end of " .. short) end
end

local function report()
    if #problems == 0 then return end
    local text = "◈ hyprland config: " .. problems[1]
    if #problems > 1 then text = text .. "  (+" .. (#problems - 1) .. " more, run: hyprctl repl 'bite.report()')" end
    pcall(hl.notification.create, { text = text, duration = 10000, icon = "warning" })
end

bite = {
    problems = problems,
    report = function() return table.concat(problems, "\n") end,
    dispatch = function(s)
        local name, arg = trim(s):match("^(%S+)%s*(.*)$")
        return run(dispatcher(name or "", arg))
    end,
    keyword = function(k, v)
        where = "hyprctl keyword " .. k
        local before = #problems
        line_handler("", k, expand(trim(v)))
        if #problems > before then error(table.remove(problems), 0) end
    end,
}

local path = os.getenv("PATH") or "/usr/local/bin:/usr/bin"
if not path:find(SHIM, 1, true) then hl.env("PATH", SHIM .. ":" .. path) end

for _, c in ipairs({ confdir .. "/hypr/hyprland.conf", exists("/run/archiso") and LIVE or FALLBACK, FALLBACK }) do
    local f = io.open(c, "r")
    local size = f and f:seek("end") or 0
    if f then f:close() end
    if size and size > 0 then
        load_file(c, 0)
        break
    end
end
close_submap()

if os.getenv("BITE_HYPR_STRICT") and #problems > 0 then error(table.concat(problems, "\n"), 0) end

local instance = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "?"

local function launch(list, i)
    local item = list[i]
    if not item then return end
    pcall(spawn, item)
    hl.timer(function() launch(list, i + 1) end, { timeout = 1, type = "oneshot" })
end

if os.getenv("BITE_HYPR_STARTED") == instance then
    local list = {}
    for _, s in ipairs(startup) do
        if s[2] then list[#list + 1] = s[1] end
    end
    launch(list, 1)
    report()
else
    hl.on("hyprland.start", function()
        hl.env("BITE_HYPR_STARTED", instance)
        local list = {}
        for _, s in ipairs(startup) do list[#list + 1] = s[1] end
        launch(list, 1)
        report()
    end)
end
