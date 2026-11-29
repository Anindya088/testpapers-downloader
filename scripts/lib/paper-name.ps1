# Shared filename parsing + school normalisation (used by generate-catalog.ps1 and download-extra-sources.ps1)

# Source titles vary by site/year/typos, so school names are normalised here
$script:SchoolAliases = @{
    'methodis girls primary' = 'Methodist Girls'
    'methodist girls primary' = 'Methodist Girls'
    'methodist girls primaryr' = 'Methodist Girls'
    'methodist primary' = 'Methodist Girls'
    'mgs' = 'Methodist Girls'
    'methodis girls paya lebar' = 'Methodist Girls Paya Lebar'
    'methodist girls pl' = 'Methodist Girls Paya Lebar'
    'paya lebar methodist' = 'Methodist Girls Paya Lebar'
    'paya lebar methodist girls' = 'Methodist Girls Paya Lebar'
    'paya lebar mgs' = 'Methodist Girls Paya Lebar'
    'maris stella high' = 'Maris Stella'
    'acs primary' = 'Anglo Chinese'
    'acs' = 'Anglo Chinese'
    'raffles' = 'Raffles Girls'
    'scgs' = 'Singapore Chinese Girls'
    'sthildas' = 'St Hildas'
    'st hilda;s' = 'St Hildas'
    "st hilda's" = 'St Hildas'
    'st hilda' = 'St Hildas'
    'st nicholas' = 'CHIJ St. Nicholas'
    'peichun' = 'Pei Chun'
    'rostyh' = 'Rosyth'
    'primary anglo chinese' = 'Anglo Chinese'
    'junior anglo chinese' = 'ACS Junior'
}

# Worksheets, worked solutions, wrong-level or combined-assessment files: not single school papers
function Test-ExtraResource([string]$school) {
    $school -match '(?i)solution|worksheet|worked|word problems|vocabulary|grammar|practice set|revision|^and \d|^p\d\b'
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
    $subject = (Get-Culture).TextInfo.ToTitleCase($subject.ToLower())
    if ($subject -eq 'Math') { $subject = 'Maths' }

    $school = ($rest -replace "^$([regex]::Escape($matches[1]))", '' -replace "\b$year\b", '' -replace "\b$type\b", '' -replace '\s+', ' ').Trim()
    $school = (Get-Culture).TextInfo.ToTitleCase($school.ToLower())
    $school = $school -replace '\bChij\b', 'CHIJ' -replace '\bAcs\b', 'ACS' -replace '\bMgs\b', 'MGS' -replace '\bScgs\b', 'SCGS'
    if ($script:SchoolAliases.ContainsKey($school.ToLower())) { $school = $script:SchoolAliases[$school.ToLower()] }

    [PSCustomObject]@{ level = $level; subject = $subject; year = $year; type = $type; school = $school }
}

function Get-PaperKey($meta) { "$($meta.level)|$($meta.subject)|$($meta.year)|$($meta.type)|$($meta.school)".ToLower() }
