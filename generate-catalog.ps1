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
        # Format school name properly
        $schoolRaw = $matches[5]
        
        # Common school name mappings
        $schoolMappings = @{
            'acsjunior' = 'ACS Junior'
            'acsprimary' = 'ACS Primary'
            'acs' = 'ACS'
            'rafflesgirls' = 'Raffles Girls'
            'raffles' = 'Raffles'
            'catholichigh' = 'Catholic High'
            'catholic' = 'Catholic'
            'methodistgirls' = 'Methodist Girls'
            'methodist' = 'Methodist'
            'marisstella' = 'Maris Stella'
            'aitong' = 'Ai Tong'
            'chij' = 'CHIJ'
            'mahabodhi' = 'Maha Bodhi'
            'nanhua' = 'Nan Hua'
            'nanyang' = 'Nanyang'
            'redswastika' = 'Red Swastika'
            'rosyth' = 'Rosyth'
            'stanthonys' = "St Anthony's"
            'sthildas' = "St Hilda's"
            'taonan' = 'Tao Nan'
            'temasek' = 'Temasek'
            'angmokio' = 'Ang Mo Kio'
        }
        
        # Check if we have a mapping
        if ($schoolMappings.ContainsKey($schoolRaw)) {
            $school = $schoolMappings[$schoolRaw]
        } else {
            # Fallback: replace underscores and title case
            $school = $schoolRaw -replace '_', ' '
            $school = (Get-Culture).TextInfo.ToTitleCase($school)
        }
        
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
