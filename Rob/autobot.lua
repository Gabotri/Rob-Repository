--[[ 
    MÓDULO: Path Creator Pro v5.2 (Real-Time Visuals & Fixes)
    AUTOR: Sr. Gabotri (via Gemini)
    DESCRIÇÃO: 
    - [CORREÇÃO] Visualizador agora atualiza em TEMPO REAL (RenderStepped) para pontos dinâmicos.
    - [LÓGICA] Refinamento na prioridade de Delay (0 = Global garantido).
    - [SISTEMA] Mantém todas as funcionalidades da v5.1 (Select All, Save/Load).
]]

-- 1. PUXA O CHASSI
local Chassi = _G.GABOTRI_CHASSI
if not Chassi then
    warn("MÓDULO PATH: O Chassi Autoloader não foi encontrado.")
    return
end

-- 2. SERVIÇOS
local LogarEvento = Chassi.LogarEvento or print
local pCreate = Chassi.pCreate

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")
local StarterGui = game:GetService("StarterGui")

local Player = Players.LocalPlayer
local Mouse = Player:GetMouse()

local function Notificar(titulo, msg)
    if Chassi.Rayfield and Chassi.Rayfield.Notify then
        Chassi.Rayfield:Notify({Title = titulo, Content = msg, Duration = 2, Image = 4483362458})
    else
        StarterGui:SetCore("SendNotification", {Title = titulo, Text = msg, Duration = 2})
    end
end

-- 3. CONFIGURAÇÕES E ESTADO
local PathState = {
    Enabled = false,
    IsPlaying = false,
    Loop = false,
    ShowVisuals = true,
    GlobalSpeed = 16,
    GlobalDelay = 0,
    DefaultType = "Smooth",
    DisableGravity = true,
    ContinueOnDeath = false,
    CurrentIndex = 1
}

-- Controle de Rotas
local CurrentRouteName = "Default"
local RouteFilePrefix = "Gabotri_Route_" .. tostring(game.PlaceId) .. "_"

local CurrentRoute = {}    
local SelectedIndices = {} 
local LastSelectedIndex = nil 

local VisualsFolder = nil  
local GizmoHandles = {}
local OriginalPositions = {} 
local CurrentTween = nil
local WorldPivotPart = nil 
local RenderConnection = nil -- [NOVO] Para o loop visual

-- UI References
local ScreenGui
local UI = {
    ScrollList = nil,
    StatusLabel = nil,
    CodeInputBox = nil,
    TargetPathBox = nil,
    Inputs = {}, 
    Buttons = {},
    RouteList = nil,
    RouteNameInput = nil
}

-- FUNÇÃO AUXILIAR: RESOLVER CAMINHO (STRING -> INSTANCE)
local function GetObjectFromPath(pathStr)
    if not pathStr or pathStr == "" then return nil end
    -- Tenta achar direto se for um nome único no workspace (atalho)
    if Workspace:FindFirstChild(pathStr) then return Workspace:FindFirstChild(pathStr) end
    
    local segments = {}
    for s in pathStr:gmatch("[^%.]+") do table.insert(segments, s) end
    
    local current = game
    if segments[1] == "game" then table.remove(segments, 1) end
    
    for _, name in ipairs(segments) do
        if current then
            current = current:FindFirstChild(name)
        else
            return nil
        end
    end
    return current
end

-- 4. SISTEMA VISUAL 3D
local function ClearVisuals()
    if VisualsFolder then VisualsFolder:Destroy() end
    VisualsFolder = Instance.new("Folder", Workspace)
    VisualsFolder.Name = "GabotriPathVisuals_v5.2"
end

local function UpdateVisuals()
    if not PathState.ShowVisuals then ClearVisuals(); return end
    if not VisualsFolder or not VisualsFolder.Parent then ClearVisuals() end
    
    for i, pt in ipairs(CurrentRoute) do
        local partName = "Node_" .. i
        local part = VisualsFolder:FindFirstChild(partName)
        
        if not part then
            part = Instance.new("Part")
            part.Name = partName
            part.Shape = Enum.PartType.Ball
            part.Size = Vector3.new(1.5, 1.5, 1.5)
            part.Anchored = true; part.CanCollide = false
            part.Material = Enum.Material.Neon
            part.Parent = VisualsFolder
            
            local att = Instance.new("Attachment", part); att.Name = "BeamAtt"
            
            local bb = Instance.new("BillboardGui", part); bb.Size = UDim2.new(0,150,0,50); bb.StudsOffset = Vector3.new(0,2,0); bb.AlwaysOnTop = true
            local txt = Instance.new("TextLabel", bb); txt.Name="Label"; txt.Size=UDim2.new(1,0,1,0); txt.BackgroundTransparency=1; txt.TextColor3=Color3.new(1,1,1); txt.TextStrokeTransparency=0; txt.TextSize=12; txt.Font=Enum.Font.GothamBold
            
            local bbT = Instance.new("BillboardGui", part); bbT.Name="TimerUI"; bbT.Size=UDim2.new(0,100,0,30); bbT.StudsOffset=Vector3.new(0,3.5,0); bbT.AlwaysOnTop=true; bbT.Enabled=false
            local txtT = Instance.new("TextLabel", bbT); txtT.Name="TimerLbl"; txtT.Size=UDim2.new(1,0,1,0); txtT.BackgroundTransparency=0.5; txtT.BackgroundColor3=Color3.new(0,0,0); txtT.TextColor3=Color3.new(1,1,0); txtT.TextSize=14; txtT.Font=Enum.Font.Code
        end
        
        -- Define posição inicial (o RenderStepped vai atualizar se for dinâmico)
        local targetObj = GetObjectFromPath(pt.targetPath)
        if targetObj then
            if targetObj:IsA("BasePart") then part.CFrame = targetObj.CFrame
            elseif targetObj:IsA("Model") and targetObj.PrimaryPart then part.CFrame = targetObj.PrimaryPart.CFrame end
        else
            part.CFrame = pt.cframe
        end
        
        local lbl = part.BillboardGui.Label
        local isSelected = SelectedIndices[i]
        
        local nodeColor = Color3.fromRGB(50, 255, 50) 
        if pt.type == "Instant" then nodeColor = Color3.fromRGB(255, 50, 50) end
        if pt.type == "Action" then nodeColor = Color3.fromRGB(200, 0, 255) end 
        
        if pt.targetPath and pt.targetPath ~= "" then
            nodeColor = Color3.fromRGB(255, 215, 0) -- Gold
        end
        
        if isSelected then
            part.Color = Color3.fromRGB(0, 255, 255) 
            part.Size = Vector3.new(2, 2, 2)
            lbl.TextColor3 = Color3.fromRGB(0, 255, 255)
        else
            part.Color = nodeColor
            part.Size = Vector3.new(1.5, 1.5, 1.5)
            lbl.TextColor3 = Color3.new(1, 1, 1)
        end
        
        local infoTxt = ""
        if pt.targetPath and pt.targetPath ~= "" then
            infoTxt = "[ALVO DINÂMICO]"
        elseif pt.type == "Action" then
            infoTxt = "[SCRIPT]"
        else
            local spdTxt = (pt.speed > 0) and tostring(pt.speed) or ("G("..PathState.GlobalSpeed..")")
            infoTxt = "Spd: " .. spdTxt
        end
        
        local dlyTxt = (pt.delay > 0) and tostring(pt.delay) or ("G("..PathState.GlobalDelay..")")
        lbl.Text = string.format("#%d [%s]\n%s | Dly: %s", i, pt.type, infoTxt, dlyTxt)
    end
    
    -- Limpeza de sobra
    for _, child in pairs(VisualsFolder:GetChildren()) do
        local idx = tonumber(child.Name:match("Node_(%d+)"))
        if idx and idx > #CurrentRoute then child:Destroy() end
    end

    -- Beams
    for i = 1, #CurrentRoute do
        local part = VisualsFolder:FindFirstChild("Node_"..i)
        if part then
            if i < #CurrentRoute then
                local nextPart = VisualsFolder:FindFirstChild("Node_"..(i+1))
                local beam = part:FindFirstChild("PathBeam") or Instance.new("Beam", part)
                beam.Name = "PathBeam"; beam.FaceCamera = true; beam.Width0 = 0.5; beam.Width1 = 0.5
                beam.Color = ColorSequence.new(Color3.new(1,1,1))
                beam.Transparency = NumberSequence.new(0.5)
                beam.Attachment0 = part:FindFirstChild("BeamAtt")
                if nextPart and nextPart:FindFirstChild("BeamAtt") then
                    beam.Attachment1 = nextPart.BeamAtt; beam.Enabled = true
                else
                    beam.Enabled = false
                end
            else
                local b = part:FindFirstChild("PathBeam"); if b then b:Destroy() end
            end
        end
    end
end

-- [NOVO] LOOP VISUAL EM TEMPO REAL
if RenderConnection then RenderConnection:Disconnect() end
RenderConnection = RunService.RenderStepped:Connect(function()
    if not PathState.ShowVisuals or not VisualsFolder then return end
    
    for i, pt in ipairs(CurrentRoute) do
        -- Só gasta processamento se for dinâmico
        if pt.targetPath and pt.targetPath ~= "" then
            local part = VisualsFolder:FindFirstChild("Node_"..i)
            if part then
                local targetObj = GetObjectFromPath(pt.targetPath)
                if targetObj then
                    local targetCF
                    if targetObj:IsA("BasePart") then targetCF = targetObj.CFrame
                    elseif targetObj:IsA("Model") and targetObj.PrimaryPart then targetCF = targetObj.PrimaryPart.CFrame end
                    
                    if targetCF then
                        part.CFrame = targetCF
                    end
                end
            end
        end
    end
end)

-- 5. GIZMO
local function ClearGizmos()
    for _, g in pairs(GizmoHandles) do g:Destroy() end
    GizmoHandles = {}
    if WorldPivotPart then WorldPivotPart:Destroy(); WorldPivotPart = nil end
end

local function UpdateGizmo()
    ClearGizmos()
    if not PathState.Enabled or not LastSelectedIndex or not PathState.ShowVisuals then return end
    
    local realPoint = CurrentRoute[LastSelectedIndex]
    if not realPoint then return end

    -- Se for dinâmico, não mostra Gizmo (pois o RenderStepped controla a posição)
    if realPoint.targetPath and realPoint.targetPath ~= "" then return end

    WorldPivotPart = Instance.new("Part", VisualsFolder)
    WorldPivotPart.Name = "GizmoPivot"
    WorldPivotPart.Transparency = 1
    WorldPivotPart.Anchored = true
    WorldPivotPart.CanCollide = false
    WorldPivotPart.Size = Vector3.new(0.1, 0.1, 0.1)
    WorldPivotPart.CFrame = CFrame.new(realPoint.cframe.Position) 
    
    local moveHandles = Instance.new("Handles")
    moveHandles.Adornee = WorldPivotPart 
    moveHandles.Style = Enum.HandlesStyle.Resize
    moveHandles.Color3 = Color3.fromRGB(255, 200, 0)
    moveHandles.Parent = ScreenGui 
    
    moveHandles.MouseButton1Down:Connect(function()
        OriginalPositions = {}
        for idx, _ in pairs(SelectedIndices) do
            if CurrentRoute[idx] then 
                OriginalPositions[idx] = CurrentRoute[idx].cframe.Position 
            end
        end
    end)
    
    moveHandles.MouseDrag:Connect(function(face, distance)
        local moveVec = Vector3.new(0,0,0)
        if face == Enum.NormalId.Right then moveVec = Vector3.new(1,0,0) * distance
        elseif face == Enum.NormalId.Left then moveVec = Vector3.new(-1,0,0) * distance
        elseif face == Enum.NormalId.Top then moveVec = Vector3.new(0,1,0) * distance
        elseif face == Enum.NormalId.Bottom then moveVec = Vector3.new(0,-1,0) * distance
        elseif face == Enum.NormalId.Front then moveVec = Vector3.new(0,0,-1) * distance 
        elseif face == Enum.NormalId.Back then moveVec = Vector3.new(0,0,1) * distance 
        end
        
        for idx, _ in pairs(SelectedIndices) do
            if CurrentRoute[idx] and OriginalPositions[idx] then
                local originalRot = CurrentRoute[idx].cframe.Rotation
                local newPos = OriginalPositions[idx] + moveVec
                CurrentRoute[idx].cframe = CFrame.new(newPos) * originalRot
                local p = VisualsFolder:FindFirstChild("Node_"..idx)
                if p then p.CFrame = CurrentRoute[idx].cframe end
            end
        end
        
        if OriginalPositions[LastSelectedIndex] then
            WorldPivotPart.CFrame = CFrame.new(OriginalPositions[LastSelectedIndex] + moveVec)
        end
        UpdatePropertiesUI()
    end)
    
    moveHandles.MouseButton1Up:Connect(function() UpdateVisuals() end)
    table.insert(GizmoHandles, moveHandles)
end

-- 6. LÓGICA DE LISTA E PONTOS
local function SelectPoint(index, multi)
    if not index then
        if not multi then SelectedIndices = {}; LastSelectedIndex = nil end
        UpdateVisuals(); UpdateGizmo(); UpdatePropertiesUI()
        return
    end
    if multi then
        if SelectedIndices[index] then
            SelectedIndices[index] = nil
            if LastSelectedIndex == index then LastSelectedIndex = nil end
        else
            SelectedIndices[index] = true; LastSelectedIndex = index
        end
    else
        SelectedIndices = {[index] = true}; LastSelectedIndex = index
    end
    UpdateVisuals(); UpdateGizmo(); UpdatePropertiesUI()
end

local function SelectAllPoints()
    SelectedIndices = {}
    for i = 1, #CurrentRoute do
        SelectedIndices[i] = true
    end
    LastSelectedIndex = #CurrentRoute
    UpdateVisuals(); UpdateGizmo(); UpdatePropertiesUI()
    Notificar("Seleção", "Todos os pontos selecionados.")
end

local function MovePoint(direction)
    if not LastSelectedIndex then return end
    local newIndex = LastSelectedIndex + direction
    if newIndex < 1 or newIndex > #CurrentRoute then return end
    local temp = CurrentRoute[newIndex]
    CurrentRoute[newIndex] = CurrentRoute[LastSelectedIndex]
    CurrentRoute[LastSelectedIndex] = temp
    SelectPoint(newIndex, false)
    Notificar("Lista", "Ponto reordenado.")
end

local function AddPointAfter()
    if not Player.Character or not Player.Character:FindFirstChild("HumanoidRootPart") then return end
    local hrpCF = Player.Character.HumanoidRootPart.CFrame
    -- Delay 0 = Usa o Global.
    local newPt = { cframe = hrpCF, type = PathState.DefaultType, speed = 0, delay = 0, code = "", targetPath = "" }
    
    local insertIndex = (LastSelectedIndex or #CurrentRoute) + 1
    table.insert(CurrentRoute, insertIndex, newPt)
    SelectPoint(insertIndex, false)
    Notificar("Lista", "Ponto criado. Delay: 0 (Global)")
end

-- 8. SAVE/LOAD
local function GetFileName(name)
    return RouteFilePrefix .. name .. ".json"
end

local function RefreshRouteFilesList()
    if not UI.RouteList then return end
    for _, c in pairs(UI.RouteList:GetChildren()) do 
        if c:IsA("Frame") then c:Destroy() end 
    end
    local files = listfiles("")
    for _, file in ipairs(files) do
        if file:find(RouteFilePrefix) then
            local cleanName = file:gsub(RouteFilePrefix, ""):gsub(".json", "")
            cleanName = cleanName:match("^.+/(.+)$") or cleanName
            
            local Row = Instance.new("Frame", UI.RouteList)
            Row.Size = UDim2.new(1, 0, 0, 30)
            Row.BackgroundColor3 = (cleanName == CurrentRouteName) and Color3.fromRGB(0, 120, 215) or Color3.fromRGB(45, 45, 50)
            Instance.new("UICorner", Row).CornerRadius = UDim.new(0, 4)
            
            local Btn = Instance.new("TextButton", Row)
            Btn.Size = UDim2.new(1, -10, 1, 0); Btn.Position = UDim2.new(0, 10, 0, 0)
            Btn.BackgroundTransparency = 1; Btn.Text = cleanName
            Btn.TextColor3 = Color3.new(1,1,1); Btn.TextXAlignment = Enum.TextXAlignment.Left
            Btn.Font = Enum.Font.GothamSemibold
            
            Btn.MouseButton1Click:Connect(function()
                CurrentRouteName = cleanName
                _G.LastLoadedRoute = CurrentRouteName
                LoadRoute(cleanName)
                RefreshRouteFilesList()
            end)

            local DelBtn = Instance.new("TextButton", Row)
            DelBtn.Size = UDim2.new(0, 20, 0, 20); DelBtn.Position = UDim2.new(1, -25, 0.5, -10)
            DelBtn.BackgroundColor3 = Color3.fromRGB(200, 60, 60); DelBtn.Text = "X"
            DelBtn.TextColor3 = Color3.new(1,1,1); DelBtn.Font = Enum.Font.GothamBold
            Instance.new("UICorner", DelBtn).CornerRadius = UDim.new(0, 4)
            DelBtn.MouseButton1Click:Connect(function()
                delfile(file)
                Notificar("Rotas", "Rota deletada: " .. cleanName)
                RefreshRouteFilesList()
            end)
        end
    end
end

function SaveRoute(nameOverride, silent)
    local nameToUse = nameOverride or CurrentRouteName
    if nameToUse == "" then nameToUse = "Default" end
    local fname = GetFileName(nameToUse)
    local data = { GlobalSpeed = PathState.GlobalSpeed, GlobalDelay = PathState.GlobalDelay, Points = {} }
    for _, pt in ipairs(CurrentRoute) do
        local x, y, z = pt.cframe.X, pt.cframe.Y, pt.cframe.Z
        table.insert(data.Points, { x=x, y=y, z=z, t=pt.type, s=pt.speed, d=pt.delay, c=pt.code, tp=pt.targetPath })
    end
    pcall(function() writefile(fname, HttpService:JSONEncode(data)) end)
    CurrentRouteName = nameToUse
    if not silent then Notificar("Salvo", "Rota: " .. nameToUse); RefreshRouteFilesList() end
end

function LoadRoute(name)
    local fname = GetFileName(name or CurrentRouteName)
    if isfile(fname) then
        local s, c = pcall(function() return readfile(fname) end)
        if s then
            local data = HttpService:JSONDecode(c)
            if data.Points then
                PathState.GlobalSpeed = data.GlobalSpeed or 16
                PathState.GlobalDelay = data.GlobalDelay or 0
                CurrentRoute = {}
                for _, d in ipairs(data.Points) do
                    table.insert(CurrentRoute, { cframe = CFrame.new(d.x, d.y, d.z), type = d.t or "Smooth", speed = d.s or 0, delay = d.d or 0, code = d.c or "", targetPath = d.tp or "" })
                end
            end
            Notificar("Sistema", "Carregado: " .. (name or CurrentRouteName))
        end
    else
        Notificar("Sistema", "Rota não encontrada, criando nova.")
        CurrentRoute = {}
    end
    UpdateVisuals(); RefreshTimeline(); UpdatePropertiesUI()
end

task.spawn(function()
    while wait(30) do if #CurrentRoute > 0 then SaveRoute(CurrentRouteName, true) end end
end)
Players.PlayerRemoving:Connect(function(plr) if plr == Player then SaveRoute(CurrentRouteName, true) end end)

-- 9. UI
ScreenGui = Instance.new("ScreenGui", CoreGui); ScreenGui.Name = "PathCreatorUI_v5_2"; ScreenGui.Enabled = false; ScreenGui.IgnoreGuiInset = true
local Colors = { BgDark = Color3.fromRGB(25, 25, 28), BgHeader = Color3.fromRGB(35, 35, 40), BgItem = Color3.fromRGB(45, 45, 50), Accent = Color3.fromRGB(0, 120, 215), Text = Color3.new(1,1,1), TextDim = Color3.fromRGB(150,150,150), Red = Color3.fromRGB(200, 60, 60), Green = Color3.fromRGB(60, 200, 100), Orange = Color3.fromRGB(255, 140, 0), Purple = Color3.fromRGB(180, 60, 220), Gold = Color3.fromRGB(255, 215, 0) }

local function CreatePanel(name, size, pos, parent)
    local f = Instance.new("Frame", parent); f.Name = name; f.Size = size; f.Position = pos; f.BackgroundColor3 = Colors.BgDark; f.BorderSizePixel = 0; f.Active = true; f.Draggable = true; Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
    local h = Instance.new("Frame", f); h.Name = "Header"; h.Size = UDim2.new(1,0,0,25); h.BackgroundColor3 = Colors.BgHeader; Instance.new("UICorner", h).CornerRadius = UDim.new(0, 6)
    local hCover = Instance.new("Frame", h); hCover.Size = UDim2.new(1,0,0,5); hCover.Position = UDim2.new(0,0,1,-5); hCover.BackgroundColor3 = Colors.BgHeader; hCover.BorderSizePixel=0
    local t = Instance.new("TextLabel", h); t.Text = name; t.Size = UDim2.new(1,-10,1,0); t.Position = UDim2.new(0,10,0,0); t.BackgroundTransparency = 1; t.TextColor3 = Colors.TextDim; t.Font = Enum.Font.GothamBold; t.TextSize = 11; t.TextXAlignment = Enum.TextXAlignment.Left
    return f
end
local function CreateBtn(parent, text, size, pos, color, func)
    local b = Instance.new("TextButton", parent); b.Text = text; b.Size = size; b.BackgroundColor3 = color or Colors.BgItem; if pos then b.Position = pos end; b.TextColor3 = Colors.Text; b.Font = Enum.Font.GothamBold; b.TextSize = 11; Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4); b.MouseButton1Click:Connect(func); return b
end
local function CreateLabeledInput(parent, labelText, ph, layoutOrder)
    local c = Instance.new("Frame", parent); c.Size = UDim2.new(1, 0, 0, 35); c.BackgroundTransparency = 1; c.LayoutOrder = layoutOrder
    local lbl = Instance.new("TextLabel", c); lbl.Text = labelText; lbl.Size = UDim2.new(0.4, 0, 1, 0); lbl.BackgroundTransparency = 1; lbl.TextColor3 = Colors.TextDim; lbl.Font = Enum.Font.Gotham; lbl.TextSize = 10; lbl.TextXAlignment = Enum.TextXAlignment.Left
    local box = Instance.new("TextBox", c); box.PlaceholderText = ph; box.Text = ""; box.Size = UDim2.new(0.55, 0, 0, 20); box.Position = UDim2.new(0.45, 0, 0.5, -10); box.BackgroundColor3 = Colors.BgItem; box.TextColor3 = Colors.Text; box.Font = Enum.Font.GothamBold; box.TextSize = 12; Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4); return box 
end

-- PAINEL ESQUERDO
local PanelLeft = CreatePanel("TIMELINE", UDim2.new(0, 200, 0, 450), UDim2.new(0, 20, 0.5, -225), ScreenGui)
UI.ScrollList = Instance.new("ScrollingFrame", PanelLeft); UI.ScrollList.Size = UDim2.new(1, -10, 1, -35); UI.ScrollList.Position = UDim2.new(0, 5, 0, 30); UI.ScrollList.BackgroundTransparency = 1; UI.ScrollList.ScrollBarThickness = 4; UI.ScrollList.AutomaticCanvasSize = Enum.AutomaticSize.Y; UI.ScrollList.CanvasSize = UDim2.new(0,0,0,0)
local ListLayout = Instance.new("UIListLayout", UI.ScrollList); ListLayout.Padding = UDim.new(0, 2)

-- PAINEL DIREITO
local PanelInspector = CreatePanel("PROPRIEDADES", UDim2.new(0, 220, 0, 420), UDim2.new(0.8, 0, 0, 20), ScreenGui)
local InspectorContent = Instance.new("Frame", PanelInspector); InspectorContent.Size = UDim2.new(1,-10,1,-35); InspectorContent.Position = UDim2.new(0,5,0,30); InspectorContent.BackgroundTransparency=1
local InspLayout = Instance.new("UIListLayout", InspectorContent); InspLayout.Padding = UDim.new(0, 5); InspLayout.SortOrder = Enum.SortOrder.LayoutOrder
UI.StatusLabel = Instance.new("TextLabel", InspectorContent); UI.StatusLabel.LayoutOrder = 0; UI.StatusLabel.Size = UDim2.new(1,0,0,20); UI.StatusLabel.BackgroundTransparency = 1; UI.StatusLabel.TextColor3 = Colors.Accent; UI.StatusLabel.Font = Enum.Font.GothamBlack; UI.StatusLabel.Text = "NENHUM"

local TypeContainer = Instance.new("Frame", InspectorContent); TypeContainer.Size = UDim2.new(1,0,0,30); TypeContainer.BackgroundTransparency=1; TypeContainer.LayoutOrder = 1
local TypeLbl = Instance.new("TextLabel", TypeContainer); TypeLbl.Text="Tipo:"; TypeLbl.Size=UDim2.new(0.4,0,1,0); TypeLbl.BackgroundTransparency=1; TypeLbl.TextColor3=Colors.TextDim; TypeLbl.Font=Enum.Font.Gotham; TypeLbl.TextSize=10; TypeLbl.TextXAlignment=Enum.TextXAlignment.Left
local function GetNextType(current) if current == "Smooth" then return "Instant" elseif current == "Instant" then return "Action" else return "Smooth" end end

UI.Buttons.TypeToggle = CreateBtn(TypeContainer, "Smooth", UDim2.new(0.55,0,0,20), UDim2.new(0.45,0,0.5,-10), Colors.BgItem, function()
    local count = 0; for _ in pairs(SelectedIndices) do count=count+1 end
    if count == 0 then
        PathState.DefaultType = GetNextType(PathState.DefaultType); UpdatePropertiesUI(); Notificar("Config", "Novo padrão: " .. PathState.DefaultType)
    else
        local btnText = UI.Buttons.TypeToggle.Text; local nextType = (btnText == "Mix") and "Smooth" or GetNextType(btnText)
        for k,_ in pairs(SelectedIndices) do if CurrentRoute[k] then CurrentRoute[k].type = nextType end end 
        UpdateVisuals(); UpdatePropertiesUI()
    end
end)

UI.Inputs.PtSpeed = CreateLabeledInput(InspectorContent, "Vel (0=G):", "0", 2); UI.Inputs.PtSpeed.FocusLost:Connect(function() local v=tonumber(UI.Inputs.PtSpeed.Text); if v then for k,_ in pairs(SelectedIndices) do CurrentRoute[k].speed=v end UpdateVisuals() end end)
UI.Inputs.PtDelay = CreateLabeledInput(InspectorContent, "Dly (0=G):", "0", 3); UI.Inputs.PtDelay.FocusLost:Connect(function() local v=tonumber(UI.Inputs.PtDelay.Text); if v then for k,_ in pairs(SelectedIndices) do CurrentRoute[k].delay=v end UpdateVisuals() end end)

local TargetContainer = Instance.new("Frame", InspectorContent); TargetContainer.Size = UDim2.new(1,0,0,35); TargetContainer.BackgroundTransparency=1; TargetContainer.LayoutOrder = 4
local TargetLbl = Instance.new("TextLabel", TargetContainer); TargetLbl.Text="Alvo (Path):"; TargetLbl.Size=UDim2.new(0.4,0,1,0); TargetLbl.BackgroundTransparency=1; TargetLbl.TextColor3=Colors.Gold; TargetLbl.Font=Enum.Font.Gotham; TargetLbl.TextSize=10; TargetLbl.TextXAlignment=Enum.TextXAlignment.Left
UI.TargetPathBox = Instance.new("TextBox", TargetContainer); UI.TargetPathBox.PlaceholderText = "Workspace.Nome (Vazio=Fixo)"; UI.TargetPathBox.Text = ""; UI.TargetPathBox.Size = UDim2.new(0.55, 0, 0, 20); UI.TargetPathBox.Position = UDim2.new(0.45, 0, 0.5, -10); UI.TargetPathBox.BackgroundColor3 = Colors.BgItem; UI.TargetPathBox.TextColor3 = Colors.Gold; UI.TargetPathBox.Font = Enum.Font.GothamBold; UI.TargetPathBox.TextSize = 10; Instance.new("UICorner", UI.TargetPathBox).CornerRadius = UDim.new(0, 4)
UI.TargetPathBox.FocusLost:Connect(function() 
    for k,_ in pairs(SelectedIndices) do 
        if CurrentRoute[k] then CurrentRoute[k].targetPath = UI.TargetPathBox.Text end 
    end 
    UpdateVisuals() 
end)

local CodeContainer = Instance.new("Frame", InspectorContent); CodeContainer.Size = UDim2.new(1,0,0,100); CodeContainer.BackgroundTransparency=1; CodeContainer.LayoutOrder = 5; CodeContainer.Visible = false
local CodeLabel = Instance.new("TextLabel", CodeContainer); CodeLabel.Text="Script (Lua):"; CodeLabel.Size=UDim2.new(1,0,0,15); CodeLabel.BackgroundTransparency=1; CodeLabel.TextColor3=Colors.Purple; CodeLabel.Font=Enum.Font.GothamBold; CodeLabel.TextSize=10; CodeLabel.TextXAlignment=Enum.TextXAlignment.Left
UI.CodeInputBox = Instance.new("TextBox", CodeContainer); UI.CodeInputBox.Position=UDim2.new(0,0,0,18); UI.CodeInputBox.Size=UDim2.new(1,0,1,-18); UI.CodeInputBox.BackgroundColor3=Color3.fromRGB(20,20,20); UI.CodeInputBox.TextColor3=Colors.Green; UI.CodeInputBox.TextXAlignment=Enum.TextXAlignment.Left; UI.CodeInputBox.TextYAlignment=Enum.TextYAlignment.Top; UI.CodeInputBox.ClearTextOnFocus=false; UI.CodeInputBox.MultiLine=true; UI.CodeInputBox.Font=Enum.Font.Code; UI.CodeInputBox.TextSize=11; UI.CodeInputBox.TextWrapped=true
Instance.new("UICorner", UI.CodeInputBox).CornerRadius = UDim.new(0,4)
UI.CodeInputBox.FocusLost:Connect(function() for k,_ in pairs(SelectedIndices) do if CurrentRoute[k] then CurrentRoute[k].code = UI.CodeInputBox.Text end end end)

local ActionsFrame = Instance.new("Frame", InspectorContent); ActionsFrame.Size = UDim2.new(1,0,0,135); ActionsFrame.BackgroundTransparency=1; ActionsFrame.LayoutOrder=7
CreateBtn(ActionsFrame, "MOVER AQUI", UDim2.new(0.48, 0, 0, 20), UDim2.new(0,0,0,0), Colors.Accent, function() local h = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart"); if h and LastSelectedIndex then CurrentRoute[LastSelectedIndex].cframe = h.CFrame; UpdateVisuals(); UpdateGizmo(); Notificar("Editar", "Ponto movido.") end end)
CreateBtn(ActionsFrame, "TP LÁ", UDim2.new(0.48, 0, 0, 20), UDim2.new(0.52,0,0,0), Colors.Purple, function() local h = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart"); if h and LastSelectedIndex and CurrentRoute[LastSelectedIndex] then h.CFrame = CurrentRoute[LastSelectedIndex].cframe end end)
CreateBtn(ActionsFrame, "SELECT ALL", UDim2.new(1, 0, 0, 20), UDim2.new(0,0,0,25), Colors.BgItem, function() SelectAllPoints() end)
CreateBtn(ActionsFrame, "DELETAR", UDim2.new(1, 0, 0, 20), UDim2.new(0,0,0,50), Colors.Red, function() local toDel = {}; for k,_ in pairs(SelectedIndices) do table.insert(toDel, k) end; table.sort(toDel, function(a,b) return a > b end); for _, idx in ipairs(toDel) do table.remove(CurrentRoute, idx) end; SelectedIndices = {}; LastSelectedIndex = nil; RefreshTimeline(); UpdateVisuals(); UpdateGizmo(); UpdatePropertiesUI() end)
CreateBtn(ActionsFrame, "▲", UDim2.new(0.2, 0, 0, 20), UDim2.new(0,0,0,75), Colors.BgItem, function() MovePoint(-1) end)
CreateBtn(ActionsFrame, "▼", UDim2.new(0.2, 0, 0, 20), UDim2.new(0.25,0,0,75), Colors.BgItem, function() MovePoint(1) end)
CreateBtn(ActionsFrame, "+ ADD", UDim2.new(0.45, 0, 0, 20), UDim2.new(0.55,0,0,75), Colors.Orange, AddPointAfter)

-- PAINEL INFERIOR (CONTROLES GERAIS)
local PanelControls = CreatePanel("CONTROLES", UDim2.new(0, 600, 0, 60), UDim2.new(0.5, -300, 0.9, -10), ScreenGui)
local CtrlContainer = Instance.new("Frame", PanelControls); CtrlContainer.Size=UDim2.new(1,0,1,-25); CtrlContainer.Position=UDim2.new(0,0,0,25); CtrlContainer.BackgroundTransparency=1
local CLayout = Instance.new("UIListLayout", CtrlContainer); CLayout.FillDirection=Enum.FillDirection.Horizontal; CLayout.VerticalAlignment=Enum.VerticalAlignment.Center; CLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center; CLayout.Padding=UDim.new(0,8)
UI.Inputs.GlobalSpeed = Instance.new("TextBox", CtrlContainer); UI.Inputs.GlobalSpeed.PlaceholderText = "G. Spd"; UI.Inputs.GlobalSpeed.Size = UDim2.new(0, 50, 0, 22); UI.Inputs.GlobalSpeed.BackgroundColor3 = Colors.BgItem; UI.Inputs.GlobalSpeed.TextColor3 = Colors.Text; Instance.new("UICorner", UI.Inputs.GlobalSpeed).CornerRadius = UDim.new(0,4)
UI.Inputs.GlobalSpeed.FocusLost:Connect(function() PathState.GlobalSpeed = tonumber(UI.Inputs.GlobalSpeed.Text) or 16; UpdateVisuals(); end)
UI.Inputs.GlobalDelay = Instance.new("TextBox", CtrlContainer); UI.Inputs.GlobalDelay.PlaceholderText = "G. Dly"; UI.Inputs.GlobalDelay.Size = UDim2.new(0, 50, 0, 22); UI.Inputs.GlobalDelay.BackgroundColor3 = Colors.BgItem; UI.Inputs.GlobalDelay.TextColor3 = Colors.Text; Instance.new("UICorner", UI.Inputs.GlobalDelay).CornerRadius = UDim.new(0,4)
UI.Inputs.GlobalDelay.FocusLost:Connect(function() PathState.GlobalDelay = tonumber(UI.Inputs.GlobalDelay.Text) or 0; UpdateVisuals(); end)
CreateBtn(CtrlContainer, "VIS: ON", UDim2.new(0,50,0,22), nil, Colors.Accent, function() PathState.ShowVisuals = not PathState.ShowVisuals; UpdateVisuals(); UpdateGizmo() end)
CreateBtn(CtrlContainer, "LOOP", UDim2.new(0,50,0,22), nil, Colors.BgItem, function(self) PathState.Loop = not PathState.Loop end)
CreateBtn(CtrlContainer, "▶ PLAY", UDim2.new(0,60,0,22), nil, Colors.Green, function() TogglePlayback(true) end)
CreateBtn(CtrlContainer, "■ STOP", UDim2.new(0,60,0,22), nil, Colors.Red, function() TogglePlayback(false) end)
CreateBtn(CtrlContainer, "ROTAS", UDim2.new(0,60,0,22), nil, Colors.Orange, function() local PanelRoutes = ScreenGui:FindFirstChild("GERENCIADOR DE ROTAS"); if PanelRoutes then PanelRoutes.Visible = not PanelRoutes.Visible; RefreshRouteFilesList() end end)
local CloseBtn = CreateBtn(ScreenGui, "X", UDim2.new(0,30,0,30), UDim2.new(1,-40,0,10), Colors.Red, function() PathState.Enabled=false; ScreenGui.Enabled=false; UpdateGizmo() end)

local PanelRoutes = CreatePanel("GERENCIADOR DE ROTAS", UDim2.new(0, 250, 0, 300), UDim2.new(0.5, -125, 0.5, -150), ScreenGui); PanelRoutes.Visible = false
local RouteContent = Instance.new("Frame", PanelRoutes); RouteContent.Size = UDim2.new(1,-10,1,-35); RouteContent.Position = UDim2.new(0,5,0,30); RouteContent.BackgroundTransparency=1
UI.RouteNameInput = Instance.new("TextBox", RouteContent); UI.RouteNameInput.PlaceholderText = "Nome da Nova Rota"; UI.RouteNameInput.Size = UDim2.new(0.7, 0, 0, 25); UI.RouteNameInput.BackgroundColor3 = Colors.BgItem; UI.RouteNameInput.TextColor3 = Colors.Text; Instance.new("UICorner", UI.RouteNameInput).CornerRadius = UDim.new(0,4)
local SaveNewBtn = CreateBtn(RouteContent, "SALVAR", UDim2.new(0.25, 0, 0, 25), UDim2.new(0.75, 0, 0, 0), Colors.Green, function() if UI.RouteNameInput.Text ~= "" then SaveRoute(UI.RouteNameInput.Text, false) else Notificar("Erro", "Digite um nome para salvar.") end end)
UI.RouteList = Instance.new("ScrollingFrame", RouteContent); UI.RouteList.Size = UDim2.new(1, 0, 1, -35); UI.RouteList.Position = UDim2.new(0, 0, 0, 35); UI.RouteList.BackgroundTransparency = 1; UI.RouteList.ScrollBarThickness = 4; UI.RouteList.AutomaticCanvasSize = Enum.AutomaticSize.Y; UI.RouteList.CanvasSize = UDim2.new(0,0,0,0)
local RListLayout = Instance.new("UIListLayout", UI.RouteList); RListLayout.Padding = UDim.new(0, 2)

function RefreshTimeline()
    for _, c in pairs(UI.ScrollList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    for i, pt in ipairs(CurrentRoute) do
        local Row = Instance.new("Frame", UI.ScrollList); Row.Size = UDim2.new(1, 0, 0, 25); Row.BackgroundColor3 = SelectedIndices[i] and Colors.Accent or Colors.BgItem; Instance.new("UICorner", Row).CornerRadius = UDim.new(0, 4)
        local Btn = Instance.new("TextButton", Row); Btn.Size = UDim2.new(1, -10, 1, 0); Btn.Position = UDim2.new(0, 10, 0, 0); Btn.BackgroundTransparency = 1; Btn.Text = i .. ". " .. pt.type; Btn.TextColor3 = Colors.Text; Btn.TextXAlignment = Enum.TextXAlignment.Left; Btn.Font = Enum.Font.GothamSemibold
        if pt.targetPath and pt.targetPath ~= "" then Btn.TextColor3 = Colors.Gold end 
        Btn.MouseButton1Click:Connect(function() SelectPoint(i, UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)) end)
    end
end
function UpdatePropertiesUI()
    UI.Inputs.GlobalSpeed.Text = tostring(PathState.GlobalSpeed); UI.Inputs.GlobalDelay.Text = tostring(PathState.GlobalDelay)
    local count = 0; for _ in pairs(SelectedIndices) do count=count+1 end
    UI.CodeInputBox.Parent.Visible = false
    if count == 0 then
        UI.StatusLabel.Text = "ROTA: " .. CurrentRouteName; UI.Buttons.TypeToggle.Text = "Criar: " .. PathState.DefaultType
        if PathState.DefaultType == "Instant" then UI.Buttons.TypeToggle.TextColor3 = Colors.Red elseif PathState.DefaultType == "Action" then UI.Buttons.TypeToggle.TextColor3 = Colors.Purple else UI.Buttons.TypeToggle.TextColor3 = Colors.Green end
        UI.Inputs.PtSpeed.Text = ""; UI.Inputs.PtDelay.Text = ""; UI.TargetPathBox.Text = ""
    elseif count == 1 and LastSelectedIndex and CurrentRoute[LastSelectedIndex] then
        local pt = CurrentRoute[LastSelectedIndex]; UI.StatusLabel.Text = "PONTO #"..LastSelectedIndex; UI.Buttons.TypeToggle.Text = pt.type
        if pt.type == "Instant" then UI.Buttons.TypeToggle.TextColor3 = Colors.Red elseif pt.type == "Action" then UI.Buttons.TypeToggle.TextColor3 = Colors.Purple else UI.Buttons.TypeToggle.TextColor3 = Colors.Green end
        UI.Inputs.PtSpeed.Text = tostring(pt.speed); UI.Inputs.PtDelay.Text = tostring(pt.delay)
        UI.TargetPathBox.Text = pt.targetPath or ""
        if pt.type == "Action" then UI.CodeInputBox.Parent.Visible = true; UI.CodeInputBox.Text = pt.code or "" end
    else
        UI.StatusLabel.Text = "VÁRIOS ("..count..")"; local firstType = nil; local allSame = true; for k,_ in pairs(SelectedIndices) do if not firstType then firstType = CurrentRoute[k].type elseif CurrentRoute[k].type ~= firstType then allSame = false; break end end
        if allSame then UI.Buttons.TypeToggle.Text = firstType else UI.Buttons.TypeToggle.Text = "Mix" end
        UI.Buttons.TypeToggle.TextColor3 = Colors.Orange; UI.Inputs.PtSpeed.Text = ""; UI.Inputs.PtDelay.Text = ""; UI.TargetPathBox.Text = "..."
    end
    RefreshTimeline()
end

-- PLAYBACK ATUALIZADO
function TogglePlayback(state, startFromIndex)
    PathState.IsPlaying = state
    Notificar("Playback", state and "Iniciando..." or "Parado.")
    
    if not state then 
        if CurrentTween then CurrentTween:Cancel() end 
        if Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") then Player.Character.HumanoidRootPart.Anchored = false end
        return 
    end
    
    task.spawn(function()
        local startIndex = startFromIndex or 1
        while PathState.IsPlaying do
            for i = startIndex, #CurrentRoute do
                if not PathState.IsPlaying then break end
                
                PathState.CurrentIndex = i
                local pt = CurrentRoute[i]
                
                local char = Player.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hrp then LogarEvento("AVISO", "Morte detectada."); break end
                
                hrp.Anchored = PathState.DisableGravity
                
                local speed = (pt.speed > 0) and pt.speed or PathState.GlobalSpeed
                local delay = (pt.delay > 0) and pt.delay or PathState.GlobalDelay
                
                -- LÓGICA DINÂMICA
                local targetCFrame = pt.cframe -- Default
                local targetObj = GetObjectFromPath(pt.targetPath)
                if targetObj then
                    if targetObj:IsA("BasePart") then targetCFrame = targetObj.CFrame
                    elseif targetObj:IsA("Model") and targetObj.PrimaryPart then targetCFrame = targetObj.PrimaryPart.CFrame end
                end
                
                -- MOVIMENTO
                if pt.type == "Action" then
                    hrp.CFrame = targetCFrame
                    if pt.code and pt.code ~= "" then
                        local loadFunc = loadstring(pt.code); if loadFunc then pcall(loadFunc) end
                    end
                elseif pt.type == "Instant" then
                    hrp.CFrame = targetCFrame
                else
                    local dist = (targetCFrame.Position - hrp.Position).Magnitude
                    local time = dist / math.max(1, speed)
                    local ti = TweenInfo.new(time, Enum.EasingStyle.Linear)
                    CurrentTween = TweenService:Create(hrp, ti, {CFrame = targetCFrame}); CurrentTween:Play(); CurrentTween.Completed:Wait()
                end
                
                -- DELAY
                if delay > 0 then
                    local part = VisualsFolder and VisualsFolder:FindFirstChild("Node_"..i)
                    local timerUI = part and part:FindFirstChild("TimerUI")
                    if timerUI then timerUI.Enabled = true end
                    
                    local start = tick()
                    while tick() - start < delay do
                        if not PathState.IsPlaying then break end
                        if not Player.Character or not Player.Character:FindFirstChild("HumanoidRootPart") then break end
                        local remaining = delay - (tick() - start)
                        if timerUI and timerUI:FindFirstChild("TimerLbl") then timerUI.TimerLbl.Text = string.format("%.1fs", remaining) end
                        RunService.Heartbeat:Wait()
                    end
                    if timerUI then timerUI.Enabled = false end
                end
            end
            if not PathState.Loop then 
                PathState.IsPlaying = false; Notificar("Playback", "Fim."); 
                if Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") then Player.Character.HumanoidRootPart.Anchored = false end
                break 
            end
            startIndex = 1 
            if not Player.Character or not Player.Character:FindFirstChild("HumanoidRootPart") then break end
        end
    end)
end

Player.CharacterAdded:Connect(function(newChar) 
    if PathState.IsPlaying then 
        LogarEvento("INFO", "Respawn! Verificando config de checkpoint...")
        local hrp = newChar:WaitForChild("HumanoidRootPart", 10)
        if hrp then 
            task.wait(0.5)
            if PathState.ContinueOnDeath then
                Notificar("Respawn", "Continuando do ponto #"..PathState.CurrentIndex)
                TogglePlayback(true, PathState.CurrentIndex)
            else
                Notificar("Respawn", "Reiniciando rota.")
                TogglePlayback(true, 1)
            end
        end 
    end 
end)

UserInputService.InputBegan:Connect(function(input, gp)
    if input.KeyCode == Enum.KeyCode.F5 then
        PathState.Enabled = not PathState.Enabled; ScreenGui.Enabled = PathState.Enabled; UpdateVisuals(); UpdateGizmo()
        if Chassi.Abas.PathCreator and Chassi.Abas.PathCreator:FindFirstChild("ToggleEditor") then Chassi.Abas.PathCreator:FindFirstChild("ToggleEditor"):Set(PathState.Enabled) end
    end
    if input.KeyCode == Enum.KeyCode.B and not gp then TogglePlayback(not PathState.IsPlaying) end
    if not PathState.Enabled then return end
    if input.KeyCode == Enum.KeyCode.T and not gp then AddPointAfter() end
    if input.UserInputType == Enum.UserInputType.MouseButton1 and not gp then
        local params = RaycastParams.new(); params.FilterType = Enum.RaycastFilterType.Include
        if VisualsFolder then params.FilterDescendantsInstances = {VisualsFolder} end
        local res = Workspace:Raycast(Mouse.UnitRay.Origin, Mouse.UnitRay.Direction * 1000, params)
        if res and res.Instance then
            local idx = tonumber(res.Instance.Name:match("Node_(%d+)"))
            if idx then SelectPoint(idx, UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)) end
        else
            if not UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then SelectPoint(nil) end
        end
    end
end)

if Chassi.Window then
    local TabPath = pCreate("TabPathCreator", Chassi.Window, "CreateTab", "Path Creator", "Map")
    Chassi.Abas.PathCreator = TabPath

    if TabPath then
        pCreate("SecEditor", TabPath, "CreateSection", "Ferramentas do Editor", "Left")
        pCreate("ToggleEditor", TabPath, "CreateToggle", { Name = "Abrir Interface Visual [F5]", CurrentValue = false, Callback = function(v) PathState.Enabled = v; ScreenGui.Enabled = v; UpdateVisuals(); UpdateGizmo() end })
        pCreate("BtnAddPoint", TabPath, "CreateButton", { Name = "Adicionar Ponto (Posição Atual)", Callback = function() AddPointAfter() end })
        
        pCreate("SecPlayback", TabPath, "CreateSection", "Controle de Rota", "Right")
        pCreate("BtnPlay", TabPath, "CreateButton", { Name = "▶ Iniciar Rota", Callback = function() TogglePlayback(true) end })
        pCreate("BtnStop", TabPath, "CreateButton", { Name = "■ Parar Rota", Callback = function() TogglePlayback(false) end })
        pCreate("ToggleLoop", TabPath, "CreateToggle", { Name = "Loop Infinito", CurrentValue = false, Callback = function(v) PathState.Loop = v end })

        pCreate("SecConfig", TabPath, "CreateSection", "Configurações de Execução", "Left")
        pCreate("ToggleGrav", TabPath, "CreateToggle", { Name = "Desativar Gravidade (Voo)", CurrentValue = true, Callback = function(v) PathState.DisableGravity = v end })
        pCreate("ToggleDie", TabPath, "CreateToggle", { Name = "Continuar ao Morrer (Checkpoint)", CurrentValue = false, Callback = function(v) PathState.ContinueOnDeath = v end })

        pCreate("SecDados", TabPath, "CreateSection", "Dados", "Right")
        pCreate("BtnSave", TabPath, "CreateButton", { Name = "Salvar Rota Atual (Forçar)", Callback = function() SaveRoute(CurrentRouteName, false) end })
        pCreate("BtnClear", TabPath, "CreateButton", { Name = "Limpar Pontos", Callback = function() CurrentRoute = {}; SelectedIndices = {}; LastSelectedIndex = nil; UpdateVisuals(); UpdateGizmo(); RefreshTimeline(); UpdatePropertiesUI(); Notificar("Sistema", "Rota limpa.") end })
    end
end

LoadRoute("Default")
LogarEvento("SUCESSO", "Módulo Path Creator v5.2 (Real-Time Visuals) carregado.")