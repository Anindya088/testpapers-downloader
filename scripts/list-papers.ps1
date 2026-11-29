# Builds an HTML checklist of paper pages (title + link) so PDFs can be downloaded manually in a browser.
# Only reads public listing pages; does not touch the PDF download endpoint.
param(
    [string]$Level = "P4",
    [int]$YearStart = 2016,
    [int]$YearEnd = 2025,
    [string]$Out = "$PSScriptRoot\..\data\$Level-checklist.html"
)

$ErrorActionPreference = "Stop"
$baseUrl = "https://www.testpapersfree.com"
$papers = @()

foreach ($year in $YearStart..$YearEnd) {
    $page = 1
    do {
        $url = "$baseUrl/$($Level.ToLower())/?level=$Level&year=$year&subject=%25&type=%25&school=%25&Submit=Show+Test+Papers"
        if ($page -gt 1) { $url += "&page=$page" }
        $html = (Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 20).Content
        $found = [regex]::Matches($html, '<h3><a href="(/show\.php\?testpaperid=(\d+))">([^<]+)</a></h3>')
        foreach ($m in $found) {
            $papers += [PSCustomObject]@{
                Id    = $m.Groups[2].Value
                Url   = "$baseUrl$($m.Groups[1].Value)"
                Title = [System.Net.WebUtility]::HtmlDecode($m.Groups[3].Value.Trim())
                Year  = $year
            }
        }
        $more = $html -match "page=$($page + 1)\b"
        $page++
        Start-Sleep -Milliseconds 400
    } while ($found.Count -gt 0 -and $more)
    Write-Host "$year : $(($papers | Where-Object Year -eq $year).Count) papers"
}

$papers = $papers | Sort-Object Id -Unique | Sort-Object @{e='Year';Descending=$true}, Title
$sections =  $papers | Group-Object Year | Sort-Object { [int]$_.Name } -Descending | ForEach-Object {
    $items = $_.Group | ForEach-Object { "<li><label><input type='checkbox'> <a href='$($_.Url)' target='_blank'>$([System.Net.WebUtility]::HtmlEncode($_.Title))</a></label></li>" }
    "<h2>$($_.Name) ($($_.Count))</h2><ul>$($items -join '')</ul>"
}

$doc = "<!DOCTYPE html><meta charset='utf-8'><title>$Level checklist</title><style>body{font-family:sans-serif;max-width:800px;margin:2em auto}li{list-style:none;margin:4px 0}</style><h1>$Level papers ($($papers.Count))</h1>$($sections -join '')"
New-Item -ItemType Directory -Force -Path (Split-Path $Out) | Out-Null
Set-Content -Path $Out -Value $doc -Encoding UTF8
$papers | Export-Csv -Path ([IO.Path]::ChangeExtension($Out, '.csv')) -NoTypeInformation
Write-Host "Total: $($papers.Count) -> $Out"
