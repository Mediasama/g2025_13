---@class WidgetCameraItemWidget : CEGUILayout
local WidgetCameraItemWidget = M

-- 1. ДАННЫЕ И СОСТОЯНИЯ (Инициализация полей)
function WidgetCameraItemWidget:initData()
    self.id = nil              -- ID узла (его индекс)
    self.regFuncs = {}       -- Зарегистрированные колбэки
    self.events = {}         -- Подписки на глобальные события
end

---@private
function WidgetCameraItemWidget:init()
    self:initData()
    self:findAllWindow()
    self:initEvent()
end

---@private
function WidgetCameraItemWidget:findAllWindow()
    -- Основной фон / кнопка для выбора
    ---@type CEGUIButton
    self.btnNode = self.node 

    -- Предполагаемые поля для раздельного отображения информации
    ---@type CEGUIStaticText
    self.stIndex = self.btnNode.indexText  -- Например, "Узел 1:"
    ---@type CEGUIStaticText
    self.stPos = self.btnNode.posText
    ---@type CEGUIStaticText
    self.stRotate = self.btnNode.rotateText
    ---@type CEGUIStaticText
    self.stSmooth = self.btnNode.smoothText

    -- Кнопка удаления (Предполагается, что она добавлена в макет)
    ---@type CEGUIButton
    self.btnDelete = self.deleteBtn 
end

---@private
function WidgetCameraItemWidget:initEvent()
    -- Основной клик: Выбор узла
    self.btnNode.onMouseClick = self:onNodeClick()
    
    -- Клик по кнопке удаления (если элемент был добавлен в макет)
    if self.btnDelete then
        self.btnDelete.onMouseClick = self:onDeleteClick()
    end
end

function WidgetCameraItemWidget:onNodeClick()
    return function()
        if not self.id then
            return
        end
        print("WidgetCameraItemWidget: Выбран узел с ID:", self.id)
        self:callHandler("select", self.id)
    end
end

function WidgetCameraItemWidget:onDeleteClick()
    return function()
        if not self.id then
            return
        end
        print("WidgetCameraItemWidget: Запрос на удаление узла с ID:", self.id)
        -- Добавление нового обработчика для удаления в CameraEditLayout
        self:callHandler("delete", self.id) 
    end
end

---@private
function WidgetCameraItemWidget:onOpen()
    self:subscribeEvents()
end

function WidgetCameraItemWidget:subscribeEvents()
    -- Подписка на событие выбора, инициированное другим виджетом (или самой панелью)
    self.events[#self.events + 1] = Lib.subscribeEvent("select_now", function(selectedId)
        if not self.id then
            return
        end
        print("WidgetCameraItemWidget: Обновление визуального состояния. Текущий ID:", self.id, "Выбранный ID:", selectedId)
        local isSelected = (selectedId == self.id)
        
        -- Устанавливаем изображение для обычного состояния (выделен или не выделен)
        local image = isSelected and "asset/Texture/Gui/button_yellow_hover.png" or "asset/Texture/Gui/button_green_nor.png"
        self.btnNode:setNormalImage(image)
        
        -- Визуальный бонус: Если есть отдельные поля, можно изменить цвет фона текста
        -- if self.stIndex then self.stIndex:setBackgroundEnabled(isSelected) end
    end)
end

function WidgetCameraItemWidget:unsubscribeEvents()
    if self.events then
        for _, func in pairs(self.events) do
            func()
        end
        self.events = nil
    end
end

---@private
function WidgetCameraItemWidget:onDestroy()
    self:unsubscribeEvents()
    self.regFuncs = nil
end

--- Регистрация обработчика колбэка
---@param key string Ключ колбэка ("select", "delete" и т.д.)
---@param context any Контекст (self)
---@param func function Функция, которую нужно вызвать
function WidgetCameraItemWidget:registerCallHandler(key, context, func)
    self.regFuncs[key] = { this = context, func = func }
end

--- Вызов зарегистрированного колбэка
---@param key string Ключ колбэка
function WidgetCameraItemWidget:callHandler(key, ...)
    local data = self.regFuncs[key]
    if data then
        local this = data.this
        local func = data.func
        return func(this, key, ...)
    end
end

--- Обновление отображаемой информации
---@param info table Таблица данных узла (index, x, y, z, pitch, yaw, smooth)
function WidgetCameraItemWidget:updateInfo(info)
    self.id = info.index
    
    -- 1. Отображение текста с использованием раздельных полей (более чистый UX)
    if self.stIndex then 
        self.stIndex:setText(string.format("Узел %d:", info.index)) 
    end
    if self.stPos then 
        self.stPos:setText(string.format("Pos: %.2f, %.2f, %.2f", info.x, info.y, info.z)) 
    end
    if self.stRotate then 
        self.stRotate:setText(string.format("Rot: %.2f, %.2f", info.pitch, info.yaw)) 
    end
    if self.stSmooth then
        self.stSmooth:setText(string.format("Smooth: %.2f", info.smooth))
    end
    
    -- 2. Установка состояния выделения
    local selected = self:callHandler("selected", self.id)
    local image = selected and "asset/Texture/Gui/button_yellow_hover.png" or "asset/Texture/Gui/button_green_nor.png"
    self.btnNode:setNormalImage(image)
end

WidgetCameraItemWidget:init()
