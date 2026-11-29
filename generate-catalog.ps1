# Script to generate papers catalog
Set-Location $PSScriptRoot

$root = (Resolve-Path "data\testpapersfree").Path

# Source titles vary by year/typos, so school names are normalised here
$schoolAliases = @{
    'methodis girls primary' = 'Methodist Girls'
    'methodist girls primary' = 'Methodist Girls'
    'methodist girls primaryr' = 'Methodist Girls'
    'methodist primary' = 'Methodist Girls'
    'methodis girls paya lebar' = 'Methodist Girls Paya Lebar'
    'maris stella high' = 'Maris Stella'
    'acs primary' = 'ACS'
    'sthildas' = 'St Hildas'
    'st hilda;s' = 'St Hildas'
    "st hilda's" = 'St Hildas'
    'methodist girls pl' = 'Methodist Girls Paya Lebar'
    'paya lebar methodist' = 'Methodist Girls Paya Lebar'
    'paya lebar methodist girls' = 'Methodist Girls Paya Lebar'
    'peichun' = 'Pei Chun'
    'rostyh' = 'Rosyth'
}

function Parse-PaperName([string]$name) {
    $t = ($name -replace '(\.pdf)+$', '' -replace '[_\-]+', ' ' -replace '\s+', ' ').Trim()
    if ($t -notmatch '^(?:P|Primary )\s?(\d) (.+)$') { return $null }
    $level = "P$($matches[1])"
    $rest = $matches[2]

    if ($rest -notmatch '\b(20\d\d)\b') { return $null }
    $year = $matches[1]
    if ($rest -notmatch '\b(WA[123]|CA[12]|SA[12])\b') { return $null }
    $type = $matches[1].ToUpper()
    if ($rest -notmatch '^(Higher Chinese|Chinese|English|Maths?|Science)\b') { return $null }
    $subject = $matches[1]
    if ($subject -eq 'Math') { $subject = 'Maths' }

    $school = ($rest -replace "^$([regex]::Escape($matches[1]))", '' -replace "\b$year\b", '' -replace "\b$type\b", '' -replace '\s+', ' ').Trim()
    $school = (Get-Culture).TextInfo.ToTitleCase($school.ToLower())
    $school = $school -replace '\bChij\b', 'CHIJ' -replace '\bAcs\b', 'ACS'
    if ($schoolAliases.ContainsKey($school.ToLower())) { $school = $schoolAliases[$school.ToLower()] }

    [PSCustomObject]@{ level = $level; subject = $subject; year = $year; type = $type; school = $school }
}

# Only canonical <Level>_<Year> folders; stray copies (e.g. P3_2025_single_run) caused duplicate entries
$papers = Get-ChildItem -Path $root -Directory | Where-Object { $_.Name -match '^P\d+_\d{4}$' } |
    ForEach-Object { Get-ChildItem -Path $_.FullName -Filter *.pdf -File } | ForEach-Object {
    $meta = Parse-PaperName $_.Name
    if (-not $meta) { Write-Warning "Skipped (unparseable): $($_.Name)"; return }
    $meta | Add-Member filename $_.Name
    $meta | Add-Member path ($_.FullName.Replace($PSScriptRoot + '\', '').Replace('\', '/'))
    $meta | Add-Member sizeKB ([math]::Round($_.Length / 1KB, 2))
    $meta
}

# Drop duplicates of the same paper (same level/subject/year/type/school)
$unique = $papers | Group-Object { "$($_.level)|$($_.subject)|$($_.year)|$($_.type)|$($_.school)".ToLower() } |
    ForEach-Object { $_.Group | Select-Object -First 1 }

$sortedPapers = $unique | Sort-Object @{Expression={$_.year}; Descending=$true}, subject, type, school

ConvertTo-Json -InputObject @($sortedPapers) -Depth 3 | Out-File -FilePath "papers-catalog.json" -Encoding UTF8

Write-Host "Generated catalog with $($sortedPapers.Count) papers ($($papers.Count - $sortedPapers.Count) duplicates dropped)"
Write-Host "Breakdown by subject:"
$sortedPapers | Group-Object subject | ForEach-Object { Write-Host "   $($_.Name): $($_.Count) papers" }
