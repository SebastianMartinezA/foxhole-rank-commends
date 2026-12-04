# Foxhole Rank Commends

Mod de cliente para Foxhole que muestra, al lado del rango, el **mínimo de commends
acumulados** que hacen falta para tenerlo.

```
[Lt | 1,800+] PlayerName
```

Funciona para las dos facciones: el juego usa strings distintos para Warden y para
Colonial, así que cada uno ve sus propios nombres con el número correcto.

| Rango Warden | Rango Colonial | Commends |
|---|---|---|
| Rec — Recruit | Rec — Recruit | 1 |
| Pte — Private | Hop — Hoplite | 4 |
| Tpr — Trooper | Leg — Legionary | 8 |
| LCpl — Lance Corporal | WOf — Watch Officer | 20 |
| Cpl — Corporal | Sig — Signifer | 50 |
| Sgt — Sergeant | Cen-Dep — Centurion-Deputy | 100 |
| QM — Quartermaster | Vex — Vexillarius | 150 |
| CSgt — Company Sergeant | LSgt — Legion-Sergeant | 200 |
| Bn QM — Battalion Quartermaster | LMaj — Legion-Major | 500 |
| Bn Maj — Battalion Major | Cen — Centurion | 800 |
| 2Lt — Second Lieutenant | Pre-Dep — Prefect-Deputy | 1,200 |
| Lt — Lieutenant | Cen Prm — Centurion Prime | 1,800 |
| Capt — Captain | Pre — Prefect | 2,700 |
| Cmdt — Commandant | Pre Prm — Prefectus Prime | 4,000 |
| Lt Col — Lieutenant-Colonel | Strt — Strategos | 6,000 |
| Col — Colonel | Opt — Optio | 9,000 |
| Brig Gen — Brigadier General | Prae — Praetor | 13,500 |
| Maj Gen — Major-General | Lgt — Legatus | 20,000 |
| Lt Gen — Lieutenant-General | Lgt Prm — Legatus Prime | 30,000 |
| Gen — General | PLM — Polemarch | 40,000 |
| HAND — The Archon's Hand | SWORD — Sword of Maro | 50,000 |

Cada fila se transforma en `[abreviatura | total+]`, por ejemplo Warden 12 queda
`[Lt | 1,800+]` y Colonial 12 queda `[Cen Prm | 1,800+]`.

## Dónde se ve

El mod no agrega interfaz: reescribe los strings de rango del cliente, así que el número
aparece donde el juego ya escribe ese rango. Por los nombres de clave del locres, eso son la
abreviatura del nametag sobre el soldado (`RankNameAbr*`) y el menú de jugadores (F1), y el
nombre completo en tooltips, alertas de ascenso y la alerta global de rango distinguido.

Eso es lo que dicen las claves del propio cliente, no una prueba dentro del juego (ver
"Verificación hecha"). Si una pantalla quedó sin el número, es que toma el rango de otro lado.

## Instalación

### Opción A (recomendada): doble clic, sin instalar nada

1. Cerrá Foxhole.
2. Descomprimí el zip donde quieras (si Windows lo marca como bloqueado: clic derecho en
   el zip > Propiedades > Desbloquear, y recién ahí extraé).
3. Doble clic en `Instalar-Mod.bat`. Si aparece SmartScreen: "Más información" >
   "Ejecutar de todas formas".
4. Listo. El script te muestra qué pak leyó y qué pak escribió.

**Después de cada actualización de Foxhole, volvé a correr `Instalar-Mod.bat`.** El mod
lleva una copia completa del `.locres` de tu cliente, así que un parche del juego deja el
mod mostrando los textos y los rangos de la versión anterior hasta que lo regeneres (son
dos clics). Si el juego cambia el formato del pak, el instalador te lo dice en vez de
escribir algo raro.

Lee el pak del juego en streaming, no de una sola vez: el pak de Foxhole pasa los 2 GB y
la API de .NET que lee archivos enteros no soporta eso.

Usa Windows PowerShell, que ya viene en Windows 10 y 11 (pide 5.1 o más). No hay
que instalar Python ni nada más. Si Foxhole está en otra biblioteca de Steam (otro
disco, por ejemplo D:), lo encuentra igual: mira el registro de Windows, el
`libraryfolders.vdf` de cada biblioteca y todas las unidades. Si aún así no lo
encuentra, te pide la ruta para pegar, y también podés pasarla a mano (sirve la
carpeta del juego, la de `Paks` o el `.exe`):

```
powershell -ExecutionPolicy Bypass -File Install.ps1 -GameDir "D:\SteamLibrary\steamapps\common\Foxhole"
```

Para saber la ruta: Steam > Foxhole > rueda dentada > Administrar > Explorar archivos
locales.

### Opción B: script en Python (misma cosa, por si preferís Python)

`Install.bat` hace exactamente lo mismo con Python 3.8+. Resultado verificado: el `.pak`
que genera es idéntico byte a byte al de `Install.ps1`.

Ojo: esta opción lee el pak del juego entero en memoria, así que necesita unos 3 GB de
RAM libre. Si tenés poca memoria, usá la Opción A, que lo lee por partes.

### No hay .pak prearmado

Un pak hecho con otra versión del cliente arrastra textos viejos. Se construye siempre
desde la instalación del jugador (A o B).

## Por qué conviene construirlo desde tu instalación

El mod es un solo asset de texto y el juego lo lee del pak. Si te paso un pak hecho con
otra versión, arrastro textos viejos. Construyéndolo en tu máquina, el script saca el
`.locres` de tu propio `War-WindowsNoEditor.pak`, reescribe solo los 84 strings de rango
y vuelve a armar el archivo. Los nombres de rango no están hardcodeados: se toma el
nombre tal como lo escribe tu cliente y se le agrega el número al lado.

## Desinstalar

Lo más simple: doble clic en `Uninstall.bat` (no necesita Python).

También sirve, desde PowerShell:

```
powershell -ExecutionPolicy Bypass -File Install.ps1 -Uninstall
```

o, si usaste la versión Python:

```
python foxhole_rank_commends.py --uninstall
```

o simplemente borrá `War\Content\Paks\War-WindowsNoEditor_RankCommends_P.pak`.

Si tenés otro mod de localización que también reemplaza `Foxhole-CodeStrings.locres`
(por ejemplo un cambio de fuente o de idioma), los dos escriben el mismo asset y gana uno
solo, el que Unreal monte último. No se rompe nada: se ve el texto de uno de los dos.

## Qué cambia y qué no

Cambia **un solo asset**:
`War/Content/Localization/Foxhole-CodeStrings/en/Foxhole-CodeStrings.locres`.
Nada de gameplay, blueprints, texturas, red ni archivos del pak original: el pak del
juego no se toca, el mod es un pak aparte que Unreal monta después y gana por
prioridad.

Riesgo de ban: el mod es cosmético y no da ninguna ventaja competitiva. El Code of
Conduct del juego excluye de esa regla a los mods que no dan ventaja: *"Mods that do not
provide the player an unfair advantage are not included in this rule"*
(https://foxholegame.com/codeofconduct). Dos matices que conviene tener claros:

- La FAQ oficial dice que los mods **no están soportados**: *"There are currently no plans
  to support mods. While not officially supported, there are some visual mods like skins
  that may work so long as they don't provide an advantage in-game"*
  (https://foxholegame.com/faq).
- El aviso de seguridad oficial pide no correr programas externos que alteren el cliente y
  menciona el riesgo de un ban por VAC
  (https://foxholegame.com/post/notice-of-upcoming-security-changes). Según cómo lo leo,
  esto entra en la excepción de los mods que no dan ventaja: no es un programa separado
  que corra en paralelo, es un pak de texto que el motor monta encima del pak del juego.
  Es mi lectura, no una autorización del estudio: si te preocupa la cuenta, no lo instales.

Hay cientos de mods publicados: la etiqueta `foxhole` de itch lista 246 (mapas, iconos,
texturas y cambios de localización como éste). Aun así es un mod no oficial: usalo bajo tu
responsabilidad.

## Cómo funciona (técnico)

- `War-WindowsNoEditor.pak` (pak UE4 versión 3) contiene un único `.locres` con los
  2.718 strings de texto del juego.
- El `.locres` es versión 2 ("Optimized"): magic de 16 bytes, `stringTableOffset`,
  cantidad de entradas, namespaces (`War`, `WarFuzzing`) y una tabla de strings
  deduplicada con refcounts. Los hashes de key y de namespace se copian tal cual, sin
  recalcular, así que el archivo queda válido con cualquier variante de hash que use el
  cliente.
- Los strings de rango son 84: `RankNameAbrC01..C21`, `RankNameFullC01..C21` (Colonial)
  y `RankNameAbrW01..W21`, `RankNameFullW01..W21` (Warden).
- El script reescribe esos valores a `[<nombre> | <total>+]` y reconstruye el pak con el
  mismo mount point (`../../../`), el mismo formato y sin compresión, igual que los
  mods de referencia que ya funcionan en el juego.

Opciones útiles:

```
python foxhole_rank_commends.py --list                    # tabla de rangos
python foxhole_rank_commends.py --dry-run                 # qué cambiaría, sin escribir
python foxhole_rank_commends.py --style abr               # solo abreviaturas (nametag/F1)
python foxhole_rank_commends.py --extract vanilla.locres  # sacar el locres original
python foxhole_rank_commends.py --no-install --out mipak.pak
```

## Verificación hecha

- Tabla de rangos: 21 por facción, estructura 1.64→1.67 sin cambios (los release notes
  de 1.65, 1.66 y 1.67 no tocan rangos ni commends). Los totales salen de la revisión
  del 2026-07-28 de la wiki oficial, cuyo resumen de edición es "Updated commend amounts
  according to game files" (datamine del cliente). Esa edición reemplazó los valores
  heredados de la escalera pre-1.63 (3900 / 5900 / 8900 / 13400 / 19900 / 29900 y las
  estimaciones ~35.400 / ~44.200 que había puesto un jugador) por 4000 / 6000 / 9000 /
  13500 / 20000 / 30000 / 40000 / 50000. Cierran con la aritmética de los deltas.
- Los nombres y la numeración se contrastaron contra el `.locres` real del cliente:
  84/84 strings existen y coinciden (una sola diferencia de ortografía: el juego dice
  `Signifer`, la wiki dice "Signifier"; manda el cliente).
- Reader/writer de `.locres`: parsear el archivo real y volver a serializarlo da un
  archivo **idéntico byte a byte** (221.173 bytes), o sea que la reconstrucción es fiel
  en encodings UTF-8/UTF-16, tabla de strings, refcounts, offsets y hashes.
- El `.pak` generado se leyó y descomprimió con una herramienta independiente (`u4pak`)
  además del propio lector: mismo path, mismo payload.
- Diff semántico: contra el `.locres` vanilla del cliente se cambian exactamente 84
  valores y ninguno más.

No verificado (no hay Foxhole instalado acá): el render dentro del juego. El formato del
pak y del locres está validado contra un mod real que hoy funciona en el cliente y contra
un round-trip byte a byte. Los dos instaladores se corrieron de punta a punta sobre un pak
de prueba y generan el mismo `.pak` byte a byte, pero sobre PowerShell 7 en Linux: en
Windows con PowerShell 5.1 no se ejecutaron todavía.

## Referencias

- Rank & Level — https://foxhole.wiki.gg/wiki/Rank_%26_Level
- Update 67 release notes — https://www.foxholegame.com/post/update-67-release-notes
- Técnica de override de locres en Foxhole (mod de referencia) —
  https://goliaten.itch.io/foxhole-headpat-commend
- Especificación del formato .locres — https://github.com/akintos/UnrealLocres
- u4pak — https://github.com/panzi/u4pak

## Licencia

MIT: ver [LICENSE](LICENSE).
