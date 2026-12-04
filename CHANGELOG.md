# Changelog

## 1.2.10

Cierra los hallazgos de la revisión de 1.2.9 (Opus y Neon dijeron lo mismo por lados distintos). La
instalación normal no cambia: mismo pak, mismo SHA-256.

- El guard de `--no-install` / `--out` / `--locres` dentro de `War\Content\Paks` usa un solo
  mensaje, cierto en todos los casos: Unreal lo carga como mod instalado y un parche del juego lo
  deja tapando los textos. Antes el texto decía «se saltea las comprobaciones del instalador»
  (falso: para cuando el guard corre, esas comprobaciones ya pasaron) y afirmaba que
  `--uninstall` lo borraría incluso cuando la salida caía en una subcarpeta que el desinstalador
  no mira.
- La detección de la carpeta del juego usa `os.path.normcase` en vez de `.lower()`, para comparar
  nombres como lo hace el sistema de archivos.

## 1.2.9

Cosméticos de la revisión de 1.2.8. Ningún cambio de comportamiento en la instalación normal.

- El guard distingue el caso en que el `--out` apunta justo al nombre del pak instalado: ahí
  `--uninstall` sí lo borra, así que el mensaje ya no dice lo contrario (avisa que se saltea las
  comprobaciones del instalador).
- `README.md`: `--allow-in-paks` figura en el bloque de ejemplos.
- `CHANGELOG.md`: la línea del orden de búsqueda dice lo que hace PowerShell (sólo la carpeta del
  script) y lo que hace Python (después mira el directorio actual).

## 1.2.8

Cierra el hallazgo de la revisión de 1.2.7. El `.pak` generado sigue siendo idéntico byte a byte
para el mismo pak de entrada.

- `--no-install` y `--out` ya no pueden dejar un `.pak` suelto dentro de `War\Content\Paks`. Si
  cae ahí, Unreal lo carga como un mod instalado, `--uninstall` no lo borra y un parche del
  juego lo deja tapando los textos con la versión vieja. El script se niega y explica; con
  `--allow-in-paks` escribe igual.
- `README.md`: aclarado en «Opciones», y «un parche deja los textos de la versión anterior» (no
  sólo los rangos).
- La búsqueda del juego prueba el directorio del script antes que el resto (Python mira después
  el directorio actual; PowerShell sólo usa la carpeta del script).

## 1.2.7

Pensado para el caso de uso real de quien lo instala. El `.pak` generado sigue siendo idéntico
byte a byte para el mismo pak de entrada.

- Si el zip se descomprime adentro de `War\Content\Paks` (o de la carpeta del juego), los dos
  instaladores toman esa ubicación primero y no dependen de la autodetección. Es como se
  instala la mayoría de los mods de Foxhole: tirarlo en la carpeta de mods y correrlo.
- `README.md` reordenado: primero qué hace, los tres pasos de instalación y cómo desinstalar;
  la tabla de rangos, el detalle técnico y la verificación van abajo. Se agregó una sección de
  problemas comunes y se unificaron dos secciones que decían lo mismo sobre por qué no hay un
  `.pak` prearmado.

## 1.2.6

Tercera pasada: cierra lo que dejó anotado la auditoría de 1.2.5. El `.pak` generado sigue
siendo idéntico byte a byte para el mismo pak de entrada.

- `Install.ps1`: `File::Replace` recibe `[NullString]::Value` como tercer argumento. Con `$null`
  PowerShell lo convierte a cadena vacía, .NET tira `ArgumentException` y el reemplazo caía
  siempre al respaldo `Move -Force` (que en PowerShell 5.1 sí borra el destino antes de mover).
  O sea: la ventana sin mod que 1.2.5 decía haber cerrado seguía abierta. Reproducido y
  corregido.
- `Install.bat`: evalúa el código de salida contra 0, igual que `Uninstall.bat`.
- `foxhole_rank_commends.py`: la regex de `libraryfolders.vdf` tampoco cruza saltos de línea,
  como la de PowerShell.
- Correcciones de redacción: el mensaje «no pude leer ningún pak» también es del script Python,
  el README remite a «Verificación hecha», y el changelog de 1.2.5 ya no da por observado un
  error que no se reprodujo.

## 1.2.5

Segunda pasada de la revisión previa a publicar. El `.pak` generado sigue siendo idéntico byte
a byte al de 1.2.4 para el mismo pak de entrada.

- `Install.ps1`: una entrada ilegible de `libraryfolders.vdf` ya no corta la autodetección. El
  regex podía capturar `\0` o caracteres de control de un VDF mal formado, y `Path::Combine`
  los rechaza en .NET Framework: el instalador abortaba con «Illegal characters in path» en vez
  de pedir la ruta. Ahora se sanearon y cada entrada va en su propio `try`.
- `Install.ps1`: la escritura del `.pak` usa `File::Replace` (o `Move -Force`) en vez de borrar
  y después mover: no queda una ventana sin mod si el segundo paso falla.
- `Install.ps1`: la verificación compara contra el valor exacto que se calculó para cada clave
  reescrita, no contra un patrón de «parece un rango».
- `Install.bat`: exige Python 3.8+ (antes aceptaba Python 2, que después fallaba con un
  mensaje que parecía un pak corrupto) y el script lo verifica también al arrancar.
- `Install.ps1`: la regex de `libraryfolders.vdf` ya no cruza saltos de línea, y la validación
  de candidatos (unidad desconectada, caracteres inválidos) va en su propio `try`.
- `Uninstall.bat`: evalúa el código de salida de PowerShell contra 0 en vez de `errorlevel 1`.
- `Install.ps1`: al no poder leer ningún pak, dice eso en vez de «no encontré el locres»; solo
  cuando todos los candidatos fallaron.
- `README.md`: «Dónde se ve» ya no afirma que se verificó dentro del juego; describe lo que
  dicen las claves del locres y remite a la sección de verificación.

## 1.2.4

Arreglos de la revisión previa a publicar (Opus + Neon). No cambia lo que hace el mod: el
`.pak` generado es idéntico byte a byte al de 1.2.3 sobre el mismo pak de entrada.

- `Uninstall.bat` ahora desinstala por PowerShell (`Install.ps1 -Uninstall`) y no exige
  Python. Antes, quien instalaba con `Instalar-Mod.bat` no podía desinstalar con el botón.
- `Install.bat` detecta Python ejecutándolo (`python -c "import sys"`) en vez de `where
  python`, que en Windows 10/11 da por bueno el alias de la Microsoft Store; y devuelve el
  código de salida real del script en vez de 0.
- El instalador Python escribe a `.tmp` y renombra: si se corta a mitad no deja un `.pak`
  truncado en `Paks`. También avisa si no puede escribir o borrar, en vez de tirar una traza.
- El Python ya no toma otros `_P.pak` (paks de otros mods) como fuente del `.locres`, y
  reporta el motivo cuando un pak no se puede leer en vez de tragárselo.
- Registro de Steam: las claves de HKLM guardan `InstallPath`, no `SteamPath`. Ahora se
  leen las dos.
- PowerShell: `[System.IO.Path]::Combine` en vez de `Join-Path` al armar rutas de
  bibliotecas, para que una biblioteca en un disco desconectado no corte el instalador.
- PowerShell: se conserva la codificación UTF-16 original del string (antes se forzaba
  ANSI) y la verificación posterior compara sin distinguir mayúsculas sólo donde debe.
- Sólo se aceptan paks v1-v7 (Foxhole usa v3): v8+ se rechaza con un mensaje claro. Los
  offsets de bloque relativos se aplican desde v5, como en UE4.
- `.gitignore` excluye `*.pak` y `*.locres` para que un `git add .` no publique texto del
  juego.
- README: Windows 10/11 (no 7), aviso de reinstalar después de cada parche del juego,
  `Uninstall.bat` documentado y nota sobre otros mods de localización.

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
