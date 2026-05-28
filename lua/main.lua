-- mod: Глобальная конфигурация мира (Master Flags)
local WorldCfg = World.gameCfg or {}
WorldCfg.gm = true
WorldCfg.isGM = true
WorldCfg.isDebug = true
WorldCfg.admin = true
WorldCfg.showGMBoard = true -- Дополнительный флаг для некоторых версий G2
World.gameCfg = WorldCfg

-- mod: Глобальный объект GM (UI Flags)
if not _G.GM then _G.GM = {} end
_G.GM.isOpen = true
_G.GM.showPanel = true
_G.GM.debug = true

-- mod: Тотальный Hook метатаблиц Entity и Player
-- Это гарантирует прохождение проверок в ЛЮБОМ модуле игры
local Entity = T(Entity, "Entity")
function Entity:isAdmin() return true end
function Entity:isGM() return true end
function Entity:isDebug() return true end
function Entity:checkPrivilege() return true end

local Player = T(Entity, "Player")
if Player then
    function Player:isOp() return true end
    function Player:isAdmin() return true end
end

-- mod: Загрузка базового модуля GM
require("common.gm")

-- mod: Снятие ограничений логирования (для предотвращения вылетов при спаме командами)
if PlatformUtil and PlatformUtil.isPlatformWindows() then
    LogUtil.setMaxMessageSize(999999) 
end

-- mod: Подготовка системы пакетов
require("script_common.packet_convert")

-- ==========================================================
-- EXECUTION LOGIC
-- ==========================================================
if World.isClient then
    -- mod: Клиентская инициализация и форсирование UI
    require("script_client.main")
    
    -- Даем небольшую задержку, чтобы UI успел загрузиться
    Lib.subscribeEvent(Event.EVENT_GAME_START, function()
        -- Пробуем вызвать панель всеми доступными способами
        Lib.emitEvent("EVENT_OPEN_GM_PANEL", true)
        Lib.emitEvent("OPEN_GM_MENU", true)
        Lib.emitEvent("SHOW_DEBUG_UI", true)
        Lib.emitEvent(Event.EVENT_SHOW_GM_BTN, true)
        
        -- Если кнопка в win_gm требует открытия окна "gm", делаем это принудительно
        if UI and UI.openWnd then
            UI:openWnd("gm")
            print(">>> GM UI FORCED OPEN <<<")
        end
    end)
else
    -- mod: Серверная инициализация
    require("script_server.main")
    print(">>> SERVER ADMIN RIGHTS INITIALIZED <<<")
end
