local WinGameMain = M

function WinGameMain:init()
  -- mod: force GM status on UI init
  World.gameCfg.gm = true
  if GM then GM.isOpen = true end
  
  WinBase.init(self, "GameMain.json")
  self:initData()
  self:initUI()
  self:initEvent()
end

function WinGameMain:initData()
  self.ratio = UIMgr.UIShowManage:getAdapterRatio()
end

function WinGameMain:initUI()
  self.btnSetting = self:child("GameMain-btnSetting")
  self.lytActionControlNode = self:child("GameMain-actionControlNode")
  self.btnShop = self:child("GameMain-btnShop")
  
  -- mod: call addGM without any checks
  self:addGM()
  self:addActionControl()
end

function WinGameMain:addGM()
  -- mod: removed "if not World.gameCfg.gm then return end"
  -- Теперь кнопка создается ВСЕГДА
  
  local btn = GUIWindowManager.instance:CreateGUIWindow1("Button", "Button_GM")
  
  -- Настройки внешнего вида (иконка "плюсик")
  btn:SetNormalImage("set:add_sub.json image:add")
  btn:SetPushedImage("set:add_sub.json image:add")
  
  -- Позиция: Верхняя часть экрана, по центру (0.5), чуть ниже края (100)
  btn:SetArea({0.5, -25}, {0, 100}, {0, 50}, {0, 50})
  
  self:root():AddChildWindow(btn)
  
  -- mod: binding the event to show the board
  self:subscribe(btn, UIEvent.EventButtonClick, function()
    -- mod: trigger both possible events for reliability
    Lib.emitEvent(Event.EVENT_SHOW_GMBOARD)
    Lib.emitEvent("EVENT_SHOW_GMBOARD")
    print(">>> GM Board Event Emitted <<<")
  end)
end

function WinGameMain:initEvent()
  self:subscribe(self.btnSetting, UIEvent.EventButtonClick, function()
    UI:openWnd("setting")
  end)
end

function WinGameMain:subscribeEvent()
end

function WinGameMain:addActionControl()
  local actionControlWin = UI:openWnd("actionControl")
  local actionControlRoot = actionControlWin:root()
  actionControlRoot:SetArea({0, 0}, {0, 0}, {1, 0}, {1, 0})
  self.lytActionControlNode:AddChildWindow(actionControlRoot)
end

function WinGameMain:initView()
end

function WinGameMain:onHide()
  UI:closeWnd("GameMain")
end

function WinGameMain:onShow(isShow)
  if isShow then
    if not UI:isOpen(self) then
      UI:openWnd("GameMain")
    else
      self:onHide()
    end
  else
    self:onHide()
  end
end

function WinGameMain:onOpen()
  self._allEvent = {}
  self:subscribeEvent()
  self:initView()
end

function WinGameMain:onClose()
  if self._allEvent then
    for k, fun in pairs(self._allEvent) do
      fun()
    end
  end
end

return WinGameMain
