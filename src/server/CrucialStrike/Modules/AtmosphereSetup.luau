-- ATMOSPHERESETUP: asegura iluminación táctica cinematográfica (atardecer nublado de combate)
-- Compatible con Rojo 7 y con el sistema adaptativo Perf del cliente.
local Lighting = game:GetService("Lighting")

local AtmosphereSetup = {}

function AtmosphereSetup.apply()
	Lighting.ClockTime = 16.85
	Lighting.GeographicLatitude = 48
	Lighting.Brightness = 2.35
	Lighting.ExposureCompensation = 0.08
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.22
	Lighting.Ambient = Color3.fromRGB(76, 82, 88)
	Lighting.OutdoorAmbient = Color3.fromRGB(130, 136, 140)
	Lighting.ColorShift_Top = Color3.fromRGB(218, 190, 156)
	Lighting.ColorShift_Bottom = Color3.fromRGB(68, 76, 84)
	Lighting.EnvironmentDiffuseScale = 0.78
	Lighting.EnvironmentSpecularScale = 0.90

	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atm then
		atm = Instance.new("Atmosphere")
		atm.Parent = Lighting
	end
	atm.Density = 0.34
	atm.Offset = 0.14
	atm.Color = Color3.fromRGB(146, 154, 160)
	atm.Decay = Color3.fromRGB(78, 86, 94)
	atm.Glare = 0.18
	atm.Haze = 1.15

	local cc = Lighting:FindFirstChild("Bodycam") or Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "Bodycam"
		cc.Parent = Lighting
	end
	cc.Enabled = true
	cc.Brightness = 0.02
	cc.Contrast = 0.11
	cc.Saturation = -0.22
	cc.TintColor = Color3.fromRGB(246, 242, 236)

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
