--[==[
    MÓDULO: Visual Remote Spy (Standalone Edition)
    AUTOR: Sr. Gabotri (Adaptado)
    DESCRIÇÃO: 
    - Cria uma JANELA VISUAL na tela (não usa console).
    - Removeu verificação de 'checkcaller' (quebra em executores simples).
    - Tenta injetar na PlayerGui se a CoreGui falhar.
]==]

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer

-- 1. CRIAÇÃO DA INTERFACE (GUI PRÓPRIA)
-- Tenta colocar na CoreGui (protegido), senão vai na PlayerGui
local ScreenGui = Instance.new("ScreenGui")
pcall(function() ScreenGui.Parent = CoreGui end)
if not ScreenGui.Parent then ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

ScreenGui.Name = "GabotriSpyOverlay"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local Frame = Instance.new("Frame")
Frame.Name = "MainFrame"
Frame.Parent = ScreenGui
Frame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
Frame.BorderSizePixel = 0
Frame.Position = UDim2.new(0.6, 0, 0.7, 0) -- Canto inferior direito
Frame.Size = UDim2.new(0, 400, 0, 250)
Frame.Active = true
Frame.Draggable = true -- Pode arrastar a janela

local Title = Instance.new("TextLabel")
Title.Parent = Frame
Title.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
Title.Size = UDim2.new(1, 0, 0, 25)
Title.Font = Enum.Font.SourceSansBold
Title.Text = "  Spy Remoto - Gabotri"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left

local Scroll = Instance.new("ScrollingFrame")
Scroll.Parent = Frame
Scroll.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
Scroll.BackgroundTransparency = 0.5
Scroll.Position = UDim2.new(0, 5, 0, 30)
Scroll.Size = UDim2.new(1, -10, 1, -35)
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
Scroll.ScrollBarThickness = 6

local UIList = Instance.new("UIListLayout")
UIList.Parent = Scroll
UIList.SortOrder = Enum.SortOrder.LayoutOrder
UIList.Padding = UDim.new(0, 4)

-- Função interna de Log visual
local function VisualLog(text, color)
    local Label = Instance.new("TextLabel")
    Label.Parent = Scroll
    Label.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    Label.BackgroundTransparency = 1
    Label.Size = UDim2.new(1, 0, 0, 20) -- Altura inicial
    Label.Font = Enum.Font.Code
    Label.Text = text
    Label.TextColor3 = color or Color3.fromRGB(200, 200, 200)
    Label.TextSize = 13
    Label.TextWrapped = true
    Label.TextXAlignment = Enum.TextXAlignment.Left
    
    -- Ajuste automático de altura
    Label.Size = UDim2.new(1, 0, 0, Label.TextBounds.Y + 5) 
    Scroll.CanvasSize = UDim2.new(0, 0, 0, UIList.AbsoluteContentSize.Y + 10)
    Scroll.CanvasPosition = Vector2.new(0, 99999) -- Auto-scroll
end

VisualLog("Iniciando Spy...", Color3.fromRGB(255, 255, 0))

-- 2. SISTEMA DE HOOK (COMPATIBILIDADE EXTREMA)

local getnamecallmethod = getnamecallmethod or get_namecall_method
local getrawmetatable = getrawmetatable or debug.getmetatable
local setreadonly = setreadonly or make_writeable or function() end

if not getrawmetatable then
    VisualLog("ERRO CRÍTICO: Seu executor não suporta getrawmetatable.", Color3.fromRGB(255, 0, 0))
    return
end

local mt = getrawmetatable(game)
local oldNamecall = mt.__namecall

-- Tenta destravar a tabela (pcall para não crashar se falhar)
pcall(function()
    setreadonly(mt, false)
end)

-- Blacklist simples para evitar crash por spam
local Ignore = {
    ["CharacterSoundEvent"] = true,
    ["ClientLogger"] = true
}

local HookFunc = newcclosure(function(self, ...)
    local method = getnamecallmethod()
    
    if method == "FireServer" or method == "InvokeServer" then
        -- Verifica se o objeto existe e não está na blacklist
        if self and self.Name and not Ignore[self.Name] then
            local args = {...}
            local argsTxt = ""
            
            -- Formatação simples de argumentos
            for i,v in pairs(args) do
                argsTxt = argsTxt .. tostring(v) .. ", "
            end
            
            -- Log visual na Janela
            local logMsg = string.format("[%s] %s\nArgs: %s", method, self.Name, argsTxt)
            VisualLog(logMsg, Color3.fromRGB(0, 255, 255))
        end
    end
    
    return oldNamecall(self, ...)
end)

-- Injeção do Hook
mt.__namecall = HookFunc

VisualLog("Spy Injetado com Sucesso!", Color3.fromRGB(0, 255, 0))
VisualLog("Aguardando Remotes...", Color3.fromRGB(150, 150, 150))