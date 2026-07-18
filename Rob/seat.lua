--[==[
    MÓDULO: God Magnet & Auto-Sit v10.2 (VOID FIX)
    AUTOR: Sr. Gabotri (via Gemini)
    DESCRIÇÃO: Sistema de cura com trava física e correção de queda no void.
]==]

-- 1. SETUP DE AMBIENTE E SERVIÇOS
local Chassi = _G.GABOTRI_CHASSI
if not Chassi then
    warn("MÓDULO GOD SYSTEM: O Chassi Autoloader não foi encontrado.")
    return
end

local LogarEvento = Chassi.LogarEvento
local pCreate = Chassi.pCreate
local TabPlayer = Chassi.Abas.Player

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

-- 2. CONFIGURAÇÕES GLOBAIS
local GodSettings = {
    TargetSeat = workspace.MAP:GetChildren()[40].HealSeat,
    HealthAttribute = "LastHealth",
    
    -- Configurações Auto-Heal
    HealEnabled = false,
    MinHealth = 35,
    MaxHealth = 98,
    IsHealingState = false,
    
    -- Configurações Auto-Sit
    SitEnabled = false,
    SitDelay = 2.0,
    StandDelay = 0.5
}

-- 3. INICIALIZAÇÃO DO BANCO
if GodSettings.TargetSeat then
    GodSettings.TargetSeat.Transparency = 0
    GodSettings.TargetSeat.CanCollide = false
    GodSettings.TargetSeat.Anchored = false
    LogarEvento("INFO", "HealSeat configurado para Auto-Heal.")
end

-- 4. SISTEMA 01: AUTO-HEAL
--========================================================================
local HealConnection = nil

local function ControlHeal(state)
    GodSettings.HealEnabled = state
    LogarEvento(state and "SUCESSO" or "AVISO", "Auto-Heal System: " .. (state and "ATIVADO" or "DESATIVADO"))

    if state then
        HealConnection = RunService.Heartbeat:Connect(function()
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local seat = GodSettings.TargetSeat

            if not hum or not hrp or not seat then return end

            local currentHealth = LocalPlayer:GetAttribute(GodSettings.HealthAttribute) or hum.Health

            if currentHealth <= GodSettings.MinHealth and not GodSettings.IsHealingState then
                GodSettings.IsHealingState = true
                LogarEvento("AVISO", "HP Crítico! Iniciando trava de cura.")
            end

            if GodSettings.IsHealingState then
                seat.CanCollide = false
                if not hum.Sit then
                    seat.Anchored = false
                    seat.CFrame = hrp.CFrame * CFrame.new(0, -1.2, 0)
                    seat:Sit(hum)
                    task.wait() 
                    seat.Anchored = true
                end

                -- CORREÇÃO DO VOID AQUI
                if currentHealth >= GodSettings.MaxHealth then
                    GodSettings.IsHealingState = false
                    
                    -- 1. Primeiro solta a âncora do banco
                    seat.Anchored = false 
                    -- 2. Faz o player levantar
                    hum.Sit = false 
                    -- 3. Espera um milissegundo para a física separar os dois
                    task.wait() 
                    -- 4. Afasta o banco (agora sem levar o player junto)
                    seat.CFrame = CFrame.new(0, -500, 0) 
                    
                    LogarEvento("SUCESSO", "HP regenerado. Retornando à jornada.")
                end
            end
        end)
    else
        if HealConnection then 
            HealConnection:Disconnect() 
            if GodSettings.TargetSeat then GodSettings.TargetSeat.Anchored = false end
        end
        GodSettings.IsHealingState = false
    end
end

-- 5. SISTEMA 02: AUTO-SIT (TIMER LOOP)
--========================================================================
local function StartSitLoop()
    task.spawn(function()
        while GodSettings.SitEnabled do
            if GodSettings.IsHealingState then 
                task.wait(1) 
                continue 
            end

            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local seat = GodSettings.TargetSeat

            if hum and seat and not GodSettings.IsHealingState then
                seat.Anchored = false
                seat.CanCollide = false
                seat.CFrame = char.HumanoidRootPart.CFrame * CFrame.new(0, -1.2, 0)
                seat:Sit(hum)
                task.wait()
                seat.Anchored = true
                
                LogarEvento("INFO", "Auto-Sit: Sentado.")
                task.wait(GodSettings.SitDelay)

                if GodSettings.SitEnabled and not GodSettings.IsHealingState then
                    -- CORREÇÃO DO VOID NO LOOP TAMBÉM
                    seat.Anchored = false
                    hum.Sit = false
                    task.wait()
                    LogarEvento("INFO", "Auto-Sit: Levantado.")
                    task.wait(GodSettings.StandDelay)
                end
            else
                task.wait(1)
            end
        end
    end)
end

-- 6. INTERFACE (INTEGRAÇÃO RAYFIELD)
--========================================================================
if TabPlayer then
    pCreate("SecHealMagnet", TabPlayer, "CreateSection", "Auto-Heal (Configurável)", "Left")
    
    pCreate("TogAutoHeal", TabPlayer, "CreateToggle", {
        Name = "Ativar Auto-Heal",
        CurrentValue = false,
        Callback = function(v) ControlHeal(v) end
    })

    pCreate("SliderMinHealth", TabPlayer, "CreateSlider", {
        Name = "Sentar quando HP for:",
        Range = {1, 100}, Increment = 1, Suffix = " HP", CurrentValue = 35,
        Callback = function(v) GodSettings.MinHealth = v end
    })

    pCreate("SliderMaxHealth", TabPlayer, "CreateSlider", {
        Name = "Levantar quando HP for:",
        Range = {1, 100}, Increment = 1, Suffix = " HP", CurrentValue = 98,
        Callback = function(v) GodSettings.MaxHealth = v end
    })

    pCreate("SecAutoSit", TabPlayer, "CreateSection", "Auto-Sit (Loop)", "Right")

    pCreate("TogAutoSit", TabPlayer, "CreateToggle", {
        Name = "Ativar Auto-Sit Loop",
        CurrentValue = false,
        Callback = function(v) 
            GodSettings.SitEnabled = v 
            if v then StartSitLoop() end
            LogarEvento(v and "SUCESSO" or "AVISO", "Auto-Sit: " .. (v and "ON" or "OFF"))
        end
    })

    pCreate("SliderSitTime", TabPlayer, "CreateSlider", {
        Name = "Delay Sentado",
        Range = {0.1, 10}, Increment = 0.1, Suffix = "s", CurrentValue = 2,
        Callback = function(v) GodSettings.SitDelay = v end
    })

    pCreate("SliderStandTime", TabPlayer, "CreateSlider", {
        Name = "Delay Levantado",
        Range = {0.1, 10}, Increment = 0.1, Suffix = "s", CurrentValue = 0.5,
        Callback = function(v) GodSettings.StandDelay = v end
    })
end