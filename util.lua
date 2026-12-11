-- util.lua — мелкие математические помощники
local U = {}

function U.len(x, y)
    return math.sqrt(x * x + y * y)
end

function U.dist(ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    return math.sqrt(dx * dx + dy * dy)
end

function U.atan2(y, x)
    if math.atan2 then
        return math.atan2(y, x)
    end
    return math.atan(y, x)
end

function U.clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function U.formatTime(clock)
    -- игра начинается в 19:00, 1 реальная секунда = 1 игровая минута
    local minutes = 19 * 60 + math.floor(clock)
    local h = math.floor(minutes / 60) % 24
    local m = minutes % 60
    return string.format("%02d:%02d", h, m)
end

return U
