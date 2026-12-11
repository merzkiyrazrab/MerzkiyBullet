-- update.lua — проверка обновлений и запуск установки.
-- Разработчик: merzkiyrazrab.
--
-- На Android версию узнаёт Java-агент внутри APK (у LÖVE нет TLS):
-- он кладёт рядом с сейвом update.json, а игра просто читает файл через
-- love.filesystem. На ПК остаётся старый путь через LuaSocket/http.
-- Любая ошибка возвращается состоянием, а не падением. Тексты здесь не
-- хранятся: их подставляет ui.lua через lang.lua, чтобы диалог был на
-- выбранном языке.
local Config = require("config")

local Update = {}

local AGENT_FILE = "update.json"
local SCHEME_URL = "merzbullet://update"

local function isAndroid()
    local ok, osname = pcall(function() return love.system.getOS() end)
    return ok and osname == "Android"
end

local function splitVersion(v)
    local t = {}
    for n in tostring(v):gmatch("%d+") do t[#t + 1] = tonumber(n) end
    return t
end

-- a > b -> 1, a == b -> 0, a < b -> -1
function Update.compare(a, b)
    local x, y = splitVersion(a), splitVersion(b)
    for i = 1, math.max(#x, #y) do
        local p, q = x[i] or 0, y[i] or 0
        if p > q then return 1 end
        if p < q then return -1 end
    end
    return 0
end

-- Разбор текстового манифеста: "version=1.2\nbuild=43" или просто "1.2".
function Update.parse(text)
    if type(text) ~= "string" or text == "" then return nil end
    local info = {}
    for k, v in text:gmatch("([%w_]+)%s*=%s*([^\r\n]+)") do
        info[k:lower()] = v:gsub("^%s+", ""):gsub("%s+$", "")
    end
    if not info.version then
        local t = text:match("(%d+%.%d+[%d%.]*)")
        if t then info.version = t end
    end
    return info.version and info or nil
end

-- Разбор update.json от Java-агента. Файл плоский: строки и числа.
local function parseAgent(text)
    if type(text) ~= "string" or text == "" then return nil end
    local function str(key)
        local v = text:match('"' .. key .. '"%s*:%s*"([^"]*)"')
        if v then return v end
        return nil
    end
    local function num(key)
        local v = text:match('"' .. key .. '"%s*:%s*(%d+)')
        return v and tonumber(v) or nil
    end
    local a = {
        version = str("version"),
        apk = str("apk") or "",
        page = str("page") or "",
        notes = str("notes") or "",
        installed = str("installed") or "",
        checked = num("checked") or 0,
        ok = (num("ok") or 0) ~= 0,
        ready = (num("ready") or 0) ~= 0,
    }
    if a.version == "" then a.version = nil end
    if not a.version and not a.checked then return nil end
    return a
end

-- Данные агента или nil (файла нет / не читается).
function Update.agent()
    local ok, data = pcall(love.filesystem.read, AGENT_FILE)
    if not ok or type(data) ~= "string" or data == "" then return nil end
    return parseAgent(data)
end

-- Быстрая проверка без сети: есть ли в файле агента версия новее.
-- Возвращает version, agent.
function Update.quick()
    local a = Update.agent()
    if a and a.version and Update.compare(a.version, Config.VERSION) > 0 then
        return a.version, a
    end
    return nil
end

function Update.page()
    local a = Update.agent()
    if a and a.page ~= "" then return a.page end
    return Config.UPDATE_PAGE
end

-- Запасной путь для ПК: http через LuaSocket.
-- Возвращает тело ответа или nil + причину:
--   "socket" — нет socket.http/ltn12, "connect" — нет связи,
--   число — HTTP-код ответа.
local function httpGet(url)
    local ok, socket = pcall(require, "socket.http")
    if not ok or not socket then return nil, "socket" end
    local ok2, ltn12 = pcall(require, "ltn12")
    if not ok2 or not ltn12 then return nil, "socket" end

    local chunks = {}
    local ok3, res = pcall(function()
        return socket.http.request({
            url = url,
            sink = ltn12.sink.table(chunks),
            headers = {
                ["User-Agent"] = "MerzkiyBullet/" .. Config.VERSION,
                ["Accept"] = "text/plain",
            },
            create = function()
                local t = socket.tcp()
                t:settimeout(3)
                return t
            end,
        })
    end)
    if not ok3 then return nil, "connect" end
    if type(res) ~= "number" or res ~= 200 then return nil, res end
    return table.concat(chunks)
end

-- Возвращает таблицу:
--   state = "checking" | "newer" | "latest" | "agent" | "page" | "https"
--           | "offline" | "error"
--   remote, note, apk, page, ready — данные сервера/агента;
--   reason/status — причина ошибки для перевода в ui.lua.
function Update.check()
    local a = Update.agent()
    if a then
        if not a.version then
            -- агент отчитался, но сети не было
            if not a.ok then return {state = "error", reason = "connect"} end
            return {state = "agent"}
        end
        local msg = {
            state = "latest",
            remote = a.version,
            note = a.notes,
            apk = a.apk,
            page = a.page,
            ready = a.ready,
        }
        if Update.compare(a.version, Config.VERSION) > 0 then
            msg.state = "newer"
        end
        return msg
    end

    -- На Android файла ещё нет: агент проверяет в фоне (обычно пара секунд).
    if isAndroid() then
        return {state = "agent"}
    end

    local url = Config.UPDATE_URL
    if type(url) ~= "string" or url == "" then
        if type(Config.UPDATE_PAGE) == "string" and Config.UPDATE_PAGE ~= "" then
            return {state = "page"}
        end
        return {state = "offline"}
    end
    if url:lower():match("^https://") then
        return {state = "https"}
    end

    local body, err = httpGet(url)
    if not body then
        if type(err) == "number" then
            return {state = "error", status = err}
        end
        return {state = "error", reason = err}
    end

    local info = Update.parse(body)
    if not info then
        return {state = "error", reason = "parse"}
    end

    local msg = {state = "latest", remote = info.version, note = info.note}
    if Update.compare(info.version, Config.VERSION) > 0 then
        msg.state = "newer"
    end
    return msg
end

-- Открыть страницу загрузки (или прямую ссылку на APK).
function Update.openPage(url)
    url = url or Update.page()
    if type(url) ~= "string" or url == "" then return false end
    local ok, res = pcall(love.system.openURL, url)
    return ok and res ~= false
end

-- Нажатие «СКАЧАТЬ»:
--   Android — свой экран установки (merzbullet://update): если агент уже
--   скачал APK, откроется системный установщик, иначе браузер;
--   ПК/запасной вариант — прямая ссылка на APK или страница релизов.
function Update.install()
    local a = Update.agent()
    local apk = (a and a.apk ~= "" and a.apk) or Config.UPDATE_APK
    local page = (a and a.page ~= "" and a.page) or Config.UPDATE_PAGE

    if isAndroid() then
        local ok, res = pcall(love.system.openURL, SCHEME_URL)
        if ok and res then return true end
    end
    if type(apk) == "string" and apk ~= "" then
        return Update.openPage(apk)
    end
    return Update.openPage(page)
end

return Update
