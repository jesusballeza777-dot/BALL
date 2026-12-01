--[[
	TRAPOBALL — arranque del cliente.
	Estructura (DOC 10): StarterPlayerScripts/{Input, Camera, UI, RagdollVisual, CosmeticRenderer, Audio, Arena}
	El cliente dibuja y envía intenciones; nunca decide nada competitivo.
]]

local Root = script.Parent

local State = require(Root:WaitForChild("ClientState"))
State.init()

local Camera = require(Root.Camera.CameraController)
local Input = require(Root.Input.InputController)
local Mobile = require(Root.Input.MobileControls)
local Animations = require(Root.RagdollVisual.Animations)
local Ragdoll = require(Root.RagdollVisual.RagdollVisual)
local Replay = require(Root.RagdollVisual.Replay)
local Renderer = require(Root.CosmeticRenderer.CosmeticRenderer)
local Audio = require(Root.Audio.AudioController)
local Theme = require(Root.UI.Theme)
local UIRoot = require(Root.UI.UIRoot)
local Viewport = require(Root.UI.Viewport)
local Emblem = require(Root.UI.Emblem)
local HUD = require(Root.UI.Screens.HUD)
local Menu = require(Root.UI.Screens.Menu)
local Vestidor = require(Root.UI.Screens.Vestidor)
local MetaScreens = require(Root.UI.Screens.MetaScreens)
local MatchScreens = require(Root.UI.Screens.MatchScreens)
local FeedbackDirector = require(Root.Feedback.FeedbackDirector)
local StadiumPresenter = require(Root.Arena.StadiumPresenter)

-- Inicialización.
Camera.init(State)
Input.init(State, Camera)
Mobile.init(State, Input, Camera)
Ragdoll.init(State)
Replay.init(State, Camera)
Renderer.init(State)
Audio.init(State)
FeedbackDirector.init(State, Audio, Camera, Ragdoll) -- [Vol. III §2.21–2.24] sensación de juego
StadiumPresenter.init(State) -- [U-17] piel del estadio y ambiente sincronizado (interruptor pieles_estadio)
UIRoot.init(State, Theme)
Viewport.init(State, Renderer, Animations)
Emblem.init(State)
HUD.init(State, Theme, UIRoot, Input, Camera)
Menu.init(State, Theme, Viewport, Emblem, UIRoot)
Vestidor.init(State, Theme, Viewport, UIRoot, Animations)
MetaScreens.init(State, Theme, UIRoot, Emblem)
MatchScreens.init(State, Theme, UIRoot, Audio, Input)
Theme.setClickSound(Audio.play)

-- Interfaz.
local gui = UIRoot.build()
HUD.build(UIRoot.layer("Hud"))
Menu.build(UIRoot.layer("Menu"))
MatchScreens.build(UIRoot.layer("Overlay"))
Mobile.build(State.player:WaitForChild("PlayerGui"))

UIRoot.register("Vestidor", Vestidor.open)
UIRoot.register("Club", MetaScreens.club)
UIRoot.register("Liga", MetaScreens.liga)
UIRoot.register("Tienda", function()
	MetaScreens.tienda("Semana")
end)
UIRoot.register("Pase", function()
	MetaScreens.tienda("Pase")
end)
UIRoot.register("Ajustes", MetaScreens.ajustes)
UIRoot.register("Retos", MetaScreens.retos)
UIRoot.register("Torneos", MetaScreens.torneos)
UIRoot.register("Perfil", MetaScreens.perfil)

-- Pantalla de carga hasta recibir el perfil.
local loading = Theme.new(
	"Frame",
	{ BackgroundColor3 = Theme.C.red, Size = UDim2.fromScale(1, 1), ZIndex = 50, Parent = UIRoot.layer("Toast") }
)
Theme.title(loading, "TRAPOBALL", 72, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(700, 90),
	TextColor3 = Theme.C.white,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 51,
})
Theme.label(loading, State.t("cargando"), 22, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.56),
	Size = UDim2.fromOffset(500, 30),
	TextColor3 = Theme.C.cream,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 51,
})
local function hideLoading()
	if loading.Parent then
		Theme.tween(loading, 0.5, { BackgroundTransparency = 1 })
		for _, c in loading:GetChildren() do
			if c:IsA("TextLabel") then
				Theme.tween(c, 0.4, { TextTransparency = 1 })
			end
		end
		task.delay(0.6, function()
			loading:Destroy()
		end)
	end
end
State.ProfileChanged:Once(hideLoading)
task.delay(15, hideLoading)

-- Arranque de sistemas.
Camera.start()
Input.start()
Ragdoll.start()
Replay.start()
Renderer.start()
StadiumPresenter.start()
Audio.start()
UIRoot.start()
HUD.start()
Menu.start()
MatchScreens.start()

local _ = gui
print("[TRAPOBALL] Cliente listo")
