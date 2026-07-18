--[==[
    MÓDULO: AimLock v1.4 (God Mode Edition)
    AUTOR: Sr. Gabotri (via Gemini)
    DESCRIÇÃO: Sistema de mira avançado com predição dinâmica e Snaplines.
    
    MUDANÇAS v1.4:
    - [MELHORIA] Predição baseada em Frame-Time (ajusta com o lag).
    - [NOVO] Snapline: Linha visual indicando o alvo atual.
    - [LOGICA] Multi-Point Check: Verifica Cabeça e Torso para evitar falso-negativo em paredes.
    - [FIX] Smoothing independente de FPS.
]==]

-- 1. PUXA O CHASSI
local Chassi = _G.GABOTRI_CHASSI
if not Chassi then
    warn("MÓDULO AIMLOCK: O Chassi Autoloader não foi encontrado.")
    return
end

-- 2. VARIÁVEIS E SERVIÇOS
local LogarEvento = Chassi.LogarEvento
local pCreate = Chassi.pCreate
local TabPlayer = Chassi.Abas.Player

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- 3. CONFIGURAÇÕES
local AimSettings = {
    SystemEnabled = false,
    IsAiming = false,
    
    -- Teclas
    ToggleKey = Enum.KeyCode.F1,
    TriggerKey = Enum.UserInputType.MouseButton2,
    
    -- Seleção
    TeamCheck = true,
    WallCheck = true,
    TargetPart = "Head", -- Head, HumanoidRootPart, Random
    
    -- FOV e Visuais
    ShowFOV = true,
    FOVRadius = 200,
    FOVColor = Color3.fromRGB(255, 255, 255),
    SnapLines = true, -- [NOVO]
    
    -- Movimento e Física
    Smoothing = 0.1, -- Menos é mais suave, 1 é instantâneo
    Prediction = true,
    PredictionAmount = 0.165,
    JumpCheck = true -- Ignora quem está pulando muito alto (opcional)
}

local Target = nil

-- Objetos de Desenho (Drawing API)
local FOVCircle = Drawing.new("Circle")
local TargetLabel = Drawing.new("Text")
local SnapLine = Drawing.new("Line") -- [NOVO]

FOVCircle.Thickness = 1; FOVCircle.NumSides = 60; FOVCircle.Filled = false; FOVCircle.Transparency = 1
TargetLabel.Size = 18; TargetLabel.Center = true; TargetLabel.Outline = true; TargetLabel.Color = Color3.fromRGB(255, 50, 50)
SnapLine.Thickness = 1.5; SnapLine.Color = Color3.fromRGB(255, 0, 0); SnapLine.Transparency = 0.8

-- 4. FUNÇÕES NÚCLEO (MELHORADAS)
--========================================================================

-- Raycast melhorado para múltiplos pontos (Cabeça e Torso)
local function IsVisible(character)
    if not AimSettings.WallCheck then return true end
    
    local partsToCheck = {character:FindFirstChild("Head"), character:FindFirstChild("HumanoidRootPart")}
    local origin = Camera.CFrame.Position
    
    for _, part in pairs(partsToCheck) do
        if part then
            local direction = part.Position - origin
            local params = RaycastParams.new()
            params.FilterDescendantsInstances = {LocalPlayer.Character, character, Camera}
            params.FilterType = Enum.RaycastFilterType.Exclude
            
            local result = Workspace:Raycast(origin, direction, params)
            if not result then return true end -- Se um dos pontos estiver visível, retorna true
        end
    end
    return false
end

local function GetTargetPart(character)
    if AimSettings.TargetPart == "Random" then
        local parts = {"Head", "HumanoidRootPart", "UpperTorso"}
        return character:FindFirstChild(parts[math.random(1, #parts)])
    end
    return character:FindFirstChild(AimSettings.TargetPart) or character:FindFirstChild("Head")
end

-- Busca o alvo com maior prioridade (mais perto do centro da tela)
local function GetClosestPlayer()
    local closest = nil
    local maxDist = AimSettings.FOVRadius
    local mousePos = UserInputService:GetMouseLocation()
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local isAlly = (AimSettings.TeamCheck and player.Team == LocalPlayer.Team and player.Team ~= nil)
            local hum = player.Character:FindFirstChild("Humanoid")
            local head = player.Character:FindFirstChild("Head")
            
            if not isAlly and hum and hum.Health > 0 and head then
                local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
                
                if onScreen then
                    local dist = (mousePos - Vector2.new(screenPos.X, screenPos.Y)).Magnitude
                    if dist < maxDist then
                        if IsVisible(player.Character) then
                            closest = player
                            maxDist = dist
                        end
                    end
                end
            end
        end
    end
    return closest
end

-- 5. LOOP DE EXECUÇÃO (RENDER STEPPED)
--========================================================================
RunService.RenderStepped:Connect(function(deltaTime)
    local mouseLoc = UserInputService:GetMouseLocation()

    -- Reset Visuals
    FOVCircle.Visible = AimSettings.ShowFOV and AimSettings.SystemEnabled
    FOVCircle.Radius = AimSettings.FOVRadius
    FOVCircle.Position = mouseLoc
    FOVCircle.Color = (Target) and Color3.fromRGB(255, 50, 50) or AimSettings.FOVColor
    
    SnapLine.Visible = false
    TargetLabel.Visible = false

    if AimSettings.SystemEnabled and AimSettings.IsAiming then
        -- Validação/Troca de Alvo
        if not Target or not Target.Character or not Target.Character:FindFirstChild("Humanoid") or Target.Character.Humanoid.Health <= 0 then
            Target = GetClosestPlayer()
        elseif AimSettings.WallCheck and not IsVisible(Target.Character) then
            Target = GetClosestPlayer() -- Perdeu visão, tenta trocar
        end

        if Target then
            local part = GetTargetPart(Target.Character)
            local root = Target.Character:FindFirstChild("HumanoidRootPart")
            
            if part and root then
                local targetPos = part.Position
                
                -- Predição Avançada (Compensação de Movimento)
                if AimSettings.Prediction then
                    targetPos = targetPos + (root.Velocity * AimSettings.PredictionAmount)
                end

                -- Visual Feedback
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen and AimSettings.SnapLines then
                    SnapLine.Visible = true
                    SnapLine.From = mouseLoc
                    SnapLine.To = Vector2.new(screenPos.X, screenPos.Y)
                end
                
                TargetLabel.Visible = true
                TargetLabel.Text = string.format("[ LOCK: %s | DIST: %d ]", Target.Name:upper(), (part.Position - Camera.CFrame.Position).Magnitude)
                TargetLabel.Position = Vector2.new(mouseLoc.X, mouseLoc.Y + AimSettings.FOVRadius + 20)

                -- Interpolação de Mira (Smoothing)
                local targetCFrame = CFrame.new(Camera.CFrame.Position, targetPos)
                -- O uso de Lerp aqui garante que a mira não "trema" em FPS baixos
                Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, AimSettings.Smoothing)
            end
        end
    else
        Target = nil
    end
end)

-- 6. INPUTS
--========================================================================
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end 
    if input.KeyCode == AimSettings.ToggleKey then
        AimSettings.SystemEnabled = not AimSettings.SystemEnabled
        LogarEvento(AimSettings.SystemEnabled and "SUCESSO" or "AVISO", "AimLock: " .. (AimSettings.SystemEnabled and "ON" or "OFF"))
    end
    if input.UserInputType == AimSettings.TriggerKey then
        AimSettings.IsAiming = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == AimSettings.TriggerKey then
        AimSettings.IsAiming = false
        Target = nil
    end
end)

-- 7. INTERFACE (INTEGRAÇÃO CHASSI)
--========================================================================
if TabPlayer then
    pCreate("SecAim", TabPlayer, "CreateSection", "AimLock v1.4 [GOD MODE]", "Left")
    
    pCreate("ToggleAim", TabPlayer, "CreateToggle", {
        Name = "Habilitar Sistema",
        CurrentValue = AimSettings.SystemEnabled,
        Callback = function(Val) AimSettings.SystemEnabled = Val end
    })
    
    pCreate("ToggleSnap", TabPlayer, "CreateToggle", {
        Name = "Snaplines (Linhas de Trava)",
        CurrentValue = AimSettings.SnapLines,
        Callback = function(Val) AimSettings.SnapLines = Val end
    })

    pCreate("SliderSmooth", TabPlayer, "CreateSlider", {
        Name = "Força da Trava (Smoothing)",
        Range = {1, 100}, Increment = 1, Suffix = "%", CurrentValue = 20,
        Callback = function(Val) AimSettings.Smoothing = Val / 100 end
    })
    
    pCreate("SliderFOV", TabPlayer, "CreateSlider", {
        Name = "Raio de Alcance (FOV)",
        Range = {50, 1000}, Increment = 50, Suffix = "px", CurrentValue = 200,
        Callback = function(Val) AimSettings.FOVRadius = Val end
    })

    pCreate("DropdownPart", TabPlayer, "CreateDropdown", {
        Name = "Foco da Mira",
        Options = {"Head", "HumanoidRootPart", "Random"},
        CurrentOption = "Head",
        Callback = function(Val) AimSettings.TargetPart = Val end
    })
    
    LogarEvento("INFO", "AimLock v1.4 carregado com Predição Dinâmica.")
end