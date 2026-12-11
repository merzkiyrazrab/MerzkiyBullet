-- main.lua — GREY CITY: прототип в стиле Darkworld / STALKER
-- Город после конца света: мутанты, лут, радиация, торговец.
-- Разработчик: merzkiyrazrab (https://github.com/merzkiyrazrab/MerzkiyBullet)
local World = require("world")
local Actors = require("actors")
local UI = require("ui")
local U = require("util")
local Assets = require("assets")
local Config = require("config")
local Lang = require("lang")
local Sound = require("sound")
local Update = require("update")

local IS_ANDROID = love.system.getOS() == "Android"

local G = {
    mode = "menu",
    hasSave = false,
    menuT = 0,
    seed = 1,
    world = nil,
    player = nil,
    mutants = {},
    crates = {},
    tracers = {},
    fx = {},
    toasts = {},
    trader = nil,
    clock = 0,
    spawnT = 0,
    saveT = 0,
    joy = {dx = 0, dy = 0, id = nil},
    fireHeld = false,
    fireId = nil,
    mouseAim = false,
    mouseSX = 0,
    mouseSY = 0,
    mxs = 0,
    mys = 0,
    rad = false,
    shake = 0,
    light = nil,
    camX = 0,
    camY = 0,
    deadStats = nil,
    settingsFrom = "menu",
    update = nil,
    updatePending = false,
    updateRemote = nil,
    updatePoll = 0,
}

local function makeLight()
    local size = 256
    local data = love.image.newImageData(size, size)
    local c = (size - 1) / 2
    for y = 0, size - 1 do
        for x = 0, size - 1 do
            local dx, dy = (x - c) / c, (y - c) / c
            local d = math.sqrt(dx * dx + dy * dy)
            local a = math.max(0, 1 - d)
            a = a * a
            data:setPixel(x, y, 1, 1, 1, a)
        end
    end
    local img = love.graphics.newImage(data)
    img:setFilter("linear", "linear")
    return img
end

local function toast(text)
    G.toasts[#G.toasts + 1] = {text = text, t = 2.2}
    while #G.toasts > 5 do table.remove(G.toasts, 1) end
end

local function saveGame()
    if not G.player then return end
    if G.mode ~= "play" and G.mode ~= "shop" and G.mode ~= "pause" then return end
    local p = G.player
    local data = string.format(
        "return {seed=%d, x=%.2f, y=%.2f, hp=%.2f, ammo=%d, meds=%d, scrap=%d, kills=%d, clock=%.2f, tx=%.2f, ty=%.2f}",
        G.seed, p.x, p.y, p.hp, p.ammo, p.meds, p.scrap, p.kills, G.clock,
        G.trader.x, G.trader.y)
    love.filesystem.write("save.lua", data)
    G.hasSave = true
end

local function hasSaveFile()
    return love.filesystem.getInfo("save.lua") ~= nil
end

local function loadSave()
    local chunk = love.filesystem.load("save.lua")
    if not chunk then return nil end
    local ok, data = pcall(chunk)
    if ok and type(data) == "table" then return data end
    return nil
end

local function pickCrate(c)
    local p = G.player
    c.taken = true
    c.respawn = 70
    local r = math.random()
    if r < 0.40 then
        p.ammo = math.min(99, p.ammo + 6)
        toast(Lang.t("toast_ammo", 6))
    elseif r < 0.60 then
        p.meds = math.min(9, p.meds + 1)
        toast(Lang.t("toast_medkit", 1))
    elseif r < 0.95 then
        local s = math.random(6, 14)
        p.scrap = p.scrap + s
        toast(Lang.t("toast_scrap", s))
    else
        p.scrap = p.scrap + 40
        toast(Lang.t("toast_artifact", 40))
    end
    Sound.play("pickup")
end

local function die()
    G.mode = "dead"
    Sound.play("death")
    G.deadStats = {kills = G.player.kills, scrap = G.player.scrap, time = G.clock}
    love.filesystem.remove("save.lua")
    G.hasSave = false
    G.joy.id = nil
    G.joy.dx, G.joy.dy = 0, 0
    G.fireHeld = false
    G.fireId = nil
end

local function checkDeath()
    if G.player.hp <= 0 then
        G.player.hp = 0
        die()
        return true
    end
    return false
end

local function healAction()
    local p = G.player
    if p.meds <= 0 then toast(Lang.t("toast_no_medkits")) return end
    if p.hp >= p.maxhp then toast(Lang.t("toast_hp_full")) return end
    p.meds = p.meds - 1
    p.hp = math.min(p.maxhp, p.hp + 35)
    toast(Lang.t("toast_heal", 35))
    Sound.play("heal")
end

local function useAction()
    local p = G.player
    if U.dist(p.x, p.y, G.trader.x, G.trader.y) < 80 then
        G.mode = "shop"
    else
        toast(Lang.t("toast_nothing"))
    end
end

local function shopBuy(act)
    local p = G.player
    if act == "close" then
        G.mode = "play"
        return
    end
    if act == "ammo" then
        if p.scrap < 15 then toast(Lang.t("toast_not_enough")) return end
        p.scrap = p.scrap - 15
        p.ammo = math.min(99, p.ammo + 8)
        toast(Lang.t("toast_ammo", 8))
        Sound.play("buy")
    elseif act == "med" then
        if p.scrap < 20 then toast(Lang.t("toast_not_enough")) return end
        p.scrap = p.scrap - 20
        p.meds = math.min(9, p.meds + 1)
        toast(Lang.t("toast_medkit", 1))
        Sound.play("buy")
    end
end

local function shopPress(x, y)
    local act = UI.shopPress(x, y)
    if act then shopBuy(act) end
end

local function startGame()
    G.seed = math.random(1, 999999)
    G.world = World.new(G.seed)

    local w = G.world
    local sx = math.floor(w.w / 2) * w.tile
    local sy = math.floor(w.h / 2) * w.tile
    if w:circleBlocked(sx, sy, 13) then
        sx, sy = w:randomWalkable(sx, sy, 0, 400)
    end

    G.player = Actors.newPlayer(sx, sy)
    G.mutants = {}
    for _ = 1, 3 do
        G.mutants[#G.mutants + 1] = Actors.spawnMutant(w, sx, sy)
    end
    G.crates = Actors.newCrates(w, 22)
    G.tracers = {}
    G.fx = {}
    G.toasts = {}
    G.clock = 0
    G.spawnT = 2
    G.saveT = 0
    G.rad = false
    G.shake = 0
    G.deadStats = nil
    G.joy.id = nil
    G.joy.dx, G.joy.dy = 0, 0
    G.fireHeld = false
    G.fireId = nil

    local tx, ty = w:randomWalkable(sx, sy, 70, 200)
    G.trader = {x = tx, y = ty}

    G.mode = "play"
    saveGame()
end

local function restore(data)
    G.seed = math.floor(data.seed or 1)
    if G.seed <= 0 then G.seed = 1 end
    G.world = World.new(G.seed)

    local w = G.world
    local x = data.x or (w.w * w.tile * 0.5)
    local y = data.y or (w.h * w.tile * 0.5)
    if w:circleBlocked(x, y, 13) then
        x, y = w:randomWalkable(x, y, 0, 300)
    end

    local p = Actors.newPlayer(x, y)
    p.hp = data.hp or p.maxhp
    p.ammo = data.ammo or 40
    p.meds = data.meds or 2
    p.scrap = data.scrap or 0
    p.kills = data.kills or 0
    G.player = p
    G.clock = data.clock or 0

    G.trader = {x = data.tx or (x + 60), y = data.ty or (y - 40)}
    if w:circleBlocked(G.trader.x, G.trader.y, 16) then
        local tx, ty = w:randomWalkable(x, y, 60, 220)
        G.trader.x, G.trader.y = tx, ty
    end

    G.mutants = {}
    for _ = 1, 2 do
        G.mutants[#G.mutants + 1] = Actors.spawnMutant(w, x, y)
    end
    G.crates = Actors.newCrates(w, 22)
    G.tracers = {}
    G.fx = {}
    G.toasts = {}
    G.mode = "play"
    G.spawnT = 3
    G.saveT = 0
    G.deadStats = nil
end

local function continueGame()
    local data = loadSave()
    if data then
        restore(data)
        G.hasSave = true
    else
        startGame()
    end
end

local function goMenu()
    G.mode = "menu"
    G.hasSave = hasSaveFile()
    G.joy.id = nil
    G.joy.dx, G.joy.dy = 0, 0
    G.fireHeld = false
    G.fireId = nil
    G.updateRemote = Update.quick()
end

-- --- меню: действия -------------------------------------------------------

local function startUpdate()
    G.mode = "update"
    G.update = {state = "checking"}
    G.updatePending = true
end

local function menuAction(act)
    if not act then return end
    if act == "new" then
        Sound.play("click")
        startGame()
    elseif act == "continue" then
        Sound.play("click")
        continueGame()
    elseif act == "settings" then
        Sound.play("click")
        G.settingsFrom = "menu"
        G.mode = "settings"
    elseif act == "update" then
        Sound.play("click")
        startUpdate()
    elseif act == "quit" then
        love.event.quit()
    end
end

local function settingsAction(act)
    if not act then return end
    if act == "back" then
        Config.save()
        G.mode = G.settingsFrom or "menu"
        Sound.play("click")
    elseif act == "reset" then
        Config.reset()
        Lang.set(Config.S.lang)
        Sound.play("click")
    elseif act == "vol+" or act == "vol-" then
        Config.adjustVolume(act == "vol+" and 0.1 or -0.1)
        Sound.play("click")
    else
        local code = act:match("^lang:(%a%a)$")
        if code then
            if Config.setLang(code) then Lang.set(code) end
            Sound.play("click")
        else
            local on = Config.toggle(act)
            Sound.play(on and "pickup" or "click", nil, 0.6)
        end
    end
end

local function pauseGame()
    if G.mode ~= "play" then return end
    saveGame()
    G.mode = "pause"
    G.joy.id = nil
    G.joy.dx, G.joy.dy = 0, 0
    G.fireHeld = false
    G.fireId = nil
end

local function pauseAction(act)
    if not act then return end
    if act == "resume" then
        G.mode = "play"
        Sound.play("click")
    elseif act == "settings" then
        G.settingsFrom = "pause"
        G.mode = "settings"
        Sound.play("click")
    elseif act == "menu" then
        saveGame()
        goMenu()
        Sound.play("click")
    elseif act == "quit" then
        saveGame()
        love.event.quit()
    end
end

local function updateAction(act)
    if not act then return end
    if act == "retry" then
        startUpdate()
    elseif act == "page" then
        Update.openPage()
    elseif act == "download" then
        Sound.play("click")
        if Update.install() then
            G.updatePending = false
            G.mode = "menu"
        end
    elseif act == "close" then
        G.updatePending = false
        G.mode = "menu"
        Sound.play("click")
    end
end

local function updateCamera()
    local w, h = love.graphics.getDimensions()
    local S = UI.getScale()
    local viewW, viewH = w / S, h / S
    local mw = G.world.w * G.world.tile
    local mh = G.world.h * G.world.tile

    local cx = G.player.x - viewW / 2
    local cy = G.player.y - viewH / 2

    if mw > viewW then cx = U.clamp(cx, 0, mw - viewW) else cx = (mw - viewW) / 2 end
    if mh > viewH then cy = U.clamp(cy, 0, mh - viewH) else cy = (mh - viewH) / 2 end

    if G.shake > 0 and Config.S.shake then
        cx = cx + (math.random() - 0.5) * G.shake
        cy = cy + (math.random() - 0.5) * G.shake
    end

    G.camX, G.camY = cx, cy
end

function love.load()
    math.randomseed(os.time())
    Config.load()
    Lang.set(Config.S.lang)
    Sound.load()
    Assets.load()
    UI.resize(love.graphics.getDimensions())
    UI.loadFonts()
    G.light = makeLight()

    G.hasSave = hasSaveFile()
    G.mode = "menu"
    G.menuT = 0
    G.updateRemote = Update.quick()
end

function love.update(dt)
    if dt > 0.05 then dt = 0.05 end
    G.shake = math.max(0, G.shake - dt * 30)
    G.menuT = G.menuT + dt

    for i = #G.toasts, 1, -1 do
        local t = G.toasts[i]
        t.t = t.t - dt
        if t.t <= 0 then table.remove(G.toasts, i) end
    end

    -- Проверка обновлений идёт в отдельном кадре, чтобы диалог уже был
    -- на экране: сеть может думать пару секунд.
    if G.updatePending then
        G.updatePending = false
        G.update = Update.check()
        if G.update.state == "newer" then Sound.play("pickup") end
    end

    -- В меню изредка перечитываем update.json: Java-агент мог закончить
    -- проверку уже после запуска игры.
    if G.mode == "menu" then
        G.updatePoll = G.updatePoll + dt
        if G.updatePoll >= 4 then
            G.updatePoll = 0
            local remote = Update.quick()
            if remote ~= G.updateRemote then
                G.updateRemote = remote
                if remote then Sound.play("pickup") end
            end
        end
    end

    if G.mode ~= "play" then return end

    updateCamera()

    local p = G.player
    local S = UI.getScale()
    G.clock = G.clock + dt

    local dx, dy = 0, 0
    if love.keyboard.isDown("a", "left") then dx = dx - 1 end
    if love.keyboard.isDown("d", "right") then dx = dx + 1 end
    if love.keyboard.isDown("w", "up") then dy = dy - 1 end
    if love.keyboard.isDown("s", "down") then dy = dy + 1 end
    if G.joy.id then dx, dy = G.joy.dx, G.joy.dy end

    Actors.updatePlayer(p, dt, G.world, dx, dy)

    if G.mouseAim then
        G.mxs = G.camX + G.mouseSX / S
        G.mys = G.camY + G.mouseSY / S
        p.ang = U.atan2(G.mys - p.y, G.mxs - p.x)
    end

    if G.fireHeld or love.keyboard.isDown("space") then
        local res = Actors.shoot(p, G.world, G.mutants, G.tracers, G.fx)
        if res == "empty" then toast(Lang.t("toast_no_ammo")) end
    end

    -- мутанты
    for i = #G.mutants, 1, -1 do
        local m = G.mutants[i]
        if m.hp <= 0 then
            table.remove(G.mutants, i)
            p.kills = p.kills + 1
            local s = math.random(2, 5)
            p.scrap = p.scrap + s
            if math.random() < 0.30 then
                p.ammo = math.min(99, p.ammo + 2)
            end
            toast(Lang.t("toast_mutant", s))
        else
            local hit = Actors.updateMutant(m, dt, G.world, p)
            if hit then
                p.hp = p.hp - 10
                p.hitFlash = 0.4
                G.shake = 7
                Sound.play("hurt")
                if checkDeath() then return end
            end
        end
    end

    -- спавн
    G.spawnT = G.spawnT - dt
    if G.spawnT <= 0 then
        G.spawnT = 4.0
        if #G.mutants < 12 then
            G.mutants[#G.mutants + 1] = Actors.spawnMutant(G.world, p.x, p.y)
        end
    end

    -- ящики
    for _, c in ipairs(G.crates) do
        if c.taken then
            c.respawn = c.respawn - dt
            if c.respawn <= 0 then c.taken = false end
        elseif U.dist(c.x, c.y, p.x, p.y) < 26 then
            pickCrate(c)
        end
    end

    -- радиация
    G.rad = false
    for _, z in ipairs(G.world.zones) do
        if U.dist(p.x, p.y, z.x, z.y) < z.r then
            G.rad = true
            break
        end
    end
    if G.rad then
        p.hp = p.hp - 1.6 * dt
        if checkDeath() then return end
    end

    -- трассеры
    for i = #G.tracers, 1, -1 do
        local tr = G.tracers[i]
        tr.t = tr.t - dt
        if tr.t <= 0 then table.remove(G.tracers, i) end
    end

    Actors.updateFx(G.fx, dt)

    -- автосохранение
    G.saveT = G.saveT + dt
    if G.saveT >= 15 then
        G.saveT = 0
        saveGame()
    end
end

function love.draw()
    if G.mode == "menu" then
        UI.drawMenu(G, G.menuT)
        return
    end
    if G.mode == "settings" then
        UI.drawSettings(G.menuT)
        return
    end
    if G.mode == "update" then
        UI.drawUpdate(G, G.menuT)
        return
    end

    updateCamera()

    local w, h = love.graphics.getDimensions()
    local S = UI.getScale()
    local viewW, viewH = w / S, h / S
    local camX, camY = G.camX, G.camY

    love.graphics.clear(0.05, 0.055, 0.07)

    love.graphics.push()
    love.graphics.scale(S, S)
    love.graphics.translate(-camX, -camY)

    G.world:draw(camX, camY, camX + viewW, camY + viewH)
    G.world:drawZones(G.clock)

    for _, c in ipairs(G.crates) do Actors.drawCrate(c) end
    if Config.S.effects then Actors.drawFx(G.fx, "under") end
    Actors.drawTrader(G.trader, G.clock)
    for _, m in ipairs(G.mutants) do Actors.drawMutant(m) end
    Actors.drawPlayer(G.player)
    Actors.drawTracers(G.tracers)
    if Config.S.effects then Actors.drawFx(G.fx, "over") end

    love.graphics.pop()

    -- темнота + свет вокруг игрока и костра
    if Config.S.lighting then
        local dark = 0.30 + 0.08 * math.sin(G.clock * 0.06)
        love.graphics.setColor(0.02, 0.03, 0.06, dark)
        love.graphics.rectangle("fill", 0, 0, w, h)

        local px = (G.player.x - camX) * S
        local py = (G.player.y - camY) * S
        local lr = 220 * S
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1.0, 0.92, 0.75, 0.50)
        love.graphics.draw(G.light, px - lr, py - lr, 0, lr * 2 / 256, lr * 2 / 256)

        local fx = (G.trader.x + 26 - camX) * S
        local fy = (G.trader.y + 8 - camY) * S
        local fr = (70 + 8 * math.sin(G.clock * 6)) * S
        love.graphics.setColor(1.0, 0.62, 0.25, 0.55)
        love.graphics.draw(G.light, fx - fr, fy - fr, 0, fr * 2 / 256, fr * 2 / 256)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(1, 1, 1)
    end

    UI.drawVignette(G)
    UI.drawHUD(G)
    UI.drawMap(G)
    UI.drawToasts(G)
    UI.drawControls(G)

    if G.mode == "shop" then UI.drawShop(G) end
    if G.mode == "pause" then UI.drawPause(G) end
    if G.mode == "dead" then UI.drawDeath(G) end
end

-- --- ввод -----------------------------------------------------------------

function love.touchpressed(id, x, y)
    if G.mode == "menu" then
        menuAction(UI.menuPress(x, y, G.hasSave))
        return
    end
    if G.mode == "settings" then
        settingsAction(UI.settingsPress(x, y))
        return
    end
    if G.mode == "update" then
        updateAction(UI.updatePress(x, y, G))
        return
    end
    if G.mode == "pause" then
        pauseAction(UI.pausePress(x, y))
        return
    end
    if G.mode == "dead" then
        local act = UI.deathPress(x, y)
        if act == "restart" then
            Sound.play("click")
            startGame()
        elseif act == "menu" then
            goMenu()
        end
        return
    end
    if G.mode == "shop" then
        shopPress(x, y)
        return
    end

    local w = love.graphics.getWidth()
    G.mouseAim = false

    local L = UI.getLayout()
    if UI.inCircle(x, y, L.pause) then
        pauseGame()
        return
    end

    if x < w * 0.45 then
        if not G.joy.id then G.joy.id = id end
    else
        if UI.inCircle(x, y, L.fire) then
            G.fireHeld = true
            G.fireId = id
        elseif UI.inCircle(x, y, L.med) then
            healAction()
        elseif UI.inCircle(x, y, L.use) then
            useAction()
        end
    end
end

function love.touchmoved(id, x, y)
    if G.joy.id ~= id then return end
    local L = UI.getLayout()
    local dx, dy = x - L.joy.x, y - L.joy.y
    local len = math.sqrt(dx * dx + dy * dy)
    if len > L.joy.r then
        dx, dy = dx / len * L.joy.r, dy / len * L.joy.r
        len = L.joy.r
    end
    if len > 0.001 then
        G.joy.dx, G.joy.dy = dx / L.joy.r, dy / L.joy.r
    else
        G.joy.dx, G.joy.dy = 0, 0
    end
end

function love.touchreleased(id, x, y)
    if G.joy.id == id then
        G.joy.id = nil
        G.joy.dx, G.joy.dy = 0, 0
    end
    if G.fireId == id then
        G.fireHeld = false
        G.fireId = nil
    end
end

function love.mousepressed(x, y, button)
    if IS_ANDROID then return end
    if G.mode == "menu" then
        menuAction(UI.menuPress(x, y, G.hasSave))
        return
    end
    if G.mode == "settings" then
        settingsAction(UI.settingsPress(x, y))
        return
    end
    if G.mode == "update" then
        updateAction(UI.updatePress(x, y, G))
        return
    end
    if G.mode == "pause" then
        pauseAction(UI.pausePress(x, y))
        return
    end
    if G.mode == "dead" then
        local act = UI.deathPress(x, y)
        if act == "restart" then
            Sound.play("click")
            startGame()
        elseif act == "menu" then
            goMenu()
        end
        return
    end
    if G.mode == "shop" then
        shopPress(x, y)
        return
    end
    if button == 1 then
        local L = UI.getLayout()
        if UI.inCircle(x, y, L.pause) then
            pauseGame()
            return
        end
        G.fireHeld = true
        G.mouseAim = true
        G.mouseSX, G.mouseSY = x, y
    end
end

function love.mousereleased(x, y, button)
    if IS_ANDROID then return end
    if button == 1 then G.fireHeld = false end
end

function love.mousemoved(x, y)
    if IS_ANDROID then return end
    G.mouseAim = true
    G.mouseSX, G.mouseSY = x, y
end

function love.keypressed(key)
    if key == "escape" or key == "back" then
        if G.mode == "menu" then
            love.event.quit()
        elseif G.mode == "settings" then
            settingsAction("back")
        elseif G.mode == "update" then
            updateAction("close")
        elseif G.mode == "pause" then
            pauseAction("resume")
        elseif G.mode == "play" or G.mode == "shop" then
            pauseGame()
        elseif G.mode == "dead" then
            goMenu()
        end
        return
    end

    if G.mode == "menu" then
        if key == "return" or key == "space" then
            startGame()
        elseif key == "c" and G.hasSave then
            continueGame()
        elseif key == "s" then
            G.settingsFrom = "menu"
            G.mode = "settings"
        elseif key == "u" then
            startUpdate()
        end
        return
    end
    if G.mode == "settings" then
        if key == "r" then settingsAction("reset") end
        return
    end
    if G.mode == "update" then
        if key == "return" then updateAction("retry") end
        return
    end
    if G.mode == "pause" then
        if key == "return" then pauseAction("resume") end
        return
    end
    if G.mode == "dead" then
        if key == "return" or key == "space" then
            startGame()
        end
        return
    end
    if key == "h" then
        if G.mode == "play" then healAction() end
    elseif key == "e" then
        if G.mode == "play" then useAction() end
    elseif key == "1" then
        if G.mode == "shop" then shopBuy("ammo") end
    elseif key == "2" then
        if G.mode == "shop" then shopBuy("med") end
    elseif key == "3" then
        if G.mode == "shop" then shopBuy("close") end
    end
end

function love.resize(w, h)
    UI.resize(w, h)
    UI.loadFonts()
end

function love.focus(focused)
    if not focused then saveGame() end
end

function love.quit()
    saveGame()
end

-- Отладочный доступ к состоянию (например, из консоли на ПК).
_G.MERZKIY_BULLET = G
