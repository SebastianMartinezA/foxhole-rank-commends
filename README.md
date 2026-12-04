# Foxhole Rank Commends

Mod de cliente para Foxhole: al lado del rango muestra el mínimo de commends acumulados
que hacen falta para tenerlo.

```
[Lt | 1,800+] PlayerName
```

Funciona para las dos facciones: el juego usa strings distintos para Warden y Colonial, así
que cada uno ve sus propios nombres con el número correcto.

## Instalación

1. Cerrá Foxhole.
2. Descomprimí el zip donde quieras. Si Windows lo marca como bloqueado, antes de extraer:
   clic derecho en el zip > Propiedades > Desbloquear.
3. Doble clic en `Instalar-Mod.bat`. Si aparece SmartScreen: "Más información" >
   "Ejecutar de todas formas".

Eso es todo. No hay que instalar Python ni nada más: usa el Windows PowerShell que ya viene
en Windows 10 y 11. El script te dice qué pak leyó y qué pak escribió.

Sirve descomprimirlo en cualquier lado, incluso adentro de `War\Content\Paks`: si está ahí,
esa carpeta se prueba primero y el instalador no depende de la autodetección de Steam.

**Después de cada actualización de Foxhole, volvé a correr `Instalar-Mod.bat`.** El mod lleva
una copia del `.locres` de tu cliente, así que un parche del juego deja los textos de la
versión anterior hasta que lo regeneres. Son dos clics.

## Desinstalar

Doble clic en `Uninstall.bat`. O borrá `War\Content\Paks\War-WindowsNoEditor_RankCommends_P.pak`.

## Tabla de rangos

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

Cada fila se transforma en `[abreviatura | total+]`: Warden 12 queda `[Lt | 1,800+]` y
Colonial 12 queda `[Cen Prm | 1,800+]`.

## Dónde se ve

El mod no agrega interfaz: reescribe los strings de rango del cliente, así que el número
aparece donde el juego ya escribe ese rango. Por los nombres de clave del locres, eso son la
abreviatura del nametag sobre el soldado (`RankNameAbr*`) y el menú de jugadores (F1), y el
nombre completo en tooltips, alertas de ascenso y la alerta global de rango distinguido.

Eso es lo que dicen las claves del propio cliente, no una prueba dentro del juego (ver
"Verificación hecha"). Si una pantalla quedó sin el número, es que toma el rango de otro lado.

## Qué cambia y qué no

Cambia un solo asset: `War/Content/Localization/Foxhole-CodeStrings/en/Foxhole-CodeStrings.locres`.
Nada de gameplay, blueprints, texturas ni red. El pak del juego no se toca: el mod es un pak
aparte que Unreal monta encima y gana por prioridad.

Riesgo de ban: es cosmético y no da ninguna ventaja competitiva. El Code of Conduct excluye de
esa regla a los mods que no dan ventaja: *"Mods that do not provide the player an unfair
advantage are not included in this rule"* (https://foxholegame.com/codeofconduct). Dos matices:

- La FAQ oficial dice que los mods **no están soportados**: *"There are currently no plans to
  support mods. While not officially supported, there are some visual mods like skins that may
  work so long as they don't provide an advantage in-game"* (https://foxholegame.com/faq).
- El aviso de seguridad pide no correr programas externos que alteren el cliente y menciona el
  riesgo de un ban por VAC
  (https://foxholegame.com/post/notice-of-upcoming-security-changes). Según cómo lo leo, esto
  entra en la excepción de los mods sin ventaja: no es un programa separado que corra en
  paralelo, es un pak de texto que el motor monta encima del pak del juego. Es mi lectura, no
  una autorización del estudio: si te preocupa la cuenta, no lo instales.

Hay cientos de mods publicados (la etiqueta `foxhole` de itch lista 246). Aun así es un mod no
oficial: usalo bajo tu responsabilidad.

## Por qué no hay un .pak prearmado

Un pak hecho con otra versión del cliente arrastra textos viejos. Por eso se construye siempre
desde tu instalación: el script saca el `.locres` de tu propio `War-WindowsNoEditor.pak`,
reescribe solo los 84 strings de rango y arma el pak nuevo. Los nombres no están hardcodeados,
se toman tal como los escribe tu cliente.

## Si algo falla

- **No encuentra el juego.** Leé el mensaje: te va a pedir la ruta. Para obtenerla, Steam >
  Foxhole > rueda dentada > Administrar > Explorar archivos locales. También sirve pasarla a
  mano, sea la carpeta del juego, la de `Paks` o el `.exe`:
  `powershell -ExecutionPolicy Bypass -File Install.ps1 -GameDir "D:\SteamLibrary\steamapps\common\Foxhole"`
- **"Cerra Foxhole y volve a intentar".** El pak está abierto por el juego. Cerrarlo del todo
  (incluido el launcher) y repetir.
- **Falló la verificación o dice que no pudo leer ningún pak.** El mensaje dice la causa. Si es
  el formato del pak, el instalador se niega en vez de escribir algo raro: avisá y se actualiza.
- **Otro mod de localización.** Si también reemplaza `Foxhole-CodeStrings.locres` (un cambio de
  fuente o de idioma, por ejemplo), los dos escriben el mismo asset y gana el que Unreal monte
  último. No se rompe nada, se ve el texto de uno de los dos.

## Opciones (versión Python, opcional)

`Install.bat` hace lo mismo que `Instalar-Mod.bat` pero con Python 3.8+, y genera un `.pak`
idéntico byte a byte. Lee el pak entero en memoria: necesita unos 3 GB de RAM libre. Si tenés
poca memoria, usá la versión PowerShell, que lo lee por partes (el pak pasa los 2 GB).

```
python foxhole_rank_commends.py --list                    # tabla de rangos
python foxhole_rank_commends.py --dry-run                 # qué cambiaría, sin escribir
python foxhole_rank_commends.py --style abr               # solo abreviaturas (nametag/F1)
python foxhole_rank_commends.py --extract vanilla.locres  # sacar el locres original
python foxhole_rank_commends.py --no-install --out mipak.pak
python foxhole_rank_commends.py --no-install --out mipak.pak --allow-in-paks  # adentro de Paks
```

Con `--no-install` y `--out` se genera un `.pak` suelto. Correlo con el zip fuera de la carpeta
del juego: si el `.pak` queda dentro de `War\Content\Paks`, Unreal lo carga igual que un mod
instalado, `--uninstall` no lo ve, y después de un parche del juego tapa los textos con la
versión vieja. El script se niega a escribirlo ahí salvo que le pases `--allow-in-paks`.

## Cómo funciona (técnico)

- `War-WindowsNoEditor.pak` (pak UE4 versión 3) contiene un único `.locres` con los 2.718
  strings de texto del juego.
- El `.locres` es versión 2 ("Optimized"): magic de 16 bytes, `stringTableOffset`, cantidad de
  entradas, namespaces (`War`, `WarFuzzing`) y una tabla de strings deduplicada con refcounts.
  Los hashes de key y de namespace se copian tal cual, así que el archivo sigue válido con
  cualquier variante de hash que use el cliente.
- Los strings de rango son 84: `RankNameAbrC01..C21`, `RankNameFullC01..C21` (Colonial) y
  `RankNameAbrW01..W21`, `RankNameFullW01..W21` (Warden).
- El script los reescribe a `[<nombre> | <total>+]` y reconstruye el pak con el mismo mount
  point (`../../../`), el mismo formato y sin compresión, igual que los mods de referencia que
  ya funcionan en el juego.

## Verificación hecha

- Tabla de rangos: 21 por facción, estructura 1.64→1.67 sin cambios (los release notes de 1.65,
  1.66 y 1.67 no tocan rangos ni commends). Los totales salen de la revisión del 2026-07-28 de
  la wiki oficial, cuyo resumen de edición es "Updated commend amounts according to game files"
  (datamine del cliente). Esa edición reemplazó los valores heredados de la escalera pre-1.63
  por 4000 / 6000 / 9000 / 13500 / 20000 / 30000 / 40000 / 50000. Cierran con la aritmética de
  los deltas.
- Los nombres y la numeración se contrastaron contra el `.locres` real del cliente: 84/84
  strings existen y coinciden (una sola diferencia de ortografía: el juego dice `Signifer`, la
  wiki dice "Signifier"; manda el cliente).
- Reader/writer de `.locres`: parsear el archivo real y volver a serializarlo da un archivo
  idéntico byte a byte (221.173 bytes), o sea que la reconstrucción es fiel en encodings
  UTF-8/UTF-16, tabla de strings, refcounts, offsets y hashes.
- El `.pak` generado se leyó y descomprimió con una herramienta independiente (`u4pak`) además
  del propio lector: mismo path, mismo payload.
- Diff semántico: contra el `.locres` vanilla del cliente se cambian exactamente 84 valores y
  ninguno más.
- Los dos instaladores se corrieron de punta a punta sobre un pak de prueba y generan el mismo
  `.pak` byte a byte, tanto instalando como reinstalando.

No verificado (no hay Foxhole instalado acá): el render dentro del juego. El formato está
validado contra un mod real que hoy funciona en el cliente y contra un round-trip byte a byte.
Los instaladores se probaron sobre PowerShell 7 en Linux; en Windows con PowerShell 5.1 todavía
no se ejecutaron.

## Referencias

- Rank & Level — https://foxhole.wiki.gg/wiki/Rank_%26_Level
- Update 67 release notes — https://www.foxholegame.com/post/update-67-release-notes
- Técnica de override de locres en Foxhole (mod de referencia) —
  https://goliaten.itch.io/foxhole-headpat-commend
- Especificación del formato .locres — https://github.com/akintos/UnrealLocres
- u4pak — https://github.com/panzi/u4pak

## Licencia

MIT: ver [LICENSE](LICENSE).
