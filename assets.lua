-- assets.lua — пиксель-арт v2: спрайты, листы анимации, эффекты, тайлы, UI
-- Все картинки грузятся мягко: если файла нет, возвращается nil и игра
-- рисует векторную заглушку (так игра не падает без ассетов).
local Assets = {}

local function load(path, filter)
    local ok, img = pcall(love.graphics.newImage, path)
    if not ok or not img then return nil end
    img:setFilter(filter or "nearest", filter or "nearest")
    return img
end

-- Лист анимации: режем картинку на кадры fw x fh.
local function loadSheet(path, fw, fh)
    local img = load(path)
    if not img then return nil end
    local iw, ih = img:getDimensions()
    local cols = math.floor(iw / fw)
    local rows = math.floor(ih / fh)
    if cols < 1 or rows < 1 then return nil end
    local frames = {}
    for row = 0, rows - 1 do
        for col = 0, cols - 1 do
            frames[#frames + 1] = love.graphics.newQuad(
                col * fw, row * fh, fw, fh, iw, ih)
        end
    end
    return {img = img, frames = frames, fw = fw, fh = fh}
end

function Assets.load()
    love.graphics.setDefaultFilter("nearest", "nearest")

    -- 16x16 — основной размер (рисуем с масштабом 2)
    Assets.player = load("assets/player.png")
    Assets.mutant = load("assets/mutant.png")
    Assets.trader = load("assets/trader.png")
    Assets.crate  = load("assets/crate.png")
    Assets.fire1  = load("assets/fire1.png")
    Assets.fire2  = load("assets/fire2.png")

    -- 32x32 — на будущее для крупных экранов/HUD
    Assets.player32 = load("assets/player_32.png")
    Assets.mutant32 = load("assets/mutant_32.png")
    Assets.trader32 = load("assets/trader_32.png")
    Assets.crate32  = load("assets/crate_32.png")

    -- фон меню: линейная фильтрация, чтобы градиент не рвался
    Assets.menu = load("assets/menu_bg.png", "linear")

    -- эффекты
    Assets.muzzle   = load("assets/effects/muzzle_flash.png")
    Assets.tracer   = load("assets/effects/tracer.png")
    Assets.blood    = load("assets/effects/blood_splatter.png")
    Assets.radia    = load("assets/effects/radiation_zone.png", "linear")

    -- листы анимации: 4 кадра по горизонтали
    Assets.sheets = {
        player_walk = loadSheet("assets/animations/player_walk_sheet.png", 16, 16),
        mutant_run  = loadSheet("assets/animations/mutant_run_sheet.png", 16, 16),
        campfire    = loadSheet("assets/animations/campfire_sheet.png", 16, 16),
        explosion   = loadSheet("assets/animations/explosion_sheet.png", 32, 32),
    }

    -- тайлы 16x16 (в мире тайл 32x32)
    Assets.tiles = {
        road = load("assets/tiles/asphalt.png"),
        walk = load("assets/tiles/concrete.png"),
        wall = load("assets/tiles/wall_brick.png"),
        dirt = load("assets/tiles/wasteland_dirt.png"),
    }

    -- элементы интерфейса
    Assets.ui = {
        shoot  = load("assets/ui/btn_shoot.png"),
        ammo   = load("assets/ui/icon_ammo.png"),
        medkit = load("assets/ui/icon_medkit.png"),
        rad    = load("assets/ui/icon_rad.png"),
    }
end

-- Спрайт по центру с целочисленным масштабом.
function Assets.draw(img, x, y, scale, dy, tint)
    if not img then return false end
    if tint then
        love.graphics.setColor(tint[1], tint[2], tint[3], tint[4] or 1)
    else
        love.graphics.setColor(1, 1, 1)
    end
    love.graphics.draw(img, x, y + (dy or 0), 0, scale, scale,
        img:getWidth() / 2, img:getHeight() / 2)
    return true
end

-- Кадр листа анимации: индекс с 1, по кругу, по центру, с поворотом.
function Assets.drawFrame(sheet, index, x, y, scale, rot, tint)
    if not sheet then return false end
    local n = #sheet.frames
    if n == 0 then return false end
    index = math.floor(index or 1)
    index = ((index - 1) % n) + 1
    if tint then
        love.graphics.setColor(tint[1], tint[2], tint[3], tint[4] or 1)
    else
        love.graphics.setColor(1, 1, 1)
    end
    love.graphics.draw(sheet.img, sheet.frames[index], x, y, rot or 0,
        scale, scale, sheet.fw / 2, sheet.fh / 2)
    return true
end

-- Иконка из assets/ui по центру.
function Assets.drawIcon(img, x, y, size, alpha)
    if not img then return false end
    local s = size / img:getWidth()
    love.graphics.setColor(1, 1, 1, alpha or 1)
    love.graphics.draw(img, x, y, 0, s, s, img:getWidth() / 2, img:getHeight() / 2)
    return true
end

return Assets
