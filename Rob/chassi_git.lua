--[[
    Autor: Sr. Gabotri (Remaster por Gemini)
    Descrição: Corpo base v2.38 - Correção de Links & Autoloader Blindado
    - [FIX CRÍTICO] Corrigidos os links do GitHub (Removido 'refs/heads/' que causava erro 404/HTML).
    - [NOVO] Autoloader agora detecta se o link retornou HTML (erro de página) e evita o crash 'got <'.
]]

--========================================================================
--  1. SISTEMA DE LOGS E CONTROLE DE ERROS
--========================================================================
local LOG_PREFIX = "[CHASSI_GABOTRI_v2.38]"
local ConsoleGui 
local ConsoleScroll 
local ConsoleLogLabel 
local LogsArmazenados = {} -- Armazena tabelas {tipo, mensagem}

-- Cores
local CORES_LOG = {
    INFO = "rgb(150, 150, 150)", ERRO = "rgb(255, 100, 100)", AVISO = "rgb(255, 200, 100)",
    CALLBACK = "rgb(100, 200, 255)", SUCESSO = "rgb(100, 255, 100)", TESTE = "rgb(200, 100, 255)"
}

-- Atualiza o console (com scroll manual)
local function AtualizarConsole()
    if ConsoleLogLabel and ConsoleScroll then
        local logs_formatados = {}
        for _, entry in ipairs(LogsArmazenados) do
            local cor = CORES_LOG[entry.tipo] or CORES_LOG["INFO"]
            local msgUI = string.format('<font color="%s">[%s]: %s</font>', cor, entry.tipo, entry.mensagem)
            table.insert(logs_formatados, msgUI)
        end
        local logCompleto = table.concat(logs_formatados, "<br />")
        
        pcall(function()
            ConsoleLogLabel.Text = logCompleto
            wait() 
            ConsoleScroll.CanvasSize = UDim2.new(0, 0, 0, ConsoleLogLabel.AbsoluteSize.Y)
            ConsoleScroll.CanvasPosition = Vector2.new(0, ConsoleScroll.CanvasSize.Y.Offset)
        end)
    end
end

-- LogarEvento (armazena tabelas)
local function LogarEvento(tipo, mensagem)
    local entry = { tipo = tipo, mensagem = mensagem, timestamp = tick() }
    table.insert(LogsArmazenados, entry)
    local msgF9 = string.format("%s [%s]: %s", LOG_PREFIX, tipo, mensagem)
    print(msgF9)
    AtualizarConsole()
end

-- pCallback (protege cliques)
local function pCallback(nomeFuncao, funcao)
    return function(...)
        LogarEvento("CALLBACK", "Executando '" .. nomeFuncao .. "'...")
        local status, erro = pcall(funcao, ...)
        if not status then LogarEvento("ERRO", "Falha ao executar '" .. nomeFuncao .. "'. Causa: " .. tostring(erro))
        else LogarEvento("SUCESSO", "'" .. nomeFuncao .. "' executada com sucesso.") end
    end
end

-- pCreate (protege criação Sirius)
local function pCreate(nomeElemento, objetoPai, metodo, ...)
    LogarEvento("INFO", "Tentando criar elemento (Sirius): " .. nomeElemento)
    local status, resultado = pcall(objetoPai[metodo], objetoPai, ...)
    if not status then
        LogarEvento("ERRO", "Falha CRÍTICA ao criar '" .. nomeElemento .. "'. Causa: " .. tostring(resultado))
        return nil
    else
        LogarEvento("SUCESSO", "'" .. nomeElemento .. "' criado com sucesso.")
        return resultado
    end
end

--========================================================================
--  2. CRIAÇÃO DO CONSOLE (UI PURA COM ARRASTE E BOTÕES)
--========================================================================
local function CriarConsolePuro()
    LogarEvento("INFO", "Criando 'Console Interno' (UI Pura)...")
    
    local LogScreenGui = Instance.new("ScreenGui")
    LogScreenGui.Name = "LogScreenGui_Gabotri_v2_38"
    LogScreenGui.Parent = game:GetService("CoreGui")
    LogScreenGui.Enabled = false
    LogScreenGui.ResetOnSpawn = false
    LogScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local LogWindow = Instance.new("Frame")
    LogWindow.Name = "LogWindow"
    LogWindow.Parent = LogScreenGui
    LogWindow.Size = UDim2.new(0.4, 0, 0.3, 0)
    LogWindow.Position = UDim2.new(0.5, 0, 0.5, 0)
    LogWindow.AnchorPoint = Vector2.new(0.5, 0.5)
    LogWindow.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
    LogWindow.BorderColor3 = Color3.fromRGB(10, 10, 10)
    LogWindow.BorderSizePixel = 2
    LogWindow.Draggable = false
    LogWindow.Selectable = false
    LogWindow.ZIndex = 10
    
    local TitleBar = Instance.new("Frame")
    TitleBar.Name = "TitleBar"
    TitleBar.Parent = LogWindow
    TitleBar.Size = UDim2.new(1, 0, 0, 20)
    TitleBar.Position = UDim2.new(0, 0, 0, 0)
    TitleBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    TitleBar.BorderSizePixel = 0
    TitleBar.Active = true
    TitleBar.Draggable = false
    TitleBar.Selectable = true
    TitleBar.ZIndex = 11

    local TitleLabel = Instance.new("TextLabel")
    TitleLabel.Name = "TitleLabel"
    TitleLabel.Parent = TitleBar
    TitleLabel.Size = UDim2.new(0, 150, 1, 0)
    TitleLabel.Position = UDim2.new(0, 5, 0.5, 0)
    TitleLabel.AnchorPoint = Vector2.new(0, 0.5)
    TitleLabel.BackgroundTransparency = 1
    TitleLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    TitleLabel.Text = "Console de Logs v2.38"
    TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    TitleLabel.ZIndex = 12
    
    local BtnCopiarTudo = Instance.new("TextButton")
    BtnCopiarTudo.Name = "CopiarTudo"
    BtnCopiarTudo.Parent = TitleBar
    BtnCopiarTudo.Size = UDim2.new(0, 70, 0.8, 0)
    BtnCopiarTudo.Position = UDim2.new(1, -5, 0.5, 0)
    BtnCopiarTudo.AnchorPoint = Vector2.new(1, 0.5)
    BtnCopiarTudo.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
    BtnCopiarTudo.TextColor3 = Color3.fromRGB(255, 255, 255)
    BtnCopiarTudo.Text = "Copiar Tudo"
    BtnCopiarTudo.ZIndex = 12
    BtnCopiarTudo.MouseButton1Click:Connect(function()
        local tudo_filtrado = {}
        for _, entry in ipairs(LogsArmazenados) do
            local msgF9 = string.format("%s [%s]: %s", LOG_PREFIX, entry.tipo, entry.mensagem)
            table.insert(tudo_filtrado, msgF9)
        end
        local logCompleto = table.concat(tudo_filtrado, "\n")
        setclipboard(logCompleto)
        LogarEvento("SUCESSO", #tudo_filtrado .. " linhas copiadas!")
    end)
    
    local BtnCopiarErros = Instance.new("TextButton")
    BtnCopiarErros.Name = "CopiarErros"
    BtnCopiarErros.Parent = TitleBar
    BtnCopiarErros.Size = UDim2.new(0, 70, 0.8, 0)
    BtnCopiarErros.Position = UDim2.new(1, -80, 0.5, 0)
    BtnCopiarErros.AnchorPoint = Vector2.new(1, 0.5)
    BtnCopiarErros.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    BtnCopiarErros.TextColor3 = Color3.fromRGB(255, 255, 255)
    BtnCopiarErros.Text = "Copiar Erros"
    BtnCopiarErros.ZIndex = 12
    BtnCopiarErros.MouseButton1Click:Connect(function()
        local erros_filtrados = {}
        for _, entry in ipairs(LogsArmazenados) do
            if entry.tipo == "ERRO" then
                local msgF9 = string.format("%s [%s]: %s", LOG_PREFIX, entry.tipo, entry.mensagem)
                table.insert(erros_filtrados, msgF9)
            end
        end
        local logCompleto = table.concat(erros_filtrados, "\n")
        setclipboard(logCompleto)
        LogarEvento("SUCESSO", #erros_filtrados .. " logs de ERRO copiados!")
    end)
    
    local BtnLimpar = Instance.new("TextButton")
    BtnLimpar.Name = "Limpar"
    BtnLimpar.Parent = TitleBar
    BtnLimpar.Size = UDim2.new(0, 50, 0.8, 0)
    BtnLimpar.Position = UDim2.new(1, -155, 0.5, 0)
    BtnLimpar.AnchorPoint = Vector2.new(1, 0.5)
    BtnLimpar.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
    BtnLimpar.TextColor3 = Color3.fromRGB(255, 255, 255)
    BtnLimpar.Text = "Limpar"
    BtnLimpar.ZIndex = 12
    BtnLimpar.MouseButton1Click:Connect(pCallback("LimparConsole", function()
        LogsArmazenados = {}
        LogarEvento("AVISO", "Console limpo pelo usuário.")
    end))

    local UserInputService = game:GetService("UserInputService")
    local dragging = false
    local dragStart = Vector2.new()
    local startPos = UDim2.new()
    TitleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = UserInputService:GetMouseLocation()
            startPos = LogWindow.Position
            LogScreenGui.DisplayOrder = LogScreenGui.DisplayOrder + 1
        end
    end)
    TitleBar.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = UserInputService:GetMouseLocation() - dragStart
            LogWindow.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)

    ConsoleScroll = Instance.new("ScrollingFrame")
    ConsoleScroll.Name = "LogScroll"
    ConsoleScroll.Parent = LogWindow
    ConsoleScroll.Size = UDim2.new(1, -10, 1, -25)
    ConsoleScroll.Position = UDim2.new(0.5, 0, 0.5, 10)
    ConsoleScroll.AnchorPoint = Vector2.new(0.5, 0.5)
    ConsoleScroll.BackgroundTransparency = 1
    ConsoleScroll.BorderSizePixel = 0
    ConsoleScroll.ScrollBarThickness = 6
    ConsoleScroll.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 100)
    ConsoleScroll.ZIndex = 11
    ConsoleScroll.Active = true
    ConsoleScroll.Selectable = false 

    ConsoleLogLabel = Instance.new("TextLabel")
    ConsoleLogLabel.Name = "LogDisplay"
    ConsoleLogLabel.Parent = ConsoleScroll
    ConsoleLogLabel.Size = UDim2.new(1, 0, 0, 0)
    ConsoleLogLabel.AutomaticSize = Enum.AutomaticSize.Y
    ConsoleLogLabel.Text = "Console v2.38 (Autoloader) iniciado."
    ConsoleLogLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    ConsoleLogLabel.BackgroundTransparency = 1
    ConsoleLogLabel.TextXAlignment = Enum.TextXAlignment.Left
    ConsoleLogLabel.TextYAlignment = Enum.TextYAlignment.Top
    ConsoleLogLabel.RichText = true
    ConsoleLogLabel.TextWrapped = true
    ConsoleLogLabel.Selectable = false
    ConsoleLogLabel.ZIndex = 12

    LogarEvento("SUCESSO", "'Console Interno' (com Arraste Manual) criado e pronto.")
    return LogScreenGui
end

--========================================================================
--  3. CARREGAMENTO DA BIBLIOTECA (SIRIUS)
--========================================================================
LogarEvento("INFO", "Iniciando o carregador seguro v2.38...")
local Sirius
local URL_BIBLIOTECA = "https://sirius.menu/rayfield"
pcall(function()
    local status_http, resultado_http = pcall(game.HttpGet, game, URL_BIBLIOTECA)
    if not status_http then LogarEvento("ERRO", "Falha 'game:HttpGet()'. Executor? Erro: " .. tostring(resultado_http)) return end
    LogarEvento("INFO", "Biblioteca baixada. Tentando 'loadstring'...")
    local status_load, loader_func = pcall(loadstring, resultado_http)
    if not status_load or type(loader_func) ~= "function" then LogarEvento("ERRO", "Falha 'loadstring'. Erro: " .. tostring(loader_func)) return end
    LogarEvento("INFO", "Loadstring executado. Carregando a biblioteca...")
    local status_sirius, biblioteca = pcall(loader_func)
    if not status_sirius then LogarEvento("ERRO", "Falha ao executar o loader. Erro: " .. tostring(biblioteca)) return end
    Sirius = biblioteca
    LogarEvento("SUCESSO", "Biblioteca Sirius carregada na variável 'Sirius'.")
end)
if not Sirius then LogarEvento("ERRO", "Falha fatal ao carregar a biblioteca Sirius. O script será interrompido.") return end

--========================================================================
--  4. CRIAÇÃO DO CONSOLE (UI PURA) E "GLUE"
--========================================================================
ConsoleGui = CriarConsolePuro()
AtualizarConsole() 

--========================================================================
--  5. CONFIGURAÇÃO DA JANELA PRINCIPAL (SIRIUS)
--========================================================================
local Window = pCreate("Window", Sirius, "CreateWindow", {
    Name = "Painel Unificado do Sr. Gabotri [v2.38 - Autoloader]",
    LoadingTitle = "Carregando Chassi...",
    LoadingSubtitle = "por Sr.Gabotri & Gemini",
    ConfigurationSaving = { Enabled = true, FolderName = "ConfigGabotri", FileName = "ConfigPrincipalV2_38" },
    KeySystem = false,
    ToggleUIKeybind = Enum.KeyCode.LeftAlt
})
if not Window then LogarEvento("ERRO", "Falha ao criar a Janela. O script será interrompido.") return end
LogarEvento("INFO", "Atalho de Abrir/Fechar (Sirius) definido para: LeftAlt")

--========================================================================
--  6. CRIAÇÃO DAS ABAS (SIRIUS)
--========================================================================
-- !! MUDANÇA v2.37: Aba "Principal" removida. !!
local TabPlayer = pCreate("TabPlayer", Window, "CreateTab", "Funções Player", "User")
local TabMundo = pCreate("TabMundo", Window, "CreateTab", "Mundo & Misc", "Globe")
local TabDebug = pCreate("TabDebug", Window, "CreateTab", "Configurações", "Settings")

--========================================================================
--  7. PREENCHIMENTO DAS ABAS (SIRIUS)
--========================================================================
-- Aba Configurações: Controles do Chassi
if TabDebug then
    pCreate("TabDebug_SecControle", TabDebug, "CreateSection", "Controle da Interface", "Left")
    pCreate("ToggleConsole", TabDebug, "CreateToggle", {
        Name = "Abrir/Fechar Console (UI Pura)",
        Default = false,
        Callback = pCallback("ToggleConsolePuro", function(Value)
            ConsoleGui.Enabled = Value
            LogarEvento("INFO", "Visibilidade do Console alterada para: " .. tostring(Value))
        end)
    })
    pCreate("TabDebug_BtnDestroy", TabDebug, "CreateButton", {
        Name = "Destruir Interface (Unload)",
        Callback = pCallback("DestruirInterface_Botao", function()
            LogarEvento("AVISO", "Destruindo interface por solicitação do usuário (Botão)...")
            Sirius:Destroy()
            ConsoleGui:Destroy()
        end),
    })
    pCreate("TabDebug_BtnCopyLogs", TabDebug, "CreateButton", {
        Name = "Copiar Logs (para F9)",
        Callback = pCallback("CopiarLogs", function()
            local logs_formatados = {}
            for _, entry in ipairs(LogsArmazenados) do
                local msgF9 = string.format("%s [%s]: %s", LOG_PREFIX, entry.tipo, entry.mensagem)
                table.insert(logs_formatados, msgF9)
            end
            local logCompleto = table.concat(logs_formatados, "\n")
            setclipboard(logCompleto)
            LogarEvento("INFO", "Logs do F9 copiados para o clipboard.")
            Sirius:Notify({ Title = "Logs Copiados!", Content = "Todos os logs do chassi (".. #LogsArmazenados .." linhas) foram copiados.", Duration = 5, Image = "Clipboard" })
        end),
    })
end

--========================================================================
--  8. O MÓDULO LOADER (A "COLA")
--========================================================================
_G.GABOTRI_CHASSI = {
    LogarEvento = LogarEvento,
    pCallback = pCallback,
    pCreate = pCreate,
    Sirius = Sirius,
    Window = Window,
    Abas = {
        Player = TabPlayer,
        Mundo = TabMundo,
        Debug = TabDebug
    }
}
LogarEvento("SUCESSO", "Chassi modular exposto em _G.GABOTRI_CHASSI. Pronto para módulos.")

--========================================================================
--  9. AUTOLOADER DE MÓDULOS (NOVO v2.38)
--========================================================================
LogarEvento("INFO", "Iniciando Autoloader de Módulos v2.38...")

-- !! AQUI ESTAVA O ERRO !!
-- Links corrigidos: removemos "refs/heads/" para acessar o RAW corretamente.
local ModulosParaCarregar = {
    "https://raw.githubusercontent.com/Gabotri/Rob/main/fly.lua", 
    "https://raw.githubusercontent.com/Gabotri/Rob/main/noclip.lua",
	"https://raw.githubusercontent.com/Gabotri/Rob/main/speed%26jump.lua",
	"https://raw.githubusercontent.com/Gabotri/Rob/main/esp.lua",
	"https://raw.githubusercontent.com/Gabotri/Rob/main/aimlock.lua",
	"https://raw.githubusercontent.com/Gabotri/Rob//main/teleport.lua",
	"https://raw.githubusercontent.com/Gabotri/Rob/main/visuals.lua",
	"https://raw.githubusercontent.com/Gabotri/Rob/main/world_editor.lua",
	"https://raw.githubusercontent.com/Gabotri/Rob/main/freecam.lua",
	"https://raw.githubusercontent.com/Gabotri/Rob/main/autobot.lua"
}

LogarEvento("INFO", "Encontrados " .. #ModulosParaCarregar .. " módulos para carregar.")

for i, url in ipairs(ModulosParaCarregar) do
    LogarEvento("AVISO", "Tentando carregar módulo #" .. i .. " de: " .. url)
    
    pcall(function()
        local status_http, script_text = pcall(game.HttpGet, game, url)
        if not status_http then
            LogarEvento("ERRO", "Módulo #" .. i .. ": Falha no game:HttpGet(). Erro: " .. tostring(script_text))
            Sirius:Notify({ Title = "Erro de Rede", Content = "Módulo #" .. i .. " falhou.", Duration = 5 })
            return
        end
        
        -- !! PROTEÇÃO CONTRA ERRO HTML (<) !!
        -- Se o link estiver quebrado, o GitHub retorna uma página HTML de erro (404).
        -- Isso previne o erro "Expected identifier... got <".
        if string.sub(script_text, 1, 1) == "<" then
             LogarEvento("ERRO", "Módulo #" .. i .. " retornou HTML/Erro (Link quebrado?). Abortando execução.")
             Sirius:Notify({ Title = "Link Inválido", Content = "O Módulo #" .. i .. " retornou uma página de erro (404/HTML).", Duration = 5 })
             return
        end
        
        local status_load, func = pcall(loadstring, script_text)
        if not status_load or type(func) ~= "function" then
            LogarEvento("ERRO", "Módulo #" .. i .. ": Falha no loadstring(). Erro: " .. tostring(func))
            Sirius:Notify({ Title = "Erro de Sintaxe", Content = "O módulo #" .. i .. " falhou ao compilar.", Duration = 5 })
            return
        end
        
        local status_exec, err = pcall(func)
        if not status_exec then
            LogarEvento("ERRO", "Módulo #" .. i .. ": Falhou ao executar. Erro: " .. tostring(err))
            Sirius:Notify({ Title = "Erro de Execução", Content = "O módulo #" .. i .. " quebrou ao carregar.", Duration = 5 })
        else
            LogarEvento("SUCESSO", "Módulo #" .. i .. " carregado com sucesso!")
        end
    end)
end

LogarEvento("INFO", "Autoloader de Módulos finalizado.")

--========================================================================
--  10. SISTEMA DE ATALHO MANUAL (UserInputService)
--========================================================================
LogarEvento("INFO", "Iniciando listener de atalho manual (UserInputService)...")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local keybindConnection

keybindConnection = RunService.RenderStepped:Connect(function()
    local status, err = pcall(function()
        if UserInputService:IsKeyDown(Enum.KeyCode.Delete) then
            LogarEvento("AVISO", "[ATALHO MANUAL] Tecla 'Delete' pressionada. Destruindo interface...")
            Sirius:Destroy()
            ConsoleGui:Destroy()
            if keybindConnection then
                keybindConnection:Disconnect()
                LogarEvento("INFO", "Listener de atalho manual desconectado.")
            end
        end
    end)
    if not status then
        LogarEvento("ERRO", "Falha no listener de atalho manual: " .. tostring(err))
        if keybindConnection then keybindConnection:Disconnect() end
    end
end)
LogarEvento("INFO", "Listener de atalho manual (Delete) está ATIVO (Modo Silencioso).")

--========================================================================
--  FIM DO CORPO DO SCRIPT
--========================================================================
LogarEvento("SUCESSO", "Chassi v2.38 (Autoloader Blindado) carregado.")