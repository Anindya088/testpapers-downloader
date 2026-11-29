# Script to generate papers catalog
Set-Location $PSScriptRoot
. "$PSScriptRoot\scripts\lib\paper-name.ps1"

$root = (Resolve-Path "data\testpapersfree").Path

# Only canonical <Level>_<Year> folders; stray copies (e.g. P3_2025_single_run) caused duplicate entries
$papers = Get-ChildItem -Path $root -Directory | Where-Object { $_.Name -match '^P\d+_\d{4}$' } |
    ForEach-Object { Get-ChildItem -Path $_.FullName -Filter *.pdf -File } | ForEach-Object {
    $meta = Parse-PaperName $_.Name
    if (-not $meta) { Write-Warning "Skipped (unparseable): $($_.Name)"; return }
    if (Test-ExtraResource $meta.school) { return }
    $meta | Add-Member filename $_.Name
    $meta | Add-Member path ($_.FullName.Replace($PSScriptRoot + '\', '').Replace('\', '/'))
    $meta | Add-Member sizeKB ([math]::Round($_.Length / 1KB, 2))
    $meta
}

# Drop duplicates of the same paper (same level/subject/year/type/school), then identical files filed under different names
$unique = $papers | Group-Object { Get-PaperKey $_ } | ForEach-Object { $_.Group | Select-Object -First 1 }
$seenHash = @{}
$unique = $unique | Where-Object {
    $h = (Get-FileHash -Algorithm MD5 -LiteralPath (Join-Path $PSScriptRoot $_.path)).Hash
    if ($seenHash.ContainsKey($h)) { Write-Warning "Identical file dropped: $($_.filename) == $($seenHash[$h])"; $false } else { $seenHash[$h] = $_.filename; $true }
}

$sortedPapers = $unique | Sort-Object @{Expression={$_.year}; Descending=$true}, subject, type, school

ConvertTo-Json -InputObject @($sortedPapers) -Depth 3 | Out-File -FilePath "papers-catalog.json" -Encoding UTF8

Write-Host "Generated catalog with $($sortedPapers.Count) papers ($($papers.Count - $sortedPapers.Count) duplicates dropped)"
Write-Host "Breakdown by subject:"
$sortedPapers | Group-Object subject | ForEach-Object { Write-Host "   $($_.Name): $($_.Count) papers" }
