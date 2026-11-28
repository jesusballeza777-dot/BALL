#!/usr/bin/env python3
"""Comprueba que cada llamada ctx.Modulo.funcion del servidor existe en el módulo destino.
Detecta errores de nombre que solo aparecerían en tiempo de ejecución dentro de Roblox."""
import re, os, sys

ROOT = os.path.join(os.path.dirname(__file__), "..", "src")
# ctx key -> archivo del módulo (según el orden de Main.server.luau)
main = open(os.path.join(ROOT, "ServerScriptService/Main.server.luau")).read()
mapping = {}
for key, folder, name in re.findall(r'\{ "(\w+)", (\w+)\.(\w+) \}', main):
    base = {"Meta": "ServerScriptService/Meta", "Physics": "ServerScriptService/Physics",
            "Match": "ServerScriptService/Match", "Shared": "ReplicatedStorage/Shared"}[folder]
    mapping[key] = os.path.join(ROOT, base, name + ".luau")

defined = {}
for key, path in mapping.items():
    src = open(path).read()
    mod = os.path.splitext(os.path.basename(path))[0]
    names = set(re.findall(r'function \w+[.:](\w+)\s*\(', src))
    names |= set(re.findall(r'^\w+\.(\w+)\s*=', src, re.M))
    defined[key] = names

problems = 0
for dirpath, _, files in os.walk(os.path.join(ROOT, "ServerScriptService")):
    for f in files:
        if not f.endswith(".luau"):
            continue
        p = os.path.join(dirpath, f)
        for n, line in enumerate(open(p), 1):
            for key, fn in re.findall(r'\b(?:ctx|c)\.(\w+)\.(\w+)\b', line):
                if key in ("Config", "Shared", "Net"):
                    continue
                if key not in defined:
                    print(f"{p}:{n}: módulo desconocido ctx.{key}")
                    problems += 1
                elif fn not in defined[key] and fn not in ("Loaded",):
                    print(f"{p}:{n}: ctx.{key}.{fn} no existe")
                    problems += 1
print(f"{problems} referencias rotas")
sys.exit(1 if problems else 0)
