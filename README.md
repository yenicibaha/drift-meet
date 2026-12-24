# Drift Meet

[![DriftMeet CI](https://github.com/yenicibaha/drift-meet/actions/workflows/ci.yml/badge.svg)](https://github.com/yenicibaha/drift-meet/actions/workflows/ci.yml)

A multiplayer night drift and racing game for Roblox, written in about 14,000 lines of Luau and built with [Rojo 7](https://rojo.space).

## Highlights

- **10 tracks and 16 cars.** Each car has its own body, lights, wing and exhaust, plus its own braking and price.
- **Custom drift physics.** A spring-damper model with counter-steer recoil, slide resistance and wall impacts that throw the car back.
- **Races for up to 24 players.** Includes a starting grid and handling for cars that overlap.
- **Preloaded maps.** The loading screen stays up until lights and textures are ready.
- **CI on every push.** The project structure is verified and every Luau file is compiled.

## Build

```bash
python3 tools/verify_project.py --ci
rojo build default.project.json -o DriftMeet.rbxl
```

The large third-party track files (295 MB) are not in the repository, so a fresh clone does not include every map. Setup notes in Turkish are in [KURULUM_VE_YAYINLAMA.md](KURULUM_VE_YAYINLAMA.md).

## Layout

| Path | Contents |
|---|---|
| `src/server` | Server code |
| `src/client` | Client code |
| `src/shared` | Code used by both |
| `tools` | Track building, asset baking and verification |

A fan project. Car and track names belong to their owners.
