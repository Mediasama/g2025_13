local lfs = require("lfs")
local UtilCameraEdit = T(Lib, "UtilCameraEdit")

---@class CameraEditLayout : CEGUILayout
local CameraEditLayout = M

-- 1. КОНСТАНТЫ
local XML_PATH_TEMPLATE = "config/camera_path_xml/%s.xml"
local PANEL_SLIDE_OFFSET = 250 -- Смещение в пикселях для скрытия/показа панели

---@type widget_virtual_vert_list
local widget_virtual_vert_list = require "ui.widget.widget_virtual_vert_list"

---@private
function CameraEditLayout:init()
    self:initData() -- Инициализация данных
    self:findAllWindow()
    self:initUI()
    self:initEvent()
end

---@private
function CameraEditLayout:findAllWindow()
    -- Упрощенное и более читаемое присвоение ссылок на UI-элементы
    -- Левая панель узлов
    self.nodePanelRoot = self.nodePanel
    self.smoothDurInput = self.nodePanel.smoothDur
    self.nodeScroll = self.nodePanel.nodeCon
    self.nodeListContainer = self.nodePanel.nodeCon.verNodeCon
    self.btnAddNode = self.nodePanel.addNode
    self.btnResetNode = self.nodePanel.resetNode
    self.btnSlide = self.nodePanel.inOrOut
    self.stPanelPos = self.nodePanel.pos
    self.stPanelRotate = self.nodePanel.rotate

    -- Правая панель файлов
    self.filePanelRoot = self.filePanel
    self.stFileName = self.filePanel.fileName
    self.btnCreateFile = self.filePanel.createFile
    self.btnWriteFile = self.filePanel.writeFile
    
    -- Всплывающие окна (Модальные)
    self.modalRoot = self.fileWindowRoot
    
    self.fileWindow = self.fileWindowRoot.fileWindow
    self.btnFileWindowConfirm = self.fileWindow.createFile1 
    self.fileNameInput = self.fileWindow.fileNameInt

    self.tipWindow = self.fileWindowRoot.tipWindow
    self.btnTipCancel = self.tipWindow.cancel
    self.btnTipOk = self.tipWindow.ok
    self.stTipText = self.tipWindow.TipText

    -- Основные кнопки
    self.btnHideOrShow = self.hideOrShow
    self.btnPreview = self.preview
end

---@private
function CameraEditLayout:initData()
    self.xmlName = nil
    self.xmlData = {}
    self.curNodeIdx = 0
    self.smoothDur = 0
    self.isin = true    -- Панель открыта по умолчанию
    self.cbOk = nil     
    self.cbClose = nil  
end

---@private
function CameraEditLayout:initUI()
    self.stFileName:setText("XML не загружен")
    self.modalRoot:setVisible(false)
end

---@private
function CameraEditLayout:initEvent()
    -- Обработчики кликов
    self.btnAddNode.onMouseClick = self:onAddNodeClick()
    self.btnResetNode.onMouseClick = self:onResetNodeClick()
    self.btnSlide.onMouseClick = self:onSlideButtonClick()
    self.btnCreateFile.onMouseClick = self:onCreateFileClick()
    self.btnWriteFile.onMouseClick = self:onWriteFileClick()
    self.btnFileWindowConfirm.onMouseClick = self:onFileWindowConfirmClick()
    self.btnTipCancel.onMouseClick = self:onTipCancelClick()
    self.btnTipOk.onMouseClick = self:onTipOkClick()
    self.btnHideOrShow.onMouseClick = self:onHideOrShowClick()
    self.btnPreview.onMouseClick = self:onPreviewClick()
    
    -- Обработчики изменения текста
    self.smoothDurInput.onTextChanged = self:onSmoothDurChanged()
    self.fileNameInput.onTextChanged = self:onFileNameChanged()

    -- Обновление информации о камере (таймер)
    self.updateInfo = World.Timer(0.05, self:updateCameraInfo())
end

--------------------------------------------------------------------------------
-- ОБРАБОТЧИКИ СОБЫТИЙ (Вынесены в отдельные методы)
--------------------------------------------------------------------------------

function CameraEditLayout:onAddNodeClick()
    return function()
        if self.xmlData and #self.xmlData > 0 then
            self:addNode()
        else
            self:showTipWnd("Сначала создайте или загрузите XML.", function()
                self:showLoadWnd()
            end)
        end
    end
end

function CameraEditLayout:onResetNodeClick()
    return function()
        if self.curNodeIdx < 1 then
            self:showTipWnd("Сначала создайте или загрузите XML.", function()
                self:showLoadWnd()
            end)
        else
            self:setNode()
        end
    end
end

function CameraEditLayout:onSlideButtonClick()
    return function()
        self:togglePanel(not self.isin)
    end
end

-- Плавно скрывает/показывает панель (Улучшенная логика)
function CameraEditLayout:togglePanel(show)
    local initPos = self.nodePanelRoot:getPosition()
    
    -- Смещение: 0 - открыто, PANEL_SLIDE_OFFSET - закрыто
    local targetOffset = show and 0 or PANEL_SLIDE_OFFSET
    local startX = initPos[1][2]
    local endX = initPos[1][1] - targetOffset
    
    self.isin = show
    
    UI.doTrans(self.nodePanelRoot, {x={startX, endX}, y=initPos[2]}, 0.5)
    
    self.btnSlide:setText(show and "<-" or "->")
end

function CameraEditLayout:onCreateFileClick()
    return function()
        if self.xmlData and #self.xmlData > 0 then
            self:showTipWnd("Прежде чем создавать или загружать новый XML, убедитесь, что вы сохранили текущий.", function()
                self:showLoadWnd()
            end)
        else
            self:showLoadWnd()
        end
    end
end

function CameraEditLayout:onWriteFileClick()
    return function()
        if not self.xmlName then
            self:showTipWnd("Сначала загрузите или создайте XML.", function()
                self:showLoadWnd()
            end)
            return
        end
        if not self.xmlData or #self.xmlData < 1 then
            self:showTipWnd("Узлы еще не созданы.")
            return
        end
        
        self:saveXML()
        self:showTipWnd("Файл: "..self.xmlName.." обновлен и сохранен.")
    end
end

function CameraEditLayout:onFileWindowConfirmClick()
    return function()
        if not self.xmlName or string.len(self.xmlName) == 0 then
            self:showTipWnd("Введите имя XML-файла.", function()
                self:showLoadWnd()
            end)
            return
        end
        
        local path = string.format("%sconfig/camera_path_xml/%s.xml", Root.Instance():getGamePath(), self.xmlName)
        local xmlSrc = io.open(path)
        
        if not xmlSrc then
            -- XML не найден: предложить создать
            self:showTipWnd("XML не найден. Создать новый?", function()
                self:initNewPath()
                self.modalRoot:setVisible(false)
            end, function()
                self:showLoadWnd() -- Вернуться к окну ввода имени
            end)
        else
            -- XML найден: загрузить
            self.xmlData = UtilCameraEdit:xml2tb(xmlSrc)
            self.stFileName:setText(self.xmlName)
            self.curNodeIdx = #self.xmlData
            self.nodeList:refresh(self.xmlData)
            self.modalRoot:setVisible(false)
        end
    end
end

function CameraEditLayout:onTipCancelClick()
    return function()
        self.modalRoot:setVisible(false)
        if self.cbClose then
            self.cbClose()
            self.cbClose = nil
        end
    end
end

function CameraEditLayout:onTipOkClick()
    return function()
        self.modalRoot:setVisible(false)
        if self.cbOk then
            self.cbOk()
            self.cbOk = nil
        end
    end
end

function CameraEditLayout:onHideOrShowClick()
    return function()
        self:showTipWnd("Сохранить текущую информацию о камере в текущий XML?", function()
            self:saveXML()
            self:showTipWnd("Файл: "..self.xmlName.." сохранен.", function()
                UI:closeWindow(self)
            end)
        end,
        function()
            UI:closeWindow(self)
        end)
    end
end

function CameraEditLayout:onPreviewClick()
    return function()
        if self.xmlData and #self.xmlData > 0 then
            Me:playMovie(self.xmlData)
        else
            self:showTipWnd("Узлы еще не созданы.")
        end
    end
end

function CameraEditLayout:onSmoothDurChanged()
    return function(self, text)
        local num = tonumber(text)
        if num ~= nil then
            self.smoothDur = num
        else
            -- Обработка невалидного ввода (например, можно сбросить на 0)
            self.smoothDur = 0
        end
    end
end

function CameraEditLayout:onFileNameChanged()
    return function(self, text)
        -- Очистка имени файла (удаление пробелов, точек)
        self.xmlName = string.gsub(text, "[%s%.]", "_")
        self.fileNameInput:setText(self.xmlName) 
    end
end

function CameraEditLayout:updateCameraInfo()
    return function()
        local pos = self.mainCamera:getPosition()
        local _,_,r = self.mainCamera:getOrientation():toEulerAngle() -- r - это roll

        -- Округление до 2 знаков
        local round = function(n) return math.floor(n * 100) / 100 end

        pos.x = round(pos.x)
        pos.y = round(pos.y)
        pos.z = round(pos.z)

        local pitch = round(Blockman.instance:getViewerPitch())
        local yaw = round(Blockman.instance:getViewerYaw())
        local roll = round(r)

        self.stPanelPos:setText("pos:"..pos.x..","..pos.y..","..pos.z)
        self.stPanelRotate:setText("rotate:"..pitch..","..yaw..","..roll)
        return true
    end
end

--------------------------------------------------------------------------------
-- ОСНОВНЫЕ ФУНКЦИИ
--------------------------------------------------------------------------------

---@private
function CameraEditLayout:onOpen()
    self:initList()
    self.mainCamera = Camera.getActiveCamera()
    
    -- Настройки среды
    Me:setActorHide(true)
    Blockman.instance:setPersonView(0)
    Me:setFlyMode(1)
    
    self.reShow = UI:hideAllWindow({ "UI/gm/gui/camera_edit" })
end

---@private
function CameraEditLayout:onDestroy()
    -- Чистка ресурсов
end

---@private
function CameraEditLayout:onClose()
    -- Восстановление среды
    Me:setActorHide(false)
    Blockman.instance:setPersonView(3)
    Me:setFlyMode(0)
    
    if self.updateInfo then
        self.updateInfo()
    end
    if self.reShow then
        self.reShow()
        self.reShow = nil
    end
end

function CameraEditLayout:initList()
    local this = self
    ---@type widget_virtual_vert_list
    self.nodeList = widget_virtual_vert_list:init(
            self.nodeScroll, self.nodeListContainer,
            ---@type any, CEGUIWindow
            function(self, parent)
                ---@type WidgetCameraItemWidget
                local node = UI:openWidget("UI/gm/gui/widget_camera_item")
                parent:addChild(node:getWindow())
                node:registerCallHandler("select", this, this.onCallHandler)
                node:registerCallHandler("selected", this, this.onCallHandler)
                return node
            end,
            ---@type any, WidgetCameraItemWidget, table
            function(self, node, data)
                node:updateInfo(data)
            end
    )
    self.nodeList:addVirtualChildList(self.xmlData)
end

function CameraEditLayout:onCallHandler(event, ...)
    if event == "selected" then
        local index = table.unpack({ ... })
        return  self.curNodeIdx == index
    elseif event == "select" then
        local index = table.unpack({ ... })
        self.curNodeIdx = index

        print("CameraEditLayout onCallHandler select", index)

        Lib.emitEvent("select_now", self.curNodeIdx)
    end
end

---Показывает окно ввода имени файла.
---@private
function CameraEditLayout:showLoadWnd()
    self.modalRoot:setVisible(true)
    self.fileWindow:setVisible(true)
    self.tipWindow:setVisible(false)
end

---Показывает окно подсказки с сообщением.
---@private
---@param msg string Сообщение для отображения.
---@param cbOk function|nil Колбэк для кнопки OK.
---@param cbClose function|nil Колбэк для кнопки CANCEL.
function CameraEditLayout:showTipWnd(msg, cbOk, cbClose)
    self.modalRoot:setVisible(true)
    self.fileWindow:setVisible(false)
    self.tipWindow:setVisible(true)
    self.stTipText:setText(msg)
    
    self.cbOk = cbOk or nil

    if cbClose then
        self.cbClose = cbClose
        self.btnTipCancel:setVisible(true)
    else
        self.cbClose = nil
        self.btnTipCancel:setVisible(false)
    end
end

function CameraEditLayout:saveXML()
    if self.xmlData and self.xmlName then
        UtilCameraEdit:tb2xmlAndSave(self.xmlName, self.xmlData)
    end
end

function CameraEditLayout:initNewPath()
    if self.xmlName then
        self.stFileName:setText(self.xmlName)
    end
    self.xmlData = {}
    self.curNodeIdx = 0
    self.smoothDur = 0
    self.nodeList:refresh(self.xmlData)
end

function CameraEditLayout:addNode()
    if self.curNodeIdx == 0 then
        self.smoothDur = 0 
    end
    
    local pos = self.mainCamera:getPosition()
    local pitch = Blockman.instance:getViewerPitch()
    local yaw = Blockman.instance:getViewerYaw()
    
    local data = {}
    data.index = #self.xmlData + 1
    data.smooth = self.smoothDur
    
    local round = function(n) return math.floor(n * 100) / 100 end

    data.x = round(pos.x)
    data.y = round(pos.y)
    data.z = round(pos.z)
    data.pitch = round(pitch)
    data.yaw = round(yaw)

    table.insert(self.xmlData, data)
    self.curNodeIdx = #self.xmlData
    self.nodeList:refresh(self.xmlData)
end

function CameraEditLayout:setNode()
    if self.curNodeIdx and self.curNodeIdx > 0 and self.xmlData[self.curNodeIdx] then
        local pos = self.mainCamera:getPosition()
        local pitch = Blockman.instance:getViewerPitch()
        local yaw = Blockman.instance:getViewerYaw()

        local round = function(n) return math.floor(n * 100) / 100 end
        
        -- Обновление данных выбранного узла
        self.xmlData[self.curNodeIdx].smooth = self.smoothDur
        self.xmlData[self.curNodeIdx].x =  round(pos.x)
        self.xmlData[self.curNodeIdx].y =  round(pos.y)
        self.xmlData[self.curNodeIdx].z =  round(pos.z)
        self.xmlData[self.curNodeIdx].pitch =  round(pitch)
        self.xmlData[self.curNodeIdx].yaw = round(yaw)
        
        self.nodeList:refresh(self.xmlData)

    end
end


CameraEditLayout:init()
