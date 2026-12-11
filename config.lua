-- config.lua — настройки игры и данные о версии.
-- Настройки хранятся отдельно от сейва (settings.lua), поэтому смена
-- графики/звука не сбрасывает прогресс.
local Config = {}

Config.VERSION = "1.1"
Config.BUILD = 42

-- Откуда узнавать про обновления.
-- UPDATE_URL — прямой текстовый файл (только http: в LÖVE нет TLS):
--   version=1.2
--   build=43
--   note=что нового
-- Пустая строка — проверка недоступна, останется кнопка «открыть страницу».
Config.UPDATE_URL = ""
-- Страница загрузки, открывается в браузере телефона.
Config.UPDATE_PAGE = "https://github.com/merzkiyrazrab/MerzkiyBullet/releases/latest"

Config.defaults = {
    sound    = true,   -- звук вкл/выкл
    volume   = 0.7,    -- громкость 0..1
    graphics = true,   -- HIGH: текстуры земли; LOW: плоские цвета
    effects  = true,   -- вспышки, трассеры, кровь, взрывы
    lighting = true,   -- темнота и свет вокруг игрока
    shake    = true,   -- тряска камеры
}

-- Порядок важен: так настройки пишутся в файл и рисуются в меню.
Config.ORDER = {"sound", "volume", "graphics", "effects", "lighting", "shake"}

local function clamp01(v)
    v = tonumber(v) or 0
    if v < 0 then return 0 end
    if v > 1 then return 1 end
    return v
end

local function fresh()
    local s = {}
    for k, v in pairs(Config.defaults) do s[k] = v end
    return s
end

local function sanitize(data)
    local s = fresh()
    if type(data) == "table" then
        for k, v in pairs(Config.defaults) do
            if type(data[k]) == type(v) then s[k] = data[k] end
        end
    end
    s.volume = clamp01(s.volume)
    return s
end

-- Текущие настройки. Доступны сразу (по умолчанию), load() их уточняет.
Config.S = fresh()

function Config.load()
    local chunk = love.filesystem.load("settings.lua")
    if chunk then
        local ok, data = pcall(chunk)
        if ok then Config.S = sanitize(data) end
    end
    return Config.S
end

function Config.save()
    local out = {"-- настройки Merzkiy Bullet (файл создаётся игрой)", "return {"}
    for _, k in ipairs(Config.ORDER) do
        local v = Config.S[k]
        if type(v) == "boolean" then
            out[#out + 1] = string.format("  %s = %s,", k, tostring(v))
        else
            out[#out + 1] = string.format("  %s = %.2f,", k, clamp01(v))
        end
    end
    out[#out + 1] = "}"
    return (pcall(love.filesystem.write, "settings.lua", table.concat(out, "\n")))
end

function Config.toggle(key)
    if type(Config.S[key]) ~= "boolean" then return false end
    Config.S[key] = not Config.S[key]
    Config.save()
    return Config.S[key]
end

-- Громкость: шаг 10%, без выхода за пределы.
function Config.adjustVolume(delta)
    Config.S.volume = clamp01(Config.S.volume + delta)
    Config.save()
    return Config.S.volume
end

function Config.reset()
    Config.S = fresh()
    Config.save()
    return Config.S
end

return Config
