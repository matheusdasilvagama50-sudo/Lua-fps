-- [[ FANTA AIM v4 - ULTRA LOCK & TARGET DOT ]] --
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- Carregando a biblioteca de UI
local Library = loadstring(game:HttpGet("https://pastebin.com/raw/XqZsnzRQ", true))()

-- =========================================================
-- ⚙️ CONFIGURAÇÕES PRINCIPAIS
-- =========================================================
local Configs = {
    AimingEnabled = true,
    FovRadius = 250,        -- Aumentado para pegar os inimigos nas pontas da tela
    ErrosNecessarios = 1,   -- Quantos tiros errar
    DistanciaDoErro = 12,
    HitPart = "Head",
    EspEnabled = true,
    EspColor = Color3.fromRGB(255, 90, 0), -- Laranja Fanta
    AntiBugDistance = 3,    -- Diminuído para grudar mesmo colado
    LockStrength = 0.45     -- Força do ímã (Maior = Mais grudado)
}

local ContadorDeTiros = 0
local DeveAcertar = false
local Atirando = false

-- =========================================================
-- ⭕ VISUAIS: CÍRCULO DO FOV E A BOLINHA VERMELHA (TARGET DOT)
-- =========================================================
local FovCircle = Drawing.new("Circle")
FovCircle.Thickness = 1.5
FovCircle.Color = Configs.EspColor
FovCircle.Filled = false
FovCircle.Transparency = 0.4
FovCircle.Visible = true
FovCircle.Radius = Configs.FovRadius

-- A bolinha vermelha que mostra onde a mira trava
local TargetDot = Drawing.new("Circle")
TargetDot.Radius = 7
TargetDot.Color = Color3.fromRGB(255, 0, 0) -- Vermelha
TargetDot.Filled = true
TargetDot.Visible = false

RunService.RenderStepped:Connect(function()
    FovCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    FovCircle.Radius = Configs.FovRadius
    FovCircle.Color = Configs.EspColor
end)

-- =========================================================
-- 👁️ GERENCIADOR DE ESP COMPLETO
-- =========================================================
local ActiveEsps = {}

local function DescobrirArma(player)
    local char = player.Character
    if not char then return "Nenhuma" end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then return tool.Name end
    return "Faca/Mão"
end

local function RemoverESP(player)
    if ActiveEsps[player] then
        for _, drawing in pairs(ActiveEsps[player]) do
            pcall(function() drawing:Remove() end)
        end
        ActiveEsps[player] = nil
    end
end

local function CriarESP(player)
    if player == LocalPlayer then return end
    
    local drawings = {
        Highlight = Instance.new("Highlight"),
        TextInfo = Drawing.new("Text")
    }
    
    drawings.TextInfo.Size = 13
    drawings.TextInfo.Center = true
    drawings.TextInfo.Outline = true
    drawings.TextInfo.OutlineColor = Color3.fromRGB(0, 0, 0)
    drawings.TextInfo.Color = Color3.fromRGB(255, 255, 255)
    drawings.TextInfo.Visible = false
    
    ActiveEsps[player] = drawings
    
    local function VincularHighlight()
        local char = player.Character
        if char and drawings.Highlight then
            drawings.Highlight.Name = "FantaV4ESP"
            drawings.Highlight.FillColor = Configs.EspColor
            drawings.Highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
            drawings.Highlight.FillTransparency = 0.6
            drawings.Highlight.Enabled = Configs.EspEnabled
            drawings.Highlight.Parent = char
        end
    end
    
    player.CharacterAdded:Connect(VincularHighlight)
    if player.Character then VincularHighlight() end
end

Players.PlayerAdded:Connect(CriarESP)
Players.PlayerRemoving:Connect(RemoverESP)
for _, p in pairs(Players:GetPlayers()) do CriarESP(p) end

RunService.RenderStepped:Connect(function()
    for player, drawings in pairs(ActiveEsps) do
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        
        if Configs.EspEnabled and root and humanoid and humanoid.Health > 0 then
            local ScreenPos, OnScreen = Camera:WorldToViewportPoint(root.Position)
            if OnScreen then
                local meuChar = LocalPlayer.Character
                local meuRoot = meuChar and meuChar:FindFirstChild("HumanoidRootPart")
                local distancia = meuRoot and math.floor((meuRoot.Position - root.Position).Magnitude) or 0
                local arma = DescobrirArma(player)
                
                drawings.TextInfo.Text = string.format("[%s]\nDist: %dm | Arma: %s", player.Name, distancia, arma)
                drawings.TextInfo.Position = Vector2.new(ScreenPos.X, ScreenPos.Y - 55)
                drawings.TextInfo.Visible = true
                if drawings.Highlight then drawings.Highlight.FillColor = Configs.EspColor drawings.Highlight.Enabled = true end
            else
                drawings.TextInfo.Visible = false
            end
        else
            drawings.TextInfo.Visible = false
            if drawings.Highlight then drawings.Highlight.Enabled = false end
        end
    end
end)

-- =========================================================
-- 🧠 BUSCA DE ALVO (SISTEMA DE GRUDA MÁXIMO)
-- =========================================================
local function GetClosestPlayerInFOV()
    local ClosestDistance = Configs.FovRadius
    local Target = nil
    local MeuRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    
    if not MeuRoot then return nil end

    for _, Player in pairs(Players:GetPlayers()) do
        if Player ~= LocalPlayer and Player.Character and Player.Character:FindFirstChild(Configs.HitPart) then
            local humanoid = Player.Character:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health > 0 then
                local Part = Player.Character[Configs.HitPart]
                local DistanciaReal = (Part.Position - MeuRoot.Position).Magnitude
                
                if DistanciaReal > Configs.AntiBugDistance then
                    local ScreenPos, OnScreen = Camera:WorldToViewportPoint(Part.Position)
                    if OnScreen then
                        local CenterScreen = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                        local Distance = (Vector2.new(ScreenPos.X, ScreenPos.Y) - CenterScreen).Magnitude
                        
                        if Distance < ClosestDistance then
                            ClosestDistance = Distance
                            Target = Part
                        end
                    end
                end
            end
        end
    end
    return Target
end

-- =========================================================
-- ⚔️ DETECTOR DE CLIQUE APERFEIÇOADO PARA MOBILE
-- =========================================================
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        Atirando = true
        ContadorDeTiros = ContadorDeTiros + 1
        
        if ContadorDeTiros > Configs.ErrosNecessarios then
            DeveAcertar = true
            ContadorDeTiros = 0 
        else
            DeveAcertar = false
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        Atirando = false
    end
end)

-- =========================================================
-- 🔄 LOCK AUTOMÁTICO DA MIRA
-- =========================================================
RunService.RenderStepped:Connect(function()
    if Configs.AimingEnabled then
        local TargetPart = GetClosestPlayerInFOV()
        
        if TargetPart then
            local PontoDeDestino = TargetPart.Position
            
            -- Se for para errar, joga a mira pro lado
            if Atirando and not DeveAcertar then
                PontoDeDestino = PontoDeDestino + Vector3.new(Configs.DistanciaDoErro, Configs.DistanciaDoErro, 0)
            end
            
            -- Posiciona a BOLINHA VERMELHA no inimigo
            local DotPos, OnScreen = Camera:WorldToViewportPoint(PontoDeDestino)
            if OnScreen then
                TargetDot.Position = Vector2.new(DotPos.X, DotPos.Y)
                TargetDot.Visible = true
            else
                TargetDot.Visible = false
            end
            
            -- GRUDA A MIRA AUTOMATICAMENTE (Ímã forte)
            local LookAt = CFrame.new(Camera.CFrame.Position, PontoDeDestino)
            Camera.CFrame = Camera.CFrame:Lerp(LookAt, Configs.LockStrength)
        else
            TargetDot.Visible = false
        end
    else
        TargetDot.Visible = false
    end
end)

-- =========================================================
-- 🟠 PAINEL DE CONTROLE RECALIBRADO
-- =========================================================
local Window = Library:MakeWindow({
    Title = "Fanta AIM v4 | Ultra Lock",
    SubTitle = "By: Fanta Hub",
    LoadText = "Ativando Ímã de Mira...",
    Flags = "Fanta_V4_Final"
})

local CombatTab = Window:MakeTab({ Title = "Combat Controls", Icon = "rbxassetid://6023426926" })

CombatTab:AddSection({ "Aimbot & Ímã" })

CombatTab:AddToggle({
    Name = "Ativar Aimbot",
    Default = true,
    Callback = function(state) Configs.AimingEnabled = state end
})

CombatTab:AddSlider({
    Name = "Alcance do Cheat (FOV)", MinValue = 50, MaxValue = 500, Default = 250, Increase = 10,
    Callback = function(value) Configs.FovRadius = value end
})

CombatTab:AddSlider({
    Name = "Força do Grude (Ímã)", MinValue = 10, MaxValue = 100, Default = 45, Increase = 5,
    Callback = function(value) Configs.LockStrength = value / 100 end
})

CombatTab:AddDropdown({
    Name = "Mirar Em:",
    Options = {"Head", "HumanoidRootPart"},
    Default = "Head",
    Callback = function(option) Configs.HitPart = option end
})

CombatTab:AddSection({ "Configuração de Erros" })

CombatTab:AddSlider({
    Name = "Tiros para Errar", MinValue = 0, MaxValue = 5, Default = 1, Increase = 1,
    Callback = function(value) Configs.ErrosNecessarios = value end
})

local VisualsTab = Window:MakeTab({ Title = "Visuals & ESP", Icon = "rbxassetid://6023426926" })

VisualsTab:AddSection({ "Elementos Visuais" })

VisualsTab:AddToggle({
    Name = "Ativar ESP Completo",
    Default = true,
    Callback = function(state) Configs.EspEnabled = state end
})

VisualsTab:AddToggle({
    Name = "Mostrar Círculo na Tela",
    Default = true,
    Callback = function(state) FovCircle.Visible = state end
})

VisualsTab:AddToggle({
    Name = "Mostrar Bolinha Vermelha de Trava",
    Default = true,
    Callback = function(state) TargetDot.Visible = state end
})

Library:Init()

