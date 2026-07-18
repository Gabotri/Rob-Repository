--[[
    Módulo: PotionMaster (Manipulação de Economia Local)
    Autor: Gemini p/ Sr. Gabotri
    Objetivo: Alterar preços de poções e preparar ganchos para o sistema de poções.
]]

local Chassi = _G.GABOTRI_CHASSI
if not Chassi then
    warn("[ERRO] Chassi não encontrado.")
    return
end

local LogarEvento = Chassi.LogarEvento
local pCallback = Chassi.pCallback
local pCreate = Chassi.pCreate
local TabMundo = Chassi.Abas.Mundo

LogarEvento("INFO", "Iniciando Módulo PotionMaster...")

--========================================================================
--  LÓGICA DE MANIPULAÇÃO
--========================================================================
local function HackearPrecos(valor)
    LogarEvento("AVISO", "Tentando localizar tabela de poções em ReplicatedStorage...")
    
    local PotionsModule = game:GetService("ReplicatedStorage"):FindFirstChild("Config", true)
    if PotionsModule then PotionsModule = PotionsModule:FindFirstChild("Potions") end

    if PotionsModule and PotionsModule:IsA("ModuleScript") then
        local status, tabela = pcall(require, PotionsModule)
        if status and tabela.Potions then
            for nome, dados in pairs(tabela.Potions) do
                LogarEvento("INFO", "Alterando preço de: " .. nome .. " para " .. valor)
                dados.GemsPrice = valor
            end
            LogarEvento("SUCESSO", "Todos os preços locais foram alterados para " .. valor .. "!")
            
            Chassi.Sirius:Notify({
                Title = "Preços Alterados",
                Content = "As poções agora custam " .. valor .. " gemas na sua interface.",
                Duration = 5,
                Image = "Coins"
            })
        else
            LogarEvento("ERRO", "Não foi possível acessar a tabela interna do módulo.")
        end
    else
        LogarEvento("ERRO", "Módulo 'Potions' não encontrado no caminho esperado.")
    end
end

--========================================================================
--  INTERFACE (SIRIUS)
--========================================================================
if TabMundo then
    pCreate("SecPotions", TabMundo, "CreateSection", "Sistema de Poções", "FlaskConical")
    
    pCreate("BtnFreePotions", TabMundo, "CreateButton", {
        Name = "Preços das Poções = 0",
        Callback = pCallback("HackearPrecosZero", function()
            HackearPrecos(0)
        end)
    })

    pCreate("BtnResetPrices", TabMundo, "CreateButton", {
        Name = "Restaurar Preços Originais (200/100)",
        Callback = pCallback("ResetPrecos", function()
            -- Valores base baseados no seu arquivo Potions.lua
            local PotionsModule = game:GetService("ReplicatedStorage"):FindFirstChild("Config", true)
            if PotionsModule then PotionsModule = PotionsModule:FindFirstChild("Potions") end
            if PotionsModule then
                local tabela = require(PotionsModule)
                if tabela.Potions.GoldBoost then tabela.Potions.GoldBoost.GemsPrice = 200 end
                if tabela.Potions.HealingPotion then tabela.Potions.HealingPotion.GemsPrice = 100 end
                LogarEvento("INFO", "Preços restaurados localmente.")
            end
        end)
    })
end

LogarEvento("SUCESSO", "Módulo PotionMaster carregado.")