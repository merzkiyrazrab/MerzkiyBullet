-- sound.lua — процедурные звуки без файлов.
-- Сэмплы генерируются при старте (LÖVE умеет SoundData из кода), поэтому
-- APK не тяжелеет, а звук работает даже если ассеты потерялись.
-- Всё обёрнуто в pcall: без love.sound/love.audio игра просто молчит.
local Config = require("config")

local Sound = {}

local RATE = 22050
local cache = {}
local ready = false

-- Собрать звук из функции сэмпла: fn(t, k, st) -> -1..1.
local function build(dur, fn, vol)
    local n = math.max(1, math.floor(RATE * dur))
    local data = love.sound.newSoundData(n, RATE, 16, 1)
    local st = {}
    for i = 0, n - 1 do
        local v = fn(i / RATE, i / n, st)
        if v > 1 then v = 1 elseif v < -1 then v = -1 end
        data:setSample(i, v)
    end
    return {data = data, vol = vol or 1}
end

local builders = {}

-- Выстрел: шум + низкий «толчок».
builders.shot = function()
    return build(0.20, function(t, k, st)
        st.lp = (st.lp or 0) * 0.55 + (math.random() * 2 - 1) * 0.45
        local body = math.sin(2 * math.pi * (160 - 100 * k) * t) * math.exp(-k * 10)
        return (st.lp * 0.9 + body * 0.55) * math.exp(-k * 7)
    end, 0.85)
end

-- Пустой магазин: сухой щелчок.
builders.empty = function()
    return build(0.07, function(t, k)
        local sq = math.sin(2 * math.pi * 820 * t) >= 0 and 1 or -1
        return sq * math.exp(-k * 22) * 0.35
    end, 0.7)
end

-- Попадание по мутанту.
builders.hit = function()
    return build(0.12, function(t, k, st)
        st.lp = (st.lp or 0) * 0.72 + (math.random() * 2 - 1) * 0.28
        return st.lp * math.exp(-k * 9)
    end, 0.8)
end

-- Мутант сдох: влажный низкий звук.
builders.squelch = function()
    return build(0.38, function(t, k, st)
        st.lp = (st.lp or 0) * 0.82 + (math.random() * 2 - 1) * 0.18
        local g = math.sin(2 * math.pi * (130 - 90 * k) * t)
        return (g * 0.6 + st.lp * 0.8) * math.exp(-k * 4)
    end, 0.75)
end

-- Подбор лута: две ноты вверх.
builders.pickup = function()
    return build(0.16, function(t, k)
        local f = k < 0.45 and 720 or 1080
        local env = math.exp(-((k % 0.45) / 0.45) * 4)
        return math.sin(2 * math.pi * f * t) * env * 0.4
    end, 0.6)
end

-- Аптечка: мягкий подъём.
builders.heal = function()
    return build(0.32, function(t, k)
        local f = 420 + 520 * k
        return math.sin(2 * math.pi * f * t) * math.sin(math.pi * k) * 0.35
    end, 0.6)
end

-- Игрок получил удар.
builders.hurt = function()
    return build(0.24, function(t, k)
        local f = 300 - 180 * k
        return math.sin(2 * math.pi * f * t) * math.exp(-k * 4) * 0.55
    end, 0.8)
end

-- Смерть: длинный спуск.
builders.death = function()
    return build(0.85, function(t, k, st)
        st.lp = (st.lp or 0) * 0.9 + (math.random() * 2 - 1) * 0.1
        local f = 210 - 160 * k
        return (math.sin(2 * math.pi * f * t) * 0.6 + st.lp * 0.5)
            * math.exp(-k * 2.4)
    end, 0.8)
end

-- Взрыв / убийство.
builders.boom = function()
    return build(0.5, function(t, k, st)
        st.lp = (st.lp or 0) * 0.7 + (math.random() * 2 - 1) * 0.3
        local thump = math.sin(2 * math.pi * (90 - 60 * k) * t)
        return (st.lp * 1.1 + thump * 0.5) * math.exp(-k * 5)
    end, 0.9)
end

-- Покупка.
builders.buy = function()
    return build(0.18, function(t, k)
        local f = k < 0.5 and 980 or 1320
        return math.sin(2 * math.pi * f * t) * math.exp(-k * 6) * 0.35
    end, 0.6)
end

-- Щелчок интерфейса.
builders.click = function()
    return build(0.05, function(t, k)
        return math.sin(2 * math.pi * 1250 * t) * math.exp(-k * 28) * 0.3
    end, 0.55)
end

function Sound.load()
    if ready then return true end
    for name, fn in pairs(builders) do
        local ok, s = pcall(fn)
        if ok and s then
            local ok2, src = pcall(love.audio.newSource, s.data, "static")
            if ok2 and src then
                cache[name] = {src = src, vol = s.vol}
            end
        end
    end
    ready = true
    return true
end

-- Проиграть звук. pitch необязателен: лёгкий разброс убирает «пулемёт».
function Sound.play(name, pitch, volScale)
    if not Config.S.sound then return false end
    local e = cache[name]
    if not e then return false end
    local v = (volScale or 1) * e.vol * Config.S.volume
    if v <= 0.001 then return false end
    local ok = pcall(function()
        local s = e.src:clone()
        s:setVolume(math.min(1, v))
        s:setPitch(pitch or (0.94 + math.random() * 0.12))
        s:play()
    end)
    return ok
end

function Sound.isReady() return ready end

return Sound
