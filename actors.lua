-- actors.lua — игрок, мутанты, ящики, трассеры, торговец, эффекты
local U = require("util")
local Assets = require("assets")
local Config = require("config")
local Sound = require("sound")

local Actors = {}

local function addFx(fx, kind, x, y, opts)
    if not fx then return nil end
    local f = {kind = kind, x = x, y = y, t = 0}
    for k, v in pairs(opts or {}) do f[k] = v end
    fx[#fx + 1] = f
    return f
end

function Actors.newPlayer(x, y)
    return {
        x = x, y = y, r = 12,
        hp = 100, maxhp = 100,
        ammo = 40, meds = 2, scrap = 0, kills = 0,
        fireCd = 0, ang = -math.pi / 2,
        hitFlash = 0, speed = 155,
        moving = false, walk = 0,
    }
end

function Actors.updatePlayer(p, dt, world, dirX, dirY)
    local l = U.len(dirX, dirY)
    p.moving = l > 0.12
    if p.moving then
        dirX, dirY = dirX / l, dirY / l
        p.ang = U.atan2(dirY, dirX)
        p.walk = (p.walk or 0) + dt * 11
        world:move(p, dirX * p.speed * dt, dirY * p.speed * dt, p.r)
    end
    if p.fireCd > 0 then p.fireCd = math.max(0, p.fireCd - dt) end
    if p.hitFlash > 0 then p.hitFlash = math.max(0, p.hitFlash - dt) end
end

-- Выстрел с автонаводкой на ближайшего мутанта (важно для тача).
-- fx — необязательный список эффектов (кровь, взрывы).
function Actors.shoot(p, world, mutants, tracers, fx)
    if p.fireCd > 0 then return nil end
    if p.ammo <= 0 then
        p.fireCd = 0.4
        Sound.play("empty")
        return "empty"
    end

    p.ammo = p.ammo - 1
    p.fireCd = 0.22
    Sound.play("shot")

    local best, bestd = nil, 1e9
    for _, m in ipairs(mutants) do
        if m.hp > 0 then
            local d = U.dist(p.x, p.y, m.x, m.y)
            if d < 360 and d < bestd then
                best, bestd = m, d
            end
        end
    end

    local tx, ty
    if best then
        p.ang = U.atan2(best.y - p.y, best.x - p.x)
        tx, ty = best.x, best.y
    else
        tx = p.x + math.cos(p.ang) * 260
        ty = p.y + math.sin(p.ang) * 260
    end
    tracers[#tracers + 1] = {x1 = p.x, y1 = p.y, x2 = tx, y2 = ty, t = 0.07}

    if best then
        best.hp = best.hp - 34
        best.hitFlash = 0.12
        Sound.play("hit", 0.9 + math.random() * 0.25)
        addFx(fx, "blood", best.x + (math.random() - 0.5) * 10,
            best.y + (math.random() - 0.5) * 10, {
                life = 7,
                rot = math.random() * math.pi * 2,
                scale = 1.2 + math.random() * 0.6,
            })
        if best.hp <= 0 then
            addFx(fx, "explosion", best.x, best.y, {life = 0.36, scale = 2})
            Sound.play("squelch")
            Sound.play("boom", 1.0, 0.5)
            addFx(fx, "blood", best.x + (math.random() - 0.5) * 8,
                best.y + (math.random() - 0.5) * 8, {
                    life = 8,
                    rot = math.random() * math.pi * 2,
                    scale = 1.8,
                })
            return "kill"
        end
    end
    return "shot"
end

function Actors.spawnMutant(world, px, py)
    local x, y = world:randomWalkable(px, py, 260, 360)
    local hp = 55
    return {
        x = x, y = y, r = 13,
        hp = hp, maxhp = hp,
        speed = 50 + math.random() * 40,
        chase = false, wanderT = 0, wa = 0,
        atkCd = 0, hitFlash = 0,
        faceX = 1, faceY = 0,
    }
end

function Actors.updateMutant(m, dt, world, player)
    if m.hitFlash > 0 then m.hitFlash = math.max(0, m.hitFlash - dt) end
    if m.atkCd > 0 then m.atkCd = math.max(0, m.atkCd - dt) end

    local dx, dy = player.x - m.x, player.y - m.y
    local d = math.sqrt(dx * dx + dy * dy)
    if d > 0.001 then
        m.faceX, m.faceY = dx / d, dy / d
    end

    if d < 280 then
        m.chase = true
    elseif d > 430 then
        m.chase = false
    end

    local tx, ty
    if m.chase and d > 0.001 then
        tx, ty = dx / d, dy / d
    else
        m.wanderT = m.wanderT - dt
        if m.wanderT <= 0 then
            m.wanderT = 2 + math.random() * 2
            m.wa = math.random() * math.pi * 2
        end
        tx, ty = math.cos(m.wa), math.sin(m.wa)
    end

    world:move(m, tx * m.speed * dt, ty * m.speed * dt, m.r)
    m.walk = (m.walk or 0) + dt * m.speed * 0.09

    if m.chase and d < m.r + player.r + 6 and m.atkCd <= 0 then
        m.atkCd = 0.9
        return true
    end
    return false
end

function Actors.newCrates(world, count)
    local list = {}
    for _ = 1, count do
        local x, y = world:randomNearWall()
        list[#list + 1] = {x = x, y = y, taken = false, respawn = 0}
    end
    return list
end

-- --- эффекты --------------------------------------------------------------

function Actors.updateFx(fx, dt)
    for i = #fx, 1, -1 do
        local f = fx[i]
        f.t = f.t + dt
        if f.t >= (f.life or 0.4) then table.remove(fx, i) end
    end
end

-- layer: "under" — кровь/декали под актёрами, "over" — взрывы поверх.
function Actors.drawFx(fx, layer)
    for _, f in ipairs(fx) do
        if f.kind == "blood" and layer == "under" and Assets.blood then
            local k = f.t / (f.life or 7)
            local a = k < 0.7 and 0.85 or math.max(0, (1 - k) / 0.3) * 0.85
            love.graphics.setColor(1, 1, 1, a)
            love.graphics.draw(Assets.blood, f.x, f.y, f.rot or 0,
                f.scale or 1.3, f.scale or 1.3,
                Assets.blood:getWidth() / 2, Assets.blood:getHeight() / 2)
        elseif f.kind == "explosion" and layer == "over" then
            local sh = Assets.sheets and Assets.sheets.explosion
            local k = math.min(0.999, f.t / (f.life or 0.36))
            if sh then
                local idx = math.floor(k * #sh.frames) + 1
                love.graphics.setBlendMode("add")
                love.graphics.setColor(1, 1, 1, 1 - k * 0.6)
                Assets.drawFrame(sh, idx, f.x, f.y, f.scale or 2)
                love.graphics.setBlendMode("alpha")
            else
                love.graphics.setColor(1, 0.55, 0.15, math.max(0, 1 - k))
                love.graphics.circle("fill", f.x, f.y, 10 + 26 * k)
            end
        end
    end
    love.graphics.setColor(1, 1, 1)
end

-- --- отрисовка ------------------------------------------------------------

function Actors.drawCrate(c)
    if c.taken then return end
    local img = Assets.crate
    if img then
        love.graphics.setColor(0, 0, 0, 0.30)
        love.graphics.ellipse("fill", c.x, c.y + 8, 11, 4)
        Assets.draw(img, c.x, c.y, 1.5)
        return
    end
    love.graphics.setColor(0.44, 0.33, 0.19)
    love.graphics.rectangle("fill", c.x - 9, c.y - 7, 18, 14, 3, 3)
    love.graphics.setColor(0.60, 0.47, 0.29)
    love.graphics.rectangle("fill", c.x - 9, c.y - 7, 18, 4, 2, 2)
    love.graphics.setColor(0.28, 0.20, 0.11)
    love.graphics.rectangle("fill", c.x - 2, c.y - 7, 4, 14)
end

function Actors.drawTrader(tr, t)
    local f = 0.5 + 0.5 * math.sin(t * 6)

    -- костёр: 4-кадровый лист, 4 кадра в секунду
    local sheet = Assets.sheets and Assets.sheets.campfire
    local drawn = false
    if sheet then
        drawn = Assets.drawFrame(sheet, math.floor(t * 8) + 1,
            tr.x + 26, tr.y + 8, 1.6)
    end
    if not drawn then
        local fire = (math.floor(t * 8) % 2 == 0) and Assets.fire1 or Assets.fire2
        if fire then
            Assets.draw(fire, tr.x + 26, tr.y + 8, 1.6)
        else
            love.graphics.setColor(0.95, 0.55, 0.15, 0.30 + 0.15 * f)
            love.graphics.circle("fill", tr.x + 26, tr.y + 8, 9 + f * 2)
            love.graphics.setColor(1.0, 0.86, 0.45, 0.9)
            love.graphics.circle("fill", tr.x + 26, tr.y + 8, 3 + f)
        end
    end

    love.graphics.setColor(0, 0, 0, 0.35)
    love.graphics.ellipse("fill", tr.x, tr.y + 9, 15, 6)

    if not Assets.draw(Assets.trader, tr.x, tr.y - 2, 2) then
        love.graphics.setColor(0.20, 0.17, 0.13)
        love.graphics.circle("fill", tr.x, tr.y, 15)
        love.graphics.setColor(0.72, 0.58, 0.25)
        love.graphics.circle("fill", tr.x, tr.y, 12)
        love.graphics.setColor(0.35, 0.28, 0.12)
        love.graphics.circle("fill", tr.x, tr.y - 3, 5)
    end
end

function Actors.drawMutant(m)
    love.graphics.setColor(0, 0, 0, 0.35)
    love.graphics.ellipse("fill", m.x, m.y + 8, m.r * 0.9, m.r * 0.4)

    local bob = math.sin((m.walk or 0) * 2) * 1.2
    local tint = m.hitFlash > 0 and {1, 0.55, 0.45} or nil
    local sheet = Assets.sheets and Assets.sheets.mutant_run
    local drawn = false
    if sheet then
        -- бег: 4 кадра, скорость шага зависит от m.walk
        drawn = Assets.drawFrame(sheet, math.floor((m.walk or 0) * 2) + 1,
            m.x, m.y + bob, 2, 0, tint)
    end
    if not drawn then
        drawn = Assets.draw(Assets.mutant, m.x, m.y + bob, 2, nil, tint)
    end
    if not drawn then
        if m.hitFlash > 0 then
            love.graphics.setColor(1, 0.55, 0.45)
        else
            love.graphics.setColor(0.45, 0.26, 0.22)
        end
        love.graphics.circle("fill", m.x, m.y, m.r)
        love.graphics.setColor(0.62, 0.38, 0.30)
        love.graphics.circle("fill", m.x, m.y - 4, m.r * 0.6)
    end

    local a = U.atan2(m.faceY, m.faceX)
    love.graphics.setColor(1.0, 0.82, 0.28)
    love.graphics.circle("fill", m.x + math.cos(a - 0.42) * 5, m.y + math.sin(a - 0.42) * 5 + bob, 1.9)
    love.graphics.circle("fill", m.x + math.cos(a + 0.42) * 5, m.y + math.sin(a + 0.42) * 5 + bob, 1.9)
    love.graphics.setColor(1, 1, 1)

    if m.hp < m.maxhp then
        local w = m.r * 2.2
        local x = m.x - w / 2
        love.graphics.setColor(0.10, 0.10, 0.12, 0.85)
        love.graphics.rectangle("fill", x, m.y - m.r - 12, w, 3)
        love.graphics.setColor(0.80, 0.25, 0.20)
        love.graphics.rectangle("fill", x, m.y - m.r - 12, w * math.max(0, m.hp) / m.maxhp, 3)
        love.graphics.setColor(1, 1, 1)
    end
end

function Actors.drawPlayer(p)
    local r = p.r

    love.graphics.setColor(0, 0, 0, 0.35)
    love.graphics.ellipse("fill", p.x, p.y + 8, r * 0.95, r * 0.45)

    local bob = 0
    if p.moving then bob = math.sin((p.walk or 0) * 2) * 1.3 end

    local tint = p.hitFlash > 0 and {1, 0.6, 0.5} or nil
    local sheet = Assets.sheets and Assets.sheets.player_walk
    local drawn = false
    if sheet then
        local frame = p.moving and (math.floor(p.walk) + 1) or 1
        drawn = Assets.drawFrame(sheet, frame, p.x, p.y - 1 + bob, 2, 0, tint)
    end
    if not drawn then
        drawn = Assets.draw(Assets.player, p.x, p.y - 1 + bob, 2, nil, tint)
    end
    if not drawn then
        if p.hitFlash > 0 then
            love.graphics.setColor(0.85, 0.40, 0.33)
        else
            love.graphics.setColor(0.42, 0.50, 0.34)
        end
        love.graphics.circle("fill", p.x, p.y, r)
        love.graphics.setColor(0.27, 0.33, 0.23)
        love.graphics.circle("fill", p.x, p.y - 3, r * 0.55)
    end

    -- оружие поворачивается за прицелом
    local ca, sa = math.cos(p.ang), math.sin(p.ang)
    local x1, y1 = p.x + ca * 5, p.y + sa * 5
    local x2, y2 = p.x + ca * (r + 10), p.y + sa * (r + 10)
    love.graphics.setColor(0.13, 0.14, 0.16)
    love.graphics.setLineWidth(4)
    love.graphics.line(x1, y1, x2, y2)
    love.graphics.setColor(0.42, 0.44, 0.46)
    love.graphics.setLineWidth(1.5)
    love.graphics.line(x1, y1, x2, y2)

    if p.fireCd > 0.17 and Config.S.effects then
        if Assets.muzzle then
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0.95, 0.80, 0.9)
            love.graphics.draw(Assets.muzzle, x2, y2, p.ang, 1.4, 1.4,
                Assets.muzzle:getWidth() / 2, Assets.muzzle:getHeight() / 2)
            love.graphics.setBlendMode("alpha")
        else
            love.graphics.setColor(1, 0.86, 0.40, 0.85)
            love.graphics.circle("fill", x2, y2, 4)
            love.graphics.setColor(1, 0.95, 0.70, 0.5)
            love.graphics.circle("fill", x2, y2, 7)
        end
    end
    love.graphics.setColor(1, 1, 1)
end

function Actors.drawTracers(tracers)
    if not Config.S.effects then return end
    for _, tr in ipairs(tracers) do
        local a = math.min(1, tr.t / 0.07)
        local dx, dy = tr.x2 - tr.x1, tr.y2 - tr.y1
        local d = U.len(dx, dy)
        if Assets.tracer and d > 2 then
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0.9, 0.55, a * 0.9)
            love.graphics.draw(Assets.tracer, tr.x1, tr.y1, U.atan2(dy, dx),
                d / Assets.tracer:getWidth(), 1.6, 0,
                Assets.tracer:getHeight() / 2)
            love.graphics.setBlendMode("alpha")
        else
            love.graphics.setColor(1, 0.85, 0.40, a * 0.9)
            love.graphics.setLineWidth(2)
            love.graphics.line(tr.x1, tr.y1, tr.x2, tr.y2)
        end
        love.graphics.setColor(1, 0.95, 0.70, a)
        love.graphics.circle("fill", tr.x2, tr.y2, 3)
    end
    love.graphics.setColor(1, 1, 1)
end

return Actors
