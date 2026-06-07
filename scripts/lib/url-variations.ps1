# URL Variations Generator
# Generates all possible school name variations for PDF URL testing

function Get-SchoolNameVariations {
    <#
    .SYNOPSIS
    Generates all possible variations of a school name for URL testing
    
    .DESCRIPTION
    School names in titles don't directly match PDF filenames.
    This function generates multiple variations to test.
    
    .PARAMETER SchoolName
    The school name as it appears in the title (e.g., "Catholic High", "ACS Junior")
    
    .EXAMPLE
    Get-SchoolNameVariations -SchoolName "Catholic High"
    Returns: catholic, catholichigh, catholic_high, high
    
    .EXAMPLE
    Get-SchoolNameVariations -SchoolName "Singapore Chinese Girls"
    Returns: singaporechinesegirls, singapore_chinese_girls, singapore, girls, etc.
    #>
    
    param(
        [Parameter(Mandatory=$true)]
        [string]$SchoolName
    )
    
    $variations = @()
    $cleanName = $SchoolName.Trim()
    $words = $cleanName -split '\s+'
    
    # Variation 1: All words together, no separator, lowercase
    $variations += ($words -join '').ToLower()
    
    # Variation 2: All words with underscore, lowercase
    $variations += ($words -join '_').ToLower()
    
    # Variation 3: Each individual word, lowercase
    foreach ($word in $words) {
        $variations += $word.ToLower()
    }
    
    # Variation 4: All words except first (for "ACS Junior" -> "junior")
    if ($words.Count -gt 1) {
        $variations += (($words[1..($words.Count-1)]) -join '').ToLower()
        $variations += (($words[1..($words.Count-1)]) -join '_').ToLower()
    }
    
    # Variation 5: All words except last (for "Catholic High" -> "catholic")
    if ($words.Count -gt 1) {
        $variations += (($words[0..($words.Count-2)]) -join '').ToLower()
        $variations += (($words[0..($words.Count-2)]) -join '_').ToLower()
    }
    
    # Variation 6: First and last word only (for multi-word names)
    if ($words.Count -gt 2) {
        $variations += ($words[0] + $words[-1]).ToLower()
        $variations += ($words[0] + '_' + $words[-1]).ToLower()
    }
    
    # Return unique variations only
    return $variations | Select-Object -Unique
}

# Export function
Export-ModuleMember -Function Get-SchoolNameVariations
