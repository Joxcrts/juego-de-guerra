# Juego de Guerra (Golpe Crucial) — Roblox + Rojo 7

Código fuente Luau sincronizado con **Rojo 7** sin sobrescribir el mapa (`Workspace`), la iluminación (`Lighting`) ni los modelos 3D/assets de Roblox Studio (`$ignoreUnknownInstances: true`).

## Estructura
- `src/server/` → `ServerScriptService`
- `src/client/` → `StarterPlayer.StarterPlayerScripts`
- `src/shared/` → `ReplicatedStorage` (preserva `WeaponModels` y `Remotes` en Studio)

## Uso rápido con Rojo 7
```powershell
.\rojo.exe serve
```
En Roblox Studio: **Plugins → Rojo → Connect** (`localhost:34872`).
