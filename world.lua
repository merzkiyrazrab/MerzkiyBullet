-- world.lua — процедурный город: тайлы, коллизии, радиация, миникарта
local Assets = require("assets")
local Config = require("config")
local World = {}
World.__index = World

local TILE = 32
World.TILE = TILE

local ROAD, WALK, GRASS, WALL, RUBBLE = 1, 2, 3, 4, 5
World.ROAD, World.WALK, World.GRASS, World.WALL, World.RUBBLE =
    ROAD, WALK, GRASS, WALL, RUBBLE

local COL = {
    [ROAD]   = {0.13, 0.14, 0.16},
    [WALK]   = {0.22, 0.23, 0.26},
    [GRASS]  = {0.12, 0.16, 0.13},
    [WALL]   = {0.31, 0.30, 0.33},
    [RUBBLE] = {0.20, 0.19, 0.18},
}

-- Какая текстура рисуется под тайлом (если ассеты загрузились).
local TEX_KEY = {
    [ROAD]  = "road",
    [WALK]  = "walk",
    [GRASS] = "dirt",
    [WALL]  = "wall",
}

-- Внутренняя часть тайла без рамки: 1px по краю убираем, иначе на земле
-- видна сетка 32x32. Квадры кэшируются по текстуре.
local INNER = {}
local function innerQuad(tex)
    local q = INNER[tex]
    if not q then
        local w, h = tex:getDimensions()
        q = love.graphics.newQuad(1, 1, w - 2, h - 2, w, h)
        INNER[tex] = q
    end
    return q
end

-- Детерминированный ГПСЧ: одна и та же карта по одному seed.
local function makeRng(seed)
    local s = math.floor(seed) % 2147483647
    if s <= 0 then s = s + 2147483646 end
    return function()
        s = (s * 1103515245 + 12345) % 2147483648
        return s / 2147483648
    end
end

function World.new(seed)
    local self = setmetatable({}, World)
    self.w, self.h = 96, 96
    self.tile = TILE
    self.seed = seed
    self.rnd = makeRng(seed)
    self.tiles = {}
    self.zones = {}
    self:generate()
    self:buildMinimap()
    return self
end

function World:inBounds(tx, ty)
    return tx >= 0 and ty >= 0 and tx < self.w and ty < self.h
end

function World:generate()
    local w, h, rnd = self.w, self.h, self.rnd

    for y = 0, h - 1 do
        local row = {}
        for x = 0, w - 1 do row[x] = GRASS end
        self.tiles[y] = row
    end

    -- асфальт: полосы каждые 14 тайлов, шириной 3
    for y = 0, h - 1 do
        if y % 14 < 3 then
            for x = 0, w - 1 do self.tiles[y][x] = ROAD end
        end
    end
    for x = 0, w - 1 do
        if x % 14 < 3 then
            for y = 0, h - 1 do self.tiles[y][x] = ROAD end
        end
    end

    -- тротуары по краям кварталов
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            if self.tiles[y][x] == GRASS then
                local my, mx = y % 14, x % 14
                if my == 3 or my == 13 or mx == 3 or mx == 13 then
                    self.tiles[y][x] = WALK
                end
            end
        end
    end

    -- здания внутри кварталов (1 большое на квартал)
    for by = 0, math.floor(h / 14) - 1 do
        for bx = 0, math.floor(w / 14) - 1 do
            local ox, oy = bx * 14 + 4, by * 14 + 4
            local bw = 5 + math.floor(rnd() * 4)   -- 5..8
            local bh = 5 + math.floor(rnd() * 4)
            local spanX = 10 - bw
            local spanY = 10 - bh
            local x0 = ox + math.floor(rnd() * (spanX + 1))
            local y0 = oy + math.floor(rnd() * (spanY + 1))

            for y = y0, math.min(y0 + bh - 1, h - 1) do
                for x = x0, math.min(x0 + bw - 1, w - 1) do
                    self.tiles[y][x] = WALL
                end
            end

            -- обломки вокруг здания
            for _ = 1, 2 do
                local rx = x0 + math.floor(rnd() * (bw + 2)) - 1
                local ry = y0 + math.floor(rnd() * (bh + 2)) - 1
                if self:inBounds(rx, ry) and self.tiles[ry][rx] ~= WALL then
                    self.tiles[ry][rx] = RUBBLE
                end
            end
        end
    end

    -- обломки и мусор на дорогах
    for _ = 1, 260 do
        local x = math.floor(rnd() * w)
        local y = math.floor(rnd() * h)
        if self.tiles[y][x] == ROAD then
            self.tiles[y][x] = RUBBLE
        end
    end

    -- зоны радиации
    for i = 1, 4 do
        local x = math.floor(rnd() * w)
        local y = math.floor(rnd() * h)
        self.zones[i] = {
            x = (x + 0.5) * TILE,
            y = (y + 0.5) * TILE,
            r = 60 + rnd() * 70,
            phase = rnd() * 6.28,
        }
    end
end

function World:tileAt(tx, ty)
    if not self:inBounds(tx, ty) then return WALL end
    return self.tiles[ty][tx]
end

function World:walkable(tx, ty)
    return self:tileAt(tx, ty) ~= WALL
end

function World:circleBlocked(x, y, r)
    local x0 = math.floor((x - r) / TILE)
    local x1 = math.floor((x + r) / TILE)
    local y0 = math.floor((y - r) / TILE)
    local y1 = math.floor((y + r) / TILE)
    for ty = y0, y1 do
        for tx = x0, x1 do
            if not self:walkable(tx, ty) then return true end
        end
    end
    return false
end

-- Движение с раздельным разрешением по осям: не залипает в стенах.
function World:move(e, dx, dy, r)
    local nx = e.x + dx
    if not self:circleBlocked(nx, e.y, r) then e.x = nx end
    local ny = e.y + dy
    if not self:circleBlocked(e.x, ny, r) then e.y = ny end
    e.x = math.max(TILE, math.min(self.w * TILE - TILE, e.x))
    e.y = math.max(TILE, math.min(self.h * TILE - TILE, e.y))
end

function World:randomWalkable(cx, cy, minD, maxD)
    for _ = 1, 100 do
        local a = math.random() * math.pi * 2
        local d = minD + math.random() * (maxD - minD)
        local x = cx + math.cos(a) * d
        local y = cy + math.sin(a) * d
        if not self:circleBlocked(x, y, 14) then
            return x, y
        end
    end
    for _ = 1, 200 do
        local x = math.random() * self.w * TILE
        local y = math.random() * self.h * TILE
        if not self:circleBlocked(x, y, 14) then
            return x, y
        end
    end
    return self.w * TILE * 0.5, self.h * TILE * 0.5
end

-- Точка рядом со стеной — туда ставим ящики с лутом.
function World:randomNearWall()
    local dirs = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
    for _ = 1, 150 do
        local tx = math.random(0, self.w - 1)
        local ty = math.random(0, self.h - 1)
        if self.tiles[ty][tx] == WALL then
            local d = dirs[math.random(4)]
            local nx, ny = tx + d[1], ty + d[2]
            if self:walkable(nx, ny) then
                return (nx + 0.5) * TILE, (ny + 0.5) * TILE
            end
        end
    end
    return self:randomWalkable(self.w * TILE * 0.5, self.h * TILE * 0.5, 0, 500)
end

function World:hash(x, y)
    local h = (x * 374761393 + y * 668265263) % 2147483647
    h = (h * 1103515245 + 12345) % 2147483648
    return h / 2147483648
end

function World:draw(left, top, right, bottom)
    local x0 = math.max(0, math.floor(left / TILE))
    local y0 = math.max(0, math.floor(top / TILE))
    local x1 = math.min(self.w - 1, math.floor(right / TILE) + 1)
    local y1 = math.min(self.h - 1, math.floor(bottom / TILE) + 1)

    local tiles = Config.S.graphics and Assets.tiles or nil

    for ty = y0, y1 do
        local row = self.tiles[ty]
        for tx = x0, x1 do
            local t = row[tx]
            local c = COL[t]
            local px, py = tx * TILE, ty * TILE
            local tex = tiles and TEX_KEY[t] and tiles[TEX_KEY[t]]

            if tex then
                -- лёгкий разброс яркости и отражения, чтобы плитка не
                -- выглядела одинаковым штампом
                local h = self:hash(tx, ty)
                local v = 0.90 + h * 0.18
                if t == WALL then v = 1.00 + h * 0.22 end
                local fx = h > 0.5 and -1 or 1
                local fy = self:hash(ty, tx) > 0.5 and -1 or 1
                local tw, th = tex:getWidth(), tex:getHeight()
                love.graphics.setColor(v, v, v)
                if t == WALL then
                    -- кирпич: без поворотов, чтобы кладка не рассыпалась
                    love.graphics.draw(tex, px + TILE / 2, py + TILE / 2, 0,
                        TILE / tw * fx, TILE / th * fy, tw / 2, th / 2)
                else
                    local iw, ih = tw - 2, th - 2
                    local rot = math.floor(h * 4) * (math.pi / 2)
                    love.graphics.draw(tex, innerQuad(tex),
                        px + TILE / 2, py + TILE / 2, rot,
                        TILE / iw * fx, TILE / ih * fy, iw / 2, ih / 2)
                end
            else
                love.graphics.setColor(c[1], c[2], c[3])
                love.graphics.rectangle("fill", px, py, TILE, TILE)
            end

            if t == WALL then
                if self:inBounds(tx, ty - 1) and self.tiles[ty - 1][tx] ~= WALL then
                    love.graphics.setColor(0.40, 0.39, 0.43, 0.45)
                    love.graphics.rectangle("fill", px, py, TILE, 6)
                end
                if self:inBounds(tx, ty + 1) and self.tiles[ty + 1][tx] ~= WALL then
                    love.graphics.setColor(0.12, 0.11, 0.13, 0.55)
                    love.graphics.rectangle("fill", px, py + TILE - 5, TILE, 5)
                end
            elseif t == RUBBLE then
                local h1 = self:hash(tx, ty)
                if tiles and tiles.road then
                    love.graphics.setColor(0.55, 0.55, 0.55)
                    love.graphics.draw(tiles.road, px, py, 0, TILE / tiles.road:getWidth(),
                        TILE / tiles.road:getHeight())
                end
                love.graphics.setColor(0.29, 0.28, 0.26)
                love.graphics.rectangle("fill", px + 6, py + 10, 7, 6)
                love.graphics.setColor(0.25, 0.24, 0.22)
                love.graphics.rectangle("fill", px + 17 + h1 * 4, py + 18, 6, 5)
            elseif t == ROAD then
                -- разметка вдоль дорог
                if ty % 14 == 1 and tx % 14 >= 3 then
                    love.graphics.setColor(0.34, 0.32, 0.21, 0.8)
                    love.graphics.rectangle("fill", px + 4, py + TILE / 2 - 1, 10, 2)
                elseif tx % 14 == 1 and ty % 14 >= 3 then
                    love.graphics.setColor(0.34, 0.32, 0.21, 0.8)
                    love.graphics.rectangle("fill", px + TILE / 2 - 1, py + 4, 2, 10)
                end
            end
        end
    end
    love.graphics.setColor(1, 1, 1)
end

function World:drawZones(t)
    local tex = Assets.radia
    for _, z in ipairs(self.zones) do
        local pulse = 0.5 + 0.5 * math.sin(t * 1.5 + z.phase)
        if tex then
            local s = (z.r * 2) / tex:getWidth()
            love.graphics.setBlendMode("add")
            love.graphics.setColor(0.40, 1.0, 0.45, 0.10 + 0.08 * pulse)
            love.graphics.draw(tex, z.x, z.y, t * 0.12 + z.phase, s, s,
                tex:getWidth() / 2, tex:getHeight() / 2)
            love.graphics.setBlendMode("alpha")
        else
            love.graphics.setColor(0.25, 0.85, 0.35, 0.05 + 0.05 * pulse)
            love.graphics.circle("fill", z.x, z.y, z.r)
        end
        love.graphics.setColor(0.35, 0.95, 0.45, 0.10 + 0.10 * pulse)
        love.graphics.circle("line", z.x, z.y, z.r)
    end
    love.graphics.setColor(1, 1, 1)
end

function World:buildMinimap()
    local data = love.image.newImageData(self.w, self.h)
    for y = 0, self.h - 1 do
        for x = 0, self.w - 1 do
            local t = self.tiles[y][x]
            local r, g, b
            if t == WALL then
                r, g, b = 0.52, 0.51, 0.55
            elseif t == ROAD then
                r, g, b = 0.20, 0.21, 0.24
            elseif t == WALK then
                r, g, b = 0.30, 0.31, 0.34
            elseif t == RUBBLE then
                r, g, b = 0.33, 0.29, 0.25
            else
                r, g, b = 0.28, 0.25, 0.19
            end
            data:setPixel(x, y, r, g, b, 1)
        end
    end
    self.minimap = love.graphics.newImage(data)
    self.minimap:setFilter("nearest", "nearest")
end

return World
