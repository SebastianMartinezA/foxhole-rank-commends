# Changelog

## 1.2.3

Primera versión publicada. Incluye:

- Instalador PowerShell (`Instalar-Mod.bat` / `Install.ps1`) sin dependencias: encuentra
  Foxhole en el registro de Windows, en `libraryfolders.vdf` de cada biblioteca de Steam
  y en todas las unidades del disco; lee el pak del juego en streaming (pasa los 2 GB).
- Instalador Python equivalente (`Install.bat` / `foxhole_rank_commends.py`), con salida
  byte a byte idéntica a la del script de PowerShell.
- 84 strings de rango reescritos (abreviatura y nombre completo, Colonial y Warden) con
  el mínimo acumulado de commends: `[Lt | 1,800+]`.
- `rank_thresholds.json` con la tabla completa de las dos facciones.
- Desinstalación: `Install.ps1 -Uninstall` o borrar el `.pak`.
