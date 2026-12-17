# Foxhole Rank Commends

Client-side mod for Foxhole: next to the rank, it shows the minimum number of accumulated
commends required to hold it.

```
PlayerName (Lt | 1,800+)
```

Works for both factions: the game uses separate strings for Warden and Colonial, so each side
sees its own names with the right number.

## What it looks like

<img src="docs/ranks-in-game.jpg" width="620" alt="Colonial nametag [BL] bujaczek2012 ([Pre Prm | 4,000+]) and Warden nametag [CNRT] 星空无名 ([CSgt | 200+])">

Live client (1.68) with v1.4. The game already prints the rank in parentheses after the name,
so the mod appends the minimum commends inside them: `Pre Prm | 4,000+` on the Colonial side,
`CSgt | 200+` on the Warden side. v1.5 drops the extra square brackets the screenshot still
shows, leaving `PlayerName (Lt | 1,800+)`.

## Installation

1. Close Foxhole.
2. Unzip the archive anywhere you like. If Windows marks it as blocked, before extracting:
   right click the zip > Properties > Unblock.
3. Double click `Install-Mod.bat`. If SmartScreen appears: "More info" > "Run anyway".

That is all. You do not need to install Python or anything else: it uses the Windows PowerShell
that ships with Windows 10 and 11. The script tells you which pak it read and which one it wrote.

Unzipping it anywhere works, including inside `War\Content\Paks`: if it is there, that folder is
tried first and the installer does not depend on Steam autodetection.

**After every Foxhole update, run `Install-Mod.bat` again.** The mod carries a copy of your
client's `.locres`, so a game patch leaves the previous version's text in place until you
regenerate it. Two clicks.

## Uninstall

Double click `Uninstall.bat`. Or delete `War\Content\Paks\War-WindowsNoEditor_RankCommends_P.pak`.

## Rank table

| Warden rank | Colonial rank | Commends |
|---|---|---|
| Rec - Recruit | Rec - Recruit | 1 |
| Pte - Private | Hop - Hoplite | 4 |
| Tpr - Trooper | Leg - Legionary | 8 |
| LCpl - Lance Corporal | WOf - Watch Officer | 20 |
| Cpl - Corporal | Sig - Signifer | 50 |
| Sgt - Sergeant | Cen-Dep - Centurion-Deputy | 100 |
| QM - Quartermaster | Vex - Vexillarius | 150 |
| CSgt - Company Sergeant | LSgt - Legion-Sergeant | 200 |
| Bn QM - Battalion Quartermaster | LMaj - Legion-Major | 500 |
| Bn Maj - Battalion Major | Cen - Centurion | 800 |
| 2Lt - Second Lieutenant | Pre-Dep - Prefect-Deputy | 1,200 |
| Lt - Lieutenant | Cen Prm - Centurion Prime | 1,800 |
| Capt - Captain | Pre - Prefect | 2,700 |
| Cmdt - Commandant | Pre Prm - Prefectus Prime | 4,000 |
| Lt Col - Lieutenant-Colonel | Strt - Strategos | 6,000 |
| Col - Colonel | Opt - Optio | 9,000 |
| Brig Gen - Brigadier General | Prae - Praetor | 13,500 |
| Maj Gen - Major-General | Lgt - Legatus | 20,000 |
| Lt Gen - Lieutenant-General | Lgt Prm - Legatus Prime | 30,000 |
| Gen - General | PLM - Polemarch | 40,000 |
| HAND - The Archon's Hand | SWORD - Sword of Maro | 50,000 |

Every row becomes `abbreviation | total+`, which the game shows in parentheses after the name:
Warden 12 reads `(Lt | 1,800+)` and Colonial 12 reads `(Cen Prm | 1,800+)`.

## Where it shows

The mod adds no interface of its own: it rewrites the client's rank strings, so the number appears
wherever the game already prints that rank. Judging by the locres key names, that is the nametag
abbreviation over the soldier (`RankNameAbr*`) and the player list (F1), plus the full name in
tooltips, promotion alerts and the distinguished rank global alert.

That is what the client's own keys say, not a test inside the game (see "Verification done"). If a
screen is missing the number, it gets the rank from somewhere else.

## What changes and what does not

A single asset changes:
`War/Content/Localization/Foxhole-CodeStrings/en/Foxhole-CodeStrings.locres`. No gameplay,
blueprints, textures or network code. The game pak is not touched: the mod is a separate pak that
Unreal mounts on top and wins by priority.

Ban risk: this is cosmetic and gives no competitive advantage. The Code of Conduct excludes mods
that give no advantage from that rule: *"Mods that do not provide the player an unfair advantage
are not included in this rule"* (https://foxholegame.com/codeofconduct). Two caveats:

- The official FAQ says mods are **not supported**: *"There are currently no plans to support
  mods. While not officially supported, there are some visual mods like skins that may work so
  long as they don't provide an advantage in-game"* (https://foxholegame.com/faq).
- The security notice asks players not to run external programs that alter the client and mentions
  the risk of a VAC ban (https://foxholegame.com/post/notice-of-upcoming-security-changes). As I
  read it, this falls under the no-advantage mod exception: it is not a separate program running
  alongside the game, it is a text pak the engine mounts on top of the game pak. That is my
  reading, not an authorization from the studio: if you care about the account, do not install it.

Hundreds of mods are published (itch's `foxhole` tag lists 246). Even so, this is an unofficial
mod: use it at your own risk.

## Why there is no prebuilt .pak

A pak built against another client version drags old text with it. So it is always built from your
own installation: the script pulls the `.locres` out of your `War-WindowsNoEditor.pak`, rewrites
only the 84 rank strings and packs the new pak. The names are not hardcoded, they are taken exactly
as your client writes them.

## If something fails

- **The game is not found.** Read the message: it will ask you for the path. To get it, Steam >
  Foxhole > gear icon > Manage > Browse local files. You can also pass it by hand, whether it is
  the game folder, the `Paks` folder or the `.exe`:
  `powershell -ExecutionPolicy Bypass -File Install.ps1 -GameDir "D:\SteamLibrary\steamapps\common\Foxhole"`
- **"Close Foxhole and try again".** The game holds the pak open. Close it completely (launcher
  included) and retry.
- **Verification failed, or it says it could not read any pak.** The message states the cause. If
  it is the pak format, the installer refuses instead of writing something odd: report it and it
  gets updated.
- **Another localization mod.** If it also replaces `Foxhole-CodeStrings.locres` (a font or
  language change, for example), both write the same asset and whichever Unreal mounts last wins.
  Nothing breaks, you just see one of the two.

## Options (Python version, optional)

`Install.bat` does the same as `Install-Mod.bat` but with Python 3.8+, and produces a byte-identical
`.pak`. It reads the whole pak into memory: it needs about 3 GB of free RAM. If you are short on
memory, use the PowerShell version, which reads it in chunks (the pak is over 2 GB).

```
python foxhole_rank_commends.py --list                    # rank table
python foxhole_rank_commends.py --dry-run                 # what would change, without writing
python foxhole_rank_commends.py --style abr               # abbreviations only (nametag/F1)
python foxhole_rank_commends.py --extract vanilla.locres  # dump the original locres
python foxhole_rank_commends.py --no-install --out mipak.pak
python foxhole_rank_commends.py --no-install --out mipak.pak --allow-in-paks  # inside Paks
```

`--no-install` and `--out` produce a standalone `.pak`. Run them with the zip outside the game
folder: if the `.pak` lands inside `War\Content\Paks`, Unreal loads it like an installed mod,
`--uninstall` does not see it, and after a game patch it keeps covering the text with the old
version. The script refuses to write it there unless you pass `--allow-in-paks`.

## How it works (technical)

- `War-WindowsNoEditor.pak` holds a single `.locres` with the game's text strings. The client has
  shipped the pak as UE4 pak v3 for years and as v8 since the December 2026 patch (1.68); the
  reader handles v1-v8. That pak is ~26 GB.
- The `.locres` is version 2 ("Optimized"): 16-byte magic, `stringTableOffset`, entry count,
  namespaces (`War`, `WarFuzzing`) and a deduplicated string table with refcounts. Key and
  namespace hashes are copied as they are, so the file stays valid with whatever hash variant the
  client uses.
- There are 84 rank strings: `RankNameAbrC01..C21`, `RankNameFullC01..C21` (Colonial) and
  `RankNameAbrW01..W21`, `RankNameFullW01..W21` (Warden).
- The script rewrites them to `<name> | <total>+` (the nametag already wraps the rank in
  parentheses, so adding brackets here would render `([Lt | 1,800+])`) and rebuilds the pak with the same mount point
  (`../../../`) and no compression. The mod pak is written as v3: that is what every client-side
  Foxhole mod in `Paks` uses and what the client mounts, whatever version the game pak itself is.

## Verification done

- Rank table: 21 per faction, structure unchanged from 1.64 to 1.67 (the 1.65, 1.66 and 1.67
  release notes do not touch ranks or commends). Totals come from the 2026-07-28 revision of the
  official wiki, whose edit summary reads "Updated commend amounts according to game files" (a
  client datamine). That edit replaced the values inherited from the pre-1.63 ladder with 4000 /
  6000 / 9000 / 13500 / 20000 / 30000 / 40000 / 50000. They close with the arithmetic of the
  deltas.
- Names and numbering were checked against the client's real `.locres`: 84/84 strings exist and
  match (one spelling difference only: the game says `Signifer`, the wiki says "Signifier"; the
  client wins).
- `.locres` reader/writer: parsing the real file and serializing it back yields a byte-identical
  file (221,173 bytes), meaning the rebuild is faithful in UTF-8/UTF-16 encodings, string table,
  refcounts, offsets and hashes.
- The generated `.pak` was read and unpacked with an independent tool (`u4pak`) on top of the
  project's own reader: same path, same payload.
- Semantic diff: against the client's vanilla `.locres`, exactly 84 values change and nothing else.
- Run against the real client pak of 1.68.13.0 (25,958,613,229 bytes, pak v8, 26,551 entries): 84
  rank strings rewritten, 2,728 strings, nothing else touched, mod pak 223,164 bytes.
- Both installers ran end to end on a test pak and produce the same `.pak` byte for byte, both when
  installing and when reinstalling.

Not verified (there is no Foxhole installed here): the render inside the game. The format is
validated against a real mod that works in the client today and against a byte-for-byte round trip.
The installers were tested on PowerShell 7 on Linux; they have not been run on Windows with
PowerShell 5.1 yet.

## References

- Rank & Level: https://foxhole.wiki.gg/wiki/Rank_%26_Level
- Update 67 release notes: https://www.foxholegame.com/post/update-67-release-notes
- Locres override technique in Foxhole (reference mod):
  https://goliaten.itch.io/foxhole-headpat-commend
- .locres format specification: https://github.com/akintos/UnrealLocres
- u4pak: https://github.com/panzi/u4pak

## License

MIT: see [LICENSE](LICENSE).
