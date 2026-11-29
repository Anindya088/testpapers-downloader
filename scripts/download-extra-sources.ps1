# Downloads free P4 papers from sgtestpaper.com and sgexam.com, skipping papers we already have.
# Saves as data\testpapersfree\P4_<year>\P4_<Subject>_<Year>_<Type>_-_<School>.pdf
param(
    [switch]$ListOnly,
    [switch]$FromManifest,   # skip crawling, download what's in the manifest
    [string]$Manifest = "$env:TEMP\extra-manifest.json"
)

$ErrorActionPreference = "Continue"
. "$PSScriptRoot\lib\web-helpers.ps1"
. "$PSScriptRoot\lib\paper-name.ps1"

$repo = (Resolve-Path "$PSScriptRoot\..").Path
$outRoot = Join-Path $repo "data\testpapersfree"

# Papers we already have (published and local-only), keyed by level/subject/year/type/school
$have = @{}
foreach ($dir in "data\testpapersfree", "data\local-only") {
    $p = Join-Path $repo $dir
    if (Test-Path $p) {
        Get-ChildItem $p -Recurse -Filter *.pdf -File | ForEach-Object {
            $m = Parse-PaperName $_.Name
            if ($m) { $have[(Get-PaperKey $m)] = $true }
        }
    }
}
Write-Host "Existing papers: $($have.Count)"

$items = @{}   # key -> item (first source wins)
function Add-Item($source, $url, $subject, $year, $type, $school, $kind) {
    $meta = Parse-PaperName "P4 $subject $year $type $school"
    if (-not $meta) { Write-Host "  unparseable: $subject $year $type $school" -ForegroundColor DarkYellow; return }
    $key = Get-PaperKey $meta
    if ($have.ContainsKey($key) -or $items.ContainsKey($key)) { return }
    $items[$key] = [PSCustomObject]@{ source = $source; url = $url; kind = $kind; subject = $meta.subject; year = $meta.year; type = $meta.type; school = $meta.school }
}

function Invoke-Downloads($list) {
    $ok = 0; $failed = @()
    foreach ($it in $list) {
        $name = "P4_$($it.subject -replace ' ', '_')_$($it.year)_$($it.type)_-_$($it.school -replace '[\\/:*?""<>|'']', '' -replace '\s+', '_').pdf"
        $dir = Join-Path $outRoot "P4_$($it.year)"
        New-Item -ItemType Directory -Force $dir | Out-Null
        $path = Join-Path $dir $name
        if ((Test-Path $path) -and (Get-Item $path).Length -gt 1000) { continue }
        $done = $false
        for ($try = 1; $try -le 3 -and -not $done; $try++) {
            try {
                if ($it.kind -eq 'drive') {
                    python -m gdown --quiet "https://drive.google.com/uc?id=$($it.url)" -O $path 2>&1 | Out-Null
                } else {
                    Invoke-WebRequest $it.url -OutFile $path -UseBasicParsing -TimeoutSec 90
                }
                if (-not (Test-Path $path) -or (Get-Item $path).Length -lt 1000 -or ([IO.File]::ReadAllBytes($path)[0..3] -join ',') -ne '37,80,68,70') {
                    Remove-Item $path -Force -ErrorAction SilentlyContinue; throw "not a PDF"
                }
                $done = $true; $ok++
            } catch { Start-Sleep -Seconds (2 * $try) }
        }
        if (-not $done) { $failed += $it; Write-Host "FAILED: $($it.source) $name" -ForegroundColor Yellow }
    }
    Write-Host "Downloaded $ok, failed $($failed.Count)"
}

if ($FromManifest) {
    Invoke-Downloads @(Get-Content $Manifest -Raw | ConvertFrom-Json)
    return
}

# ---------- sgtestpaper.com ----------
Write-Host "Crawling sgtestpaper.com ..."
$noise = '\b(Challenging|Difficult|Easy|Simple\d*|Exam|Papers?|Test|Free|Prelim|Revision)\b|[+\-]+'
$start = 'https://www.sgtestpaper.com/p4/'
$startLinks = Get-Links (Get-Html $start) $start
$pages = @($start) + ($startLinks | Where-Object { $_ -match 'sgtestpaper\.com/.*p4.*\.html$' -and $_ -notmatch '(?i)zip|download_|worksheet|composition' })
$dlPages = [System.Collections.Generic.HashSet[string]]::new()
$pdfs = [System.Collections.Generic.HashSet[string]]::new()
foreach ($pg in ($pages | Select-Object -Unique)) {
    foreach ($l in (Get-Links (Get-Html $pg) $pg)) {
        if ($l -match '(?i)/p4[^/]*\.pdf$|primary_4[^ ]*\.pdf$') { [void]$pdfs.Add($l) }
        elseif ($l -match '(?i)download_\d{4}/y\d\dp4.*\.html$') { [void]$dlPages.Add($l) }
    }
}
foreach ($l in $startLinks) { if ($l -match '(?i)download_\d{4}/y\d\dp4.*\.html$') { [void]$dlPages.Add($l) } }
Write-Host "  download pages: $($dlPages.Count), direct pdfs: $($pdfs.Count)"
foreach ($dp in $dlPages) {
    foreach ($l in (Get-Links (Get-Html $dp) $dp)) {
        if ($l -match '(?i)\.pdf$' -and $l -match '(?i)p4|primary_4') { [void]$pdfs.Add($l) }
    }
}
$sgtpSkipped = 0
foreach ($u in $pdfs) {
    $f = [IO.Path]::GetFileNameWithoutExtension($u)
    $t = $f -replace '[_]+', ' '
    if ($t -notmatch '(?i)\b(Higher Chinese|Chinese|English|Maths?|Science)\b') { $sgtpSkipped++; continue }
    $subject = $matches[1]
    if ($t -notmatch '\b(20\d\d)\b') { $sgtpSkipped++; continue }
    $year = $matches[1]
    if ($t -notmatch '(?i)\b(WA[123]|CA[12]|SA[12])\b') { $sgtpSkipped++; continue }
    $type = $matches[1].ToUpper()
    $school = $t -replace '(?i)\bP\s?4\b|\bPrimary 4\b', '' -replace "(?i)\b$([regex]::Escape($subject))\b", '' -replace "\b$year\b", '' -replace "(?i)\b$type\b", '' -replace "(?i)$noise", ' ' -replace '\s+', ' '
    $school = $school.Trim()
    if (-not $school) { $sgtpSkipped++; continue }
    Add-Item 'sgtestpaper' $u $subject $year $type $school 'direct'
}
Write-Host "  sgtestpaper: pdf links $($pdfs.Count), unparseable-by-name $sgtpSkipped, new so far $($items.Count)"

# ---------- sgexam.com ----------
Write-Host "Crawling sgexam.com ..."
$typeMap = @(
    @('end-of-year-exam', 'SA2'), @('end-of-year', 'SA2'), @('weighted-assessment-(\d)', 'WA$1'),
    @('semestral-assessment-(\d)', 'SA$1'), @('continual-assessment-(\d)', 'CA$1'),
    @('mid-year-exam', 'SA1'), @('(?:wa|ca|sa)(\d)', '$0')
)
$paperPages = [System.Collections.Generic.HashSet[string]]::new()
foreach ($cat in 'english', 'maths', 'science', 'chinese', 'higher-chinese') {
    $page = 1
    while ($true) {
        $u = if ($page -eq 1) { "https://sgexam.com/primary-4-$cat/" } else { "https://sgexam.com/primary-4-$cat/page/$page/" }
        $html = Get-Html $u
        if (-not $html) { break }
        $before = $paperPages.Count
        foreach ($l in (Get-Links $html $u)) { if ($l -match 'sgexam\.com/subject/[^/]+/\d{4}-p4-[^/]+/?$') { [void]$paperPages.Add($l) } }
        if ($paperPages.Count -eq $before) { break }
        $page++
        if ($page -gt 30) { break }
    }
}
Write-Host "  sgexam paper pages: $($paperPages.Count)"
$sgxUnparsed = @()
foreach ($pp in $paperPages) {
    $slug = ($pp.TrimEnd('/') -split '/')[-1] -replace '-pdf$', ''
    if ($slug -notmatch '^(\d{4})-p4-(higher-chinese|chinese|english|maths|science)-(.+)$') { $sgxUnparsed += $slug; continue }
    $year = $matches[1]; $subject = $matches[2] -replace '-', ' '; $rest = $matches[3]
    $type = $null; $school = $null
    foreach ($tm in $typeMap) {
        if ($rest -match "^($($tm[0]))-(.+)$") {
            $type = ($matches[1] -replace $tm[0], $tm[1]).ToUpper()
            $school = $matches[$matches.Count - 1] -replace '-', ' '
            break
        }
    }
    if (-not $type) { $sgxUnparsed += $slug; continue }
    $key = Get-PaperKey (Parse-PaperName "P4 $subject $year $type $school")
    if ($have.ContainsKey($key) -or $items.ContainsKey($key)) { continue }
    $html = Get-Html $pp
    $m = [regex]::Match($html, 'drive\.google\.com/uc\?export=download(?:&#038;|&amp;|&)id=([\w-]+)')
    if (-not $m.Success) { $sgxUnparsed += "$slug (no drive link)"; continue }
    Add-Item 'sgexam' $m.Groups[1].Value $subject $year $type $school 'drive'
}
if ($sgxUnparsed) { Write-Host "  sgexam not parsed: $($sgxUnparsed.Count)"; $sgxUnparsed | Select-Object -First 10 | ForEach-Object { "    $_" } }

$list = @($items.Values)
$list | ConvertTo-Json -Depth 3 | Out-File $Manifest -Encoding UTF8
Write-Host ""
Write-Host "NEW papers (not already in collection): $($list.Count)" -ForegroundColor Green
$list | Group-Object source, year | Sort-Object Name | ForEach-Object { "  $($_.Name): $($_.Count)" }
if ($ListOnly) { return }

Invoke-Downloads $list
