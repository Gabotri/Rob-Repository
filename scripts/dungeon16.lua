--[[ 
    GABOTRI HUB - MASTER ENGINE v15.8 (Hyper-Visual & Shield Guard)
    Status: EXAUSTIVO / LOGS COMPLETOS
    Sistemas: Kill Aura, Auto-Face, Visual Projectiles, Shield Meter, Gizmos.
]]

print("--------------------------------------------------")
print("[LOG] Iniciando Gabotri Hub v15.8 - Sr. Gabotri")
print("[LOG] Erro CylinderHandleAdornment corrigido (Height).")
print("--------------------------------------------------")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local lp = Players.LocalPlayer

-- CONFIGURAÇÕES EXAUSTIVAS
local CONFIG = {
    AttackRadius = 350,
    SafeSpeed = 18.5,
    GizmoColor = Color3.fromRGB(0, 255, 255),
    MenuKey = Enum.KeyCode.Insert,
    ProjectileSpeed = 120
}

-- ESTADOS GLOBAIS
_G.GABOTRI_ACTIVE = true
_G.GABOTRI_STATES = {
    KillAura = false,
    MultiHit = false,
    WallCheck = true,
    VisualProjectiles = true, -- Mostrar efeitos de fogo/mágica
    AutoFace = false,          -- Virar para o inimigo para bloquear
    AutoPotion = false,        -- Usar poções baseado no PotionsClient.lua
    Gizmos = true,
    MenuVisible = true
}

-- REMOTES E PASTAS
local Remotes = {
    Attack = ReplicatedStorage:WaitForChild("Events"):WaitForChild("AttackV2"),
    VFX = ReplicatedStorage:WaitForChild("Events"):WaitForChild("VFX_Client"),
    Potion = ReplicatedStorage:WaitForChild("Events"):WaitForChild("UsePotion"),
    Blocking = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Blocking")
}

-------------------------------------------------------------------------------
-- 1. SISTEMA DE GIZMOS E UI DE SHIELD (Hyper-Visibility)
-------------------------------------------------------------------------------
local function SetupGizmos()
    -- Círculo de Alcance (Correção de Height)
    local RangeGizmo = Instance.new("CylinderHandleAdornment")
    RangeGizmo.Name = "GabotriRange"
    RangeGizmo.Height = 0.5 -- Corrigido de Length para Height
    RangeGizmo.Radius = CONFIG.AttackRadius
    RangeGizmo.Transparency = 0.8
    RangeGizmo.Color3 = CONFIG.GizmoColor
    RangeGizmo.AlwaysOnTop = false
    RangeGizmo.Parent = CoreGui

    -- UI de Monitoramento de Escudo
    local ShieldGui = Instance.new("ScreenGui", CoreGui)
    ShieldGui.Name = "GabotriShieldMeter"
    
    local Bar = Instance.new("Frame", ShieldGui)
    Bar.Size = UDim2.new(0, 250, 0, 25)
    Bar.Position = UDim2.new(0.5, -125, 0.8, 0)
    Bar.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    Instance.new("UICorner", Bar)

    local Fill = Instance.new("Frame", Bar)
    Fill.Size = UDim2.new(1, 0, 1, 0)
    Fill.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
    Instance.new("UICorner", Fill)

    local Text = Instance.new("TextLabel", Bar)
    Text.Size = UDim2.new(1, 0, 1, 0)
    Text.BackgroundTransparency = 1
    Text.TextColor3 = Color3.new(1,1,1)
    Text.Font = Enum.Font.GothamBold
    Text.Text = "SHIELD: 100%"

    return RangeGizmo, Fill, Text
end

local RangeGizmo, ShieldFill, ShieldText = SetupGizmos()

-------------------------------------------------------------------------------
-- 2. MOTOR DE BYPASS E ATRIBUTOS (Frequência Heartbeat)
-------------------------------------------------------------------------------
task.spawn(function()
    print("[LOG] Iniciando Motor de Bypass e Sync de Atributos.")
    while _G.GABOTRI_ACTIVE do
        local char = lp.Character
        if char then
            -- Bypass de Stun
            char:SetAttribute("Stunned", false)
            char:SetAttribute("IsRooted", false)
            
            -- Travando Velocidade e Pulo
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.WalkSpeed = CONFIG.SafeSpeed
                char:SetAttribute("WalkSpeed", CONFIG.SafeSpeed)
                if hum.JumpHeight == 0 then hum.JumpHeight = 7.2 end
            end

            -- Monitorando Atributos de Dungeon
            local blocking = char:GetAttribute("Blocking") or 0
            local maxBlocking = char:GetAttribute("MaxBlocking") or 100
            local hp = char:GetAttribute("HP") or 100
            local maxHp = char:GetAttribute("MaxHP") or 100

            -- Atualizando UI
            local percent = math.clamp(blocking / maxBlocking, 0, 1)
            ShieldFill.Size = UDim2.new(percent, 0, 1, 0)
            ShieldText.Text = string.format("SHIELD: %d%% | HP: %d", math.floor(percent * 100), math.floor(hp))
            
            -- Gizmo Follow
            if char:FindFirstChild("HumanoidRootPart") then
                RangeGizmo.CFrame = char.HumanoidRootPart.CFrame * CFrame.Angles(math.rad(90), 0, 0)
            end

            -- AUTO-POTION
            if _G.GABOTRI_STATES.AutoPotion then
                if hp < (maxHp * 0.4) then 
                    Remotes.Potion:FireServer(1) -- HP Potion
                end
                if (char:GetAttribute("MP") or 100) < 20 then
                    Remotes.Potion:FireServer(2) -- MP Potion
                end
            end
        end
        RunService.Heartbeat:Wait()
    end
end)

-------------------------------------------------------------------------------
-- 3. MOTOR DE PROJÉTEIS VISUAIS (Bolas de Fogo/Efeitos)
-------------------------------------------------------------------------------
local function CreateVisualEffect(target)
    if not _G.GABOTRI_STATES.VisualProjectiles then return end
    
    pcall(function()
        local char = lp.Character
        local origin = (char.HumanoidRootPart.CFrame * CFrame.new(0, 0.5, -1)).Position
        local targetPos = target.Position
        
        -- Simulando Projétil do CombatClient
        local part = Instance.new("Part", workspace.VFX)
        part.Size = Vector3.new(1, 1, 3)
        part.Color = Color3.fromRGB(0, 255, 255)
        part.Material = Enum.Material.Neon
        part.CanCollide = false
        part.CFrame = CFrame.lookAt(origin, targetPos)
        
        local dist = (targetPos - origin).Magnitude
        local t = TweenService:Create(part, TweenInfo.new(dist/CONFIG.ProjectileSpeed, Enum.EasingStyle.Linear), {
            CFrame = CFrame.new(targetPos),
            Transparency = 1
        })
        t:Play()
        game.Debris:AddItem(part, 1)
    end)
end

-------------------------------------------------------------------------------
-- 4. INTELIGÊNCIA DE ALVOS (Filtragem Seletiva v15.9)
-------------------------------------------------------------------------------
local function GetTargets()
    local list = {}
    local char = lp.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return list end

    for _, enemy in pairs(workspace.Characters:GetChildren()) do
        -- 1. Verificação de existência e se não é o próprio player
        if enemy == char or not enemy:FindFirstChild("HumanoidRootPart") then continue end
        
        -- 2. FILTRAGEM DE ALVOS (Blacklist)
        local enemyName = enemy.Name
        
        -- Ignorar Players Reais
        if Players:FindFirstChild(enemyName) then 
            continue 
        end
        
        -- Ignorar NPCs marcados
        if string.find(enemyName, "%(NPC%)") then 
            continue 
        end
        
        -- Ignorar Bonecos de Treino
        if enemyName == "TrainingPole" then 
            continue 
        end

       -- Ignorar Portas
        if enemyName == "Door" then 
            continue 
        end

        -- 3. Verificação de Vida/Estado
        if enemy:GetAttribute("IsDied") or (enemy:FindFirstChildOfClass("Humanoid") and enemy:FindFirstChildOfClass("Humanoid").Health <= 0) then
            continue
        end

        -- 4. Verificação de Distância e Raycast
        local dist = (enemy.HumanoidRootPart.Position - char.HumanoidRootPart.Position).Magnitude
        if dist <= CONFIG.AttackRadius then
            local params = RaycastParams.new()
            params.FilterDescendantsInstances = {char, workspace.IgnoreRaycast, workspace.VFX}
            params.FilterType = Enum.RaycastFilterType.Exclude
            
            local ray = workspace:Raycast(char.HumanoidRootPart.Position, (enemy.HumanoidRootPart.Position - char.HumanoidRootPart.Position), params)
            
            if not ray or ray.Instance:IsDescendantOf(enemy) or ray.Instance.CanCollide == false then
                table.insert(list, {Model = enemy, ID = enemy:GetAttribute("ID")})
            end
        end
    end
    
    if #list > 0 then
        print("[LOG] Alvos detectados após filtragem: " .. #list)
    end
    
    return list
end

-------------------------------------------------------------------------------
-- 5. LOOP DE ATAQUE (Kill Aura v16.0)
-------------------------------------------------------------------------------
task.spawn(function()
    print("[LOG] Motor Ghost v16.0 Operacional - Proteção por Raycast Ativa.")
    while _G.GABOTRI_ACTIVE do
        if _G.GABOTRI_STATES.KillAura then
            local char = lp.Character
            -- VERIFICAÇÃO DE ESTADO (Mimetizando CombatClient.lua)
            if char and char:GetAttribute("IsEquipped") and not char:GetAttribute("Stunned") then
                local targets = GetTargets()
                if #targets > 0 then
                    local target = targets[1].Model
                    local targetHRP = target:FindFirstChild("HumanoidRootPart")
                    
                    if targetHRP then
                        local combo = char:GetAttribute("Combo") or 1
                        local atkSpeed = char:GetAttribute("AttackSpeed") or 1
                        local weapon = char:GetAttribute("CurrentWeapon")

                        -- 1. WALL CHECK (A sua maior dor de cabeça)
                        local origin = char.HumanoidRootPart.Position
                        local destination = targetHRP.Position
                        local direction = (destination - origin).Unit
                        
                        local rayParams = RaycastParams.new()
                        -- Excluímos o que o jogo exclui: VFX, IgnoreRaycast e o próprio char
                        rayParams.FilterDescendantsInstances = {char, workspace.IgnoreRaycast, workspace.VFX, workspace.Projectiles}
                        rayParams.FilterType = Enum.RaycastFilterType.Exclude

                        local hitResult = workspace:Raycast(origin, direction * CONFIG.AttackRadius, rayParams)

                        -- Só atacamos se o Raycast atingir o alvo ou nada (caminho livre)
                        if not hitResult or hitResult.Instance:IsDescendantOf(target) then
                            pcall(function()
                                -- SEQUÊNCIA DE REMOTES LEGÍTIMA
                                -- State 1: Iniciar Ataque
                                Remotes.Attack:FireServer(1, combo)
                                
                                -- Direção comprimida como o jogo faz
                                local compressedDir = string.format("%.2f:%.2f:%.2f", direction.X, direction.Y, direction.Z)
                                
                                -- State 4: Disparar (Simulando o marker "HitStart")
                                task.wait(0.05) 
                                Remotes.Attack:FireServer(4, combo, nil, compressedDir)

                                -- State 5: Confirmação de Hit (Simulando tempo de viagem do projétil)
                                local dist = (destination - origin).Magnitude
                                local travelTime = math.clamp(dist / 120, 0.05, 0.3) -- Velocidade do projétil
                                task.wait(travelTime)
                                
                                Remotes.Attack:FireServer(5, combo, {target:GetAttribute("ID")})
                                
                                -- State 3: Finalizar (Cooldown)
                                Remotes.Attack:FireServer(3, combo)
                                
                                print("[LOG] Hit Confirmado: " .. target.Name .. " | Dist: " .. math.floor(dist))
                            end)
                        else
                            -- Se houver parede, não enviamos NADA ao servidor. Ghost mode.
                            -- print("[LOG] Alvo atrás de obstáculo: " .. hitResult.Instance.Name)
                        end
                    end
                end
            end
        end
        -- O wait aqui deve ser dinâmico baseado no seu AttackSpeed
        local currentAtkSpeed = lp.Character and lp.Character:GetAttribute("AttackSpeed") or 1
        task.wait(0.4 / currentAtkSpeed) 
    end
end)

-------------------------------------------------------------------------------
-- 6. MENU DE CONTROLE (Draggable)
-------------------------------------------------------------------------------
local function CreateMenu()
    local MenuGui = Instance.new("ScreenGui", CoreGui)
    MenuGui.Name = "GabotriHubMenu"
    MenuGui.Enabled = _G.GABOTRI_STATES.MenuVisible

    local Main = Instance.new("Frame", MenuGui)
    Main.Size = UDim2.new(0, 200, 0, 220)
    Main.Position = UDim2.new(0.02, 0, 0.05, 0)
    Main.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    Instance.new("UICorner", Main)

    local Header = Instance.new("TextLabel", Main)
    Header.Size = UDim2.new(1, 0, 0, 35)
    Header.Text = "GABOTRI MASTER v15.8"
    Header.TextColor3 = Color3.fromRGB(0, 200, 255)
    Header.Font = Enum.Font.GothamBold
    Header.BackgroundTransparency = 1

    local function Toggle(txt, pos, key)
        local B = Instance.new("TextButton", Main)
        B.Size = UDim2.new(1, -20, 0, 30)
        B.Position = UDim2.new(0, 10, 0, pos)
        B.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
        B.Text = txt .. (_G.GABOTRI_STATES[key] and ": ON" or ": OFF")
        B.TextColor3 = _G.GABOTRI_STATES[key] and Color3.new(0,1,0) or Color3.new(1,0,0)
        Instance.new("UICorner", B)
        
        B.MouseButton1Click:Connect(function()
            _G.GABOTRI_STATES[key] = not _G.GABOTRI_STATES[key]
            B.Text = txt .. (_G.GABOTRI_STATES[key] and ": ON" or ": OFF")
            B.TextColor3 = _G.GABOTRI_STATES[key] and Color3.new(0,1,0) or Color3.new(1,0,0)
        end)
    end

    Toggle("KILL AURA", 45, "KillAura")
    Toggle("PROJECTILES", 85, "VisualProjectiles")
    Toggle("AUTO-FACE", 125, "AutoFace")
    Toggle("AUTO-POTION", 165, "AutoPotion")

    return MenuGui
end

local MasterMenu = CreateMenu()

UserInputService.InputBegan:Connect(function(i, c)
    if not c and i.KeyCode == CONFIG.MenuKey then
        _G.GABOTRI_STATES.MenuVisible = not _G.GABOTRI_STATES.MenuVisible
        MasterMenu.Enabled = _G.GABOTRI_STATES.MenuVisible
    end
end)

print("[SUCCESS] Engine v15.8 Ativa. Pressione 'INSERT' para o menu.")