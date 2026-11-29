#!/usr/bin/env bash
# Construye los lugares de Roblox con Rojo y ejecuta todas las verificaciones.
#   build/TRAPOBALL.rbxlx        → lugar único (vestuario + partidos): ábrelo en Studio y pulsa Play
#   build/TRAPOBALL_Lobby.rbxlx  → lugar Vestuario (producción)
#   build/TRAPOBALL_Match.rbxlx  → lugar Partido (producción, servidores reservados)
set -euo pipefail
cd "$(dirname "$0")/.."
echo "== Sintaxis Luau"; lune run scripts/check_syntax.luau
echo "== Referencias entre módulos"; python3 scripts/check_refs.py
echo "== Rutas de Config (Vol. II §0.2)"; lune run scripts/check_config.luau
echo "== Lint (selene)"; selene src
echo "== Pruebas (lune)"; lune run tests/run.luau | tail -1
echo "== Rojo"
mkdir -p build
rojo build default.project.json -o build/TRAPOBALL.rbxlx
rojo build lobby.project.json -o build/TRAPOBALL_Lobby.rbxlx
rojo build match.project.json -o build/TRAPOBALL_Match.rbxlx
ls -la build/*.rbxlx
