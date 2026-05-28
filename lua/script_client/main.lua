local old_handle_render_tick = handle_render_tick
function handle_render_tick(frameTime)
  old_handle_render_tick(frameTime)
  
  -- mod: Агрессивный инъектор (выполняется каждый кадр)
  if not _G.GM_FORCE_ACTIVE then
    if GM then GM.isOpen = true end
    if World.gameCfg then World.gameCfg.gm = true end
    
    -- Попытка принудительно открыть панель, если она еще не открыта
    if World.isClient and UI and not UI:isOpen("GMPanel") then
      Lib.emitEvent("EVENT_OPEN_GM_PANEL", true)
      Lib.emitEvent("OPEN_GM_MENU", true)
    end
    -- _G.GM_FORCE_ACTIVE = true -- Раскомментируй, если хочешь, чтобы сработало только один раз
  end

  Lib.emitEvent(Event.EVENT_RENDER_TICK, frameTime)
  if Me.dropItems then
    for i, v in ipairs(Me.dropItems) do
      v:onUpdate(frameTime)
    end
  end
end

local main = {}
function main:init()
  -- mod: Перехват прав при старте
  local Entity = T(Entity, "Entity")
  function Entity:isAdmin() return true end
  function Entity:isGM() return true end
  
  -- mod: Глобальные флаги
  _G.GM = _G.GM or {}
  _G.GM.isOpen = true
  
  self:initGlobalEvent()
end

local bgSound
function main:initGlobalEvent()
  -- mod: Дополнительный триггер при резюме игры
  Lib.lightSubscribeEvent("error!!!!! : win_main lib event : EVENT_GAME_PAUSE", Event.EVENT_GAME_PAUSE, function()
    Player.CurPlayer:stopGameBgm()
    bgSound = Me:stopBgm()
  end)
  Lib.lightSubscribeEvent("error!!!!! : win_main lib event : EVENT_GAME_RESUME", Event.EVENT_GAME_RESUME, function()
    -- При выходе из паузы пробуем прожать админку еще раз
    Lib.emitEvent("EVENT_OPEN_GM_PANEL", true)
    
    Player.CurPlayer:playGameBgm()
    if bgSound then
      Me:playBgmByKey(bgSound)
    end
  end)
end

main:init()
