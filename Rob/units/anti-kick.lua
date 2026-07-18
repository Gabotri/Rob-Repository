--[[
    Módulo: Anti-Kick (Neutralizador de Cheats.lua)
    Autor: Gemini p/ Sr. Gabotri
    Objetivo: Localizar e destruir o script de monitoramento de cliques sem usar hooks.
]]

local Chassi = _G.GABOTRI_CHASSI
if not Chassi then
    warn("[ERRO] Chassi não encontrado. Certifique-se que o script principal foi executado.")
    return
end

local LogarEvento = Chassi.LogarEvento
local pCallback = Chassi.pCallback
local pCreate = Chassi.pCreate
local TabPlayer = Chassi.Abas.Player

LogarEvento("INFO", "Iniciando Módulo Anti-Kick...")

--========================================================================
--  LÓGICA DE NEUTRALIZAÇÃO
--========================================================================
local AntiKickAtivado = true
local NomeScriptAlvo = "Cheats" -- Nome identificado no arquivo enviado

local function NeutralizarAlvo()
    if not AntiKickAtivado then return end
    
    local LocalPlayer = game:GetService("Players").LocalPlayer
    if not LocalPlayer then return end
    
    local PlayerScripts = LocalPlayer:FindFirstChild("PlayerScripts")
    if PlayerScripts then
        local ScriptAlvo = PlayerScripts:FindFirstChild(NomeScriptAlvo)
        
        if ScriptAlvo and ScriptAlvo:IsA("LocalScript") then
            LogarEvento("AVISO", "Script detectado: " .. ScriptAlvo.Name .. ". Iniciando neutralização...")
            
            -- Tentativa 1: Desabilitar o script (Para o loop while)
            ScriptAlvo.Disabled = true
            LogarEvento("SUCESSO", "Estado do script definido como 'Disabled'.")
            
            -- Tentativa 2: Destruir a instância (Remove do jogo)
            ScriptAlvo:Destroy()
            LogarEvento("SUCESSO", "Instância do script '" .. NomeScriptAlvo .. "' removida do PlayerScripts.")
            
            Chassi.Sirius:Notify({
                Title = "Anti-Kick Ativo",
                Content = "O script 'Cheats' foi localizado e destruído com sucesso.",
                Duration = 5,
                Image = "ShieldCheck"
            })
        end
    end
end

--========================================================================
--  INTERFACE (SIRIUS)
--========================================================================
if TabPlayer then
    pCreate("SecAntiKick", TabPlayer, "CreateSection", "Proteção e Bypass", "Shield")
    
    pCreate("ToggleAntiKick", TabPlayer, "CreateToggle", {
        Name = "Neutralizar Detector de Cliques (Anti-Kick)",
        Default = true,
        Callback = pCallback("ToggleAntiKick", function(Value)
            AntiKickAtivado = Value
            LogarEvento("INFO", "Estado do Anti-Kick alterado para: " .. tostring(Value))
            
            if AntiKickAtivado then
                NeutralizarAlvo()
            end
        end)
    })
    
    pCreate("BtnForceNeutralize", TabPlayer, "CreateButton", {
        Name = "Forçar Varredura Agora",
        Callback = pCallback("ForceNeutralize", function()
            LogarEvento("TESTE", "Executando varredura manual de segurança...")
            NeutralizarAlvo()
        end)
    })
end

-- Loop de monitoramento caso o jogo tente reinstalar o script ao morrer
task.spawn(function()
    while true do
        if AntiKickAtivado then
            NeutralizarAlvo()
        end
        task.wait(5) -- Varredura a cada 5 segundos para economizar performance
    end
end)

LogarEvento("SUCESSO", "Módulo Anti-Kick carregado e integrado ao Chassi.")