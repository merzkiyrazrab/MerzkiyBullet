-- config.lua — настройки игры и данные о версии.
-- Разработчик: merzkiyrazrab.
-- Настройки хранятся отдельно от сейва (settings.lua), поэтому смена
-- графики/звука/языка не сбрасывает прогресс.
local Lang = require("lang")

local Config = {}

Config.VERSION = "1.3"
Config.BUILD = 44
Config.AUTHOR = "merzkiyrazrab"

-- Проверка обновлений.
-- На Android версию узнаёт встроенный Java-агент (см. love-game-template/updater):
-- он в фоне читает version.json по https и кладёт рядом с сейвом файл
-- update.json: { "version", "apk", "page", "notes", "ready" }.
-- Игра просто читает этот файл — сеть ей не нужна.
--
-- UPDATE_URL — запасной путь для ПК (прямой текстовый файл, только http:
-- в LÖVE нет TLS). Пустая строка — на ПК остаётся кнопка «открыть страницу».
Config.UPDATE_URL = ""
-- Страница загрузки, открывается в браузере телефона.
Config.UPDATE_PAGE = "https://github.com/merzkiyrazrab/MerzkiyBullet/releases/latest"
-- Прямая ссылка на APK (если агент ещё не скачал файл).
Config.UPDATE_APK = ""

Config.defaults = {
    sound    = true,   -- звук вкл/выкл
    volume   = 0.7,    -- громкость 0..1
    graphics = true,   -- HIGH: текстуры земли; LOW: плоские цвета
    effects  = true,   -- вспышки, трассеры, кровь, взрывы
    lighting = true,   -- темнота и свет вокруг игрока
    shake    = true,   -- тряска камеры
    lang     = "en",   -- язык интерфейса: en / ru / de
}

-- Порядок важен: так настройки пишутся в файл и рисуются в меню.
Config.ORDER = {"sound", "volume", "graphics", "effects", "lighting", "shake", "lang"}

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
            if k ~= "lang" and type(data[k]) == type(v) then s[k] = data[k] end
        end
        if Lang.isCode(data.lang) then
            s.lang = data.lang
        else
            -- старый settings.lua без языка — берём язык телефона
            s.lang = Lang.detect()
        end
    else
        s.lang = Lang.detect()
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
    else
        Config.S = sanitize(nil)
    end
    return Config.S
end

function Config.save()
    local out = {"-- настройки Merzkiy Bullet (файл создаётся игрой)", "return {"}
    for _, k in ipairs(Config.ORDER) do
        local v = Config.S[k]
        if type(v) == "boolean" then
            out[#out + 1] = string.format("  %s = %s,", k, tostring(v))
        elseif type(v) == "string" then
            out[#out + 1] = string.format("  %s = %q,", k, v)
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

function Config.setLang(code)
    if not Lang.isCode(code) then return false end
    Config.S.lang = code
    Config.save()
    return true
end

function Config.cycleLang(delta)
    local i = 1
    for k, c in ipairs(Lang.LIST) do
        if c == Config.S.lang then i = k end
    end
    i = (i - 1 + (delta or 1)) % #Lang.LIST + 1
    Config.S.lang = Lang.LIST[i]
    Config.save()
    return Config.S.lang
end

function Config.reset()
    -- язык не сбрасываем: это выбор игрока, а не игровая настройка
    local lang = Config.S.lang
    Config.S = fresh()
    Config.S.lang = lang
    Config.save()
    return Config.S
end

return Config
