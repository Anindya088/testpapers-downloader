# Test Papers Downloader - Main Script
# Downloads test papers from educational websites with intelligent URL discovery

param(
    [Parameter(Mandatory=$true)]
    [string]$Website,  # e.g., "testpapersfree"
    
    [Parameter(Mandatory=$true)]
    [string]$Level,    # e.g., "P3"
    
    [int]$Year,        # Single year (optional)
    [int]$YearStart,   # Start year for range (optional)
    [int]$YearEnd,     # End year for range (optional)
    
    [string]$Subject = "%25",  # Specific subject or %25 for all
    [string]$Type = "%25"      # Specific type or %25 for all
)

$ErrorActionPreference = "Stop"

# Import helper functions
. "$PSScriptRoot\lib\url-variations.ps1"
. "$PSScriptRoot\lib\title-parser.ps1"

# Configuration
$baseUrl = "https://www.testpapersfree.com"
$dataPath = "$PSScriptRoot\..\data\$Website"

# Determine years to process
if ($Year) {
    $years = @($Year)
} elseif ($YearStart -and $YearEnd) {
    $years = $YearStart..$YearEnd
} else {
    Write-Error "Specify either -Year or both -YearStart and -YearEnd"
    exit 1
}

Write-Host ""
Write-Host ("=" * 70) -ForegroundColor Cyan
Write-Host "Test Papers Downloader" -ForegroundColor Cyan
Write-Host ("=" * 70) -ForegroundColor Cyan
Write-Host ""
Write-Host "Website: $Website" -ForegroundColor White
Write-Host "Level: $Level" -ForegroundColor White
Write-Host "Years: $($years -join ', ')" -ForegroundColor White
Write-Host ""

$globalStats = @{
    TotalFound = 0
    TotalDownloaded = 0
    TotalFailed = 0
    TotalNotFound = 0
}

foreach ($year in $years) {
    Write-Host ""
    Write-Host ("=" * 70) -ForegroundColor Yellow
    Write-Host "Processing Year: $year" -ForegroundColor Yellow
    Write-Host ("=" * 70) -ForegroundColor Yellow
    Write-Host ""
    
    $yearFolder = Join-Path $dataPath "${Level}_$year"
    New-Item -ItemType Directory -Force -Path $yearFolder | Out-Null
    
    # Step 1: Get all titles for this year
    Write-Host "Step 1: Extracting titles from website..." -ForegroundColor Cyan
    
    $allTitles = @()
    $page = 1
    $hasMorePages = $true
    
    while ($hasMorePages) {
        try {
            if ($page -eq 1) {
                $pageUrl = "$baseUrl/$($Level.ToLower())/?level=$Level&year=$year&subject=$Subject&type=$Type&school=%25&Submit=Show+Test+Papers"
            } else {
                $pageUrl = "$baseUrl/$($Level.ToLower())/?level=$Level&year=$year&subject=$Subject&type=$Type&school=%25&Submit=Show+Test+Papers&page=$page"
            }
            
            $response = Invoke-WebRequest -Uri $pageUrl -UseBasicParsing -TimeoutSec 15
            $pattern = '<a href="../show\.php\?testpaperid=\d+">([^<]+)</a>'
            $titleMatches = [regex]::Matches($response.Content, $pattern)
            
            if ($titleMatches.Count -eq 0) {
                $hasMorePages = $false
            } else {
                foreach ($m in $titleMatches) {
                    $allTitles += $m.Groups[1].Value.Trim() -replace '\s+', ' '
                }
                
                if ($response.Content -notmatch "page=$($page + 1)") {
                    $hasMorePages = $false
                }
                
                $page++
            }
        }
        catch {
            $hasMorePages = $false
            Write-Host "  Error on page $page : $_" -ForegroundColor Yellow
        }
    }
    
    $allTitles = $allTitles | Select-Object -Unique
    Write-Host "  Found $($allTitles.Count) unique titles" -ForegroundColor Green
    
    if ($allTitles.Count -eq 0) {
        Write-Host "  No papers found for $year, skipping..." -ForegroundColor Yellow
        continue
    }
    
    # Step 2: Find correct URLs
    Write-Host ""
    Write-Host "Step 2: Finding correct PDF URLs..." -ForegroundColor Cyan
    
    $validPdfs = @()
    $notFound = 0
    $counter = 1
    
    foreach ($title in $allTitles) {
        $parsed = Parse-TestPaperTitle -Title $title
        
        if ($parsed) {
            $variations = Get-SchoolNameVariations -SchoolName $parsed.School
            
            $found = $false
            foreach ($var in $variations) {
                $filename = "$($parsed.Level)_$($parsed.Subject)_$($parsed.Year)_$($parsed.Type)_${var}.pdf"
                $url = "$baseUrl/pdfs/$filename"
                
                try {
                    $null = Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing -ErrorAction Stop -TimeoutSec 5
                    if ($validPdfs.Filename -contains $filename) { $found = $true; break }
                    $validPdfs += [PSCustomObject]@{
                        Title = $title
                        Filename = $filename
                        Url = $url
                    }
                    $found = $true
                    break
                }
                catch {
                }
            }
            
            if (-not $found) {
                $notFound++
            }
        }
        
        if ($counter % 10 -eq 0) {
            Write-Host "  Processed $counter/$($allTitles.Count)..." -NoNewline
            Write-Host "`r" -NoNewline
        }
        $counter++
    }
    
    Write-Host "  Valid URLs found: $($validPdfs.Count)    " -ForegroundColor Green
    Write-Host "  Not found: $notFound" -ForegroundColor Yellow
    
    $globalStats.TotalFound += $validPdfs.Count
    $globalStats.TotalNotFound += $notFound
    
    # Step 3: Download
    Write-Host ""
    Write-Host "Step 3: Downloading PDFs..." -ForegroundColor Cyan
    
    $successCount = 0
    $errorCount = 0
    $counter = 1
    
    foreach ($pdf in $validPdfs) {
        try {
            $outputPath = Join-Path $yearFolder $pdf.Filename
            
            # Skip if already exists
            if (Test-Path $outputPath) {
                $successCount++
                $counter++
                continue
            }
            
            Invoke-WebRequest -Uri $pdf.Url -OutFile $outputPath -UseBasicParsing -TimeoutSec 30
            $successCount++
            
            if ($counter % 10 -eq 0) {
                Write-Host "  Downloaded $counter/$($validPdfs.Count)..." -NoNewline
                Write-Host "`r" -NoNewline
            }
            
            Start-Sleep -Milliseconds 300
        }
        catch {
            $errorCount++
        }
        
        $counter++
    }
    
    Write-Host "  Successfully downloaded: $successCount PDFs    " -ForegroundColor Green
    if ($errorCount -gt 0) {
        Write-Host "  Failed: $errorCount" -ForegroundColor Red
    }
    
    $globalStats.TotalDownloaded += $successCount
    $globalStats.TotalFailed += $errorCount
    
    # Year summary
    $files = Get-ChildItem -Path $yearFolder -Filter "*.pdf"
    if ($files) {
        $totalSize = ($files | Measure-Object -Property Length -Sum).Sum / 1MB
        Write-Host "  Total size: $([math]::Round($totalSize, 2)) MB" -ForegroundColor Cyan
    }
}

# Final Summary
Write-Host ""
Write-Host ""
Write-Host ("=" * 70) -ForegroundColor Green
Write-Host "DOWNLOAD COMPLETE" -ForegroundColor Green
Write-Host ("=" * 70) -ForegroundColor Green
Write-Host ""
Write-Host "Summary:" -ForegroundColor Cyan
Write-Host "  Valid PDFs found: $($globalStats.TotalFound)" -ForegroundColor Green
Write-Host "  Successfully downloaded: $($globalStats.TotalDownloaded)" -ForegroundColor Green
Write-Host "  Failed downloads: $($globalStats.TotalFailed)" -ForegroundColor $(if($globalStats.TotalFailed -gt 0){"Yellow"}else{"Green"})
Write-Host "  Not found on server: $($globalStats.TotalNotFound)" -ForegroundColor Yellow
Write-Host ""

$allFiles = Get-ChildItem -Path $dataPath -Filter "*.pdf" -Recurse
if ($allFiles) {
    $totalSize = ($allFiles | Measure-Object -Property Length -Sum).Sum / 1MB
    Write-Host "Total files in data folder: $($allFiles.Count)" -ForegroundColor Cyan
    Write-Host "Total size: $([math]::Round($totalSize, 2)) MB" -ForegroundColor Cyan
}

Write-Host ""
Write-Host "Location: $(Resolve-Path $dataPath)" -ForegroundColor Cyan
Write-Host ""
