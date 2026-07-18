--[==[
    MÓDULO: Global God Utils v4.1 (Safe Load & Engine-Level)
    AUTOR: Sr. Gabotri (via Gemini)
    DESCRIÇÃO: Hooks universais com proteção contra falha de carregamento.
]==]

-- 1. AGUARDA O CHASSI (Prevenção de Erro de Carregamento)
repeat task.wait(0.5) until _G.GABOTRI_CHASSI
local Chassi = _G.GABOTRI_CHASSI

local LogarEvento = Chassi.LogarEvento
local pCreate = Chassi.pCreate
local TabPlayer = Chassi.Abas.Player

LogarEvento("INFO", "Iniciando carregamento do Global God Utils...")

-- 2. SERVIÇOS
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer

-- 3. CONFIGURAÇÕES
local GodSettings = {
    MetatableProtection = false,
    RemoteFirewall = false,
    BlockedRemotes = {"Die", "TakeDamage", "RequestStun", "FlingEvent", "Damage"},
    
    StateEnforcer = false,
    BlinkDistance = 20,
    AntiFlingAgressivo = false,
    InteractionESP = false,
    Fullbright = false,

    OriginalLighting = {
        Brightness = Lighting.Brightness,
        ClockTime = Lighting.ClockTime,
        FogEnd = Lighting.FogEnd
    }
}

-- 4. HOOKS DE MOTOR (COM PROTEÇÃO PCALL)
--========================================================================

-- Hook de Index (Proteção de Propriedades)
local statusIndex, errIndex = pcall(function()
    local RawMetatable = getrawmetatable(game)
    local OldIndex = RawMetatable.__index
    setreadonly(RawMetatable, false)

    RawMetatable.__index = newcclosure(function(self, index)
        if GodSettings.MetatableProtection and not checkcaller() then
            if self:IsA("Humanoid") then
                if index == "WalkSpeed" then return 16 end
                if index == "JumpPower" then return 50 end
            end
        end
        return OldIndex(self, index)
    end)
    setreadonly(RawMetatable, true)
end)

if not statusIndex then LogarEvento("ERRO", "Falha no Metatable Hook: " .. tostring(errIndex)) end

-- Hook de Namecall (Firewall de Remotes)
local statusNamecall, errNamecall = pcall(function()
    local OldNamecall
    OldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local Method = getnamecallmethod()
        if GodSettings.RemoteFirewall and (Method == "FireServer" or Method == "InvokeServer") then
            for _, blocked in pairs(GodSettings.BlockedRemotes) do
                if self.Name:find(blocked) then
                    return nil 
                end
            end
        end
        return OldNamecall(self, ...)
    end))
end)

if not statusNamecall then LogarEvento("ERRO", "Falha no Namecall Hook: " .. tostring(errNamecall)) end

-- 5. LÓGICA DE INTERAÇÃO E VISUAIS
--========================================================================
local function UpdateInteractionESP()
    if not GodSettings.InteractionESP then return end
    for _, v in pairs(Workspace:GetDescendants()) do
        if v:IsA("ClickDetector") or v:IsA("ProximityPrompt") then
            local parent = v.Parent
            if parent:IsA("BasePart") and not parent:FindFirstChild("GodInteractHL") then
                local hl = Instance.new("Highlight")
                hl.Name = "GodInteractHL"
                hl.FillColor = Color3.fromRGB(0, 255, 150)
                hl.Parent = parent
            end
        end
    end
end

-- 6. LOOP DE CORE (HEARTBEAT)
--========================================================================
RunService.Heartbeat:Connect(function()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")

    if hum and hrp then
        -- State Enforcer
        if GodSettings.StateEnforcer then
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            if hum:GetState() ~= Enum.HumanoidStateType.Running then
                hum:ChangeState(Enum.HumanoidStateType.Running)
            end
        end

        -- Anti-Fling Agressivo
        if GodSettings.AntiFlingAgressivo then
            hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            if hrp.AssemblyLinearVelocity.Magnitude > 65 then
                hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            end
        end

        -- Lighting
        if GodSettings.Fullbright then
            Lighting.Brightness = 2
            Lighting.ClockTime = 12
            Lighting.FogEnd = 999999
        end
    end
end)

-- 7. INPUTS (BLINK)
--========================================================================
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.V and LocalPlayer.Character then
        local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = hrp.CFrame * CFrame.new(0, 0, -GodSettings.BlinkDistance)
        end
    end
end)

-- 8. INTERFACE SIRIUS
--========================================================================
if TabPlayer then
    pCreate("SecGodv4", TabPlayer, "CreateSection", "Global God Utils v4.1", "Left")

    pCreate("TogMetaGod", TabPlayer, "CreateToggle", {
        Name = "Metatable Protection (Ocultar)",
        CurrentValue = false,
        Callback = function(Val) GodSettings.MetatableProtection = Val end
    })

    pCreate("TogFirewallGod", TabPlayer, "CreateToggle", {
        Name = "Remote Firewall (Imortalidade)",
        CurrentValue = false,
        Callback = function(Val) GodSettings.RemoteFirewall = Val end
    })

    pCreate("TogStateGod", TabPlayer, "CreateToggle", {
        Name = "State Enforcer (Anti-Stun)",
        CurrentValue = false,
        Callback = function(Val) GodSettings.StateEnforcer = Val end
    })

    pCreate("TogIntGod", TabPlayer, "CreateToggle", {
        Name = "Scanner de Interativos (ESP)",
        CurrentValue = false,
        Callback = function(Val) 
            GodSettings.InteractionESP = Val 
            if Val then task.spawn(function() while GodSettings.InteractionESP do UpdateInteractionESP() task.wait(4) end end) end
        end
    })

    pCreate("TogFlingGod", TabPlayer, "CreateToggle", {
        Name = "Anti-Fling Engine Level",
        CurrentValue = false,
        Callback = function(Val) GodSettings.AntiFlingAgressivo = Val end
    })

    pCreate("TogBrightGod", TabPlayer, "CreateToggle", {
        Name = "Fullbright Universal",
        CurrentValue = false,
        Callback = function(Val) 
            GodSettings.Fullbright = Val 
            if not Val then
                Lighting.Brightness = GodSettings.OriginalLighting.Brightness
                Lighting.ClockTime = GodSettings.OriginalLighting.ClockTime
                Lighting.FogEnd = GodSettings.OriginalLighting.FogEnd
            end
        end
    })

    LogarEvento("SUCESSO", "Global God Utils v4.1 carregado com sucesso.")
else
    LogarEvento("ERRO", "Falha ao localizar TabPlayer no Chassi.")
end