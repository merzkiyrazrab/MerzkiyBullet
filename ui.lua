-- ui.lua — HUD, тач-кнопки, меню, магазин, экран смерти (горизонталь)
local U = require("util")
local Assets = require("assets")
local Config = require("config")

local UI = {}
local S = 1
local W, H = 960, 540
local L = {}
local F = {}

-- Базовая сетка — 960x540 (ландшафт).
function UI.resize(w, h)
    W, H = w, h
    S = math.min(w / 960, h / 540)
    L.joy  = {x = 118 * S,       y = h - 124 * S, r = 64 * S}
    L.fire = {x = w - 112 * S,   y = h - 120 * S, r = 58 * S}
    L.med  = {x = w - 112 * S,   y = h - 228 * S, r = 34 * S}
    L.use  = {x = w - 218 * S,   y = h - 172 * S, r = 34 * S}
    L.map  = {x = w - 162 * S,   y = 14 * S,      size = 134 * S}
    L.pause = {x = w / 2,        y = 30 * S,      r = 19 * S}
end

function UI.getScale() return S end
function UI.getLayout() return L end
function UI.width() return W end
function UI.height() return H end

function UI.loadFonts()
    F.small  = love.graphics.newFont(math.max(10, math.floor(13 * S)))
    F.normal = love.graphics.newFont(math.max(12, math.floor(17 * S)))
    F.big    = love.graphics.newFont(math.max(15, math.floor(26 * S)))
    F.title  = love.graphics.newFont(math.max(26, math.floor(62 * S)))
    F.sub    = love.graphics.newFont(math.max(12, math.floor(16 * S)))
end

function UI.inCircle(x, y, b)
    if not b then return false end
    local dx, dy = x - b.x, y - b.y
    return dx * dx + dy * dy <= b.r * b.r
end

local function inRect(x, y, b)
    return x >= b.x and x <= b.x + b.w and y >= b.y and y <= b.y + b.h
end

local function textCentered(text, x, y, w, font, color)
    love.graphics.setFont(font)
    love.graphics.setColor(color[1], color[2], color[3], color[4] or 1)
    love.graphics.printf(text, x, y, w, "center")
end

-- --- меню -----------------------------------------------------------------
local MENU_BTN = {w = 296, h = 46, gap = 10}

function UI.menuLayout(hasSave)
    local bw, bh, gap = MENU_BTN.w * S, MENU_BTN.h * S, MENU_BTN.gap * S
    local x = W - bw - 44 * S
    local items = {
        {act = "new",      label = "NEW GAME"},
    }
    if hasSave then
        items[#items + 1] = {act = "continue", label = "CONTINUE"}
    end
    items[#items + 1] = {act = "settings", label = "SETTINGS"}
    items[#items + 1] = {act = "update",   label = "CHECK UPDATES"}
    items[#items + 1] = {act = "quit",     label = "EXIT"}

    local total = #items * bh + (#items - 1) * gap
    local y = (H - total) / 2 + 6 * S
    local btns = {}
    for i, it in ipairs(items) do
        btns[i] = {
            x = x, y = y + (i - 1) * (bh + gap),
            w = bw, h = bh, act = it.act, label = it.label,
        }
    end
    return btns
end

function UI.menuPress(x, y, hasSave)
    for _, b in ipairs(UI.menuLayout(hasSave)) do
        if inRect(x, y, b) then return b.act end
    end
    return nil
end

local function drawButton(b, accent, font)
    love.graphics.setColor(0.05, 0.055, 0.07, 0.86)
    love.graphics.rectangle("fill", b.x, b.y, b.w, b.h, 8 * S, 8 * S)
    local a = accent or {0.85, 0.62, 0.26}
    love.graphics.setColor(a[1], a[2], a[3], 0.55)
    love.graphics.setLineWidth(math.max(1, 2 * S))
    love.graphics.rectangle("line", b.x, b.y, b.w, b.h, 8 * S, 8 * S)
    love.graphics.setColor(1, 1, 1, 0.06)
    love.graphics.rectangle("fill", b.x, b.y, b.w, b.h * 0.45, 8 * S, 8 * S)

    -- акцентная полоска слева
    love.graphics.setColor(a[1], a[2], a[3], 0.85)
    love.graphics.rectangle("fill", b.x, b.y + 8 * S, 3 * S, b.h - 16 * S, 2 * S, 2 * S)

    local f = font or F.big
    love.graphics.setFont(f)
    love.graphics.setColor(0.94, 0.92, 0.86, 0.96)
    love.graphics.printf(b.label, b.x, b.y + b.h / 2 - f:getHeight() / 2, b.w, "center")
end

function UI.drawMenu(g, t)
    local bg = Assets.menu
    if bg then
        local iw, ih = bg:getWidth(), bg:getHeight()
        local sc = math.max(W / iw, H / ih)
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(bg, (W - iw * sc) / 2, (H - ih * sc) / 2, 0, sc, sc)
    else
        love.graphics.clear(0.04, 0.045, 0.06)
    end

    love.graphics.setColor(0.02, 0.025, 0.04, 0.42)
    love.graphics.rectangle("fill", 0, 0, W, H)

    -- пепел
    for i = 1, 46 do
        local sp = 8 + (i % 5) * 5
        local x = (i * 173 + t * sp) % (W + 40) - 20
        local y = (i * 97 + t * sp * 0.55) % (H + 20) - 10
        love.graphics.setColor(0.85, 0.80, 0.70, 0.05 + 0.05 * (i % 3))
        love.graphics.circle("fill", x, y, (1 + i % 2) * S)
    end

    local lx = 46 * S
    local lw = W * 0.46
    love.graphics.setFont(F.title)
    love.graphics.setColor(0.86, 0.84, 0.78)
    love.graphics.printf("MERZKIY", lx, H * 0.20, lw, "left")
    love.graphics.setColor(0.78, 0.34, 0.22)
    love.graphics.printf("BULLET", lx, H * 0.20 + F.title:getHeight() * 0.92, lw, "left")

    love.graphics.setFont(F.sub)
    love.graphics.setColor(0.66, 0.63, 0.57, 0.95)
    love.graphics.printf("post-apocalyptic city  •  survival",
        lx + 2 * S, H * 0.20 + F.title:getHeight() * 1.95, lw, "left")

    -- тонкая линия-акцент под названием
    love.graphics.setColor(0.78, 0.40, 0.24, 0.55)
    love.graphics.rectangle("fill", lx + 2 * S, H * 0.20 + F.title:getHeight() * 2.35,
        120 * S, 2 * S)

    for _, b in ipairs(UI.menuLayout(g.hasSave)) do
        drawButton(b)
    end

    love.graphics.setFont(F.small)
    love.graphics.setColor(0.55, 0.55, 0.52, 0.8)
    love.graphics.printf("v" .. Config.VERSION .. "  •  build " .. Config.BUILD
        .. "  •  LÖVE 11.5", 18 * S, H - 30 * S, W * 0.5, "left")
    love.graphics.printf("auto-aim  •  loot  •  mutants",
        18 * S, H - 30 * S, W - 36 * S, "right")
end

-- --- настройки ------------------------------------------------------------
local function volButtons(row)
    local bh = row.h - 8 * S
    local plus = {x = row.x + row.w - bh - 6 * S, y = row.y + 4 * S,
        w = bh, h = bh, act = "vol+"}
    local minus = {x = plus.x - bh - 8 * S, y = plus.y, w = bh, h = bh, act = "vol-"}
    return minus, plus
end

function UI.settingsLayout()
    local pw = math.min(640 * S, W * 0.94)
    local ph = math.min(452 * S, H * 0.96)
    local px, py = (W - pw) / 2, (H - ph) / 2
    local rw = pw - 48 * S
    local rx = px + 24 * S
    local rh, gap = 36 * S, 9 * S
    local ry = py + 84 * S

    local rows = {}
    for i, key in ipairs(Config.ORDER) do
        rows[i] = {x = rx, y = ry + (i - 1) * (rh + gap),
            w = rw, h = rh, key = key}
    end
    for _, r in ipairs(rows) do
        r.minus, r.plus = volButtons(r)
    end

    local bw = (rw - 14 * S) / 2
    local by = py + ph - 54 * S
    local buttons = {
        {x = rx, y = by, w = bw, h = 40 * S, act = "reset", label = "RESET"},
        {x = rx + bw + 14 * S, y = by, w = bw, h = 40 * S, act = "back", label = "BACK"},
    }
    return {x = px, y = py, w = pw, h = ph, rows = rows, buttons = buttons}
end

function UI.settingsPress(x, y)
    local lay = UI.settingsLayout()
    for _, r in ipairs(lay.rows) do
        if r.key == "volume" then
            if inRect(x, y, r.minus) then return "vol-" end
            if inRect(x, y, r.plus) then return "vol+" end
        elseif inRect(x, y, r) then
            return r.key
        end
    end
    for _, b in ipairs(lay.buttons) do
        if inRect(x, y, b) then return b.act end
    end
    return nil
end

local function drawToggle(x, y, on)
    local w, h = 52 * S, 24 * S
    local r = h / 2
    if on then
        love.graphics.setColor(0.30, 0.62, 0.34, 0.95)
    else
        love.graphics.setColor(0.22, 0.22, 0.24, 0.95)
    end
    love.graphics.rectangle("fill", x, y, w, h, r, r)
    love.graphics.setColor(1, 1, 1, on and 0.9 or 0.5)
    love.graphics.circle("fill", on and x + w - r or x + r, y + r, r - 2 * S)
end

function UI.drawSettings(t)
    love.graphics.setColor(0.03, 0.035, 0.05, 0.93)
    love.graphics.rectangle("fill", 0, 0, W, H)

    local lay = UI.settingsLayout()
    love.graphics.setColor(0.06, 0.07, 0.09, 0.98)
    love.graphics.rectangle("fill", lay.x, lay.y, lay.w, lay.h, 12 * S, 12 * S)
    love.graphics.setColor(0.85, 0.70, 0.35, 0.55)
    love.graphics.setLineWidth(math.max(1, 2 * S))
    love.graphics.rectangle("line", lay.x, lay.y, lay.w, lay.h, 12 * S, 12 * S)

    love.graphics.setFont(F.big)
    love.graphics.setColor(0.94, 0.84, 0.52)
    love.graphics.printf("SETTINGS", lay.x, lay.y + 16 * S, lay.w, "center")
    love.graphics.setFont(F.small)
    love.graphics.setColor(0.60, 0.58, 0.54, 0.9)
    love.graphics.printf("settings are saved automatically",
        lay.x, lay.y + 50 * S, lay.w, "center")

    local labels = {
        sound = "SOUND", volume = "VOLUME", graphics = "GRAPHICS",
        effects = "EFFECTS", lighting = "LIGHTING", shake = "SCREEN SHAKE",
    }

    for _, r in ipairs(lay.rows) do
        love.graphics.setColor(1, 1, 1, 0.05)
        love.graphics.rectangle("fill", r.x, r.y, r.w, r.h, 6 * S, 6 * S)
        love.graphics.setColor(1, 1, 1, 0.08)
        love.graphics.setLineWidth(1)
        love.graphics.rectangle("line", r.x, r.y, r.w, r.h, 6 * S, 6 * S)

        love.graphics.setFont(F.normal)
        love.graphics.setColor(0.90, 0.89, 0.85, 0.95)
        love.graphics.print(labels[r.key] or r.key,
            r.x + 14 * S, r.y + r.h / 2 - F.normal:getHeight() / 2)

        if r.key == "volume" then
            local v = Config.S.volume
            love.graphics.setFont(F.normal)
            love.graphics.setColor(0.85, 0.80, 0.55)
            love.graphics.printf(string.format("%d%%", math.floor(v * 100 + 0.5)),
                r.minus.x - 96 * S, r.y + r.h / 2 - F.normal:getHeight() / 2,
                88 * S, "right")
            for _, b in ipairs({r.minus, r.plus}) do
                love.graphics.setColor(1, 1, 1, 0.10)
                love.graphics.rectangle("fill", b.x, b.y, b.w, b.h, 5 * S, 5 * S)
                love.graphics.setColor(0.85, 0.80, 0.55, 0.8)
                love.graphics.rectangle("line", b.x, b.y, b.w, b.h, 5 * S, 5 * S)
                love.graphics.setFont(F.normal)
                love.graphics.setColor(0.95, 0.92, 0.84)
                love.graphics.printf(b.act == "vol+" and "+" or "-",
                    b.x, b.y + b.h / 2 - F.normal:getHeight() / 2, b.w, "center")
            end
            -- полоска заполнения
            local barW = r.w - 340 * S
            if barW > 40 * S then
                local bx = r.x + 120 * S
                local by = r.y + r.h / 2 - 3 * S
                love.graphics.setColor(0.14, 0.14, 0.16, 0.9)
                love.graphics.rectangle("fill", bx, by, barW, 6 * S, 3 * S, 3 * S)
                love.graphics.setColor(0.72, 0.60, 0.30, 0.95)
                love.graphics.rectangle("fill", bx, by, barW * v, 6 * S, 3 * S, 3 * S)
            end
        else
            local on = Config.S[r.key] and true or false
            drawToggle(r.x + r.w - 68 * S, r.y + r.h / 2 - 12 * S, on)
            if r.key == "graphics" then
                love.graphics.setFont(F.small)
                love.graphics.setColor(0.62, 0.60, 0.56, 0.9)
                love.graphics.printf(on and "HIGH" or "LOW",
                    r.x + r.w - 180 * S, r.y + r.h / 2 - F.small:getHeight() / 2,
                    100 * S, "right")
            end
        end
    end

    for _, b in ipairs(lay.buttons) do
        local back = b.act == "back"
        drawButton(b, back and {0.85, 0.70, 0.35} or {0.55, 0.50, 0.45})
    end
end

-- --- пауза ----------------------------------------------------------------
function UI.pauseLayout()
    local bw, bh, gap = 300 * S, 44 * S, 10 * S
    local x = (W - bw) / 2
    local items = {
        {act = "resume",   label = "RESUME"},
        {act = "settings", label = "SETTINGS"},
        {act = "menu",     label = "MAIN MENU"},
        {act = "quit",     label = "EXIT GAME"},
    }
    local total = #items * bh + (#items - 1) * gap
    local y = (H - total) / 2 + 24 * S
    local btns = {}
    for i, it in ipairs(items) do
        btns[i] = {x = x, y = y + (i - 1) * (bh + gap),
            w = bw, h = bh, act = it.act, label = it.label}
    end
    return btns
end

function UI.pausePress(x, y)
    for _, b in ipairs(UI.pauseLayout()) do
        if inRect(x, y, b) then return b.act end
    end
    return nil
end

function UI.drawPause(g)
    love.graphics.setColor(0, 0, 0, 0.70)
    love.graphics.rectangle("fill", 0, 0, W, H)

    love.graphics.setFont(F.big)
    love.graphics.setColor(0.90, 0.82, 0.60)
    love.graphics.printf("PAUSED", 0, H / 2 - 130 * S, W, "center")

    for _, b in ipairs(UI.pauseLayout()) do
        local accent = {0.85, 0.62, 0.26}
        if b.act == "quit" then accent = {0.75, 0.30, 0.24} end
        drawButton(b, accent)
    end
end

-- --- проверка обновлений --------------------------------------------------
function UI.updateLayout()
    local pw = math.min(580 * S, W * 0.94)
    local ph = math.min(300 * S, H * 0.94)
    local x, y = (W - pw) / 2, (H - ph) / 2
    local bw, bh, gap = 150 * S, 40 * S, 10 * S
    local bx = x + (pw - (3 * bw + 2 * gap)) / 2
    local by = y + ph - bh - 18 * S
    return {x = x, y = y, w = pw, h = ph, bx = bx, by = by,
        bw = bw, bh = bh, gap = gap}
end

-- Список кнопок диалога зависит от состояния проверки.
function UI.updateButtons(g)
    local lay = UI.updateLayout()
    local st = g.update and g.update.state or "checking"
    local list = {}
    if st ~= "checking" then
        list[#list + 1] = {act = "retry", label = "RETRY"}
    end
    if Config.UPDATE_PAGE and Config.UPDATE_PAGE ~= "" then
        list[#list + 1] = {act = "page", label = "OPEN PAGE"}
    end
    list[#list + 1] = {act = "close", label = "CLOSE"}

    local total = #list * lay.bw + (#list - 1) * lay.gap
    local x = lay.x + (lay.w - total) / 2
    for i, b in ipairs(list) do
        b.x = x + (i - 1) * (lay.bw + lay.gap)
        b.y = lay.by
        b.w = lay.bw
        b.h = lay.bh
    end
    return list
end

function UI.updatePress(x, y, g)
    for _, b in ipairs(UI.updateButtons(g)) do
        if inRect(x, y, b) then return b.act end
    end
    return nil
end

function UI.drawUpdate(g, t)
    love.graphics.setColor(0, 0, 0, 0.72)
    love.graphics.rectangle("fill", 0, 0, W, H)

    local lay = UI.updateLayout()
    love.graphics.setColor(0.06, 0.07, 0.09, 0.98)
    love.graphics.rectangle("fill", lay.x, lay.y, lay.w, lay.h, 12 * S, 12 * S)
    love.graphics.setColor(0.55, 0.72, 0.85, 0.55)
    love.graphics.setLineWidth(math.max(1, 2 * S))
    love.graphics.rectangle("line", lay.x, lay.y, lay.w, lay.h, 12 * S, 12 * S)

    love.graphics.setFont(F.big)
    love.graphics.setColor(0.82, 0.88, 0.95)
    love.graphics.printf("UPDATES", lay.x, lay.y + 16 * S, lay.w, "center")

    love.graphics.setFont(F.small)
    love.graphics.setColor(0.62, 0.62, 0.60, 0.9)
    love.graphics.printf("installed: v" .. Config.VERSION .. "  (build " .. Config.BUILD .. ")",
        lay.x, lay.y + 52 * S, lay.w, "center")

    local st = g.update or {state = "checking"}
    local text, col
    local dots = string.rep(".", math.floor(t * 2) % 4)
    if st.state == "checking" then
        text, col = "CHECKING CONNECTION" .. dots, {0.85, 0.82, 0.70}
    elseif st.state == "newer" then
        text, col = st.text or ("Version " .. tostring(st.remote) .. " is available."),
            {0.55, 0.90, 0.55}
    elseif st.state == "latest" then
        text, col = st.text or "You have the latest version.", {0.72, 0.90, 0.72}
    elseif st.state == "page" then
        text, col = st.text or "Open the download page to check for updates.",
            {0.85, 0.82, 0.70}
    else
        text, col = st.text or "Update check failed.", {0.90, 0.62, 0.55}
    end

    love.graphics.setFont(F.normal)
    love.graphics.setColor(col[1], col[2], col[3], 0.96)
    love.graphics.printf(text, lay.x + 24 * S, lay.y + 88 * S,
        lay.w - 48 * S, "center")

    love.graphics.setFont(F.small)
    love.graphics.setColor(0.58, 0.58, 0.56, 0.85)
    love.graphics.printf("download page opens in the phone browser",
        lay.x, lay.y + 150 * S, lay.w, "center")

    for _, b in ipairs(UI.updateButtons(g)) do
        local accent = {0.55, 0.72, 0.85}
        if b.act == "close" then accent = {0.62, 0.58, 0.50} end
        drawButton(b, accent, F.normal)
    end
end

-- --- HUD ------------------------------------------------------------------
function UI.drawHUD(g)
    local p = g.player
    local pad = 16 * S
    local pw, ph = 306 * S, 86 * S

    love.graphics.setColor(0.04, 0.045, 0.06, 0.78)
    love.graphics.rectangle("fill", pad, pad, pw, ph, 10 * S, 10 * S)
    love.graphics.setColor(1, 1, 1, 0.10)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", pad, pad, pw, ph, 10 * S, 10 * S)

    local barX, barY = pad + 12 * S, pad + 12 * S
    local barW, barH = 190 * S, 15 * S
    love.graphics.setColor(0.12, 0.12, 0.14)
    love.graphics.rectangle("fill", barX, barY, barW, barH, 5 * S, 5 * S)

    local frac = U.clamp(p.hp / p.maxhp, 0, 1)
    local col
    if frac > 0.5 then
        col = {0.45, 0.72, 0.32}
    elseif frac > 0.25 then
        col = {0.85, 0.65, 0.25}
    else
        col = {0.80, 0.25, 0.20}
    end
    love.graphics.setColor(col[1], col[2], col[3])
    love.graphics.rectangle("fill", barX, barY, barW * frac, barH, 5 * S, 5 * S)

    love.graphics.setFont(F.small)
    love.graphics.setColor(0.92, 0.92, 0.90)
    love.graphics.print(string.format("%d", math.max(0, math.floor(p.hp))),
        barX + barW + 10 * S, barY - 2 * S)

    love.graphics.setColor(0.86, 0.86, 0.84)
    local y1 = pad + 36 * S
    local icons = Assets.ui
    if icons and icons.ammo then
        Assets.drawIcon(icons.ammo, pad + 20 * S, y1 + 6 * S, 20 * S)
        love.graphics.print(string.format("x%d", p.ammo), pad + 36 * S, y1)
    else
        love.graphics.print(string.format("AMMO %d", p.ammo), pad + 12 * S, y1)
    end
    if icons and icons.medkit then
        Assets.drawIcon(icons.medkit, pad + 128 * S, y1 + 6 * S, 20 * S)
        love.graphics.print(string.format("x%d", p.meds), pad + 144 * S, y1)
    else
        love.graphics.print(string.format("MED %d", p.meds), pad + 128 * S, y1)
    end
    love.graphics.setColor(0.85, 0.80, 0.55)
    love.graphics.print(string.format("SCRAP %d", p.scrap), pad + 12 * S, pad + 58 * S)
    love.graphics.setColor(0.85, 0.55, 0.50)
    love.graphics.print(string.format("KILLS %d", p.kills), pad + 128 * S, pad + 58 * S)
end

function UI.drawMap(g)
    local x, y, sz = L.map.x, L.map.y, L.map.size
    local world = g.world
    local ww = world.w * world.tile
    local wh = world.h * world.tile

    love.graphics.setColor(0, 0, 0, 0.72)
    love.graphics.rectangle("fill", x - 5 * S, y - 5 * S, sz + 10 * S, sz + 10 * S, 5 * S, 5 * S)
    love.graphics.setColor(1, 1, 1, 0.94)
    love.graphics.draw(world.minimap, x, y, 0, sz / world.w, sz / world.h)

    for _, z in ipairs(world.zones) do
        love.graphics.setColor(0.30, 0.90, 0.40, 0.6)
        love.graphics.circle("fill", x + z.x / ww * sz, y + z.y / wh * sz, 2.5 * S)
    end
    for _, m in ipairs(g.mutants) do
        love.graphics.setColor(0.90, 0.30, 0.25, 0.9)
        love.graphics.circle("fill", x + m.x / ww * sz, y + m.y / wh * sz, 2 * S)
    end
    if g.trader then
        love.graphics.setColor(0.95, 0.80, 0.30)
        love.graphics.circle("fill", x + g.trader.x / ww * sz, y + g.trader.y / wh * sz, 3.2 * S)
    end
    love.graphics.setColor(1, 1, 1)
    love.graphics.circle("fill", x + g.player.x / ww * sz, y + g.player.y / wh * sz, 3.2 * S)

    love.graphics.setFont(F.small)
    love.graphics.setColor(0.90, 0.90, 0.88, 0.9)
    love.graphics.printf("SECTOR 7  " .. U.formatTime(g.clock),
        x - 60 * S, y + sz + 5 * S, sz + 60 * S, "right")
end

function UI.drawControls(g)
    love.graphics.setFont(F.small)

    love.graphics.setColor(1, 1, 1, 0.10)
    love.graphics.circle("fill", L.joy.x, L.joy.y, L.joy.r)
    love.graphics.setColor(1, 1, 1, 0.22)
    love.graphics.circle("line", L.joy.x, L.joy.y, L.joy.r)
    local kx = L.joy.x + (g.joy.dx or 0) * L.joy.r * 0.62
    local ky = L.joy.y + (g.joy.dy or 0) * L.joy.r * 0.62
    love.graphics.setColor(1, 1, 1, 0.30)
    love.graphics.circle("fill", kx, ky, L.joy.r * 0.42)

    local function button(b, label, col, font)
        love.graphics.setColor(col)
        love.graphics.circle("fill", b.x, b.y, b.r)
        love.graphics.setColor(1, 1, 1, 0.30)
        love.graphics.circle("line", b.x, b.y, b.r)
        local f = font or F.small
        love.graphics.setFont(f)
        love.graphics.setColor(1, 1, 1, 0.92)
        love.graphics.printf(label, b.x - b.r, b.y - f:getHeight() / 2, b.r * 2, "center")
    end

    local icons = Assets.ui

    -- FIRE: готовая кнопка-прицел
    if icons and icons.shoot then
        local sh = icons.shoot
        local s = (L.fire.r * 2) / sh:getWidth()
        love.graphics.setColor(1, 1, 1, g.fireHeld and 1 or 0.85)
        love.graphics.draw(sh, L.fire.x, L.fire.y, 0, s, s,
            sh:getWidth() / 2, sh:getHeight() / 2)
        love.graphics.setColor(1, 1, 1)
    else
        button(L.fire, "FIRE", {0.55, 0.16, 0.14, 0.55}, F.normal)
    end

    -- MED: аптечка с количеством
    if icons and icons.medkit then
        local b = L.med
        love.graphics.setColor(0.16, 0.40, 0.22, 0.55)
        love.graphics.circle("fill", b.x, b.y, b.r)
        love.graphics.setColor(1, 1, 1, 0.30)
        love.graphics.circle("line", b.x, b.y, b.r)
        Assets.drawIcon(icons.medkit, b.x, b.y - b.r * 0.18, b.r * 1.15, 0.95)
        love.graphics.setFont(F.small)
        love.graphics.setColor(1, 1, 1, 0.92)
        love.graphics.printf("x" .. g.player.meds, b.x - b.r, b.y + b.r * 0.42,
            b.r * 2, "center")
        love.graphics.setColor(1, 1, 1)
    else
        button(L.med, string.format("MED %d", g.player.meds), {0.16, 0.40, 0.22, 0.55})
    end

    button(L.use, "USE", {0.20, 0.26, 0.42, 0.55})

    -- пауза: две полоски в круге сверху по центру (только в игре)
    if g.mode == "play" then
        local pb = L.pause
        love.graphics.setColor(0, 0, 0, 0.45)
        love.graphics.circle("fill", pb.x, pb.y, pb.r)
        love.graphics.setColor(1, 1, 1, 0.55)
        love.graphics.setLineWidth(1.5)
        love.graphics.circle("line", pb.x, pb.y, pb.r)
        love.graphics.setColor(0.95, 0.92, 0.84, 0.9)
        love.graphics.rectangle("fill", pb.x - 6 * S, pb.y - 7 * S, 4 * S, 14 * S, 1 * S)
        love.graphics.rectangle("fill", pb.x + 2 * S, pb.y - 7 * S, 4 * S, 14 * S, 1 * S)
    end
end

function UI.drawToasts(g)
    love.graphics.setFont(F.normal)
    local y = 108 * S
    for i = #g.toasts, math.max(1, #g.toasts - 4), -1 do
        local t = g.toasts[i]
        local a = math.min(1, t.t * 1.5)
        love.graphics.setColor(0, 0, 0, a * 0.55)
        local tw = F.normal:getWidth(t.text) + 26 * S
        love.graphics.rectangle("fill", (W - tw) / 2, y - 4 * S, tw, 26 * S, 6 * S, 6 * S)
        love.graphics.setColor(0.95, 0.93, 0.85, a)
        love.graphics.printf(t.text, 0, y, W, "center")
        y = y + 32 * S
    end
end

function UI.drawVignette(g)
    local p = g.player
    local frac = p.hp / p.maxhp

    if frac < 0.35 then
        local a = (0.35 - frac) / 0.35 * 0.30
        love.graphics.setColor(0.60, 0.05, 0.05, a)
        love.graphics.rectangle("fill", 0, 0, W, H)
    end
    if p.hitFlash > 0 then
        love.graphics.setColor(0.90, 0.10, 0.10, p.hitFlash * 0.5)
        love.graphics.rectangle("fill", 0, 0, W, H)
    end
    if g.rad then
        love.graphics.setColor(0.20, 0.85, 0.30, 0.10)
        love.graphics.rectangle("fill", 0, 0, W, H)
        local icon = Assets.ui and Assets.ui.rad
        if icon then
            Assets.drawIcon(icon, W / 2, H * 0.12 - 22 * S, 30 * S, 0.9)
        end
        love.graphics.setFont(F.normal)
        love.graphics.setColor(0.55, 1.0, 0.55, 0.9)
        love.graphics.printf("RADIATION", 0, H * 0.12, W, "center")
    end
end

-- --- магазин --------------------------------------------------------------
function UI.shopLayout()
    local w = math.min(620 * S, W * 0.92)
    local h = math.min(330 * S, H * 0.9)
    local x, y = (W - w) / 2, (H - h) / 2
    local bw, bh = w - 48 * S, 50 * S
    local bx = x + 24 * S
    local btns = {
        {x = bx, y = y + 112 * S, w = bw, h = bh, act = "ammo",
            label = "AMMO +8     —     15 SCRAP", cost = 15},
        {x = bx, y = y + 172 * S, w = bw, h = bh, act = "med",
            label = "MEDKIT      —     20 SCRAP", cost = 20},
        {x = bx, y = y + 232 * S, w = bw, h = bh, act = "close",
            label = "CLOSE", cost = 0},
    }
    return x, y, w, h, btns
end

function UI.shopPress(x, y)
    local _, _, _, _, btns = UI.shopLayout()
    for _, b in ipairs(btns) do
        if inRect(x, y, b) then return b.act end
    end
    return nil
end

function UI.drawShop(g)
    love.graphics.setColor(0, 0, 0, 0.66)
    love.graphics.rectangle("fill", 0, 0, W, H)

    local x, y, w, h, btns = UI.shopLayout()
    love.graphics.setColor(0.06, 0.07, 0.09, 0.97)
    love.graphics.rectangle("fill", x, y, w, h, 12 * S, 12 * S)
    love.graphics.setColor(0.85, 0.75, 0.40, 0.5)
    love.graphics.setLineWidth(math.max(1, 2 * S))
    love.graphics.rectangle("line", x, y, w, h, 12 * S, 12 * S)

    love.graphics.setFont(F.big)
    love.graphics.setColor(0.95, 0.85, 0.50)
    love.graphics.printf("TRADER", x, y + 18 * S, w, "center")

    love.graphics.setFont(F.normal)
    love.graphics.setColor(0.90, 0.90, 0.88)
    love.graphics.printf(string.format("YOUR SCRAP: %d", g.player.scrap),
        x, y + 60 * S, w, "center")

    for _, b in ipairs(btns) do
        local affordable = b.cost == 0 or g.player.scrap >= b.cost
        local col
        if affordable then
            col = {0.20, 0.30, 0.24, 0.95}
        else
            col = {0.16, 0.14, 0.14, 0.95}
        end
        love.graphics.setColor(col)
        love.graphics.rectangle("fill", b.x, b.y, b.w, b.h, 8 * S, 8 * S)
        love.graphics.setColor(1, 1, 1, 0.15)
        love.graphics.rectangle("line", b.x, b.y, b.w, b.h, 8 * S, 8 * S)
        love.graphics.setFont(F.normal)
        local v = affordable and 0.95 or 0.55
        love.graphics.setColor(v, v, 0.90)
        love.graphics.printf(b.label, b.x, b.y + b.h / 2 - F.normal:getHeight() / 2,
            b.w, "center")
    end
end

-- --- экран смерти ---------------------------------------------------------
function UI.deathLayout()
    local bw, bh, gap = 260 * S, 52 * S, 14 * S
    local x = (W - bw) / 2
    local y = H * 0.62
    return {
        {x = x, y = y, w = bw, h = bh, act = "restart", label = "RESTART"},
        {x = x, y = y + bh + gap, w = bw, h = bh, act = "menu", label = "MENU"},
    }
end

function UI.deathPress(x, y)
    for _, b in ipairs(UI.deathLayout()) do
        if inRect(x, y, b) then return b.act end
    end
    return nil
end

function UI.drawDeath(g)
    love.graphics.setColor(0, 0, 0, 0.78)
    love.graphics.rectangle("fill", 0, 0, W, H)

    love.graphics.setFont(F.title)
    love.graphics.setColor(0.85, 0.25, 0.20)
    love.graphics.printf("YOU DIED", 0, H * 0.16, W, "center")

    local st = g.deadStats or {kills = 0, scrap = 0, time = 0}
    love.graphics.setFont(F.normal)
    love.graphics.setColor(0.92, 0.90, 0.86)
    love.graphics.printf(string.format("MUTANTS KILLED  %d", st.kills),
        0, H * 0.38, W, "center")
    love.graphics.printf(string.format("SCRAP COLLECTED  %d", st.scrap),
        0, H * 0.38 + 30 * S, W, "center")
    love.graphics.printf("TIME SURVIVED  " .. U.formatTime(st.time),
        0, H * 0.38 + 60 * S, W, "center")

    for _, b in ipairs(UI.deathLayout()) do
        drawButton(b, {0.80, 0.30, 0.24})
    end
end

return UI
