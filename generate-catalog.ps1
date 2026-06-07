# Script to generate papers catalog
cd C:\github-repos\testpapers-downloader

# Get all PDFs and create catalog
$papers = Get-ChildItem -Path "data\testpapersfree" -Recurse -Filter *.pdf | ForEach-Object {
    # Extract metadata from filename
    $filename = $_.Name
    if ($filename -match "^P(\d+)_(\w+)_(\d+)_(\w+)_(.+)\.pdf$") {
        $level = "P$($matches[1])"
        $subject = $matches[2]
        $year = $matches[3]
        $type = $matches[4]
        $school = $matches[5] -replace '_', ' ' -replace '([A-Z])', ' $1'
        $school = (Get-Culture).TextInfo.ToTitleCase($school.Trim())
        
        # Get relative path for web
        $relativePath = $_.FullName.Replace((Get-Location).Path + '\', '').Replace('\', '/')
        
        [PSCustomObject]@{
            filename = $filename
            path = $relativePath
            level = $level
            subject = $subject
            year = $year
            type = $type
            school = $school
            sizeKB = [math]::Round($_.Length / 1KB, 2)
        }
    }
}

# Sort papers
$sortedPapers = $papers | Sort-Object @{Expression={$_.year}; Descending=$true}, subject, type, school

# Convert to JSON and save
$sortedPapers | ConvertTo-Json -Depth 3 | Out-File -FilePath "papers-catalog.json" -Encoding UTF8

Write-Host "Generated catalog with $($sortedPapers.Count) papers"
Write-Host "Breakdown by subject:"
$sortedPapers | Group-Object subject | ForEach-Object { Write-Host "   $($_.Name): $($_.Count) papers" }
