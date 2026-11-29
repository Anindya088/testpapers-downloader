# Downloads every paper listed in a checklist HTML (e.g. data\P4-checklist.html) section
param(
    [string]$Checklist = "$PSScriptRoot\..\data\P4-checklist.html",
    [string]$Year = "2025",
    [string]$OutDir = "$PSScriptRoot\..\data\testpapersfree\P4_$Year"
)

$ErrorActionPreference = "Continue"
$base = "https://www.testpapersfree.com"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$html = Get-Content $Checklist -Raw -Encoding UTF8
$section = [regex]::Match($html, "(?s)<h2>$Year \(\d+\)</h2><ul>(.*?)</ul>").Groups[1].Value
$items = [regex]::Matches($section, "testpaperid=(\d+)'[^>]*>([^<]+)</a>") | ForEach-Object {
    [PSCustomObject]@{ Id = $_.Groups[1].Value; Title = [System.Net.WebUtility]::HtmlDecode($_.Groups[2].Value.Trim()) }
}
Write-Host "Found $($items.Count) papers for $Year"

$ok = 0; $skip = 0; $failed = @()
foreach ($it in $items) {
    $name = ($it.Title -replace '[\\/:*?"<>|]', '_') -replace '\s+', '_'
    $path = Join-Path $OutDir "$name.pdf"
    if ((Test-Path $path) -and (Get-Item $path).Length -gt 1000) { $skip++; continue }

    $done = $false
    for ($try = 1; $try -le 3 -and -not $done; $try++) {
        try {
            $sess = $null
            $page = Invoke-WebRequest "$base/show.php?testpaperid=$($it.Id)" -UseBasicParsing -SessionVariable sess -TimeoutSec 30
            $t = [regex]::Match($page.Content, 'name="paper" value="(\d+)"><input type="hidden" name="ticket" value="([^"]+)"')
            if (-not $t.Success) { throw "no download form" }
            Invoke-WebRequest "$base/paper-file.php" -Method Post -Body @{ paper = $t.Groups[1].Value; ticket = $t.Groups[2].Value } `
                -WebSession $sess -UseBasicParsing -OutFile $path -TimeoutSec 60
            $head = [System.IO.File]::ReadAllBytes($path)[0..3] -join ','
            if ($head -ne '37,80,68,70') { Remove-Item $path -Force; throw "not a PDF" }
            $done = $true; $ok++
        } catch {
            Start-Sleep -Seconds (2 * $try)
        }
    }
    if (-not $done) { $failed += $it; Write-Host "FAILED: $($it.Id) $($it.Title)" -ForegroundColor Yellow }
    Start-Sleep -Milliseconds 500
}
Write-Host "Downloaded $ok, skipped $skip, failed $($failed.Count)"
