-- update.lua — проверка обновлений.
-- LÖVE-андроид тащит LuaSocket, но без TLS, поэтому встроенная проверка
-- работает только по http://. Для https остаётся кнопка «открыть страницу»
-- (браузер телефона откроет её сам). Любая ошибка возвращается состоянием,
-- а не падением. Тексты здесь не хранятся: их подставляет ui.lua через
-- lang.lua, чтобы диалог был на выбранном языке.
local Config = require("config")

local Update = {}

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

-- Разбор файла: "version=1.2\nbuild=43" или просто "1.2".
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
--   state = "checking" | "newer" | "latest" | "offline" | "https" | "page"
--           | "error"
--   remote, note — данные сервера;
--   reason/status — причина ошибки для перевода в ui.lua.
function Update.check()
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

function Update.openPage()
    local url = Config.UPDATE_PAGE
    if type(url) ~= "string" or url == "" then return false end
    local ok = pcall(function() love.system.openURL(url) end)
    return ok
end

return Update
