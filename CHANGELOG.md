# Changelog

## 1.5.0

The rank now reads in the right place and with the brackets the game already draws.

- The client prints nametags as `[Regiment] PlayerName (Rank)`, with the rank already wrapped in
  parentheses. The mod was rewriting the rank as `[Lt | 1,800+]`, so the nametag rendered
  `PlayerName ([Lt | 1,800+])`. The rank string is now `Lt | 1,800+`, which renders
  `PlayerName (Lt | 1,800+)`.
- Docs and installer banners showed the example backwards (`[Lt | 1,800+] PlayerName`); they now
  match the real order. The README screenshot is still from 1.4 and shows the old double brackets.
- Re-running the installer over an old value (`[Lt | 1,800+]`) strips both the old bracketed form
  and the new one, so reinstalling is idempotent from either version.

## 1.4.0

Works with the December 2026 client (1.68). That patch changed the game pak from version 3 to
version 8 and the old build refused to open it.

- The pak reader accepts v1-v8. Version 8 only adds a compression-method table to the footer, so
  the index does not move and the same reader handles it. v9+ (path hash index, encoded entries) is
  still rejected with a clear message.
- Verified against the real game pak of client 1.68.13.0: 25,958,613,229 bytes, pak v8, 26,551
  entries. It extracts `Foxhole-CodeStrings.locres` (2,728 strings) and rewrites the 84 rank
  strings; the round-trip check reports nothing else touched.
- The Python installer now memory-maps the pak instead of reading it into RAM. A 26 GB file does
  not fit in a bytes object.
- The generated mod pak is still version 3, the format the client mounts for mods (the reference
  mods in the same folder are v3 and mount fine on 1.68).

## 1.3.0

Everything is in English now: README, changelog, code comments and all console output. The
generated `.pak` is byte-identical to 1.2.10 for the same input pak.

- `Instalar-Mod.bat` is now `Install-Mod.bat`, to match the rest of the file names. The README
  points to the new name.
- Console messages, `--help` text and error messages are English. They say the same things as
  before; no behavior changed.

## 1.2.10

Closes the findings from the 1.2.9 review (Opus and Neon reported the same defect from different
angles). The normal installation does not change: same pak, same SHA-256.

- The guard for `--no-install` / `--out` / `--locres` inside `War\Content\Paks` uses a single
  message that is true in every case: Unreal loads it as an installed mod and a game patch leaves
  it covering the text. The previous text claimed the installer checks were skipped (false: by the
  time the guard runs, they already ran) and claimed `--uninstall` would delete it even when the
  output landed in a subfolder the uninstaller never looks at.
- Game folder detection uses `os.path.normcase` instead of `.lower()`, so names compare the way the
  filesystem does.

## 1.2.9

Cosmetics from the 1.2.8 review. No behavior change in the normal installation.

- The guard distinguishes the case where `--out` points exactly at the installed pak name: there
  `--uninstall` does delete it, so the message no longer says otherwise.
- `README.md`: `--allow-in-paks` appears in the example block.
- `CHANGELOG.md`: the search-order line states what PowerShell does (script folder only) and what
  Python does (then the current directory).

## 1.2.8

Closes the finding from the 1.2.7 review. The generated `.pak` stays byte-identical for the same
input pak.

- `--no-install` and `--out` can no longer leave a loose `.pak` inside `War\Content\Paks`. If it
  lands there, Unreal loads it as an installed mod, `--uninstall` does not remove it, and a game
  patch leaves it covering the text with the old version. The script refuses and explains;
  `--allow-in-paks` writes it anyway.
- `README.md`: clarified under "Options", and "a patch leaves the previous version's text" (not
  only the ranks).
- Game detection tries the script directory before the rest (Python then looks at the current
  directory; PowerShell uses the script folder only).

## 1.2.7

Built around how people actually install it. The generated `.pak` stays byte-identical for the same
input pak.

- If the zip is extracted inside `War\Content\Paks` (or inside the game folder), both installers
  take that location first and do not depend on autodetection. This is how most Foxhole mods are
  installed: drop it in the mods folder and run it.
- `README.md` reordered: first what it does, the three installation steps and how to uninstall;
  the rank table, the technical detail and the verification go below. A troubleshooting section
  was added and two sections that repeated the same point about the missing prebuilt `.pak` were
  merged.

## 1.2.6

Third pass: closes what the 1.2.5 audit left open. The generated `.pak` stays byte-identical for the
same input pak.

- `Install.ps1`: `File::Replace` receives `[NullString]::Value` as the third argument. With `$null`,
  PowerShell converts it to an empty string, .NET throws `ArgumentException` and the replace always
  fell back to `Move -Force` (which on PowerShell 5.1 does delete the target before moving). In
  other words, the window without the mod that 1.2.5 claimed to have closed was still open.
  Reproduced and fixed.
- `Install.bat`: checks the exit code against 0, same as `Uninstall.bat`.
- `foxhole_rank_commends.py`: the `libraryfolders.vdf` regex does not cross line breaks either, as
  in the PowerShell version.
- Wording fixes: the "could not read any pak" message is also from the Python script, the README
  points to "Verification done", and the 1.2.5 entry no longer treats an unreproduced error as
  observed.

## 1.2.5

Second pass of the pre-publication review. The generated `.pak` stays byte-identical to 1.2.4 for
the same input pak.

- `Install.ps1`: an unreadable `libraryfolders.vdf` entry no longer breaks autodetection. The regex
  could capture `\0` or control characters from a malformed VDF, and `Path::Combine` rejects them
  in .NET Framework: the installer aborted with "Illegal characters in path" instead of asking for
  the path. They are now sanitized and each entry runs in its own `try`.
- `Install.ps1`: the `.pak` write uses `File::Replace` (or `Move -Force`) instead of deleting and
  then moving, so no window without the mod is left if the second step fails.
- `Install.ps1`: verification compares against the exact value computed for each rewritten key,
  not against a "looks like a rank" pattern.
- `Install.bat`: requires Python 3.8+ (it used to accept Python 2, which then failed with a message
  that looked like a corrupt pak) and the script checks it at startup too.
- `Install.ps1`: the `libraryfolders.vdf` regex no longer crosses line breaks, and candidate
  validation (disconnected drive, invalid characters) runs in its own `try`.
- `Uninstall.bat`: checks PowerShell's exit code against 0 instead of `errorlevel 1`.
- `Install.ps1`: when no pak can be read, it says so instead of "could not find the locres", and
  only after every candidate failed.
- `README.md`: "Where it shows" no longer claims it was verified inside the game; it describes what
  the locres keys say and points to the verification section.

## 1.2.4

Fixes from the pre-publication review (Opus + Neon). Does not change what the mod does: the
generated `.pak` is byte-identical to 1.2.3 for the same input pak.

- `Uninstall.bat` now uninstalls through PowerShell (`Install.ps1 -Uninstall`) and no longer
  requires Python. Before, anyone who installed with `Install-Mod.bat` could not uninstall with the
  button.
- `Install.bat` detects Python by running it (`python -c "import sys"`) instead of `where python`,
  which on Windows 10/11 accepts the Microsoft Store alias; and it returns the script's real exit
  code instead of 0.
- The Python installer writes to `.tmp` and renames: a mid-way interruption does not leave a
  truncated `.pak` in `Paks`. It also reports when it cannot write or delete instead of throwing a
  traceback.
- Python no longer takes other `_P.pak` files (paks from other mods) as the locres source, and
  reports why a pak cannot be read instead of swallowing it.
- Steam registry: the HKLM keys store `InstallPath`, not `SteamPath`. Both are read now.
- PowerShell: `[System.IO.Path]::Combine` instead of `Join-Path` when building library paths, so a
  library on a disconnected drive does not break the installer.
- PowerShell: the original UTF-16 encoding of the string is preserved (it used to be forced to
  ANSI) and the later verification compares case-insensitively only where it should.
- Only v1-v7 paks are accepted (Foxhole uses v3): v8+ is rejected with a clear message. Relative
  block offsets apply from v5, as in UE4.
- `.gitignore` excludes `*.pak` and `*.locres` so a `git add .` does not publish game text.
- README: Windows 10/11 (not 7), a note to reinstall after every game patch, `Uninstall.bat`
  documented, and a note about other localization mods.

## 1.2.3

First published version. Includes:

- PowerShell installer (`Install-Mod.bat` / `Install.ps1`) with no dependencies: finds Foxhole in
  the Windows registry, in each Steam library's `libraryfolders.vdf` and on every drive; reads the
  game pak in streaming (it is over 2 GB).
- Equivalent Python installer (`Install.bat` / `foxhole_rank_commends.py`), with output
  byte-identical to the PowerShell script.
- 84 rank strings rewritten (abbreviation and full name, Colonial and Warden) with the minimum
  accumulated commends: `[Lt | 1,800+]`.
- `rank_thresholds.json` with the full table for both factions.
- Uninstall: `Install.ps1 -Uninstall` or delete the `.pak`.
