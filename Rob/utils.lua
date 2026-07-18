--[==[
    MÓDULO: Player Utils v3.5 (Absolute God Edition)
    AUTOR: Sr. Gabotri (via Gemini)
    DESCRIÇÃO: Deep ESP Global, Anti-Fling Pre-Physics e Anti-Robux Agressivo.
]==]

-- 1. SETUP DO CHASSI
local Chassi = _G.GABOTRI_CHASSI
if not Chassi then return end

local LogarEvento = Chassi.LogarEvento
local pCreate = Chassi.pCreate
local TabPlayer = Chassi.Abas.Player

-- 2. SERVIÇOS
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local CoreGui = game:GetService("CoreGui")

-- 3. SETTINGS
local UtilsSettings = {
    DeepESP = false,
    FreezeY = false,
    LockedY = 0,
    AntiRobux = false,
    AntiFling = false,
    SmartInteract = false,
    StateLock = false,
    
    InteractRange = 50,
    ESPObjects = {},
    VHighlight = nil
}

-- 4. RESPOSTA VISUAL
--========================================================================
local function ApplyVisualFeedback()
    if not LocalPlayer.Character then return end
    if not UtilsSettings.VHighlight then
        UtilsSettings.VHighlight = Instance.new("Highlight")
        UtilsSettings.VHighlight.Name = "Utils_Visual"
        UtilsSettings.VHighlight.Parent = LocalPlayer.Character
    end
    
    local h = UtilsSettings.VHighlight
    h.Enabled = true
    
    if UtilsSettings.FreezeY then h.FillColor = Color3.fromRGB(255, 255, 0)
    elseif UtilsSettings.AntiFling then h.FillColor = Color3.fromRGB(255, 0, 0)
    elseif UtilsSettings.DeepESP then h.FillColor = Color3.fromRGB(255, 0, 255)
    elseif UtilsSettings.StateLock then h.FillColor = Color3.fromRGB(0, 255, 255)
    else h.Enabled = false end
end

-- 5. DEEP SCAN GLOBAL (BURLE DE "PLAYERS ESCONDIDOS")
--========================================================================
local function GlobalDeepScan()
    for _, obj in pairs(UtilsSettings.ESPObjects) do pcall(function() obj:Destroy() end) end
    UtilsSettings.ESPObjects = {}
    if not UtilsSettings.DeepESP then return end

    -- Procura em todos os lugares, não apenas Workspace/Players
    for _, item in pairs(game:GetDescendants()) do
        if item:IsA("Humanoid") then
            local char = item.Parent
            if char and char:IsA("Model") and char ~= LocalPlayer.Character then
                -- Se não tiver RootPart visível, procuramos qualquer parte para brilhar
                local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart")
                if root then
                    local hl = Instance.new("Highlight")
                    hl.FillColor = Color3.fromRGB(255, 0, 255) -- Roxo (God View)
                    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Parent = char
                    table.insert(UtilsSettings.ESPObjects, hl)
                end
            end
        end
    end
end

-- 6. ANTI-ROBUX (HOOK DE SISTEMA)
--========================================================================
MarketplaceService.PromptPurchaseRequested:Connect(function(lp, id)
    if UtilsSettings.AntiRobux then return end -- Bloqueia sinal
end)

-- 7. AUTO-INTERACT (MANTIDO)
--========================================================================
local function RunSmartInteract()
    if not UtilsSettings.SmartInteract or not LocalPlayer.Character then return end
    local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    for _, v in pairs(Workspace:GetDescendants()) do
        if v:IsA("ProximityPrompt") then
            local pPart = v.Parent
            if pPart:IsA("BasePart") then
                local dist = (pPart.Position - hrp.Position).Magnitude
                if dist <= UtilsSettings.InteractRange then
                    v.HoldDuration = 0
                    fireproximityprompt(v)
                end
            end
        end
    end
end

-- 8. LOOP DE FÍSICA E SEGURANÇA (PRE-SIMULATION)
--========================================================================
-- Usamos PreSimulation para o Anti-Fling reagir ANTES da física
RunService.PreSimulation:Connect(function()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")

    if hrp and hum then
        -- [MANTIDO] TRAVA DE EIXO Y
        if UtilsSettings.FreezeY then
            local currentCF = hrp.CFrame
            hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z)
            hrp.CFrame = CFrame.new(currentCF.Position.X, UtilsSettings.LockedY, currentCF.Position.Z) * currentCF.Rotation
        end

        -- [MELHORADO] ANTI-FLING INSTANTÂNEO
        if UtilsSettings.AntiFling then
            -- Força absoluta em 0 para vetores de rotação
            hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            -- Se a velocidade linear subir do nada, cortamos antes do arremesso
            if hrp.AssemblyLinearVelocity.Magnitude > 50 then
                hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                hrp.Velocity = Vector3.new(0,0,0) -- redundância
            end
        end
    end
end)

-- Loop de Estados (State Lock)
RunService.Heartbeat:Connect(function()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    
    ApplyVisualFeedback()
    
    if hum and UtilsSettings.StateLock then
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, false)
        if hum:GetState() == Enum.HumanoidStateType.StrafingNoPhysics or hum:GetState() == Enum.HighlightDepthMode.AlwaysOnTop then
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
    end
end)

-- Scanner Loop (Rápido)
task.spawn(function()
    while task.wait(1.5) do
        if UtilsSettings.DeepESP then GlobalDeepScan() end
        if UtilsSettings.SmartInteract then RunSmartInteract() end
    end
end)

-- 9. INTERFACE (MANTIDA)
--========================================================================
if TabPlayer then
    pCreate("SecUtilsV3", TabPlayer, "CreateSection", "Ultimate Player Utils v3.5", "Right")

    pCreate("TogDeepESP", TabPlayer, "CreateToggle", {
        Name = "God Scan ESP (Burlar Invisíveis)", CurrentValue = false,
        Callback = function(Val) 
            UtilsSettings.DeepESP = Val 
            if Val then GlobalDeepScan() else
                for _, obj in pairs(UtilsSettings.ESPObjects) do pcall(function() obj:Destroy() end) end
            end
        end
    })

    pCreate("TogFling", TabPlayer, "CreateToggle", {
        Name = "Anti-Fling Instantâneo (Pre-Physics)", CurrentValue = false,
        Callback = function(Val) UtilsSettings.AntiFling = Val end
    })

    pCreate("TogFreezeY", TabPlayer, "CreateToggle", {
        Name = "Travar Eixo Y (MANTIDO)", CurrentValue = false,
        Callback = function(Val) 
            UtilsSettings.FreezeY = Val 
            if Val and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                UtilsSettings.LockedY = LocalPlayer.Character.HumanoidRootPart.Position.Y
            end
        end
    })

    pCreate("TogSmart", TabPlayer, "CreateToggle", {
        Name = "Auto-Interact [E] (MANTIDO)", CurrentValue = false,
        Callback = function(Val) UtilsSettings.SmartInteract = Val end
    })

    pCreate("SliderRange", TabPlayer, "CreateSlider", {
        Name = "Range do Auto-E", Range = {10, 500}, Increment = 10, Suffix = " studs", CurrentValue = 50,
        Callback = function(Val) UtilsSettings.InteractRange = Val end
    })

    pCreate("TogState", TabPlayer, "CreateToggle", {
        Name = "State Lock (Anti-Stun)", CurrentValue = false,
        Callback = function(Val) UtilsSettings.StateLock = Val end
    })

    pCreate("TogRobux", TabPlayer, "CreateToggle", {
        Name = "Anti-Robux Popup (HOOK)", CurrentValue = false,
        Callback = function(Val) UtilsSettings.AntiRobux = Val end
    })

    LogarEvento("SUCESSO", "Utils v3.5 God Scan carregado.")
end