#Requires -Version 5.1
<#
    Foxhole Rank Commends - mod builder (PowerShell, no Python)

    Rewrites the client's rank strings so that each rank is shown next to the
    minimum cumulative number of commends it requires, for example:

        PlayerName (Lt | 1,800+)

    (the client already prints the rank inside parentheses; the rewritten string is
    'Lt | 1,800+', not bracketed)

    How it works
    ------------
    The whole mod is a single asset: War/Content/Localization/Foxhole-CodeStrings/en/
    Foxhole-CodeStrings.locres, which lives inside the game pak. This script:

      1. finds your Foxhole install (Windows registry, libraryfolders.vdf
         of every Steam library, and every drive on the system),
      2. extracts the .locres from the game pak, so it uses exactly the strings of
         YOUR version (nothing hardcoded or stale),
      3. rewrites only the 84 rank strings (Abr/Full x Warden/Colonial x 21),
      4. packs War-WindowsNoEditor_RankCommends_P.pak and places it in
         War\Content\Paks\.

    Does not touch gameplay, blueprints or textures. Deleting the .pak uninstalls it.
#>
[CmdletBinding()]
param(
    [string]$GameDir = '',
    [string]$PakPath = '',
    [switch]$Uninstall,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

# errors with a clean message instead of a .NET stack trace
trap {
    Write-Host ''
    Write-Host ('ERROR: ' + $_.Exception.Message) -ForegroundColor Red
    exit 2
}
$ModVersion  = '1.5.0'
$ModFileName = 'War-WindowsNoEditor_RankCommends_P.pak'
$Thresholds  = @(1, 4, 8, 20, 50, 100, 150, 200, 500, 800, 1200, 1800, 2700, 4000,
                 6000, 9000, 13500, 20000, 30000, 40000, 50000)
$LocresMagic = [byte[]](0x0E, 0x14, 0x74, 0x75, 0x67, 0x4A, 0x03, 0xFC, 0x4A, 0x15, 0x90, 0x9D, 0xC3, 0x37, 0x7F, 0x1B)
$PakMagic    = 0x5A6F12E1
$Inv         = [System.Globalization.CultureInfo]::InvariantCulture
# Windows PowerShell 5.1 does not load the compression assembly by default
try { Add-Type -AssemblyName System.IO.Compression -ErrorAction Stop } catch { }
$Utf8        = [System.Text.Encoding]::UTF8
$Unicode     = [System.Text.Encoding]::Unicode

# ------------------------------------------------------------- fstrings ----
function Read-FString {
    param([byte[]]$Data, [ref]$Pos)
    $n = [System.BitConverter]::ToInt32($Data, $Pos.Value)
    $Pos.Value += 4
    if ($n -eq 0) { return '' }
    if ($n -gt 0) {
        $s = $Utf8.GetString($Data, $Pos.Value, $n - 1)
        $Pos.Value += $n
        return $s
    }
    $len = (-$n) * 2
    $s = $Unicode.GetString($Data, $Pos.Value, $len - 2)
    $Pos.Value += $len
    return $s
}

function Read-FStringEx {
    # same as Read-FString but also reports whether the string was UTF-16,
    # so it can be rewritten with the same encoding without changing extra bytes
    param([byte[]]$Data, [ref]$Pos)
    $n = [System.BitConverter]::ToInt32($Data, $Pos.Value)
    $Pos.Value += 4
    if ($n -eq 0) { return [pscustomobject]@{ Text = ''; Utf16 = $false } }
    if ($n -gt 0) {
        $s = $Utf8.GetString($Data, $Pos.Value, $n - 1)
        $Pos.Value += $n
        return [pscustomobject]@{ Text = $s; Utf16 = $false }
    }
    $len = (-$n) * 2
    $s = $Unicode.GetString($Data, $Pos.Value, $len - 2)
    $Pos.Value += $len
    return [pscustomobject]@{ Text = $s; Utf16 = $true }
}

function Write-FStringEnc {
    param($Writer, [string]$Text, [bool]$Utf16)
    if ($Text.Length -eq 0) { $Writer.Write([int]0); return }
    if ($Utf16) {
        $bytes = $Unicode.GetBytes($Text)
        $Writer.Write([int](-($Text.Length + 1)))
        $Writer.Write($bytes)
        $Writer.Write([byte]0)
        $Writer.Write([byte]0)
        return
    }
    $bytes = $Utf8.GetBytes($Text)
    $Writer.Write([int]($bytes.Length + 1))
    $Writer.Write($bytes)
    $Writer.Write([byte]0)
}

function Write-FString {
    param($Writer, [string]$Text)
    $bytes = $Utf8.GetBytes($Text)
    if ($bytes.Length -eq 0) { $Writer.Write([int]0); return }
    $Writer.Write([int]($bytes.Length + 1))
    $Writer.Write($bytes)
    $Writer.Write([byte]0)
}

# ---------------------------------------------------------------- locres ---
# Returns @{ Version; Namespaces = @( @{ Name; Entries = @( @{ Key; Hash; Value } ) } ) }
function Read-Locres {
    param([byte[]]$Data)

    $pos = 0
    $version = 0
    $isMagic = ($Data.Length -ge 17)
    if ($isMagic) {
        for ($i = 0; $i -lt 16; $i++) {
            if ($Data[$i] -ne $LocresMagic[$i]) { $isMagic = $false; break }
        }
    }
    if ($isMagic) { $version = [int]$Data[16]; $pos = 17 }


    $strings = @()
    if ($version -ge 1) {
        $stOff = [System.BitConverter]::ToInt64($Data, $pos)
        $pos += 8
        $save = $pos
        $pos = [int]$stOff
        $count = [System.BitConverter]::ToInt32($Data, $pos)
        $pos += 4
        $list = New-Object System.Collections.Generic.List[object]
        for ($i = 0; $i -lt $count; $i++) {
            $ref = $pos
            $list.Add((Read-FStringEx -Data $Data -Pos ([ref]$ref)))
            $pos = $ref
            if ($version -ge 2) { $pos += 4 }   # refcount
        }
        $strings = $list.ToArray()
        $pos = $save
    }

    if ($version -ge 2) { $pos += 4 }            # total entry count
    $nsCount = [System.BitConverter]::ToInt32($Data, $pos)
    $pos += 4

    $namespaces = New-Object System.Collections.Generic.List[object]
    for ($n = 0; $n -lt $nsCount; $n++) {
        $nsHash = [uint32]0
        if ($version -ge 2) { $nsHash = [System.BitConverter]::ToUInt32($Data, $pos); $pos += 4 }
        $p = $pos
        $nsName = Read-FString -Data $Data -Pos ([ref]$p)
        $pos = $p
        $keyCount = [System.BitConverter]::ToInt32($Data, $pos)
        $pos += 4

        $entries = New-Object System.Collections.Generic.List[object]
        for ($k = 0; $k -lt $keyCount; $k++) {
            $keyHash = [uint32]0
            if ($version -ge 2) { $keyHash = [System.BitConverter]::ToUInt32($Data, $pos); $pos += 4 }
            $p = $pos
            $key = Read-FString -Data $Data -Pos ([ref]$p)
            $pos = $p
            $srcHash = [System.BitConverter]::ToUInt32($Data, $pos)
            $pos += 4
            if ($version -ge 1) {
                $idx = [System.BitConverter]::ToInt32($Data, $pos)
                $pos += 4
                $value = $strings[$idx].Text
                $valueUtf16 = $strings[$idx].Utf16
            }
            else {
                $p = $pos
                $raw = Read-FStringEx -Data $Data -Pos ([ref]$p)
                $pos = $p
                $value = $raw.Text
                $valueUtf16 = $raw.Utf16
            }
            $entries.Add([pscustomobject]@{ Key = $key; KeyHash = $keyHash; Hash = $srcHash; Value = $value; Utf16 = $valueUtf16 })
        }
        $namespaces.Add([pscustomobject]@{ Name = $nsName; NameHash = $nsHash; Entries = $entries })
    }

    return [pscustomobject]@{ Version = $version; Namespaces = $namespaces }
}

function ConvertTo-Locres {
    param($Locres)

    $version = $Locres.Version
    $ms = New-Object System.IO.MemoryStream
    $w  = New-Object System.IO.BinaryWriter($ms)

    $w.Write($LocresMagic)
    $w.Write([byte]$version)
    $w.Write([long]0)                              # stringTableOffset (patched at the end)
    if ($version -ge 2) { $w.Write([int]0) }       # total entry count (likewise)
    $w.Write([int]$Locres.Namespaces.Count)

    $table = New-Object System.Collections.Generic.List[object]
    # careful: PowerShell @{} is case-insensitive, and here "Accept" and "ACCEPT"
    # are different strings. Ordinal dictionary so they do not overwrite each other.
    $indexOf = New-Object 'System.Collections.Generic.Dictionary[string,int]' ([System.StringComparer]::Ordinal)
    $nEntries = 0

    foreach ($ns in $Locres.Namespaces) {
        if ($version -ge 2) { $w.Write([uint32]$ns.NameHash) }
        Write-FString -Writer $w -Text $ns.Name
        $w.Write([int]$ns.Entries.Count)
        foreach ($e in $ns.Entries) {
            if ($version -ge 2) { $w.Write([uint32]$e.KeyHash) }
            Write-FString -Writer $w -Text $e.Key
            $w.Write([uint32]$e.Hash)
            if ($version -ge 1) {
                if ($indexOf.ContainsKey($e.Value)) {
                    $idx = [int]$indexOf[$e.Value]
                    $table[$idx].Ref = [int]$table[$idx].Ref + 1
                }
                else {
                    $idx = [int]$table.Count
                    $indexOf[$e.Value] = $idx
                    $table.Add([pscustomobject]@{ Text = $e.Value; Ref = 1; Utf16 = $e.Utf16 })
                }
                $w.Write([int]$idx)
            }
            else {
                Write-FString -Writer $w -Text $e.Value
            }
            $nEntries++
        }
    }

    $stOff = [long]$ms.Position
    $w.Write([int]$table.Count)
    foreach ($t in $table) {
        Write-FStringEnc -Writer $w -Text $t.Text -Utf16 $t.Utf16
        if ($version -ge 2) { $w.Write([int]$t.Ref) }
    }
    $w.Flush()

    $out = $ms.ToArray()
    [Array]::Copy([System.BitConverter]::GetBytes($stOff), 0, $out, 17, 8)
    if ($version -ge 2) {
        [Array]::Copy([System.BitConverter]::GetBytes([int]$nEntries), 0, $out, 25, 4)
    }
    $w.Dispose()
    $ms.Dispose()
    return , $out
}

# ------------------------------------------------------------------- pak ---
function Read-BytesAt {
    # Reads exactly Count bytes at Offset. Uses a FileStream instead of
    # [System.IO.File]::ReadAllBytes because .NET Framework cannot hold a
    # byte[] larger than 2 GB and the Foxhole pak exceeds that size.
    param($Stream, [int64]$Offset, [int]$Count)
    if ($Count -le 0) { return , (New-Object 'byte[]' 0) }
    $Stream.Position = $Offset
    $buf = New-Object 'byte[]' $Count
    $read = 0
    while ($read -lt $Count) {
        $n = $Stream.Read($buf, $read, $Count - $read)
        if ($n -le 0) { throw "The pak is truncated: expected $Count bytes at offset $Offset." }
        $read += $n
    }
    return , $buf
}

function Open-PakFile {
    param([string]$Path)
    # FileShare ReadWrite so Steam is not blocked from accessing the file
    return (New-Object System.IO.FileStream($Path,
        [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite))
}

function Get-PakEntryHeaderLength {
    param($Footer)
    $len = 8 + 8 + 8 + 4
    if ($Footer.Version -le 1) { $len += 8 }
    $len += 20
    if ($Footer.Version -ge 3) { $len += 1 + 4 }
    return $len
}

function Read-PakFooter {
    # No per-version size table: scan backwards for the magic in the
    # last 512 bytes. Supports v1..v7; from v8 on the footer layout changes
    # (compression methods block) and is not implemented, so it is
    # rejected with a clear message instead of reading the wrong offsets.
    param($Stream, [int64]$Length)
    $window = 512
    if ($Length -lt 64) { throw 'The pak is too small to be an Unreal pak.' }
    if ($Length -lt $window) { $window = [int]$Length }
    $start = $Length - $window
    $buf = Read-BytesAt -Stream $Stream -Offset $start -Count $window

    $found = $null
    for ($i = 0; $i -le ($buf.Length - 32); $i++) {
        if ([System.BitConverter]::ToUInt32($buf, $i) -ne $PakMagic) { continue }
        $v = [System.BitConverter]::ToInt32($buf, $i + 4)
        if ($v -lt 1 -or $v -gt 11) { continue }
        $idxOff  = [System.BitConverter]::ToInt64($buf, $i + 8)
        $idxSize = [System.BitConverter]::ToInt64($buf, $i + 16)
        if ($idxOff -lt 0 -or $idxSize -le 0) { continue }
        if (($idxOff + $idxSize) -gt $Length) { continue }
        # keep the last valid match (the one closest to the end)
        $found = [pscustomobject]@{ Version = $v; IndexOffset = $idxOff; IndexSize = $idxSize }
    }
    if (-not $found) {
        throw 'Not an Unreal Engine .pak (footer magic not found in the last 512 bytes).'
    }
    if ($found.Version -gt 8) {
        throw "The pak is v$($found.Version): this installer supports v1-v8. If the game changed the format again, the mod needs an update."
    }
    return $found
}

function Read-PakIndex {
    param($Stream, $Footer)
    $Data = Read-BytesAt -Stream $Stream -Offset $Footer.IndexOffset -Count ([int]$Footer.IndexSize)
    $pos = 0
    $tmp = $pos
    $mount = Read-FString -Data $Data -Pos ([ref]$tmp)
    $pos = $tmp
    $count = [System.BitConverter]::ToInt32($Data, $pos)
    $pos += 4

    $entries = New-Object System.Collections.Generic.List[object]
    for ($i = 0; $i -lt $count; $i++) {
        $tmp = $pos
        $name = Read-FString -Data $Data -Pos ([ref]$tmp)
        $pos = $tmp
        $offset = [System.BitConverter]::ToInt64($Data, $pos); $pos += 8
        $size   = [System.BitConverter]::ToInt64($Data, $pos); $pos += 8
        $usize  = [System.BitConverter]::ToInt64($Data, $pos); $pos += 8
        $cmeth  = [System.BitConverter]::ToInt32($Data, $pos); $pos += 4
        if ($Footer.Version -le 1) { $pos += 8 }
        $pos += 20                                        # sha1
        $flags = 0
        if ($Footer.Version -ge 3) {
            if ($cmeth -ne 0) {
                $blocks = [System.BitConverter]::ToInt32($Data, $pos)
                $pos += 4 + (16 * $blocks)
            }
            $flags = [int]$Data[$pos]                     # bit 0 = encrypted
            $pos += 1 + 4                                 # flags + block size
        }
        $entries.Add([pscustomobject]@{
            Name = $name; Offset = $offset; Size = $size; Usize = $usize; CMeth = $cmeth; Flags = $flags
        })
    }
    return [pscustomobject]@{ Mount = $mount; Entries = $entries }
}

function Expand-DeflateBlock {
    param([byte[]]$Data, [int]$Start, [int]$End)
    # zlib block: 2-byte header + raw deflate + 4-byte adler32
    $ms = New-Object System.IO.MemoryStream
    $ms.Write($Data, $Start + 2, $End - $Start - 6)
    $ms.Position = 0
    $ds = New-Object System.IO.Compression.DeflateStream($ms, [System.IO.Compression.CompressionMode]::Decompress)
    $out = New-Object System.IO.MemoryStream
    $ds.CopyTo($out)
    $ds.Dispose(); $ms.Dispose()
    $bytes = $out.ToArray()
    $out.Dispose()
    return , $bytes
}

function Get-PakEntryBytes {
    param($Stream, $Footer, $Entry)

    if ($Entry.PSObject.Properties['Flags'] -and ($Entry.Flags -band 1)) {
        throw "Entry '$($Entry.Name)' is encrypted: cannot read it."
    }
    if ($Entry.CMeth -ne 0 -and $Entry.CMeth -ne 1) {
        throw "Unsupported compression (method $($Entry.CMeth)) in '$($Entry.Name)'."
    }

    $hdrLen = Get-PakEntryHeaderLength -Footer $Footer

    if ($Entry.CMeth -eq 1) {
        # block-based zlib: the block list is in the entry header
        $base = 8 + 8 + 8 + 4
        if ($Footer.Version -le 1) { $base += 8 }
        $base += 20                                        # no flags or block size
        $hdr = Read-BytesAt -Stream $Stream -Offset $Entry.Offset -Count ($base + 4)
        $count = [System.BitConverter]::ToInt32($hdr, $base)
        if ($count -le 0) { throw "Entry '$($Entry.Name)' has no compression blocks." }
        $blkBuf = Read-BytesAt -Stream $Stream -Offset ($Entry.Offset + $base + 4) -Count (16 * $count)
        $out = New-Object System.Collections.Generic.List[byte]
        $q = 0
        for ($i = 0; $i -lt $count; $i++) {
            $bs = [System.BitConverter]::ToInt64($blkBuf, $q); $q += 8
            $be = [System.BitConverter]::ToInt64($blkBuf, $q); $q += 8
            # since v5, block offsets are relative to the start of the entry
            if ($Footer.Version -ge 5) { $bs += $Entry.Offset; $be += $Entry.Offset }
            $len = [int]($be - $bs)
            $chunk = Read-BytesAt -Stream $Stream -Offset $bs -Count $len
            $plain = Expand-DeflateBlock -Data $chunk -Start 0 -End $len
            $out.AddRange([byte[]]$plain)
        }
        return , $out.ToArray()
    }

    return , (Read-BytesAt -Stream $Stream -Offset ($Entry.Offset + $hdrLen) -Count ([int]$Entry.Size))
}

function New-Pak {
    param([string]$EntryName, [byte[]]$Payload, [string]$Mount = '../../../', [int]$Version = 3)

    $body  = New-Object System.IO.MemoryStream
    $bw    = New-Object System.IO.BinaryWriter($body)
    $idx   = New-Object System.IO.MemoryStream
    $iw    = New-Object System.IO.BinaryWriter($idx)

    $offset = [long]0
    $sha1 = [System.Security.Cryptography.SHA1]::Create()
    $digest = $sha1.ComputeHash($Payload)
    $sha1.Dispose()

    $bw.Write([long]$offset)
    $bw.Write([long]$Payload.Length)
    $bw.Write([long]$Payload.Length)
    $bw.Write([int]0)
    $bw.Write($digest)
    if ($Version -ge 3) { $bw.Write([byte]0); $bw.Write([uint32]0) }
    $bw.Write($Payload)

    Write-FString -Writer $iw -Text $Mount
    $iw.Write([int]1)
    Write-FString -Writer $iw -Text $EntryName
    $iw.Write([long]$offset)
    $iw.Write([long]$Payload.Length)
    $iw.Write([long]$Payload.Length)
    $iw.Write([int]0)
    $iw.Write($digest)
    if ($Version -ge 3) { $iw.Write([byte]0); $iw.Write([uint32]0) }

    $bw.Flush(); $iw.Flush()
    $bodyBytes = $body.ToArray()
    $idxBytes  = $idx.ToArray()

    $indexOffset = [long]$bodyBytes.Length
    $indexHash = [System.Security.Cryptography.SHA1]::Create()
    $idxDigest = $indexHash.ComputeHash($idxBytes)
    $indexHash.Dispose()

    $out = New-Object System.IO.MemoryStream
    $ow  = New-Object System.IO.BinaryWriter($out)
    $ow.Write($bodyBytes)
    $ow.Write($idxBytes)
    if ($Version -ge 7) {
        # v7+ footer starts with the 16-byte encryption key GUID and the
        # encrypted-index flag, then the magic.
        $ow.Write((New-Object byte[] 16))
        $ow.Write([byte]0)
    }
    $ow.Write([uint32]$PakMagic)
    $ow.Write([int]$Version)
    $ow.Write([long]$indexOffset)
    $ow.Write([long]$idxBytes.Length)
    $ow.Write($idxDigest)
    if ($Version -ge 8) {
        # v8+ appends five 32-byte compression method name slots (all zero:
        # the mod pak stores its single entry uncompressed)
        $ow.Write((New-Object byte[] 160))
    }
    $ow.Flush()

    $result = $out.ToArray()
    $bw.Dispose(); $body.Dispose(); $iw.Dispose(); $idx.Dispose(); $ow.Dispose(); $out.Dispose()
    return , $result
}

# ------------------------------------------------------------ discovery ----
function Get-SteamLibraryRoots {
    $steamDirs = New-Object System.Collections.Generic.List[string]

    # HKCU stores "SteamPath"; the HKLM keys store "InstallPath".
    foreach ($key in @('HKCU:\Software\Valve\Steam',
                       'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam',
                       'HKLM:\SOFTWARE\Valve\Steam')) {
        foreach ($name in @('SteamPath', 'InstallPath')) {
            try {
                $v = (Get-ItemProperty -Path $key -Name $name -ErrorAction Stop).$name
                if ($v) { $steamDirs.Add($v); break }
            }
            catch { }
        }
    }
    foreach ($envName in @('ProgramFiles(x86)', 'ProgramFiles')) {
        $base = [Environment]::GetEnvironmentVariable($envName)
        if ($base) { $steamDirs.Add((Join-Path $base 'Steam')) }
    }
    try {
        foreach ($drive in [System.IO.DriveInfo]::GetDrives()) {
            try {
                if (-not $drive.IsReady) { continue }
                $root = $drive.RootDirectory.FullName
                foreach ($name in @('Steam', 'SteamLibrary', 'SteamLibrary2', 'SteamGames',
                                    'Games\Steam', 'Program Files (x86)\Steam')) {
                    $steamDirs.Add((Join-Path $root $name))
                }
            }
            catch { }
        }
    }
    catch { }

    $roots = New-Object System.Collections.Generic.List[string]
    $seen = @{}
    foreach ($sd in $steamDirs) {
        if (-not $sd) { continue }
        if (-not (Test-Path -LiteralPath $sd -PathType Container)) { continue }
        $key = $sd.ToLower()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true

        # [System.IO.Path]::Combine, not Join-Path: Join-Path fails in Windows
        # PowerShell 5.1 if the drive letter does not exist (a Steam library
        # on a disconnected drive), and with ErrorActionPreference=Stop that aborts
        # the whole installer.
        $roots.Add([System.IO.Path]::Combine($sd, 'steamapps'))
        foreach ($vdf in @([System.IO.Path]::Combine($sd, 'steamapps', 'libraryfolders.vdf'),
                           [System.IO.Path]::Combine($sd, 'config', 'libraryfolders.vdf'))) {
            if (Test-Path -LiteralPath $vdf -PathType Leaf) {
                try {
                    $txt = [System.IO.File]::ReadAllText($vdf)
                }
                catch { continue }
                foreach ($m in [regex]::Matches($txt, '"path"\s+"([^"\r\n]+)"')) {
                    # Path::Combine throws ArgumentException if the path contains \0 or control
                    # characters, and the regex picks them up when the VDF is malformed
                    # (an unclosed quote, a zeroed sector). That entry is skipped:
                    # one unreadable library must not abort the whole auto-detection.
                    try {
                        $lib = ($m.Groups[1].Value -replace '[\x00-\x1F]', '').Replace('\\', '\').Trim()
                        if ($lib) { $roots.Add([System.IO.Path]::Combine($lib, 'steamapps')) }
                    }
                    catch { continue }
                }
            }
        }
    }
    return $roots
}

function Get-CandidateGameDirs {
    $list = New-Object System.Collections.Generic.List[string]
    if ($env:OS -eq 'Windows_NT') {
        foreach ($r in (Get-SteamLibraryRoots)) {
            $list.Add([System.IO.Path]::Combine($r, 'common', 'Foxhole'))
        }
    }
    else {
        foreach ($base in @("$HOME/.steam/steam/steamapps",
                            "$HOME/.local/share/Steam/steamapps")) {
            $list.Add((Join-Path $base 'common/Foxhole'))
        }
    }
    return $list
}

function Get-FullPath {
    # converts a relative (or quoted) path to an absolute one; $null if it does not exist
    param([string]$Path)
    $p = $Path.Trim().Trim('"')
    if (-not $p) { return $null }
    if (-not (Test-Path -LiteralPath $p)) { return $null }
    return (Resolve-Path -LiteralPath $p).ProviderPath
}

function Resolve-GameDir {
    param([string]$Path)
    if (-not $Path) { return $null }
    $p = Get-FullPath -Path $Path
    if (-not $p) { return $null }
    if (Test-Path -LiteralPath $p -PathType Leaf) {
        $p = Split-Path -Path $p -Parent
    }
    for ($i = 0; $i -lt 7; $i++) {
        if (Test-Path -LiteralPath (Join-Path $p 'War\Content\Paks') -PathType Container) { return $p }
        if (Test-Path -LiteralPath (Join-Path $p 'War/Content/Paks') -PathType Container) { return $p }
        $parent = Split-Path -Path $p -Parent
        if (-not $parent -or $parent -eq $p) { break }
        $p = $parent
    }
    return $null
}

function Find-PaksDir {
    # Returns the War\Content\Paks folder. Also used for uninstalling,
    # because it does not require the base pak to exist.
    param([string]$ExplicitGame, [string]$ExplicitPak)
    if ($ExplicitPak) {
        $p = Get-FullPath -Path $ExplicitPak
        if (-not $p -or -not (Test-Path -LiteralPath $p -PathType Leaf)) {
            throw "The pak you passed does not exist: $ExplicitPak"
        }
        return (Split-Path -Path $p -Parent)
    }
    $dirs = @()
    if ($ExplicitGame) {
        $g = Resolve-GameDir -Path $ExplicitGame
        if ($g) { $dirs = @($g) }
    }
    else {
        # if the user extracted this inside War\Content\Paks (or inside the game
        # folder), that location wins: auto-detection does not need to get it right
        if ($PSScriptRoot) {
            $own = Resolve-GameDir -Path $PSScriptRoot
            if ($own) { $dirs += $own }
        }
        $dirs += Get-CandidateGameDirs
    }
    # prefer a folder that has the base pak: an orphan 'Paks' is no good
    # for installing (but it is for uninstalling, so keep it as a fallback)
    $fallback = $null
    foreach ($g in $dirs) {
        if (-not $g) { continue }
        # an odd path (disconnected drive, invalid characters) must not abort the
        # search: that candidate is dropped and the next one is tried
        try {
            $pd = [System.IO.Path]::Combine($g, 'War', 'Content', 'Paks')
            if (Test-Path -LiteralPath $pd -PathType Container) {
                if (-not $fallback) { $fallback = $pd }
                if (Test-Path -LiteralPath ([System.IO.Path]::Combine($pd, 'War-WindowsNoEditor.pak')) -PathType Leaf) {
                    return $pd
                }
            }
        }
        catch { continue }
    }
    return $fallback
}

function Get-PakCandidates {
    # The base pak first, then its siblings from largest to smallest:
    # if the localization ever moves to another chunk, it is still found.
    param([string]$PaksDir, [string]$ExplicitPak)

    $list = New-Object System.Collections.Generic.List[string]
    if ($ExplicitPak) {
        $p = Get-FullPath -Path $ExplicitPak
        if (-not $p) { throw "The pak you passed does not exist: $ExplicitPak" }
        $list.Add($p)
    }
    else {
        $main = Join-Path $PaksDir 'War-WindowsNoEditor.pak'
        if (Test-Path -LiteralPath $main -PathType Leaf) { $list.Add($main) }
    }
    $others = New-Object System.Collections.Generic.List[object]
    foreach ($f in (Get-ChildItem -LiteralPath $PaksDir -Filter '*.pak' -ErrorAction SilentlyContinue)) {
        if ($f.Name -like '*_P.pak') { continue }                 # mod paks
        if ($list.Contains($f.FullName)) { continue }
        $others.Add([pscustomobject]@{ Path = $f.FullName; Size = $f.Length })
    }
    $sorted = $others | Sort-Object -Property Size -Descending
    foreach ($o in $sorted) { $list.Add($o.Path) }
    return $list
}

function Find-LocresInPak {
    # Looks for a culture's .locres inside a pak. Returns $null if not found.
    param([string]$PakPath, [string]$Culture = 'en')

    $result = $null
    $fs = Open-PakFile -Path $PakPath
    try {
        $footer = Read-PakFooter -Stream $fs -Length $fs.Length
        $index  = Read-PakIndex -Stream $fs -Footer $footer

        $entry = $null
        foreach ($e in $index.Entries) {
            if ($e.Name -notlike '*Foxhole-CodeStrings.locres') { continue }
            $parts = $e.Name -split '/'
            if ($parts.Count -ge 2 -and $parts[$parts.Count - 2] -eq $Culture) { $entry = $e; break }
        }
        if (-not $entry) {
            foreach ($e in $index.Entries) {
                if ($e.Name -like '*Foxhole-CodeStrings.locres') { $entry = $e; break }
            }
        }
        if ($entry) {
            $result = [pscustomobject]@{
                Bytes  = Get-PakEntryBytes -Stream $fs -Footer $footer -Entry $entry
                Name   = $entry.Name
                Mount  = $index.Mount
                Footer = $footer
            }
        }
    }
    finally {
        $fs.Dispose()
    }
    return $result
}

# ----------------------------------------------------------------- main ----
Write-Host ''
Write-Host '  Foxhole Rank Commends ' -NoNewline
Write-Host ("v$ModVersion") -ForegroundColor DarkGray
Write-Host '  ---------------------------------------------' -ForegroundColor DarkGray

$paksDir = Find-PaksDir -ExplicitGame $GameDir -ExplicitPak $PakPath
if (-not $paksDir) {
    Write-Host 'Could not find Foxhole automatically.' -ForegroundColor Yellow
    Write-Host 'Searched the Windows registry, every Steam library'
    Write-Host 'and every drive on the system.'
    $answer = Read-Host 'Paste the path to the Foxhole folder (empty = exit)'
    if ($answer) {
        $paksDir = Find-PaksDir -ExplicitGame $answer -ExplicitPak ''
        if (-not $paksDir) {
            Write-Host "That path is not valid: it must contain the 'War' folder with Content\Paks." -ForegroundColor Red
        }
    }
    if (-not $paksDir) {
        Write-Host ''
        Write-Host 'Pass it manually:' -ForegroundColor Yellow
        Write-Host '  powershell -ExecutionPolicy Bypass -File Install.ps1 -GameDir "D:\SteamLibrary\steamapps\common\Foxhole"'
        Write-Host '  powershell -ExecutionPolicy Bypass -File Install.ps1 -PakPath "D:\...\War\Content\Paks\War-WindowsNoEditor.pak"'
        Write-Host '  (or double-click Install-Mod.bat)'
        Write-Host ''
        exit 2
    }
}

$target = Join-Path $paksDir $ModFileName

if ($Uninstall) {
    if (Test-Path -LiteralPath $target) {
        try {
            Remove-Item -LiteralPath $target -Force
            Write-Host "Done: deleted $target" -ForegroundColor Green
        }
        catch {
            Write-Host "Could not delete $target. Close Foxhole and try again." -ForegroundColor Red
            exit 3
        }
    }
    else {
        Write-Host 'Nothing was installed.' -ForegroundColor Yellow
    }
    exit 0
}

Write-Host "Paks:   $paksDir" -ForegroundColor DarkGray

$found = $null
$tried = 0
$failed = 0
foreach ($candidate in (Get-PakCandidates -PaksDir $paksDir -ExplicitPak $PakPath)) {
    # skip our own mod only when it was auto-found: if it was passed
    # explicitly with -PakPath, use it (useful to reprocess an already patched one)
    if (-not $PakPath -and $candidate -like '*RankCommends_P.pak') { continue }
    $tried++
    try {
        $hit = Find-LocresInPak -PakPath $candidate -Culture 'en'
    }
    catch {
        $failed++
        Write-Host "  (skipping $candidate : $($_.Exception.Message))" -ForegroundColor DarkYellow
        continue
    }
    if ($hit) { $found = $hit; $usedPak = $candidate; break }
}
if (-not $found) {
    if ($tried -gt 0 -and $failed -eq $tried) {
        # not "not found" but "could not read any"; the cause was printed above
        throw 'Could not read any pak in the Paks folder (see the causes in the lines above).'
    }
    throw 'Could not find Foxhole-CodeStrings.locres in any pak in the Paks folder.'
}
Write-Host "Pak:    $usedPak" -ForegroundColor DarkGray
Write-Host "Asset:  $($found.Name)" -ForegroundColor DarkGray

$locres = Read-Locres -Data $found.Bytes
$origCount = ($locres.Namespaces | ForEach-Object { $_.Entries.Count } | Measure-Object -Sum).Sum
Write-Host "Locres: version $($locres.Version), $origCount strings" -ForegroundColor DarkGray

# keep a copy of the original values to verify later that nothing else changed.
# A PowerShell @{} is case-insensitive and the locres is not: ordinal dictionary.
$origValues = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([System.StringComparer]::Ordinal)
foreach ($ns in $locres.Namespaces) {
    foreach ($e in $ns.Entries) { $origValues[$ns.Name + '::' + $e.Key] = $e.Value }
}

$rankRe = '^RankName(Abr|Full)([CW])(\d{2})$'
$changed = 0
$touched = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
$expected = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([System.StringComparer]::Ordinal)
foreach ($ns in $locres.Namespaces) {
    foreach ($e in $ns.Entries) {
        $m = [regex]::Match($e.Key, $rankRe)
        if (-not $m.Success) { continue }
        $idx = [int]$m.Groups[3].Value
        if ($idx -lt 1 -or $idx -gt $Thresholds.Count) { continue }

        # clean name: if it already has the [X | N+] format, strip the decoration
        $name = $e.Value
        $already = [regex]::Match($name, '^\[?(.*) \| [0-9,]+\+\]?$')
        if ($already.Success) { $name = $already.Groups[1].Value }
        if (-not $name) { continue }

        $total = ([int]$Thresholds[$idx - 1]).ToString('N0', $Inv)
        $newValue = $name + ' | ' + $total + '+'
        # keep the original encoding: UE4 reads a positive length as ANSI
        # (not UTF-8), so only switch to UTF-16 if the new text is not ASCII
        $e.Utf16 = $e.Utf16 -or ($newValue -match '[^\x00-\x7F]')
        $e.Value = $newValue
        [void]$touched.Add($ns.Name + '::' + $e.Key)
        $expected[$ns.Name + '::' + $e.Key] = $newValue
        $changed++
    }
}

if ($changed -eq 0) {
    throw 'No RankName* string matched: your client may have changed the key names. Nothing was installed.'
}
Write-Host "Ranks:  $changed strings rewritten" -ForegroundColor DarkGray

$newLocres = ConvertTo-Locres -Locres $locres
# the mod pak is always v3: it is the format used by every other Foxhole mod
# and the client mounts it regardless of the version of the game pak itself
# (v8 since the December 2026 patch), which is only read, never written
$newPak = New-Pak -EntryName $found.Name -Payload $newLocres -Mount $found.Mount -Version 3

# --- verification: re-read the generated pak and compare entry by entry ---
$checkMs = New-Object System.IO.MemoryStream
$checkMs.Write($newPak, 0, $newPak.Length)
$checkMs.Position = 0
$checkFooter = Read-PakFooter -Stream $checkMs -Length $checkMs.Length
$checkIndex  = Read-PakIndex -Stream $checkMs -Footer $checkFooter
$checkBytes  = Get-PakEntryBytes -Stream $checkMs -Footer $checkFooter -Entry $checkIndex.Entries[0]
$checkMs.Dispose()

$checkLocres = Read-Locres -Data $checkBytes
$rankOk = 0
$badNonRank = 0
$checkCount = 0
$i = 0
foreach ($ns in $checkLocres.Namespaces) {
    if ($i -ge $locres.Namespaces.Count) { $badNonRank = -1; break }
    $origNs = $locres.Namespaces[$i]
    if ($ns.Name -cne $origNs.Name -or $ns.Entries.Count -ne $origNs.Entries.Count) { $badNonRank = -1; break }
    for ($k = 0; $k -lt $ns.Entries.Count; $k++) {
        $e = $ns.Entries[$k]
        $checkCount++
        $id = $ns.Name + '::' + $e.Key
        if ($touched.Contains($id)) {
            # "looking like" a rank is not enough: it must be the exact computed value
            if ($e.Value -cne $expected[$id]) { $badNonRank++ } else { $rankOk++ }
        }
        else {
            if ($e.Value -cne $origValues[$id]) { $badNonRank++ }
        }
    }
    $i++
}
if ($badNonRank -ne 0 -or $rankOk -ne $changed -or $checkCount -ne $origCount) {
    throw "Verification failed: $rankOk ranks ok, $badNonRank strings altered unexpectedly, $checkCount strings (expected $changed and $origCount)."
}
Write-Host "Check:  $rankOk ranks, $checkCount strings, pak v$($checkFooter.Version), nothing else touched" -ForegroundColor DarkGray

if ($DryRun) {
    Write-Host ''
    Write-Host 'DryRun: nothing was written.' -ForegroundColor Yellow
    exit 0
}

$tmp = $target + '.tmp'
try {
    [System.IO.File]::WriteAllBytes($tmp, $newPak)
    if (Test-Path -LiteralPath $target) {
        # File::Replace swaps the target in a single step, without the window where the delete
        # and the move leave the folder without the mod. The third parameter must be
        # [NullString]::Value: with $null PowerShell converts it to "" and .NET throws
        # ArgumentException ("The value cannot be an empty string"). If the volume does not
        # support Replace, the fallback is Move -Force.
        try { [System.IO.File]::Replace($tmp, $target, [NullString]::Value) }
        catch { Move-Item -LiteralPath $tmp -Destination $target -Force }
    }
    else {
        Move-Item -LiteralPath $tmp -Destination $target
    }
}
catch {
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    Write-Host ''
    Write-Host "Could not write to $paksDir" -ForegroundColor Red
    Write-Host 'Close Foxhole and try again. If it still fails, run the script as administrator.' -ForegroundColor Red
    Write-Host "Details: $($_.Exception.Message)" -ForegroundColor DarkGray
    exit 3
}

Write-Host ''
Write-Host "INSTALLED: $target" -ForegroundColor Green
Write-Host (("Size:      {0:N0} bytes" -f $newPak.Length)) -ForegroundColor DarkGray
Write-Host ''
Write-Host 'Open Foxhole. Nametags now read like this: PlayerName (Lt | 1,800+)' -ForegroundColor Green
Write-Host 'To uninstall: double-click Uninstall.bat   (or delete the .pak)' -ForegroundColor DarkGray
Write-Host ''
