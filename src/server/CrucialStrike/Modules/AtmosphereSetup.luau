-- ATMOSPHERESETUP: asegura iluminación táctica cinematográfica (atardecer nublado de combate)
-- Compatible con Rojo 7 y con el sistema adaptativo Perf del cliente.
local Lighting = game:GetService("Lighting")

local AtmosphereSetup = {}

function AtmosphereSetup.apply()
	Lighting.ClockTime = 16.55
	Lighting.GeographicLatitude = 50
	Lighting.Brightness = 2.15
	Lighting.ExposureCompensation = 0.12
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.24
	Lighting.Ambient = Color3.fromRGB(88, 94, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 146, 150)
	Lighting.ColorShift_Top = Color3.fromRGB(196, 202, 206)
	Lighting.ColorShift_Bottom = Color3.fromRGB(78, 86, 92)
	Lighting.EnvironmentDiffuseScale = 0.88
	Lighting.EnvironmentSpecularScale = 1.0

	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atm then
		atm = Instance.new("Atmosphere")
		atm.Parent = Lighting
	end
	atm.Density = 0.35
	atm.Offset = 0.16
	atm.Color = Color3.fromRGB(140, 148, 154)
	atm.Decay = Color3.fromRGB(74, 82, 90)
	atm.Glare = 0.14
	atm.Haze = 1.45

	local cc = Lighting:FindFirstChild("Bodycam") or Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "Bodycam"
		cc.Parent = Lighting
	end
	cc.Enabled = true
	cc.Brightness = 0.02
	cc.Contrast = 0.10
	cc.Saturation = -0.34
	cc.TintColor = Color3.fromRGB(242, 240, 236)

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Name = "Bloom"
		bloom.Parent = Lighting
	end
	bloom.Enabled = true
	bloom.Intensity = 0.32
	bloom.Size = 18
	bloom.Threshold = 1.35

	local rays = Lighting:FindFirstChild("RayosSolTacticos") or Lighting:FindFirstChildOfClass("SunRaysEffect")
	if not rays then
		rays = Instance.new("SunRaysEffect")
		rays.Name = "RayosSolTacticos"
		rays.Parent = Lighting
	end
	rays.Enabled = true
	rays.Intensity = 0.08
	rays.Spread = 0.65
end

return AtmosphereSetup
