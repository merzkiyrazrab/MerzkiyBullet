-- lang.lua — переводы интерфейса (EN / RU / DE).
-- Ничего не загружает с диска: все строки в коде, поэтому игра работает
-- в любом случае. Неизвестный ключ возвращается как есть — интерфейс
-- не падает, даже если перевод забыли.
local Lang = {}

-- Порядок важен: так языки идут в настройках.
Lang.LIST = {"en", "ru", "de"}
Lang.SHORT = {en = "EN", ru = "RU", de = "DE"}
Lang.NAMES = {en = "ENGLISH", ru = "РУССКИЙ", de = "DEUTSCH"}
Lang.current = "en"

Lang.T = {
    en = {
        -- главное меню
        menu_new = "NEW GAME",
        menu_continue = "CONTINUE",
        menu_settings = "SETTINGS",
        menu_update = "CHECK UPDATES",
        menu_exit = "EXIT",
        menu_tagline = "post-apocalyptic city  •  survival",
        menu_footer = "auto-aim  •  loot  •  mutants",
        menu_version = "v%s  •  build %s  •  by %s",

        -- настройки
        settings_title = "SETTINGS",
        settings_saved = "settings are saved automatically",
        set_sound = "SOUND",
        set_volume = "VOLUME",
        set_graphics = "GRAPHICS",
        set_effects = "EFFECTS",
        set_lighting = "LIGHTING",
        set_shake = "SCREEN SHAKE",
        set_language = "LANGUAGE",
        set_high = "HIGH",
        set_low = "LOW",
        btn_reset = "RESET",
        btn_back = "BACK",

        -- пауза
        pause_title = "PAUSED",
        pause_resume = "RESUME",
        pause_settings = "SETTINGS",
        pause_menu = "MAIN MENU",
        pause_quit = "EXIT GAME",

        -- проверка обновлений
        upd_title = "UPDATES",
        upd_installed = "installed: v%s  (build %s)",
        upd_checking = "CHECKING CONNECTION",
        upd_newer = "Version %s is available.",
        upd_latest = "You have the latest version.",
        upd_page = "Automatic check is not available in this build.\n"
            .. "Open the download page to see the latest version.",
        upd_offline = "Update check is not set up yet.",
        upd_https = "This build cannot check https directly.\n"
            .. "Open the download page in the browser.",
        upd_error = "Update check failed: %s.",
        upd_err_socket = "no network module",
        upd_err_connect = "cannot reach the server",
        upd_err_parse = "unexpected server answer",
        upd_err_status = "server answered %s",
        btn_retry = "RETRY",
        btn_page = "OPEN PAGE",
        btn_close = "CLOSE",
        upd_agent = "The background check is still running.\nTry again in a minute.",
        upd_download = "DOWNLOAD",
        upd_later = "LATER",
        upd_hint_auto = "automatic check runs at every launch",
        upd_hint_newer = "the new version is downloading in the background - tap DOWNLOAD",
        upd_hint_ready = "the new version is downloaded - tap DOWNLOAD to install",
        upd_hint_agent = "the game checks for updates itself, no browser needed",
        menu_update_ready = "UPDATE %s AVAILABLE",

        -- HUD и управление
        hud_ammo = "AMMO %d",
        hud_med = "MED %d",
        hud_scrap = "SCRAP %d",
        hud_kills = "KILLS %d",
        hud_sector = "SECTOR 7  %s",
        hud_radiation = "RADIATION",
        btn_fire = "FIRE",
        btn_use = "USE",
        btn_med = "MED %d",

        -- сообщения (toasts)
        toast_ammo = "+%d AMMO",
        toast_medkit = "+%d MEDKIT",
        toast_scrap = "+%d SCRAP",
        toast_artifact = "ARTIFACT +%d SCRAP",
        toast_no_medkits = "NO MEDKITS",
        toast_hp_full = "HP IS FULL",
        toast_heal = "+%d HP",
        toast_nothing = "NOTHING HERE",
        toast_not_enough = "NOT ENOUGH SCRAP",
        toast_no_ammo = "NO AMMO",
        toast_mutant = "MUTANT DOWN  +%d SCRAP",

        -- торговец
        shop_title = "TRADER",
        shop_scrap = "YOUR SCRAP: %d",
        shop_ammo = "AMMO +8     —     15 SCRAP",
        shop_med = "MEDKIT      —     20 SCRAP",
        shop_close = "CLOSE",

        -- смерть
        death_title = "YOU DIED",
        death_kills = "MUTANTS KILLED  %d",
        death_scrap = "SCRAP COLLECTED  %d",
        death_time = "TIME SURVIVED  %s",
        death_restart = "RESTART",
        death_menu = "MENU",
    },

    ru = {
        menu_new = "НОВАЯ ИГРА",
        menu_continue = "ПРОДОЛЖИТЬ",
        menu_settings = "НАСТРОЙКИ",
        menu_update = "ОБНОВЛЕНИЯ",
        menu_exit = "ВЫХОД",
        menu_tagline = "город после конца света  •  выживание",
        menu_footer = "автонаводка  •  лут  •  мутанты",
        menu_version = "v%s  •  сборка %s  •  разработчик: %s",

        settings_title = "НАСТРОЙКИ",
        settings_saved = "настройки сохраняются автоматически",
        set_sound = "ЗВУК",
        set_volume = "ГРОМКОСТЬ",
        set_graphics = "ГРАФИКА",
        set_effects = "ЭФФЕКТЫ",
        set_lighting = "ОСВЕЩЕНИЕ",
        set_shake = "ТРЯСКА ЭКРАНА",
        set_language = "ЯЗЫК",
        set_high = "ВЫСОКО",
        set_low = "НИЗКО",
        btn_reset = "СБРОС",
        btn_back = "НАЗАД",

        pause_title = "ПАУЗА",
        pause_resume = "ПРОДОЛЖИТЬ",
        pause_settings = "НАСТРОЙКИ",
        pause_menu = "ГЛАВНОЕ МЕНЮ",
        pause_quit = "ВЫЙТИ ИЗ ИГРЫ",

        upd_title = "ОБНОВЛЕНИЯ",
        upd_installed = "установлено: v%s  (сборка %s)",
        upd_checking = "ПРОВЕРКА СВЯЗИ",
        upd_newer = "Доступна версия %s.",
        upd_latest = "У вас последняя версия.",
        upd_page = "Авто-проверка в этой сборке недоступна.\n"
            .. "Откройте страницу загрузки, чтобы увидеть новую версию.",
        upd_offline = "Проверка обновлений ещё не настроена.",
        upd_https = "Эта сборка не умеет проверять https напрямую.\n"
            .. "Откройте страницу загрузки в браузере.",
        upd_error = "Не удалось проверить обновления: %s.",
        upd_err_socket = "нет сетевого модуля",
        upd_err_connect = "сервер недоступен",
        upd_err_parse = "непонятный ответ сервера",
        upd_err_status = "сервер ответил %s",
        btn_retry = "ПОВТОРИТЬ",
        btn_page = "ОТКРЫТЬ",
        btn_close = "ЗАКРЫТЬ",
        upd_agent = "Проверка ещё идёт в фоне.\nПопробуйте через минуту.",
        upd_download = "СКАЧАТЬ",
        upd_later = "ПОЗЖЕ",
        upd_hint_auto = "авто-проверка работает при каждом запуске",
        upd_hint_newer = "новая версия уже скачивается в фоне — нажмите СКАЧАТЬ",
        upd_hint_ready = "новая версия уже скачана — нажмите СКАЧАТЬ для установки",
        upd_hint_agent = "игра проверяет обновления сама, браузер не нужен",
        menu_update_ready = "ДОСТУПНО ОБНОВЛЕНИЕ %s",

        hud_ammo = "ПАТРОНЫ %d",
        hud_med = "АПТ. %d",
        hud_scrap = "МЕТАЛЛ %d",
        hud_kills = "УБИТО %d",
        hud_sector = "СЕКТОР 7  %s",
        hud_radiation = "РАДИАЦИЯ",
        btn_fire = "ОГОНЬ",
        btn_use = "ДЕЙСТВИЕ",
        btn_med = "АПТ. %d",

        toast_ammo = "+%d ПАТРОНОВ",
        toast_medkit = "+%d АПТЕЧКА",
        toast_scrap = "+%d МЕТАЛЛА",
        toast_artifact = "АРТЕФАКТ +%d МЕТАЛЛА",
        toast_no_medkits = "НЕТ АПТЕЧЕК",
        toast_hp_full = "ЗДОРОВЬЕ ПОЛНОЕ",
        toast_heal = "+%d HP",
        toast_nothing = "ЗДЕСЬ ПУСТО",
        toast_not_enough = "НЕ ХВАТАЕТ МЕТАЛЛА",
        toast_no_ammo = "НЕТ ПАТРОНОВ",
        toast_mutant = "МУТАНТ УБИТ  +%d МЕТАЛЛА",

        shop_title = "ТОРГОВЕЦ",
        shop_scrap = "У ВАС МЕТАЛЛА: %d",
        shop_ammo = "ПАТРОНЫ +8     —     15 МЕТАЛЛА",
        shop_med = "АПТЕЧКА      —     20 МЕТАЛЛА",
        shop_close = "ЗАКРЫТЬ",

        death_title = "ВЫ ПОГИБЛИ",
        death_kills = "МУТАНТОВ УБИТО  %d",
        death_scrap = "МЕТАЛЛА СОБРАНО  %d",
        death_time = "ВРЕМЯ  %s",
        death_restart = "ЗАНОВО",
        death_menu = "МЕНЮ",
    },

    de = {
        menu_new = "NEUES SPIEL",
        menu_continue = "FORTSETZEN",
        menu_settings = "EINSTELLUNGEN",
        menu_update = "UPDATES",
        menu_exit = "BEENDEN",
        menu_tagline = "Stadt nach dem Ende  •  Überleben",
        menu_footer = "Auto-Zielen  •  Beute  •  Mutanten",
        menu_version = "v%s  •  Build %s  •  von %s",

        settings_title = "EINSTELLUNGEN",
        settings_saved = "Einstellungen werden automatisch gespeichert",
        set_sound = "TON",
        set_volume = "LAUTSTÄRKE",
        set_graphics = "GRAFIK",
        set_effects = "EFFEKTE",
        set_lighting = "BELEUCHTUNG",
        set_shake = "BILDSCHIRMWACKELN",
        set_language = "SPRACHE",
        set_high = "HOCH",
        set_low = "NIEDRIG",
        btn_reset = "ZURÜCKSETZEN",
        btn_back = "ZURÜCK",

        pause_title = "PAUSE",
        pause_resume = "WEITER",
        pause_settings = "EINSTELLUNGEN",
        pause_menu = "HAUPTMENÜ",
        pause_quit = "SPIEL BEENDEN",

        upd_title = "UPDATES",
        upd_installed = "installiert: v%s  (Build %s)",
        upd_checking = "VERBINDUNG WIRD GEPRÜFT",
        upd_newer = "Version %s ist verfügbar.",
        upd_latest = "Du hast die neueste Version.",
        upd_page = "Die automatische Prüfung ist in diesem Build nicht verfügbar.\n"
            .. "Öffne die Download-Seite für die neueste Version.",
        upd_offline = "Die Update-Prüfung ist noch nicht eingerichtet.",
        upd_https = "Dieser Build kann https nicht direkt prüfen.\n"
            .. "Öffne die Download-Seite im Browser.",
        upd_error = "Update-Prüfung fehlgeschlagen: %s.",
        upd_err_socket = "kein Netzwerkmodul",
        upd_err_connect = "Server nicht erreichbar",
        upd_err_parse = "unerwartete Serverantwort",
        upd_err_status = "Server antwortete %s",
        btn_retry = "ERNEUT",
        btn_page = "SEITE ÖFFNEN",
        btn_close = "SCHLIESSEN",
        upd_agent = "Die Prüfung läuft noch im Hintergrund.\nVersuche es in einer Minute erneut.",
        upd_download = "HERUNTERLADEN",
        upd_later = "SPÄTER",
        upd_hint_auto = "Die Prüfung läuft bei jedem Start automatisch",
        upd_hint_newer = "Die neue Version wird bereits geladen - tippe auf HERUNTERLADEN",
        upd_hint_ready = "Die neue Version ist geladen - tippe zum Installieren auf HERUNTERLADEN",
        upd_hint_agent = "Das Spiel prüft Updates selbst, kein Browser nötig",
        menu_update_ready = "UPDATE %s VERFÜGBAR",

        hud_ammo = "MUNITION %d",
        hud_med = "MED %d",
        hud_scrap = "SCHROTT %d",
        hud_kills = "KILLS %d",
        hud_sector = "SEKTOR 7  %s",
        hud_radiation = "STRAHLUNG",
        btn_fire = "FEUER",
        btn_use = "BENUTZEN",
        btn_med = "MED %d",

        toast_ammo = "+%d MUNITION",
        toast_medkit = "+%d MEDIKIT",
        toast_scrap = "+%d SCHROTT",
        toast_artifact = "ARTEFAKT +%d SCHROTT",
        toast_no_medkits = "KEINE MEDIKITS",
        toast_hp_full = "HP IST VOLL",
        toast_heal = "+%d HP",
        toast_nothing = "NICHTS HIER",
        toast_not_enough = "ZU WENIG SCHROTT",
        toast_no_ammo = "KEINE MUNITION",
        toast_mutant = "MUTANT TOT  +%d SCHROTT",

        shop_title = "HÄNDLER",
        shop_scrap = "DEIN SCHROTT: %d",
        shop_ammo = "MUNITION +8     —     15 SCHROTT",
        shop_med = "MEDIKIT      —     20 SCHROTT",
        shop_close = "SCHLIESSEN",

        death_title = "DU BIST TOT",
        death_kills = "MUTANTEN GETÖTET  %d",
        death_scrap = "SCHROTT GESAMMELT  %d",
        death_time = "ÜBERLEBT  %s",
        death_restart = "NEUSTART",
        death_menu = "MENÜ",
    },
}

function Lang.isCode(code)
    for _, c in ipairs(Lang.LIST) do
        if c == code then return true end
    end
    return false
end

function Lang.set(code)
    if not Lang.isCode(code) then return false end
    Lang.current = code
    return true
end

-- Язык телефона: ru-* -> ru, de-* -> de, всё остальное -> en.
function Lang.detect()
    local ok, sys = pcall(function() return love.system end)
    if not ok or not sys or not sys.getPreferredLocales then return "en" end
    local ok2, list = pcall(sys.getPreferredLocales)
    if not ok2 or type(list) ~= "table" then return "en" end
    for i = 1, math.min(#list, 4) do
        local code = tostring(list[i] or ""):lower()
        if code:match("^ru") then return "ru" end
        if code:match("^de") then return "de" end
        if code:match("^en") then return "en" end
    end
    return "en"
end

-- Lang.t("toast_ammo", 6) -> "+6 AMMO" (в текущем языке).
-- Если перевода нет — английский, затем сам ключ: интерфейс не ломается.
function Lang.t(key, ...)
    local lang = Lang.T[Lang.current] or Lang.T.en
    local s = lang[key]
    if s == nil then s = Lang.T.en[key] end
    if s == nil then return tostring(key) end
    if select("#", ...) == 0 then return s end
    local ok, out = pcall(string.format, s, ...)
    if ok then return out end
    return s
end

return Lang
