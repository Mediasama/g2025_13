local WinGM = M

function WinGM:init()
  -- mod: Форсируем режим разработчика в глобальных переменных
  World.gameCfg.gm = true
  if not _G.GM then _G.GM = { isOpen = true } end
  
  -- mod: Инициализация без JSON (чтобы не упало из-за отсутствия GM.json)
  -- Мы вызываем базовую инициализацию, но не передаем имя файла
  WinBase.init(self) 
  
  self._allEvent = {}
  self:initUI()
  self:initEvent()
end

function WinGM:initUI()
  self:addGM(true)
end

function WinGM:initEvent()
  -- mod: Слушаем ивент, но кнопка уже создана в initUI
  self._allEvent[#self._allEvent + 1] = Lib.subscribeEvent(Event.EVENT_SHOW_GM_BTN, function()
    self:addGM(true)
  end)
end

function WinGM:addGM(isMust)
  if self.btn then return end

  -- mod: Создаем кнопку через GUIWindowManager напрямую
  local btn = GUIWindowManager.instance:CreateGUIWindow1("Button", "Button_GM_Hack")
  
  -- mod: Если текстуры нет, ставим текст, чтобы кнопка была видимой
  btn:SetText("GM_PANEL")
  btn:SetFontSize(20)
  
  -- Попытка поставить текстуру (если она все же есть в ресурсах)
  btn:SetNormalImage("set:add_sub.json image:add")
  btn:SetPushedImage("set:add_sub.json image:add")
  
  -- Позиция: По центру экрана сверху, размер 100x50 (шире, чтобы текст влез)
  btn:SetArea({0.5, -50}, {0, 150}, {0, 100}, {0, 50})
  
  -- Прикрепляем кнопку к корневому окну модуля
  self:root():AddChildWindow(btn)
  
  self:subscribe(btn, UIEvent.EventButtonClick, function()
    -- mod: Агрессивный вызов админ-панели
    print(">>> TRYING TO OPEN GM PANEL <<<")
    Lib.emitEvent(Event.EVENT_SHOW_GMBOARD)
    
    -- Прямая попытка открыть любое окно, похожее на админку
    local possibleNames = {"gmboard", "gm_board", "debug_panel", "win_gm"}
    for _, name in ipairs(possibleNames) do
      if UI:getWnd(name) then UI:openWnd(name) end
    end
  end)
  
  self.btn = btn
end

-- mod: Переопределяем onShow, чтобы окно открывалось даже без конфига
function WinGM:onShow(isShow)
  if isShow then
    UI:openWnd("gm")
  else
    UI:closeWnd("gm")
  end
end

function WinGM:onOpen()
end

function WinGM:onClose()
  if self._allEvent then
    for _, fun in pairs(self._allEvent) do fun() end
  end
end

return WinGM
