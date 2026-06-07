# Title Parser
# Parses test paper titles in different formats

function Parse-TestPaperTitle {
    <#
    .SYNOPSIS
    Parses test paper titles to extract components
    
    .DESCRIPTION
    Handles different title formats:
    - Modern: "P3 English 2025 WA1 - ACS Junior"
    - Older: "Primary 3 Chinese CA1 2016 - Singapore Chinese Girls"
    
    .PARAMETER Title
    The full title string from the website
    
    .OUTPUTS
    Hashtable with keys: Level, Subject, Year, Type, School
    Returns $null if parsing fails
    
    .EXAMPLE
    Parse-TestPaperTitle -Title "P3 English 2025 WA1 - ACS Junior"
    Returns: @{Level="P3"; Subject="English"; Year="2025"; Type="WA1"; School="ACS Junior"}
    
    .EXAMPLE
    Parse-TestPaperTitle -Title "Primary 3 Chinese CA1 2016 - Singapore Chinese Girls"
    Returns: @{Level="P3"; Subject="Chinese"; Year="2016"; Type="CA1"; School="Singapore Chinese Girls"}
    #>
    
    param(
        [Parameter(Mandatory=$true)]
        [string]$Title
    )
    
    $level = $null
    $subject = $null
    $year = $null
    $type = $null
    $school = $null
    
    # Pattern 1: Modern format "P3 English 2025 WA1 - ACS Junior"
    # Format: P[digit] [Subject] [Year] [Type] - [School]
    if ($Title -match '^P(\d+)\s+(\w+)\s+(\d+)\s+(\w+)\s*-\s*(.+)$') {
        $level = "P$($Matches[1])"
        $subject = $Matches[2]
        $year = $Matches[3]
        $type = $Matches[4]
        $school = $Matches[5].Trim()
        
        return @{
            Level = $level
            Subject = $subject
            Year = $year
            Type = $type
            School = $school
        }
    }
    
    # Pattern 2: Older format "Primary 3 Chinese CA1 2016 - Singapore Chinese Girls"
    # Format: Primary [digit] [Subject] [Type] [Year] - [School]
    # Note: Type and Year are swapped compared to modern format
    elseif ($Title -match '^Primary\s+(\d+)\s+(\w+)\s+(\w+)\s+(\d+)\s*-\s*(.+)$') {
        $level = "P$($Matches[1])"
        $subject = $Matches[2]
        $type = $Matches[3]
        $year = $Matches[4]
        $school = $Matches[5].Trim()
        
        return @{
            Level = $level
            Subject = $subject
            Year = $year
            Type = $type
            School = $school
        }
    }
    
    # Pattern 3: Variation with extra spaces "P3 English 2025 WA1 -  ACS Junior" (double space)
    elseif ($Title -match '^P(\d+)\s+(\w+)\s+(\d+)\s+(\w+)\s*-\s+(.+)$') {
        $level = "P$($Matches[1])"
        $subject = $Matches[2]
        $year = $Matches[3]
        $type = $Matches[4]
        $school = $Matches[5].Trim()
        
        return @{
            Level = $level
            Subject = $subject
            Year = $year
            Type = $type
            School = $school
        }
    }
    
    # Pattern 4: Secondary school format "S3 Physics 2024 SA1 - Raffles Institution"
    elseif ($Title -match '^S(\d+)\s+(\w+)\s+(\d+)\s+(\w+)\s*-\s*(.+)$') {
        $level = "S$($Matches[1])"
        $subject = $Matches[2]
        $year = $Matches[3]
        $type = $Matches[4]
        $school = $Matches[5].Trim()
        
        return @{
            Level = $level
            Subject = $subject
            Year = $year
            Type = $type
            School = $school
        }
    }
    
    # No pattern matched
    return $null
}

# Export function
Export-ModuleMember -Function Parse-TestPaperTitle
