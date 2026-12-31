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

## Relieve, pasto y arbustos
Se generan a mano en Studio, con el juego detenido. Guarda primero una copia del lugar. En la barra de comandos:
```lua
require(game.ServerScriptService.CrucialStrike.Modules.TerrainRelief).buildAll()
```
- Vuelve a crear `Workspace/Foliage`: se pierde lo que hayas movido a mano dentro de esa carpeta.
- La primera vez guarda el terreno original en `ServerStorage/RelieveOriginal`. Al repetirlo parte de esa copia, así que se pierden los cambios de terreno hechos a mano después.
- Para quitar el relieve, usa `.restore()` en lugar de `.buildAll()`.
- Para usar plantas 3D propias, pon sus modelos en `ServerStorage/PlantasModelo` antes de ejecutarlo.
