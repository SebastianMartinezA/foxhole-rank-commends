#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Foxhole Rank Commends  --  client-side localization mod builder.

Rewrites the in-game rank strings so the minimum number of commends needed for
each rank is shown next to the rank itself, e.g.

    PlayerName (Lt | 1,800+)

The client already wraps the rank in parentheses in the nametag, so the rank
string itself becomes `Lt | 1,800+`; the older bracketed form rendered as
`PlayerName ([Lt | 1,800+])`.

How it works
------------
The whole mod is one text asset: War/Content/Localization/Foxhole-CodeStrings/en/
Foxhole-CodeStrings.locres, which lives inside the game's own pak file
(War/Content/Paks/War-WindowsNoEditor.pak). This script:

  1. finds your Foxhole install (or takes --pak / --game-dir),
  2. reads the .locres out of the game pak (so it is always the exact version
     your client uses -- nothing is hardcoded or shipped stale),
  3. rewrites only the 84 rank strings (RankNameAbr/Full + C/W + 01..21),
  4. packs the result into War-WindowsNoEditor_RankCommends_P.pak and drops it
     into War/Content/Paks/.

Nothing else is touched: no gameplay values, no blueprints, no textures.
Delete the generated .pak to uninstall.

Stdlib only. Tested against a test v3 pak (not inside the game). On Windows the
recommended route is Install-Mod.bat (PowerShell), which does not need Python.
"""

import argparse
import hashlib
import mmap
import os
import re
import shutil
import struct
import sys
import zlib

MOD_VERSION = "1.5.0"

# Check this first: on an old Python the real error would show up much later, with an
# unhelpful traceback (or worse, the pak would be read as if it were corrupt).
if sys.version_info < (3, 8):
    sys.stderr.write(
        "ERROR: this script requires Python 3.8 or newer (you are running %d.%d).\n"
        "       On Windows you do not need Python: use Install-Mod.bat.\n"
        % (sys.version_info[0], sys.version_info[1]))
    sys.exit(2)

# ----------------------------------------------------------------------------
# Rank data (verified against the official Foxhole wiki, Rank & Level, 1.64-1.67
# rank structure; names cross-checked against the client's own .locres strings).
# `total` = cumulative commends required to *reach* that rank.
# ----------------------------------------------------------------------------

RANKS = {
    "C": [  # Colonial
        (1,  "Rec",     "Recruit",             1),
        (2,  "Hop",     "Hoplite",             4),
        (3,  "Leg",     "Legionary",           8),
        (4,  "WOf",     "Watch Officer",       20),
        (5,  "Sig",     "Signifer",            50),
        (6,  "Cen-Dep", "Centurion-Deputy",    100),
        (7,  "Vex",     "Vexillarius",         150),
        (8,  "LSgt",    "Legion-Sergeant",     200),
        (9,  "LMaj",    "Legion-Major",        500),
        (10, "Cen",     "Centurion",           800),
        (11, "Pre-Dep", "Prefect-Deputy",      1200),
        (12, "Cen Prm", "Centurion Prime",     1800),
        (13, "Pre",     "Prefect",             2700),
        (14, "Pre Prm", "Prefectus Prime",     4000),
        (15, "Strt",    "Strategos",           6000),
        (16, "Opt",     "Optio",               9000),
        (17, "Prae",    "Praetor",             13500),
        (18, "Lgt",     "Legatus",             20000),
        (19, "Lgt Prm", "Legatus Prime",       30000),
        (20, "PLM",     "Polemarch",           40000),
        (21, "SWORD",   "Sword of Maro",       50000),
    ],
    "W": [  # Warden
        (1,  "Rec",     "Recruit",                 1),
        (2,  "Pte",     "Private",                 4),
        (3,  "Tpr",     "Trooper",                 8),
        (4,  "LCpl",    "Lance Corporal",          20),
        (5,  "Cpl",     "Corporal",                50),
        (6,  "Sgt",     "Sergeant",                100),
        (7,  "QM",      "Quartermaster",           150),
        (8,  "CSgt",    "Company Sergeant",        200),
        (9,  "Bn QM",   "Battalion Quartermaster", 500),
        (10, "Bn Maj",  "Battalion Major",         800),
        (11, "2Lt",     "Second Lieutenant",       1200),
        (12, "Lt",      "Lieutenant",              1800),
        (13, "Capt",    "Captain",                 2700),
        (14, "Cmdt",    "Commandant",              4000),
        (15, "Lt Col",  "Lieutenant-Colonel",      6000),
        (16, "Col",     "Colonel",                 9000),
        (17, "Brig Gen", "Brigadier General",      13500),
        (18, "Maj Gen", "Major-General",           20000),
        (19, "Lt Gen",  "Lieutenant-General",      30000),
        (20, "Gen",     "General",                 40000),
        (21, "HAND",    "The Archon's Hand",       50000),
    ],
}

FACTION_NAME = {"C": "Colonial", "W": "Warden"}

LOCRES_ENTRY = ("War/Content/Localization/Foxhole-CodeStrings/en/"
                "Foxhole-CodeStrings.locres")
MOD_PAK_NAME = "War-WindowsNoEditor_RankCommends_P.pak"

PAK_MAGIC = 0x5A6F12E1
LOCRES_MAGIC = bytes([0x0E, 0x14, 0x74, 0x75, 0x67, 0x4A, 0x03, 0xFC,
                      0x4A, 0x15, 0x90, 0x9D, 0xC3, 0x37, 0x7F, 0x1B])
LEGACY, COMPACT, OPTIMIZED, OPT_CITY = 0, 1, 2, 3


# ----------------------------------------------------------------------------
# small binary helpers
# ----------------------------------------------------------------------------

class Reader:
    def __init__(self, data, pos=0):
        self.d = data
        self.p = pos

    def u8(self):
        v = self.d[self.p]
        self.p += 1
        return v

    def i32(self):
        v = struct.unpack_from("<i", self.d, self.p)[0]
        self.p += 4
        return v

    def u32(self):
        v = struct.unpack_from("<I", self.d, self.p)[0]
        self.p += 4
        return v

    def i64(self):
        v = struct.unpack_from("<q", self.d, self.p)[0]
        self.p += 8
        return v

    def raw(self, n):
        v = self.d[self.p:self.p + n]
        if len(v) != n:
            raise ValueError("unexpected end of data")
        self.p += n
        return v

    def fstring_ex(self):
        """-> (text, was_utf16)"""
        n = self.i32()
        if n == 0:
            return "", False
        if n > 0:
            b = self.raw(n)
            if b[-1] != 0:
                raise ValueError("FString not null terminated (ascii)")
            return b[:-1].decode("utf-8", "replace"), False
        n = -n
        b = self.raw(n * 2)
        if b[-2:] != b"\x00\x00":
            raise ValueError("FString not null terminated (utf16)")
        return b[:-2].decode("utf-16-le", "replace"), True

    def fstring(self):
        return self.fstring_ex()[0]


def enc_fstring(s, utf16=False):
    if not s:
        return struct.pack("<i", 0)
    if utf16:
        b = s.encode("utf-16-le") + b"\x00\x00"
        return struct.pack("<i", -(len(b) // 2)) + b
    b = s.encode("utf-8")
    return struct.pack("<i", len(b) + 1) + b + b"\x00"


# ----------------------------------------------------------------------------
# .locres
# ----------------------------------------------------------------------------

class LocEntry:
    __slots__ = ("key", "value", "src_hash", "key_hash", "value_enc")

    def __init__(self, key, value, src_hash=0, key_hash=0, value_enc=False):
        self.key = key
        self.value = value
        self.src_hash = src_hash
        self.key_hash = key_hash
        self.value_enc = value_enc


class LocNamespace:
    __slots__ = ("name", "entries", "name_hash")

    def __init__(self, name, name_hash=0):
        self.name = name
        self.name_hash = name_hash
        self.entries = []


class Locres:
    """UE4 .locres reader/writer.

    Key/namespace hashes and source-string hashes are preserved verbatim, so the
    output keeps working whatever hash flavour the installed build uses
    (CRC32 for Optimized, CityHash64 for the newer editions).
    """

    def __init__(self, version=OPTIMIZED):
        self.version = version
        self.namespaces = []

    # -- read ---------------------------------------------------------------
    @classmethod
    def load(cls, data):
        r = Reader(data)
        magic = r.raw(16)
        if magic == LOCRES_MAGIC:
            version = r.u8()
        else:
            version = LEGACY
            r.p = 0
        if version not in (LEGACY, COMPACT, OPTIMIZED, OPT_CITY):
            raise ValueError("unsupported .locres version %d" % version)

        strings = None
        if version >= COMPACT:
            st_off = r.i64()
            back = r.p
            r.p = st_off
            count = r.i32()
            strings = []
            for _ in range(count):
                strings.append(r.fstring_ex())
                if version >= OPTIMIZED:
                    r.i32()  # refcount
            r.p = back
        if version >= OPTIMIZED:
            r.i32()  # total entry count
        ns_count = r.i32()
        lr = cls(version)
        for _ in range(ns_count):
            name_hash = r.u32() if version >= OPTIMIZED else 0
            name = r.fstring()
            ns = LocNamespace(name, name_hash)
            key_count = r.i32()
            for _ in range(key_count):
                key_hash = r.u32() if version >= OPTIMIZED else 0
                key = r.fstring()
                src_hash = r.u32()
                if version >= COMPACT:
                    value, value_enc = strings[r.i32()]
                else:
                    value, value_enc = r.fstring_ex()
                entry = LocEntry(key, value, src_hash, key_hash)
                entry.value_enc = value_enc
                ns.entries.append(entry)
            lr.namespaces.append(ns)
        return lr

    # -- write --------------------------------------------------------------
    def dump(self):
        v = self.version
        out = bytearray()
        out += LOCRES_MAGIC
        out += bytes([v])
        out += struct.pack("<q", 0)      # string table offset (patched below)
        if v >= OPTIMIZED:
            out += struct.pack("<i", 0)  # entry count (patched below)
        out += struct.pack("<i", len(self.namespaces))

        table = []
        index_of = {}
        n_entries = 0
        for ns in self.namespaces:
            if v >= OPTIMIZED:
                out += struct.pack("<I", ns.name_hash)
            out += enc_fstring(ns.name)
            out += struct.pack("<i", len(ns.entries))
            for e in ns.entries:
                if v >= OPTIMIZED:
                    out += struct.pack("<I", e.key_hash)
                out += enc_fstring(e.key)
                out += struct.pack("<I", e.src_hash)
                if v >= COMPACT:
                    slot = (e.value, e.value_enc)
                    if slot in index_of:
                        idx = index_of[slot]
                        table[idx][1] += 1
                    else:
                        idx = len(table)
                        index_of[slot] = idx
                        table.append([e.value, 1, e.value_enc])
                    out += struct.pack("<i", idx)
                else:
                    out += enc_fstring(e.value)
                n_entries += 1

        st_off = len(out)
        out += struct.pack("<i", len(table))
        for text, refs, utf16 in table:
            out += enc_fstring(text, utf16)
            if v >= OPTIMIZED:
                out += struct.pack("<i", refs)

        struct.pack_into("<q", out, 17, st_off)
        if v >= OPTIMIZED:
            struct.pack_into("<i", out, 25, n_entries)
        return bytes(out)

    # -- helpers ------------------------------------------------------------
    def iter_entries(self):
        for ns in self.namespaces:
            for e in ns.entries:
                yield ns, e

    def get(self, key):
        for ns, e in self.iter_entries():
            if e.key == key:
                return e
        return None


# ----------------------------------------------------------------------------
# .pak  (read: v1-v8 uncompressed + zlib; write: v3, same shape as the
#        reference client-side Foxhole mods, verified against a working one)
#
# v8 only changes the footer (it appends the compression method name table),
# which does not move the index, so the same reader works. v9+ add the path
# hash index and v10/v11 the encoded entries: those are rejected with a clear
# message instead of reading the wrong offsets.
# ----------------------------------------------------------------------------

SUPPORTED_PAK_VERSIONS = range(1, 9)


def pak_read_footer(data):
    """Locate the footer by searching for the magic in the last 512 bytes."""
    start = max(0, len(data) - 512)
    found = None
    for i in range(start, len(data) - 31):
        if data[i:i + 4] != struct.pack("<I", PAK_MAGIC):
            continue
        ver = struct.unpack_from("<i", data, i + 4)[0]
        if ver < 1 or ver > 11:
            continue
        idx_off, idx_size = struct.unpack_from("<qq", data, i + 8)
        if idx_off < 0 or idx_size <= 0 or idx_off + idx_size > len(data):
            continue
        found = (ver, idx_off, idx_size, i)
    if not found:
        raise ValueError("not an Unreal .pak file (magic/version not found)")
    ver, idx_off, idx_size, off = found
    if ver not in SUPPORTED_PAK_VERSIONS:
        raise ValueError(
            "pak v%d: this script supports v1-v8. If the game changed the "
            "format again, the mod needs an update." % ver)
    return {
        "version": ver,
        "encrypted": False,
        "index_offset": idx_off,
        "index_size": idx_size,
        "index_hash": data[off + 24:off + 44],
        "footer_offset": off,
    }


def pak_read_index(data, footer):
    r = Reader(data, footer["index_offset"])
    mount = r.fstring()
    count = r.i32()
    entries = []
    for _ in range(count):
        e = {"name": r.fstring()}
        e["offset"] = r.i64()
        e["size"] = r.i64()
        e["usize"] = r.i64()
        e["cmeth"] = r.i32()
        if footer["version"] <= 1:
            e["timestamp"] = r.i64()
        e["hash"] = r.raw(20)
        blocks = []
        if footer["version"] >= 3:
            if e["cmeth"] != 0:
                n = r.i32()
                for _ in range(n):
                    blocks.append((r.i64(), r.i64()))
            e["flags"] = r.u8()
            e["cbsize"] = r.u32()
        e["blocks"] = blocks
        entries.append(e)
    return mount, entries


def pak_extract(data, footer, entry):
    r = Reader(data, entry["offset"])
    r.i64()
    r.i64()
    r.i64()
    r.i32()
    if footer["version"] <= 1:
        r.i64()
    r.raw(20)
    if footer["version"] >= 3:
        if entry["cmeth"] != 0:
            n = r.i32()
            for _ in range(n):
                r.i64()
                r.i64()
        r.u8()
        r.u32()
    if entry.get("flags", 0) & 1:
        raise ValueError("entry '%s' is encrypted; cannot read it"
                         % entry.get("name", "?"))
    if entry["cmeth"] not in (0, 1):
        raise ValueError("unsupported compression method %d in '%s'"
                         % (entry["cmeth"], entry.get("name", "?")))
    if entry["cmeth"] == 0:
        if r.p + entry["size"] > len(data):
            raise ValueError("truncated pak: entry '%s' runs past the end of the file"
                             % entry.get("name", "?"))
        return data[r.p:r.p + entry["size"]]
    out = bytearray()
    for start, end in entry["blocks"]:
        # since v5, block offsets are relative to the start of the entry
        if footer["version"] >= 5:
            start += entry["offset"]
            end += entry["offset"]
        out += zlib.decompress(data[start:end])
    return bytes(out)


def pak_write(files, mount="../../../", version=3):
    """files: list of (path, bytes) -> complete .pak bytes (stored, unencrypted)."""
    body = bytearray()
    index = bytearray()
    index += enc_fstring(mount)
    index += struct.pack("<i", len(files))
    for path, payload in files:
        offset = len(body)
        digest = hashlib.sha1(payload).digest()
        header = (struct.pack("<q", offset) +
                  struct.pack("<q", len(payload)) +
                  struct.pack("<q", len(payload)) +
                  struct.pack("<i", 0) +      # compression method: none
                  digest)
        if version >= 3:
            header += struct.pack("<B", 0)    # flags
            header += struct.pack("<I", 0)    # compression block size
        body += header + payload
        index += enc_fstring(path)
        index += (struct.pack("<q", offset) +
                  struct.pack("<q", len(payload)) +
                  struct.pack("<q", len(payload)) +
                  struct.pack("<i", 0) +
                  digest)
        if version >= 3:
            index += struct.pack("<B", 0)
            index += struct.pack("<I", 0)

    index_offset = len(body)
    out = bytes(body) + bytes(index)
    footer = (struct.pack("<I", PAK_MAGIC) +
              struct.pack("<i", version) +
              struct.pack("<q", index_offset) +
              struct.pack("<q", len(index)) +
              hashlib.sha1(bytes(index)).digest())
    return out + footer


# ----------------------------------------------------------------------------
# install discovery
# ----------------------------------------------------------------------------

def _steam_roots_windows():
    """Every Steam library root we can find on Windows, C: or any other disk."""
    steam_dirs = []
    # 1. registry: where Steam itself is installed (often not on C:)
    #    HKCU stores "SteamPath"; the HKLM keys store "InstallPath".
    try:
        import winreg
        for hive, key in ((winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam"),
                          (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Valve\Steam"),
                          (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Valve\Steam")):
            for value_name in ("SteamPath", "InstallPath"):
                try:
                    with winreg.OpenKey(hive, key) as k:
                        v = winreg.QueryValueEx(k, value_name)[0]
                        if v:
                            steam_dirs.append(v.replace("/", "\\"))
                            break
                except OSError:
                    continue
    except Exception:
        pass
    # 2. the usual install spots
    for env in ("ProgramFiles(x86)", "ProgramFiles"):
        base = os.environ.get(env)
        if base:
            steam_dirs.append(os.path.join(base, "Steam"))
    # SystemDrive is a bare "C:"; join with a separator or the path goes relative
    sysdrive = os.environ.get("SystemDrive")
    if sysdrive:
        steam_dirs.append(os.path.join(sysdrive + os.sep, "Steam"))
    # 3. every existing drive: typical Steam / library folder names
    for letter in "CDEFGHIJKLMNOPQRSTUVWXYZ":
        drive = letter + ":"
        if not os.path.isdir(drive + "\\"):
            continue
        for name in ("Steam", "SteamLibrary", "SteamLibrary2", "Games\\Steam",
                     "SteamGames", "Program Files (x86)\\Steam", "Program Files\\Steam"):
            steam_dirs.append(os.path.join(drive + "\\", name))

    roots, seen = [], set()
    for sd in steam_dirs:
        try:
            if not sd or not os.path.isdir(sd):
                continue
            key = sd.lower()
            if key in seen:
                continue
            seen.add(key)
        except OSError:
            continue
        roots.append(os.path.join(sd, "steamapps"))
        # libraryfolders.vdf knows about the libraries on *other* disks
        for vdf in (os.path.join(sd, "steamapps", "libraryfolders.vdf"),
                    os.path.join(sd, "config", "libraryfolders.vdf")):
            if os.path.isfile(vdf):
                try:
                    txt = open(vdf, "r", encoding="utf-8", errors="replace").read()
                    for m in re.finditer(r'"path"\s+"([^"\r\n]+)"', txt):
                        lib = m.group(1).replace("\\\\", "\\")
                        roots.append(os.path.join(lib, "steamapps"))
                except OSError:
                    pass
    return roots


def candidate_game_dirs():
    home = os.path.expanduser("~")
    cands = []
    if os.name == "nt":
        for r in _steam_roots_windows():
            cands.append(os.path.join(r, "common", "Foxhole"))
    else:
        for base in (os.path.join(home, ".steam/steam/steamapps"),
                     os.path.join(home, ".local/share/Steam/steamapps"),
                     os.path.join(home, ".var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps")):
            cands.append(os.path.join(base, "common", "Foxhole"))
    out = []
    for c in cands:
        if c and c not in out:
            out.append(c)
    return out


def normalize_game_dir(path):
    """Accept the game folder, the Paks folder, the .exe or a .pak; return game root."""
    p = os.path.abspath(os.path.expanduser(path.strip().strip(chr(34))))
    if os.path.isfile(p):
        if p.lower().endswith(".pak"):
            d = p
            for _ in range(3):                  # .../War/Content/Paks/x.pak
                d = os.path.dirname(d)
            p = d
        else:
            p = os.path.dirname(p)              # .../Win64/War-Win64-Shipping.exe
    for _ in range(7):
        if os.path.isdir(os.path.join(p, "War", "Content", "Paks")):
            return p
        parent = os.path.dirname(p)
        if parent == p:
            break
        p = parent
    return None


def looks_like_game_paks(path):
    """True if `path` is inside a .../War/Content/Paks folder."""
    d = os.path.abspath(path)
    for _ in range(8):
        if (os.path.normcase(os.path.basename(d)) == os.path.normcase("Paks")
                and os.path.normcase(os.path.basename(os.path.dirname(d)))
                == os.path.normcase("Content")
                and os.path.normcase(os.path.basename(os.path.dirname(os.path.dirname(d))))
                == os.path.normcase("War")):
            return True
        parent = os.path.dirname(d)
        if parent == d:
            break
        d = parent
    return False


def find_game_pak(explicit_game=None, explicit_pak=None):
    if explicit_pak:
        ap = os.path.abspath(os.path.expanduser(explicit_pak.strip().strip(chr(34))))
        if os.path.isdir(ap):
            explicit_game, explicit_pak = normalize_game_dir(ap) or ap, None
        elif os.path.isfile(ap):
            return ap
    if explicit_game:
        dirs = [normalize_game_dir(explicit_game) or explicit_game]
    else:
        # if the zip was extracted inside War\Content\Paks (or the game folder), that
        # location wins: it is where the user put it. The script's own folder goes
        # first, to match what Install.ps1 does
        dirs = []
        for base in (os.path.dirname(os.path.abspath(__file__)), os.getcwd()):
            g = normalize_game_dir(base)
            if g and g not in dirs:
                dirs.append(g)
        dirs += [d for d in candidate_game_dirs() if d not in dirs]
    for g in dirs:
        if not g:
            continue
        paks_dir = os.path.join(g, "War", "Content", "Paks")
        pak = os.path.join(paks_dir, "War-WindowsNoEditor.pak")
        if os.path.isfile(pak):
            return pak
        # the shipped pak got renamed at some point in the past; fall back to the
        # biggest .pak in the folder, which is always the base game pak
        if os.path.isdir(paks_dir):
            candidates = [os.path.join(paks_dir, f) for f in os.listdir(paks_dir)
                          if f.lower().endswith(".pak")
                          and not f.lower().endswith("_p.pak")]   # mod paks
            if candidates:
                candidates.sort(key=lambda f: os.path.getsize(f), reverse=True)
                return candidates[0]
    return None


# ----------------------------------------------------------------------------
# patch logic
# ----------------------------------------------------------------------------

RANK_KEY_RE = re.compile(r"^RankName(Abr|Full)([CW])(\d{2})$")
# a value that already carries the mod's own decoration, e.g. "Lt | 1,800+"
# (the older "[Lt | 1,800+]" form is stripped too, so an already-patched source
# is cleaned the same way)
DECORATED_RE = re.compile(r"^\[?(.*) \| [0-9,]+\+\]?$")


def build_replacements(locres, style="both"):
    """Return list of (entry, old_value, new_value, meta) for rank keys."""
    table = {}
    for fac, rows in RANKS.items():
        for num, abr, full, total in rows:
            table[(fac, num)] = {"abr": abr, "full": full, "total": total}

    changes = []
    seen = set()
    for ns, e in locres.iter_entries():
        m = RANK_KEY_RE.match(e.key)
        if not m:
            continue
        kind, fac, num = m.group(1), m.group(2), int(m.group(3))
        info = table.get((fac, num))
        if info is None:
            continue
        if kind == "Abr" and style not in ("abr", "both"):
            continue
        if kind == "Full" and style not in ("full", "both"):
            continue
        # strip our own decoration first, so patching an already-patched source
        # (or a game pak that already has the mod mounted) does not double it
        name = e.value
        decorated = DECORATED_RE.match(name)
        if decorated:
            name = decorated.group(1)
        if not name:
            continue
        new = "%s | %s+" % (name, format(info["total"], ","))
        changes.append((e, e.value, new, (kind, fac, num, info)))
        seen.add((fac, num, kind))
    return changes, table, seen


def verify(locres, changes):
    """Checks worth failing the build over."""
    problems = []
    patched = {id(e): (old, new) for e, old, new, _ in changes}

    # 1. only the intended entries differ, and every key/value pair is present
    roundtrip = Locres.load(locres.dump())
    a = [(ns.name, e.key, patched.get(id(e), (e.value, e.value))[1])
         for ns, e in locres.iter_entries()]
    b = [(ns.name, e.key, e.value) for ns, e in roundtrip.iter_entries()]
    if a != b:
        problems.append("round-trip mismatch: serialized .locres does not read "
                        "back with the expected values")
    if len(a) != len(b):
        problems.append("round-trip changed entry count")

    # 2. every new value has the expected format and the threshold from the table
    dec = re.compile(r"^(.*) \| ([0-9,]+)\+$")
    for _e, _old, new, (_kind, _fac, _num, info) in changes:
        m = dec.match(new)
        if not m:
            problems.append("malformed value: %r" % new)
        elif m.group(2).replace(",", "") != str(info["total"]):
            problems.append("threshold does not match the table: %r" % new)

    return problems


def find_locres_entry(mount, entries):
    """Pick the English CodeStrings .locres out of a pak index, or None."""
    want = LOCRES_ENTRY.lower()
    for e in entries:
        full = (mount.rstrip("/") + "/" + e["name"]).replace("//", "/")
        if e["name"].lower() == want or full.lower().endswith(want):
            return e
    for e in entries:
        low = e["name"].lower()
        if low.endswith(".locres") and "codestrings" in low and "/en/" in low:
            return e
    return None


def cmd_list(args):
    print("Foxhole rank thresholds (cumulative commends to reach the rank)\n")
    for fac in ("W", "C"):
        print("%s faction" % FACTION_NAME[fac])
        for num, abr, full, total in RANKS[fac]:
            print("  %2d. %s | %s+  %s" % (num, abr, format(total, ","), full))
        print()
    return 0


def cmd_uninstall(args):
    pak = find_game_pak(args.game_dir, args.pak)
    if not pak:
        print("ERROR: Foxhole install not found. Pass --game-dir or --pak.")
        return 2
    target = os.path.join(os.path.dirname(pak), MOD_PAK_NAME)
    if os.path.isfile(target):
        try:
            os.remove(target)
        except OSError as exc:
            print("ERROR: could not delete %s (%s)" % (target, exc))
            print("       Close Foxhole and try again; if it still fails, delete it by hand.")
            return 3
        print("Removed %s" % target)
    else:
        print("Nothing to remove (%s not present)." % target)
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(
        description="Build the Foxhole 'rank + commends' localization mod.")
    ap.add_argument("--game-dir", help="Foxhole folder (the one containing War/)")
    ap.add_argument("--pak", help="path to War-WindowsNoEditor.pak (or any pak "
                                 "containing the locres)")
    ap.add_argument("--out", help="output .pak path")
    ap.add_argument("--locres", help="patch a .locres directly instead of a pak")
    ap.add_argument("--style", choices=("both", "abr", "full"), default="both",
                    help="which rank strings to rewrite (default: both)")
    ap.add_argument("--dry-run", action="store_true", help="report only")
    ap.add_argument("--no-install", action="store_true",
                    help="write the .pak next to this script instead of into the game")
    ap.add_argument("--extract", help="dump the vanilla .locres to this path and exit")
    ap.add_argument("--list", action="store_true", help="print the rank table and exit")
    ap.add_argument("--allow-in-paks", action="store_true",
                    help="allow writing a standalone .pak inside War/Content/Paks "
                         "(Unreal loads it as an installed mod)")
    ap.add_argument("--uninstall", action="store_true", help="delete the mod pak")
    args = ap.parse_args(argv)

    if args.list:
        return cmd_list(args)
    if args.uninstall:
        return cmd_uninstall(args)

    print("Foxhole Rank Commends %s" % MOD_VERSION)

    # ---- locate the text asset ------------------------------------------------
    locres_bytes = None
    install_paks_dir = None
    source_desc = None

    if args.locres:
        locres_bytes = open(args.locres, "rb").read()
        source_desc = args.locres
        # --locres patches a standalone file: there is no game to install into, so
        # the .pak goes next to the script and is not reported as installed
        install_paks_dir = None
    else:
        pak = find_game_pak(args.game_dir, args.pak)
        if not pak:
            print("Could not find Foxhole automatically.")
            print("Searched every drive and every Steam library.")
            if sys.stdin is not None and sys.stdin.isatty():
                try:
                    answer = input("Paste the path to your Foxhole folder and press Enter "
                                   "(empty = quit): ").strip()
                except (EOFError, KeyboardInterrupt):
                    answer = ""
                if answer:
                    g = normalize_game_dir(answer)
                    if g:
                        args.game_dir = g
                        pak = find_game_pak(g, None)
                    if not pak:
                        print("That path will not work: it must contain the "
                              "'War' folder with Content/Paks.")
            if not pak:
                print("\nPass the path manually:\n"
                      "  python foxhole_rank_commends.py --game-dir \"D:\\SteamLibrary\\steamapps\\common\\Foxhole\"\n"
                      "  python foxhole_rank_commends.py --pak \"D:\\...\\Foxhole\\War\\Content\\Paks\\War-WindowsNoEditor.pak\"")
                return 2
        paks_dir = os.path.dirname(pak)
        # the locres can live in the base pak or, after a future reshuffle, in a
        # sibling pak: try the given one first, then every other pak in the folder
        candidates = [pak]
        try:
            others = [os.path.join(paks_dir, f) for f in os.listdir(paks_dir)
                      if f.lower().endswith(".pak")
                      and not f.lower().endswith("_p.pak")   # mod paks
                      and os.path.join(paks_dir, f) != pak]
            others.sort(key=os.path.getsize, reverse=True)
            candidates += others
        except OSError:
            pass

        skipped = []
        for cand in candidates:
            try:
                # mmap, not read(): the Foxhole pak is ~26 GB and does not fit
                # in a bytes object (and would blow up RAM on 32-bit builds)
                fh = open(cand, "rb")
                try:
                    data = mmap.mmap(fh.fileno(), 0, access=mmap.ACCESS_READ)
                except (ValueError, OSError):
                    fh.close()
                    raise
                try:
                    footer = pak_read_footer(data)
                    if footer.get("encrypted"):
                        skipped.append((cand, "encrypted index"))
                        continue
                    mount, entries = pak_read_index(data, footer)
                    match = find_locres_entry(mount, entries)
                    if match is None:
                        continue
                    locres_bytes = pak_extract(data, footer, match)
                finally:
                    data.close()
                    fh.close()
            except Exception as exc:
                # do not swallow this: if the base pak could not be read, say so
                skipped.append((cand, str(exc) or exc.__class__.__name__))
                continue
            install_paks_dir = paks_dir
            source_desc = "%s :: %s" % (os.path.basename(cand), match["name"])
            print("Game pak: %s" % cand)
            print("Extracted: %s (%d bytes, pak v%d)"
                  % (match["name"], len(locres_bytes), footer["version"]))
            break
        if locres_bytes is None:
            if skipped and len(skipped) >= len(candidates):
                # not "missing" but "none could be read"; the reasons are listed below
                print("ERROR: could not read any pak in\n       %s" % paks_dir)
            else:
                print("ERROR: Foxhole-CodeStrings.locres not found in any pak under\n"
                      "       %s" % paks_dir)
            for cand, why in skipped:
                print("  - %s: %s" % (os.path.basename(cand), why))
            return 2

    if args.extract:
        open(args.extract, "wb").write(locres_bytes)
        print("Wrote %s" % args.extract)
        return 0

    # ---- patch ----------------------------------------------------------------
    try:
        locres = Locres.load(locres_bytes)
    except Exception as exc:
        print("ERROR: could not parse the .locres (%s)." % exc)
        print("       The file layout may have changed; send this output along "
              "with --extract of the current client.")
        return 2
    total_entries = sum(len(n.entries) for n in locres.namespaces)
    print("Locres: version %d, %d namespaces, %d entries"
          % (locres.version, len(locres.namespaces), total_entries))

    changes, table, seen = build_replacements(locres, args.style)
    if not changes:
        print("ERROR: no rank strings matched (RankNameAbr/Full + C/W + number).\n"
              "       The game may have renamed them; run with --extract and inspect.")
        return 2

    # sanity: the client's own rank names must match the researched table
    mismatches = []
    for e, old, new, (kind, fac, num, info) in changes:
        expected = info["abr"] if kind == "Abr" else info["full"]
        if old.strip() != expected:
            mismatches.append((fac, num, kind, expected, old))

    print("\n%-6s %-4s %-28s -> %s" % ("faction", "#", "string", "replacement"))
    for e, old, new, (kind, fac, num, info) in sorted(
            changes, key=lambda c: (c[3][1], c[3][2], c[3][0])):
        print("%-6s %-4d %-28s -> %s" % (FACTION_NAME[fac], num, "%s %r" % (kind, old), new))

    wanted_kinds = {"abr": ("Abr",), "full": ("Full",),
                    "both": ("Abr", "Full")}[args.style]
    complete = all((fac, num, k) in seen for fac in ("C", "W")
                   for num in range(1, 22) for k in wanted_kinds)
    if mismatches:
        print("\nWARNING: %d rank name(s) in your client differ from the reference "
              "table:" % len(mismatches))
        for fac, num, kind, expected, found in mismatches:
            print("  %s #%02d %s: expected %r, client has %r"
                  % (FACTION_NAME[fac], num, kind, expected, found))
        print("  Thresholds are kept by rank number, so the numbers still hold; "
              "the names above were left as your client spells them.")
    if not complete:
        print("\nWARNING: not every rank string was found (style=%s). "
              "Some ranks may not show a number." % args.style)

    for e, old, new, _ in changes:
        e.value = new

    problems = verify(locres, changes)
    if problems:
        print("\nBUILD FAILED:")
        for p in problems:
            print("  - %s" % p)
        return 3
    print("\nRound-trip check: %d entries, only the %d rank strings changed."
          % (total_entries, len(changes)))

    if args.dry_run:
        print("\n--dry-run: nothing written.")
        return 0

    # ---- pack ----------------------------------------------------------------
    out_bytes = locres.dump()
    pak_bytes = pak_write([(LOCRES_ENTRY, out_bytes)])

    # verify our own pak: read it back, compare payload
    f = pak_read_footer(pak_bytes)
    mount2, ents2 = pak_read_index(pak_bytes, f)
    if len(ents2) != 1 or pak_extract(pak_bytes, f, ents2[0]) != out_bytes:
        print("BUILD FAILED: generated pak does not read back correctly")
        return 3

    if args.out:
        out_path = args.out
    elif args.no_install or not install_paks_dir:
        out_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), MOD_PAK_NAME)
    else:
        out_path = os.path.join(install_paks_dir, MOD_PAK_NAME)

    # If this is not meant for the game but still lands inside .../War/Content/Paks, Unreal
    # loads it as an installed mod, --uninstall does not remove it, and after a game patch it
    # overrides the strings with the stale version. Easy to hit if the zip was extracted there.
    if (args.out or args.no_install or not install_paks_dir):
        dst_dir = os.path.dirname(os.path.abspath(out_path))
        if looks_like_game_paks(dst_dir) and not args.allow_in_paks:
            print("ERROR: that path is inside War\\Content\\Paks, so Unreal will load the\n"
                  "       pak as an installed mod, exactly as if you had run the install.\n"
                  "       After a game patch, that stale pak overrides the game strings\n"
                  "       until you rebuild it.\n"
                  "       Write it outside the game folder, or pass --allow-in-paks if\n"
                  "       this is intentional.")
            return 2

    out_dir = os.path.dirname(os.path.abspath(out_path)) or "."
    os.makedirs(out_dir, exist_ok=True)
    # write to .tmp, then rename: if interrupted halfway, the good .pak survives
    tmp_path = out_path + ".tmp"
    try:
        with open(tmp_path, "wb") as fh:
            fh.write(pak_bytes)
            fh.flush()
            os.fsync(fh.fileno())
        os.replace(tmp_path, out_path)
    except OSError as exc:
        try:
            if os.path.exists(tmp_path):
                os.remove(tmp_path)
        except OSError:
            pass
        print("ERROR: could not write %s (%s)" % (out_path, exc))
        print("       Close Foxhole and try again; if it still fails, run as "
              "administrator.")
        return 3

    print("\nBuilt: %s (%d bytes, %d entries, mount %r)"
          % (out_path, len(pak_bytes), len(ents2), mount2))
    print("Source: %s" % source_desc)
    if not args.no_install and install_paks_dir and \
            os.path.dirname(os.path.abspath(out_path)) == os.path.abspath(install_paks_dir):
        print("\nInstalled. Start Foxhole; nametags now read like PlayerName (Lt | 1,800+).\n"
              "Uninstall: python %s --uninstall   (or delete the .pak)"
              % os.path.basename(__file__))
    return 0


if __name__ == "__main__":
    sys.exit(main())
