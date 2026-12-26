# AGENTS.md — TooltipExtraData

Instrucciones para agentes de IA (Claude, Codex, etc.) que trabajen en este repositorio.

## Qué es

Addon de World of Warcraft que añade datos extra a los tooltips. Soporta **Retail (Midnight)** y **WoW Forever** (1.60.1, interfaz 16001).

Muestra:

- Cantidad actual/máxima de stacks (a la derecha del título)
- ItemID en tooltips de objetos
- SpellID en tooltips de hechizos
- IconID (FileID de la textura) bajo el ItemID/SpellID
- Nivel de objeto (ilvl) de jugadores
- Iconos de las profesiones que usan el objeto como reagente (datos en `Data/`, generados con `scripts/build-profession-data.ps1`; no editar a mano)
- Notas cortas del usuario al final del tooltip de objetos
- Ventana de changelog tras cada actualización (`Data/Changelog.lua`, generado desde `CHANGELOG.md` con `scripts/build-changelog.ps1`; no editar a mano)

## Reglas

1. **Compatibilidad con Retail.** Respeta las restricciones de seguridad de Retail en tooltips y en la inspección de jugadores.
2. **Taint y valores secretos.** Evita errores de taint y el uso de valores secretos de Retail, en especial al inspeccionar tooltips de jugadores. Por ejemplo, no uses GUIDs secretos o tainted como claves de caché.
3. **CHANGELOG.** Cualquier cambio en una función, opción o comportamiento se registra en `CHANGELOG.md` bajo `## [Unreleased]`. Si esa sección no existe, créala sobre la última versión. Usa el formato [Keep a Changelog](https://keepachangelog.com) (Added / Changed / Fixed / Removed). Las entradas que solo afectan al proyecto (scripts, empaquetado, repositorio) terminan en `<!-- dev -->`: así no aparecen en la ventana de changelog del juego, que debe mostrar solo cambios del addon.
4. **Versionado.** Sigue el versionado semántico (SemVer). Al publicar, mueve `[Unreleased]` a `[X.Y.Z] - AAAA-MM-DD` y actualiza `## Version` en `TooltipExtraData.toc`.
5. **Opciones coherentes.** Mantén las opciones de configuración (`TooltipExtraDataDB`), sus checkboxes del panel y los comandos `/ted` coherentes con el comportamiento que habilitan.
6. **Pruebas.** Verifica los cambios en el juego cuando sea posible. No afirmes que algo fue probado en WoW si no lo fue: indícalo como pendiente de prueba.

## Estructura

- `TooltipExtraData.toc`: manifiesto (Interface, Version, SavedVariables).
- `TooltipExtraData.lua`: todo el código del addon.
- `CHANGELOG.md`, `README.md`.
- `build.bat`, `buildRelease.ps1`, `scripts/release.ps1`: empaquetado y release. Los artefactos se generan en `dist/`.
- `.github/workflows/release.yml`, `.pkgmeta`: al hacer push de un tag `vX.Y.Z`, se comprueba que el tag coincide con el TOC y se ejecutan las pruebas; si todo va bien, BigWigs packager empaqueta y sube el release a CurseForge (secret `CF_API_KEY`) y a WoWInterface (secret `WOWI_API_TOKEN`, opcional).
- `tests/`, `scripts/run-tests.py`: pruebas sobre una API de WoW simulada.
- `TODO.md`: enlaces a los issues y al tablero de GitHub, donde se llevan los pendientes.
- `Images/`: capturas y logo.
