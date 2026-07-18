--[==[
    MÓDULO: World Editor Pro v2.1 (Grid & Snap System)
    AUTOR: Sr. Gabotri (via Gemini)
    DESCRIÇÃO: 
    - [NOVO] Toolbar expandida com controles de GRID (Studs) e GRAUS (Rotação).
    - [FEATURE] Input numérico para definir tamanho do Grid e ângulo de rotação.
    - [LOGIC] Spawner agora respeita o Grid (se ativado) alinhando o objeto ao nascer.
    - [CORE] Separação total: Move/Resize usa Grid, Rotate usa Graus.
    - [SISTEMA] Mantido File System, Physics e todas as features v2.0.
]==]

-- 1. PUXA O CHASSI
local Chassi = _G.GABOTRI_CHASSI
if not Chassi then
    warn("MÓDULO EDITOR: O Chassi Autoloader não foi encontrado.")
    return
end

-- 2. SERVIÇOS
local LogarEvento = Chassi.LogarEvento
local pCreate = Chassi.pCreate
local TabMundo = Chassi.Abas.Mundo

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")
local Player = Players.LocalPlayer
local Mouse = Player:GetMouse()

-- 3. CONFIGURAÇÕES E PASTAS
local EditorSettings = {
    Enabled = false,
    ToolMode = "Move",
    Space = "World",
    ShowCreator = false,
    ShowFiles = false,
    
    -- [NOVO] Configurações Separadas
    GridActive = false,
    GridSize = 1,    -- Studs
    RotActive = false,
    RotSize = 45     -- Graus
}

-- Container Principal
local WorldFolder = Workspace:FindFirstChild("GabotriWorld")
if not WorldFolder then
    WorldFolder = Instance.new("Folder")
    WorldFolder.Name = "GabotriWorld"
    WorldFolder.Parent = Workspace
end

-- Caminhos
local RootFolder = "GabotriEditor"
local GameFolder = RootFolder .. "/Place_" .. game.GameId
if not isfolder(RootFolder) then makefolder(RootFolder) end
if not isfolder(GameFolder) then makefolder(GameFolder) end

local SelectedObjects = {}
local Clipboard = {}
local Gizmos = {}
local OriginalCFrame = CFrame.new()
local OriginalSize = Vector3.new()
local SelectedFileName = nil

-- UI References
local ScreenGui, PropFrame, CreateFrame, FileFrame, ToggleEditorUI
local SpecialInput, SpecialLabel, SpecialFrame
local FileListContainer, InputFileName
local BtnGrid, InpGrid, BtnRot, InpRot -- [NOVO] Refs para Toolbar

-- Forward Declarations
local UpdatePropertiesUI, UpdateGizmos, SelectObject, RefreshFileList

-- 4. UI PURA
--========================================================================
ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "GabotriWorldEditor_v2.1"
ScreenGui.Parent = CoreGui
ScreenGui.Enabled = false
ScreenGui.ResetOnSpawn = false

-- === FRAME PROPRIEDADES ===
PropFrame = Instance.new("Frame", ScreenGui)
PropFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
PropFrame.Position = UDim2.new(0.82, 0, 0.1, 0)
PropFrame.Size = UDim2.new(0, 200, 0, 450)
PropFrame.Active = true; PropFrame.Draggable = true
Instance.new("UICorner", PropFrame).CornerRadius = UDim.new(0, 6)
local PropTitle = Instance.new("TextLabel", PropFrame); PropTitle.Text = " PROPRIEDADES"; PropTitle.Size = UDim2.new(1,0,0,25); PropTitle.BackgroundColor3 = Color3.fromRGB(40,40,45); PropTitle.TextColor3 = Color3.fromRGB(255, 255, 255); PropTitle.Font = Enum.Font.GothamBold; PropTitle.TextXAlignment = Enum.TextXAlignment.Left; Instance.new("UICorner", PropTitle).CornerRadius = UDim.new(0, 6)
local PropList = Instance.new("ScrollingFrame", PropFrame); PropList.Position = UDim2.new(0,0,0,30); PropList.Size = UDim2.new(1,0,1,-35); PropList.BackgroundTransparency = 1; PropList.ScrollBarThickness = 4
local UIList = Instance.new("UIListLayout", PropList); UIList.Padding = UDim.new(0, 5); UIList.SortOrder = Enum.SortOrder.LayoutOrder

-- === FRAME CRIAÇÃO ===
CreateFrame = Instance.new("Frame", ScreenGui)
CreateFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
CreateFrame.Position = UDim2.new(0.05, 0, 0.1, 0)
CreateFrame.Size = UDim2.new(0, 180, 0, 350)
CreateFrame.Visible = false; CreateFrame.Active = true; CreateFrame.Draggable = true
Instance.new("UICorner", CreateFrame).CornerRadius = UDim.new(0, 6)
local CreateTitle = Instance.new("TextLabel", CreateFrame); CreateTitle.Text = " CRIAR OBJETOS"; CreateTitle.Size = UDim2.new(1,0,0,25); CreateTitle.BackgroundColor3 = Color3.fromRGB(40,40,45); CreateTitle.TextColor3 = Color3.fromRGB(100, 255, 100); CreateTitle.Font = Enum.Font.GothamBold; CreateTitle.TextXAlignment = Enum.TextXAlignment.Left; Instance.new("UICorner", CreateTitle).CornerRadius = UDim.new(0, 6)
local CreateList = Instance.new("ScrollingFrame", CreateFrame); CreateList.Position = UDim2.new(0,0,0,30); CreateList.Size = UDim2.new(1,0,1,-35); CreateList.BackgroundTransparency = 1; CreateList.ScrollBarThickness = 4
local CreateUIList = Instance.new("UIListLayout", CreateList); CreateUIList.Padding = UDim.new(0, 5); CreateUIList.HorizontalAlignment = Enum.HorizontalAlignment.Center

-- === FRAME FILE SYSTEM ===
FileFrame = Instance.new("Frame", ScreenGui); FileFrame.Name = "FileSystem"; FileFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40); FileFrame.Position = UDim2.new(0.35, 0, 0.2, 0); FileFrame.Size = UDim2.new(0, 300, 0, 400); FileFrame.Visible = false; FileFrame.Active = true; FileFrame.Draggable = true; Instance.new("UICorner", FileFrame).CornerRadius = UDim.new(0, 6)
local FileTitle = Instance.new("TextLabel", FileFrame); FileTitle.Text = " FILE SYSTEM"; FileTitle.Size = UDim2.new(1,0,0,25); FileTitle.BackgroundColor3 = Color3.fromRGB(50,50,60); FileTitle.TextColor3 = Color3.fromRGB(100, 200, 255); FileTitle.Font = Enum.Font.GothamBold; FileTitle.TextXAlignment = Enum.TextXAlignment.Left; Instance.new("UICorner", FileTitle).CornerRadius = UDim.new(0, 6)
InputFileName = Instance.new("TextBox", FileFrame); InputFileName.Position = UDim2.new(0.05, 0, 0.08, 0); InputFileName.Size = UDim2.new(0.9, 0, 0, 25); InputFileName.BackgroundColor3 = Color3.fromRGB(20,20,25); InputFileName.TextColor3 = Color3.fromRGB(255,255,255); InputFileName.PlaceholderText = "Nome do Arquivo..."; InputFileName.Text = ""; InputFileName.Font = Enum.Font.Gotham; Instance.new("UICorner", InputFileName).CornerRadius = UDim.new(0,4)
FileListContainer = Instance.new("ScrollingFrame", FileFrame); FileListContainer.Position = UDim2.new(0.05, 0, 0.16, 0); FileListContainer.Size = UDim2.new(0.9, 0, 0.55, 0); FileListContainer.BackgroundColor3 = Color3.fromRGB(25,25,30); FileListContainer.ScrollBarThickness = 4; local FileUIList = Instance.new("UIListLayout", FileListContainer); FileUIList.Padding = UDim.new(0, 2); FileUIList.SortOrder = Enum.SortOrder.LayoutOrder
local FileBtnContainer = Instance.new("Frame", FileFrame); FileBtnContainer.Position = UDim2.new(0.05, 0, 0.73, 0); FileBtnContainer.Size = UDim2.new(0.9, 0, 0.25, 0); FileBtnContainer.BackgroundTransparency = 1; local FileGrid = Instance.new("UIGridLayout", FileBtnContainer); FileGrid.CellSize = UDim2.new(0.48, 0, 0.45, 0); FileGrid.CellPadding = UDim2.new(0.04, 0, 0.05, 0)
local function CreateFileOpBtn(text, color, callback) local btn = Instance.new("TextButton", FileBtnContainer); btn.Text = text; btn.BackgroundColor3 = color; btn.TextColor3 = Color3.new(1,1,1); btn.Font = Enum.Font.GothamBold; Instance.new("UICorner", btn).CornerRadius = UDim.new(0,4); btn.MouseButton1Click:Connect(callback) end

-- === HELPER UI PROPRIEDADES ===
local function CreatePropInput(name, order)
    local Frame = Instance.new("Frame", PropList); Frame.Size = UDim2.new(1,-10,0,40); Frame.BackgroundTransparency = 1; Frame.LayoutOrder = order
    local Lbl = Instance.new("TextLabel", Frame); Lbl.Text = name; Lbl.Size = UDim2.new(1,0,0,15); Lbl.TextColor3 = Color3.fromRGB(200,200,200); Lbl.BackgroundTransparency = 1; Lbl.Font = Enum.Font.Gotham; Lbl.TextSize = 10
    local Box = Instance.new("TextBox", Frame); Box.Position = UDim2.new(0,0,0,15); Box.Size = UDim2.new(1,0,0,20); Box.BackgroundColor3 = Color3.fromRGB(50,50,55); Box.TextColor3 = Color3.fromRGB(255, 255, 255); Box.Font = Enum.Font.Code; Box.TextSize = 11; Box.Text = ""; Box.PlaceholderText = "..."; Box.ClearTextOnFocus = false; Instance.new("UICorner", Box).CornerRadius = UDim.new(0, 4)
    return Box
end

local InpName = CreatePropInput("Name", 1); local InpPos = CreatePropInput("Position", 2); local InpSize = CreatePropInput("Size", 3); local InpColor = CreatePropInput("Color", 4); local InpTransp = CreatePropInput("Transparency", 5)
SpecialFrame = Instance.new("Frame", PropList); SpecialFrame.Size = UDim2.new(1,-10,0,55); SpecialFrame.BackgroundTransparency = 1; SpecialFrame.LayoutOrder = 0; SpecialFrame.Visible = false
local SpHeader = Instance.new("TextLabel", SpecialFrame); SpHeader.Text = " OPÇÕES ESPECIAIS"; SpHeader.Size = UDim2.new(1,0,0,15); SpHeader.BackgroundColor3 = Color3.fromRGB(255, 170, 0); SpHeader.TextColor3 = Color3.fromRGB(0,0,0); SpHeader.Font = Enum.Font.GothamBold; SpHeader.TextSize = 10; SpHeader.TextXAlignment = Enum.TextXAlignment.Left; Instance.new("UICorner", SpHeader).CornerRadius = UDim.new(0,4)
SpecialLabel = Instance.new("TextLabel", SpecialFrame); SpecialLabel.Position = UDim2.new(0,0,0,20); SpecialLabel.Size = UDim2.new(1,0,0,15); SpecialLabel.BackgroundTransparency = 1; SpecialLabel.TextColor3 = Color3.fromRGB(255, 200, 100); SpecialLabel.Font = Enum.Font.Gotham; SpecialLabel.TextSize = 10
SpecialInput = Instance.new("TextBox", SpecialFrame); SpecialInput.Position = UDim2.new(0,0,0,35); SpecialInput.Size = UDim2.new(1,0,0,20); SpecialInput.BackgroundColor3 = Color3.fromRGB(60,60,40); SpecialInput.TextColor3 = Color3.fromRGB(255, 255, 0); SpecialInput.Font = Enum.Font.Code; SpecialInput.TextSize = 11; Instance.new("UICorner", SpecialInput).CornerRadius = UDim.new(0, 4)
local BoolContainer = Instance.new("Frame", PropList); BoolContainer.Size = UDim2.new(1,-10,0,30); BoolContainer.BackgroundTransparency = 1; BoolContainer.LayoutOrder = 10
local BtnAnchor = Instance.new("TextButton", BoolContainer); BtnAnchor.Size = UDim2.new(0.48,0,1,0); BtnAnchor.Text = "Anchored"; BtnAnchor.BackgroundColor3 = Color3.fromRGB(60,60,60); BtnAnchor.TextColor3 = Color3.fromRGB(255, 255, 255); Instance.new("UICorner", BtnAnchor).CornerRadius = UDim.new(0,4)
local BtnCollide = Instance.new("TextButton", BoolContainer); BtnCollide.Size = UDim2.new(0.48,0,1,0); BtnCollide.Position = UDim2.new(0.52,0,0,0); BtnCollide.Text = "Collide"; BtnCollide.BackgroundColor3 = Color3.fromRGB(60,60,60); BtnCollide.TextColor3 = Color3.fromRGB(255, 255, 255); Instance.new("UICorner", BtnCollide).CornerRadius = UDim.new(0,4)

-- === TOOLBAR (ATUALIZADA) ===
-- Aumentei para caber os inputs de Grid/Snap
local ToolFrame = Instance.new("Frame", ScreenGui); ToolFrame.Name = "Tools"; ToolFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35); ToolFrame.Position = UDim2.new(0.25, 0, 0.02, 0); ToolFrame.Size = UDim2.new(0, 750, 0, 40); Instance.new("UICorner", ToolFrame).CornerRadius = UDim.new(0, 6)
local TL = Instance.new("UIListLayout", ToolFrame); TL.FillDirection = Enum.FillDirection.Horizontal; TL.Padding = UDim.new(0, 5); TL.HorizontalAlignment = Enum.HorizontalAlignment.Center; TL.VerticalAlignment = Enum.VerticalAlignment.Center

local function CreateToolBtn(text, mode)
    local btn = Instance.new("TextButton", ToolFrame); btn.Size = UDim2.new(0, 60, 0, 30); btn.Text = text; btn.BackgroundColor3 = Color3.fromRGB(50, 50, 55); btn.TextColor3 = Color3.fromRGB(255, 255, 255); btn.Font = Enum.Font.GothamBold; Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    btn.MouseButton1Click:Connect(function() EditorSettings.ToolMode = mode; for _,g in pairs(Gizmos) do g:Destroy() end; Gizmos={}; UpdateGizmos() end)
    return btn
end
local function CreateActionBtn(text, callback, color)
    local btn = Instance.new("TextButton", ToolFrame); btn.Size = UDim2.new(0, 50, 0, 30); btn.Text = text; btn.BackgroundColor3 = Color3.fromRGB(70, 70, 80); btn.TextColor3 = color or Color3.fromRGB(100, 255, 100); btn.Font = Enum.Font.GothamBold; Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    btn.MouseButton1Click:Connect(callback)
    return btn
end

-- [NOVO] Helper de Input Grid/Rot na Toolbar
local function CreateSnapControl(label, defaultVal)
    local container = Instance.new("Frame", ToolFrame); container.Size = UDim2.new(0, 100, 0, 30); container.BackgroundColor3 = Color3.fromRGB(40,40,45); Instance.new("UICorner", container).CornerRadius = UDim.new(0,4)
    local btn = Instance.new("TextButton", container); btn.Size = UDim2.new(0.6, 0, 1, 0); btn.Text = label; btn.BackgroundColor3 = Color3.fromRGB(60,60,60); btn.TextColor3 = Color3.fromRGB(255,255,255); btn.Font = Enum.Font.GothamBold; Instance.new("UICorner", btn).CornerRadius = UDim.new(0,4)
    local inp = Instance.new("TextBox", container); inp.Position = UDim2.new(0.6, 0, 0, 0); inp.Size = UDim2.new(0.4, 0, 1, 0); inp.Text = tostring(defaultVal); inp.BackgroundColor3 = Color3.fromRGB(30,30,30); inp.TextColor3 = Color3.fromRGB(255,255,0); inp.Font = Enum.Font.Code; Instance.new("UICorner", inp).CornerRadius = UDim.new(0,4)
    return btn, inp
end

-- 5. LÓGICA DO SISTEMA DE ARQUIVOS
--========================================================================
-- (Mantido do v2.0, código resumido para focar no novo Grid)
local function SerializeWorld()
    local data = {}; for _, obj in pairs(WorldFolder:GetChildren()) do
        if obj:IsA("BasePart") then table.insert(data, { Class = "Part", Shape = obj.Shape.Name, Name = obj.Name, Size = {obj.Size.X, obj.Size.Y, obj.Size.Z}, Pos = {obj.Position.X, obj.Position.Y, obj.Position.Z}, Rot = {obj.Rotation.X, obj.Rotation.Y, obj.Rotation.Z}, Color = {obj.Color.R, obj.Color.G, obj.Color.B}, Transparency = obj.Transparency, Anchored = obj.Anchored, CanCollide = obj.CanCollide, Material = obj.Material.Name, SpecialType = obj:GetAttribute("SpecialType"), SpecialValue = obj:GetAttribute("SpecialValue"), Reflectance = obj.Reflectance })
        elseif obj:IsA("WedgePart") then table.insert(data, { Class = "WedgePart", Name = obj.Name, Size = {obj.Size.X, obj.Size.Y, obj.Size.Z}, Pos = {obj.Position.X, obj.Position.Y, obj.Position.Z}, Rot = {obj.Rotation.X, obj.Rotation.Y, obj.Rotation.Z}, Color = {obj.Color.R, obj.Color.G, obj.Color.B}, Anchored = obj.Anchored, Transparency = obj.Transparency }) end
    end; return data
end
local function LoadWorldData(data)
    SelectObject(nil); WorldFolder:ClearAllChildren()
    for _, item in pairs(data) do
        local part; if item.Class == "WedgePart" then part = Instance.new("WedgePart") else part = Instance.new("Part"); if item.Shape then part.Shape = Enum.PartType[item.Shape] end end
        part.Name = item.Name; part.Size = Vector3.new(item.Size[1], item.Size[2], item.Size[3]); part.Position = Vector3.new(item.Pos[1], item.Pos[2], item.Pos[3]); part.Rotation = Vector3.new(item.Rot[1], item.Rot[2], item.Rot[3]); part.Color = Color3.new(item.Color[1], item.Color[2], item.Color[3]); part.Transparency = item.Transparency; part.Anchored = item.Anchored; part.CanCollide = item.CanCollide or true; if item.Material then part.Material = Enum.Material[item.Material] end; if item.Reflectance then part.Reflectance = item.Reflectance end
        if item.SpecialType then part:SetAttribute("SpecialType", item.SpecialType); part:SetAttribute("SpecialValue", item.SpecialValue); if item.SpecialType == "Conveyor" then part.CustomPhysicalProperties = PhysicalProperties.new(0.7, 2.0, 0.5, 100, 1); part.AssemblyLinearVelocity = part.CFrame.LookVector * item.SpecialValue elseif item.SpecialType == "Jumper" then part.AssemblyLinearVelocity = Vector3.new(0, item.SpecialValue, 0) end end
        part.Parent = WorldFolder
    end
end
local function SaveFile(name) if name == "" then return end; local path = GameFolder .. "/" .. name .. ".json"; writefile(path, HttpService:JSONEncode(SerializeWorld())); LogarEvento("SUCESSO", "Salvo: " .. name); RefreshFileList() end
local function LoadFile(name) local path = GameFolder .. "/" .. name .. ".json"; if isfile(path) then writefile(GameFolder .. "/autosave.json", HttpService:JSONEncode(SerializeWorld())); LoadWorldData(HttpService:JSONDecode(readfile(path))); LogarEvento("SUCESSO", "Carregado: " .. name); SelectedFileName = name; InputFileName.Text = name end end
local function DeleteFile(name) local path = GameFolder .. "/" .. name .. ".json"; if isfile(path) then delfile(path); LogarEvento("AVISO", "Deletado: " .. name); RefreshFileList(); InputFileName.Text = "" end end
RefreshFileList = function()
    for _, v in pairs(FileListContainer:GetChildren()) do if v:IsA("TextButton") then v:Destroy() end end
    local files = listfiles(GameFolder)
    for _, filePath in pairs(files) do
        local fileName = filePath:match("([^/]+)%.json$"); if fileName then local btn = Instance.new("TextButton", FileListContainer); btn.Size = UDim2.new(1, 0, 0, 25); btn.Text = "  " .. fileName; btn.TextXAlignment = Enum.TextXAlignment.Left; btn.BackgroundColor3 = Color3.fromRGB(40, 40, 45); btn.TextColor3 = Color3.fromRGB(200, 200, 200); btn.Font = Enum.Font.Gotham; btn.MouseButton1Click:Connect(function() SelectedFileName = fileName; InputFileName.Text = fileName; for _, b in pairs(FileListContainer:GetChildren()) do if b:IsA("TextButton") then b.TextColor3 = Color3.fromRGB(200,200,200) end end; btn.TextColor3 = Color3.fromRGB(100, 255, 100) end) end
    end
end

CreateFileOpBtn("CRIAR (Novo)", Color3.fromRGB(50, 150, 50), function() local name = InputFileName.Text; if name ~= "" then SaveFile(name) end end)
CreateFileOpBtn("SOBRESCREVER", Color3.fromRGB(200, 150, 50), function() if SelectedFileName then SaveFile(SelectedFileName) elseif InputFileName.Text ~= "" then SaveFile(InputFileName.Text) end end)
CreateFileOpBtn("CARREGAR", Color3.fromRGB(50, 100, 200), function() if SelectedFileName then LoadFile(SelectedFileName) end end)
CreateFileOpBtn("APAGAR", Color3.fromRGB(150, 50, 50), function() if SelectedFileName then DeleteFile(SelectedFileName) end end)

-- 6. SPAWN COM SNAP (GRID)
--========================================================================
local function SpawnItem(type)
    local character = Player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    
    -- Calcula posição base (frente do player)
    local rawPos = root and (root.CFrame.Position + (root.CFrame.LookVector * 2)) or (workspace.CurrentCamera.CFrame.Position + (workspace.CurrentCamera.CFrame.LookVector * 5))
    
    -- [NOVO] Lógica de Snap para Spawn
    if EditorSettings.GridActive then
        local gs = EditorSettings.GridSize
        -- Arredonda para o grid mais próximo
        rawPos = Vector3.new(
            math.round(rawPos.X / gs) * gs,
            math.round(rawPos.Y / gs) * gs,
            math.round(rawPos.Z / gs) * gs
        )
    end
    
    local spawnCF = CFrame.new(rawPos)

    local part
    if type == "Part" then part = Instance.new("Part"); part.Size = Vector3.new(4, 1, 4); part.Color = Color3.fromRGB(163, 162, 165)
    elseif type == "Sphere" then part = Instance.new("Part"); part.Shape = Enum.PartType.Ball; part.Size = Vector3.new(4, 4, 4); part.Color = Color3.fromRGB(255, 100, 100)
    elseif type == "Esteira" then
        part = Instance.new("Part"); part.Name = "Esteira_OP"; part.Size = Vector3.new(4, 1, 10); part.Color = Color3.fromRGB(30, 30, 30); part.Material = Enum.Material.Neon
        part.CustomPhysicalProperties = PhysicalProperties.new(0.7, 2.0, 0.5, 100, 1)
        part:SetAttribute("SpecialType", "Conveyor"); part:SetAttribute("SpecialValue", 80); part.AssemblyLinearVelocity = part.CFrame.LookVector * 80
        local s = Instance.new("SelectionBox", part); s.Adornee = part; s.Color3 = Color3.new(1,1,0)
    elseif type == "Jumper" then
        part = Instance.new("Part"); part.Name = "JumpPad"; part.Size = Vector3.new(4, 0.5, 4); part.Color = Color3.fromRGB(0, 255, 0); part.Material = Enum.Material.Neon
        part:SetAttribute("SpecialType", "Jumper"); part:SetAttribute("SpecialValue", 150); part.AssemblyLinearVelocity = Vector3.new(0, 150, 0)
    elseif type == "Parede" then part = Instance.new("Part"); part.Name = "Wall"; part.Size = Vector3.new(10, 10, 1); part.Transparency = 0.5; part.Color = Color3.fromRGB(100, 200, 255); part.Anchored = true
    elseif type == "Rampa" then part = Instance.new("WedgePart"); part.Size = Vector3.new(4, 4, 4); part.Color = Color3.fromRGB(200, 200, 200) end
    
    if part then part.CFrame = spawnCF; part.Parent = WorldFolder; part.Anchored = true; if SelectObject then SelectObject(part) end end
end
local function AddCreateBtn(name, type) local btn = Instance.new("TextButton", CreateList); btn.Size = UDim2.new(0.9, 0, 0, 30); btn.Text = name; btn.BackgroundColor3 = Color3.fromRGB(50, 50, 60); btn.TextColor3 = Color3.fromRGB(255, 255, 255); btn.Font = Enum.Font.Gotham; Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4); btn.MouseButton1Click:Connect(function() SpawnItem(type) end) end
AddCreateBtn("Bloco Padrão", "Part"); AddCreateBtn("Esfera", "Sphere"); AddCreateBtn("Rampa (Wedge)", "Rampa"); AddCreateBtn("--- ESPECIAIS ---", "Part"); AddCreateBtn("Esteira (Velocidade)", "Esteira"); AddCreateBtn("Trampolim (Pulo)", "Jumper"); AddCreateBtn("Parede Vidro", "Parede")

-- 7. CORE & UI
--========================================================================
UpdatePropertiesUI = function(obj)
    if not obj or not obj.Parent then return end
    pcall(function()
        InpName.Text = obj.Name
        if obj:IsA("BasePart") then
            InpPos.Text = string.format("%.2f, %.2f, %.2f", obj.Position.X, obj.Position.Y, obj.Position.Z)
            InpSize.Text = string.format("%.2f, %.2f, %.2f", obj.Size.X, obj.Size.Y, obj.Size.Z)
            local c = obj.Color; InpColor.Text = string.format("%d, %d, %d", c.R*255, c.G*255, c.B*255); InpTransp.Text = tostring(obj.Transparency)
            BtnAnchor.BackgroundColor3 = obj.Anchored and Color3.fromRGB(0,150,0) or Color3.fromRGB(60,60,60); BtnCollide.BackgroundColor3 = obj.CanCollide and Color3.fromRGB(0,150,0) or Color3.fromRGB(60,60,60)
            local sType = obj:GetAttribute("SpecialType"); local sVal = obj:GetAttribute("SpecialValue")
            if sType and sVal then SpecialFrame.Visible = true; SpecialInput.Text = tostring(sVal); if sType == "Conveyor" then SpecialLabel.Text = "Velocidade (Frente)" elseif sType == "Jumper" then SpecialLabel.Text = "Força Pulo (Cima)" else SpecialLabel.Text = "Valor Especial" end else SpecialFrame.Visible = false end
        else InpPos.Text = "N/A"; InpSize.Text = "N/A"; InpColor.Text = "N/A"; SpecialFrame.Visible = false end
    end)
end
local function CopySelection() if #SelectedObjects == 0 then return end; Clipboard = {}; for _, obj in pairs(SelectedObjects) do table.insert(Clipboard, obj) end; LogarEvento("INFO", "Copiado.") end
local function PasteSelection() if #Clipboard == 0 then return end; local NewSelection = {}; for _, source in pairs(Clipboard) do if source then local clone = source:Clone(); clone.Parent = WorldFolder; if clone:IsA("BasePart") then clone.Position = clone.Position + Vector3.new(3, 0, 3) elseif clone:IsA("Model") then clone:PivotTo(clone:GetPivot() * CFrame.new(3, 0, 3)) end; table.insert(NewSelection, clone) end end; SelectedObjects = NewSelection; UpdateGizmos(); if #SelectedObjects > 0 then UpdatePropertiesUI(SelectedObjects[1]) end end

CreateToolBtn("Move", "Move"); CreateToolBtn("Rotate", "Rotate"); CreateToolBtn("Resize", "Resize")

-- [NOVO] Controles de Grid e Rotação na Toolbar
BtnGrid, InpGrid = CreateSnapControl("Grid", 1)
BtnRot, InpRot = CreateSnapControl("Graus", 45)

-- Lógica dos Botões de Snap
BtnGrid.MouseButton1Click:Connect(function()
    EditorSettings.GridActive = not EditorSettings.GridActive
    BtnGrid.BackgroundColor3 = EditorSettings.GridActive and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(60, 60, 60)
    UpdateGizmos() -- Atualiza se estiver arrastando
end)
InpGrid.FocusLost:Connect(function()
    local v = tonumber(InpGrid.Text)
    if v and v > 0 then EditorSettings.GridSize = math.floor(v) else InpGrid.Text = tostring(EditorSettings.GridSize) end
end)

BtnRot.MouseButton1Click:Connect(function()
    EditorSettings.RotActive = not EditorSettings.RotActive
    BtnRot.BackgroundColor3 = EditorSettings.RotActive and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(60, 60, 60)
    UpdateGizmos()
end)
InpRot.FocusLost:Connect(function()
    local v = tonumber(InpRot.Text)
    if v and v > 0 then EditorSettings.RotSize = math.floor(v) else InpRot.Text = tostring(EditorSettings.RotSize) end
end)

local Sep = Instance.new("Frame", ToolFrame); Sep.Size = UDim2.new(0,5,0,30); Sep.BackgroundTransparency=1
CreateActionBtn("Copy", CopySelection); CreateActionBtn("Paste", PasteSelection)
local Sep2 = Instance.new("Frame", ToolFrame); Sep2.Size = UDim2.new(0,5,0,30); Sep2.BackgroundTransparency=1
CreateActionBtn("Create", function() EditorSettings.ShowCreator = not EditorSettings.ShowCreator; CreateFrame.Visible = EditorSettings.ShowCreator end, Color3.fromRGB(255, 200, 50))
CreateActionBtn("File", function() EditorSettings.ShowFiles = not EditorSettings.ShowFiles; FileFrame.Visible = EditorSettings.ShowFiles; if EditorSettings.ShowFiles then RefreshFileList() end end, Color3.fromRGB(50, 200, 255))

-- 8. GIZMOS & LOGICA DE MOVE/SNAP
--========================================================================
local function ClearGizmos() for _, g in pairs(Gizmos) do g:Destroy() end; Gizmos = {} end
local function UpdateSpecialPhysics(part) local sType = part:GetAttribute("SpecialType"); local sVal = part:GetAttribute("SpecialValue"); if sType == "Conveyor" and sVal then part.AssemblyLinearVelocity = part.CFrame.LookVector * sVal end end

UpdateGizmos = function()
    ClearGizmos()
    if not EditorSettings.Enabled then return end
    for _, part in pairs(SelectedObjects) do
        if part:IsA("BasePart") then
            local box = Instance.new("SelectionBox"); box.Adornee = part; box.LineThickness = 0.05; box.Color3 = Color3.fromRGB(0, 255, 255); box.Transparency = 0.5; box.Parent = ScreenGui; table.insert(Gizmos, box)
            
            if EditorSettings.ToolMode == "Move" then
                local handles = Instance.new("Handles"); handles.Style = Enum.HandlesStyle.Resize; handles.Adornee = part; handles.Color3 = Color3.fromRGB(255, 255, 0); handles.Parent = ScreenGui
                handles.MouseButton1Down:Connect(function() OriginalCFrame = part.CFrame end)
                handles.MouseDrag:Connect(function(face, distance)
                    local d = distance
                    -- [FIX] Usa Grid apenas se GridActive
                    if EditorSettings.GridActive then d = math.floor(d / EditorSettings.GridSize) * EditorSettings.GridSize end
                    
                    local cf = OriginalCFrame
                    if face == Enum.NormalId.Right then part.CFrame = cf + (cf.RightVector * d) elseif face == Enum.NormalId.Left then part.CFrame = cf - (cf.RightVector * d) elseif face == Enum.NormalId.Top then part.CFrame = cf + (cf.UpVector * d) elseif face == Enum.NormalId.Bottom then part.CFrame = cf - (cf.UpVector * d) elseif face == Enum.NormalId.Front then part.CFrame = cf + (cf.LookVector * d) elseif face == Enum.NormalId.Back then part.CFrame = cf - (cf.LookVector * d) end
                    UpdatePropertiesUI(part)
                end); table.insert(Gizmos, handles)

            elseif EditorSettings.ToolMode == "Rotate" then
                local arc = Instance.new("ArcHandles"); arc.Adornee = part; arc.Parent = ScreenGui
                arc.MouseButton1Down:Connect(function() OriginalCFrame = part.CFrame end)
                arc.MouseDrag:Connect(function(axis, relativeAngle)
                    local rot = relativeAngle
                    -- [FIX] Usa Rot apenas se RotActive
                    if EditorSettings.RotActive then rot = math.floor(relativeAngle / math.rad(EditorSettings.RotSize)) * math.rad(EditorSettings.RotSize) end
                    
                    if axis == Enum.Axis.X then part.CFrame = OriginalCFrame * CFrame.Angles(rot, 0, 0) elseif axis == Enum.Axis.Y then part.CFrame = OriginalCFrame * CFrame.Angles(0, rot, 0) elseif axis == Enum.Axis.Z then part.CFrame = OriginalCFrame * CFrame.Angles(0, 0, rot) end
                    UpdateSpecialPhysics(part); UpdatePropertiesUI(part)
                end); table.insert(Gizmos, arc)

            elseif EditorSettings.ToolMode == "Resize" then
                local handles = Instance.new("Handles"); handles.Style = Enum.HandlesStyle.Resize; handles.Adornee = part; handles.Color3 = Color3.fromRGB(0, 100, 255); handles.Parent = ScreenGui
                handles.MouseButton1Down:Connect(function() OriginalSize = part.Size; OriginalCFrame = part.CFrame end)
                handles.MouseDrag:Connect(function(face, distance)
                    local d = distance
                    -- [FIX] Usa Grid apenas se GridActive
                    if EditorSettings.GridActive then d = math.floor(d / EditorSettings.GridSize) * EditorSettings.GridSize end
                    
                    local sizeChange = Vector3.new(0,0,0); local posChange = Vector3.new(0,0,0)
                    if face == Enum.NormalId.Right then sizeChange = Vector3.new(d, 0, 0); posChange = OriginalCFrame.RightVector * (d / 2) elseif face == Enum.NormalId.Left then sizeChange = Vector3.new(d, 0, 0); posChange = OriginalCFrame.RightVector * (-d / 2) elseif face == Enum.NormalId.Top then sizeChange = Vector3.new(0, d, 0); posChange = OriginalCFrame.UpVector * (d / 2) elseif face == Enum.NormalId.Bottom then sizeChange = Vector3.new(0, d, 0); posChange = OriginalCFrame.UpVector * (-d / 2) elseif face == Enum.NormalId.Front then sizeChange = Vector3.new(0, 0, d); posChange = OriginalCFrame.LookVector * (d / 2) elseif face == Enum.NormalId.Back then sizeChange = Vector3.new(0, 0, d); posChange = OriginalCFrame.LookVector * (-d / 2) end
                    part.Size = OriginalSize + sizeChange; part.CFrame = OriginalCFrame + posChange; UpdatePropertiesUI(part)
                end); table.insert(Gizmos, handles)
            end
        end
    end
end

SelectObject = function(obj, multi) if not obj then if not multi then SelectedObjects = {}; UpdateGizmos(); InpName.Text = ""; InpPos.Text = ""; InpSize.Text = ""; InpColor.Text = ""; SpecialFrame.Visible = false end return end; local found = false; for i, v in ipairs(SelectedObjects) do if v == obj then if multi then table.remove(SelectedObjects, i) end found = true; break end end; if not found then if not multi then SelectedObjects = {obj} else table.insert(SelectedObjects, obj) end end; UpdateGizmos(); if #SelectedObjects > 0 then UpdatePropertiesUI(SelectedObjects[1]) end end
SpecialInput.FocusLost:Connect(function() local val = tonumber(SpecialInput.Text); if val and #SelectedObjects > 0 then local obj = SelectedObjects[1]; local sType = obj:GetAttribute("SpecialType"); if sType then obj:SetAttribute("SpecialValue", val); if sType == "Conveyor" then obj.AssemblyLinearVelocity = obj.CFrame.LookVector * val elseif sType == "Jumper" then obj.AssemblyLinearVelocity = Vector3.new(0, val, 0) end; LogarEvento("INFO", "Valor Especial Alterado: " .. val) end end end)
InpName.FocusLost:Connect(function() for _, obj in pairs(SelectedObjects) do obj.Name = InpName.Text end end); InpPos.FocusLost:Connect(function() local x,y,z = InpPos.Text:match("([^,]+),%s*([^,]+),%s*([^,]+)"); if x and y and z then local vec = Vector3.new(tonumber(x), tonumber(y), tonumber(z)); for _, obj in pairs(SelectedObjects) do if obj:IsA("BasePart") then obj.Position = vec end end; UpdateGizmos() end end); InpSize.FocusLost:Connect(function() local x,y,z = InpSize.Text:match("([^,]+),%s*([^,]+),%s*([^,]+)"); if x and y and z then local vec = Vector3.new(tonumber(x), tonumber(y), tonumber(z)); for _, obj in pairs(SelectedObjects) do if obj:IsA("BasePart") then obj.Size = vec end end; UpdateGizmos() end end); InpColor.FocusLost:Connect(function() local r,g,b = InpColor.Text:match("(%d+),%s*(%d+),%s*(%d+)"); if r and g and b then local col = Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b)); for _, obj in pairs(SelectedObjects) do if obj:IsA("BasePart") then obj.Color = col end end end end); InpTransp.FocusLost:Connect(function() local t = tonumber(InpTransp.Text); if t then for _, obj in pairs(SelectedObjects) do if obj:IsA("BasePart") then obj.Transparency = t end end end end)
BtnAnchor.MouseButton1Click:Connect(function() local newState = true; if #SelectedObjects > 0 then newState = not SelectedObjects[1].Anchored end; for _, o in pairs(SelectedObjects) do if o:IsA("BasePart") then o.Anchored = newState end end; if #SelectedObjects > 0 then UpdatePropertiesUI(SelectedObjects[1]) end end); BtnCollide.MouseButton1Click:Connect(function() local newState = true; if #SelectedObjects > 0 then newState = not SelectedObjects[1].CanCollide end; for _, o in pairs(SelectedObjects) do if o:IsA("BasePart") then o.CanCollide = newState end end; if #SelectedObjects > 0 then UpdatePropertiesUI(SelectedObjects[1]) end end)

UserInputService.InputBegan:Connect(function(input, gp)
    if input.KeyCode == Enum.KeyCode.F3 then EditorSettings.Enabled = not EditorSettings.Enabled; ScreenGui.Enabled = EditorSettings.Enabled; UpdateGizmos(); if ToggleEditorUI then ToggleEditorUI:Set(EditorSettings.Enabled) end; LogarEvento("INFO", "Editor: " .. tostring(EditorSettings.Enabled)) end
    if not EditorSettings.Enabled then return end
    if gp then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then if Mouse.Target then local isMulti = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) and UserInputService:IsKeyDown(Enum.KeyCode.LeftShift); SelectObject(Mouse.Target, isMulti) else if not (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) and UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)) then SelectObject(nil) end end end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then if input.KeyCode == Enum.KeyCode.C then CopySelection() elseif input.KeyCode == Enum.KeyCode.V then PasteSelection() elseif input.KeyCode == Enum.KeyCode.D then local clones = {}; for _, o in pairs(SelectedObjects) do if o.Archivable then local c = o:Clone(); c.Parent = WorldFolder; if c:IsA("BasePart") then c.Position = c.Position + Vector3.new(2,0,0) end; table.insert(clones, c) end end; SelectedObjects = clones; UpdateGizmos(); if #SelectedObjects > 0 then UpdatePropertiesUI(SelectedObjects[1]) end end end
    if input.KeyCode == Enum.KeyCode.Backspace then for _, o in pairs(SelectedObjects) do o:Destroy() end; SelectObject(nil) end
end)

if TabMundo then pCreate("SecEditor", TabMundo, "CreateSection", "World Editor v2.1 (Grid Snap)", "Left"); ToggleEditorUI = pCreate("ToggleEdit", TabMundo, "CreateToggle", { Name = "Ativar Editor [F3]", CurrentValue = false, Callback = function(Val) EditorSettings.Enabled = Val; ScreenGui.Enabled = Val; UpdateGizmos() end }) end
LogarEvento("SUCESSO", "Módulo World Editor v2.1 (Grid & Rot) carregado.")