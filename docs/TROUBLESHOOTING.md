# Troubleshooting Guide

## Common Issues and Solutions

### 1. No PDFs Downloaded Despite Titles Found

**Symptom**: Script finds titles on listing page but downloads 0 PDFs

**Causes**:
- PDFs not actually available on server (returns 404)
- School name variations not matching actual PDF filenames
- Title parsing regex not matching

**Solutions**:
1. Test manually with a known working year (e.g., 2025)
2. Check if school name variations are comprehensive enough
3. Verify title format matches one of the supported patterns

**Example Test**:
```powershell
# Test a specific PDF URL
$url = "https://www.testpapersfree.com/pdfs/P3_English_2025_WA1_acsjunior.pdf"
Invoke-WebRequest -Uri $url -Method Head
# Should return HTTP 200 if PDF exists
```

### 2. Title Parsing Fails

**Symptom**: Script skips many titles, low "Valid URLs found" count

**Causes**:
- New title format not covered by existing regex patterns
- Extra whitespace or special characters in titles

**Solutions**:
1. Check actual titles on website
2. Add new regex pattern to `title-parser.ps1`
3. Test with sample titles

**Example**:
```powershell
# Test title parsing
. .\scripts\lib\title-parser.ps1
$title = "P3 English 2025 WA1 - ACS Junior"
$result = Parse-TestPaperTitle -Title $title
$result
# Should return hashtable with Level, Subject, Year, Type, School
```

### 3. Rate Limiting / IP Blocked

**Symptom**: Script times out or gets 429/403 errors

**Causes**:
- Too many requests too quickly
- Server blocking automated access

**Solutions**:
1. Increase delay between requests (500ms → 1000ms)
2. Run during off-peak hours
3. Use VPN or different IP address
4. Reduce concurrency

**Code Fix**:
```powershell
# In download-testpapers.ps1, increase sleep time:
Start-Sleep -Milliseconds 1000  # Instead of 300
```

### 4. PowerShell Execution Policy

**Symptom**: Cannot run scripts, "execution policy" error

**Solution**:
```powershell
# Check current policy
Get-ExecutionPolicy

# Set to allow local scripts
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned

# Or run with bypass
powershell -ExecutionPolicy Bypass -File .\scripts\download-testpapers.ps1
```

### 5. Module Import Errors

**Symptom**: "Function not found" or "Cannot find path"

**Causes**:
- Helper functions not loading from lib/ folder
- Incorrect relative paths

**Solutions**:
1. Ensure lib files exist in `scripts\lib\`
2. Use absolute paths if relative fail
3. Check file encoding (should be UTF-8)

**Code Fix**:
```powershell
# Use absolute paths
$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$scriptRoot\lib\url-variations.ps1"
. "$scriptRoot\lib\title-parser.ps1"
```

### 6. Download Incomplete

**Symptom**: Script stops mid-download or fewer files than expected

**Causes**:
- Network timeout
- Server error
- Disk space full

**Solutions**:
1. Re-run script (it skips existing files)
2. Check disk space
3. Increase timeout values
4. Check specific year/subject that failed

### 7. School Name Not Found

**Symptom**: Specific schools always return 404

**Cause**: School name variation not in list

**Solution**: Add manual mapping

```powershell
# In url-variations.ps1, add specific mappings:
$knownMappings = @{
    "St. Andrew's" = "standrews"
    "CHIJ (Katong)" = "chijkatong"
}

if ($knownMappings.ContainsKey($SchoolName)) {
    $variations += $knownMappings[$SchoolName]
}
```

### 8. Slow Performance

**Symptom**: Script takes very long to complete

**Causes**:
- Testing too many variations per school
- Network latency
- Server response time

**Solutions**:
1. Optimize variation generation (test most common first)
2. Implement caching for successful patterns
3. Use parallel processing (with caution for rate limiting)

### 9. Wrong Files Downloaded

**Symptom**: PDFs don't match expected titles

**Cause**: Title parsing extracted wrong components

**Solution**: Verify parsing logic

```powershell
# Debug title parsing
$title = "Problematic Title Here"
$parsed = Parse-TestPaperTitle -Title $title
Write-Host "Level: $($parsed.Level)"
Write-Host "Subject: $($parsed.Subject)"
Write-Host "Year: $($parsed.Year)"
Write-Host "Type: $($parsed.Type)"
Write-Host "School: $($parsed.School)"
```

### 10. Git Issues (Large Files)

**Symptom**: Cannot push to GitHub due to file size

**Solution**: Use Git LFS or exclude PDFs

```bash
# Add to .gitignore
data/**/*.pdf

# Or use Git LFS
git lfs install
git lfs track "data/**/*.pdf"
git add .gitattributes
```

## Debugging Tips

### Enable Verbose Output

```powershell
$VerbosePreference = "Continue"
.\download-testpapers.ps1 -Website testpapersfree -Level P3 -Year 2025 -Verbose
```

### Test Individual Components

```powershell
# Test URL variations
. .\scripts\lib\url-variations.ps1
Get-SchoolNameVariations -SchoolName "Catholic High"

# Test title parsing
. .\scripts\lib\title-parser.ps1
Parse-TestPaperTitle -Title "P3 English 2025 WA1 - Catholic High"

# Test single URL
$url = "https://www.testpapersfree.com/pdfs/P3_English_2025_WA1_catholic.pdf"
Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing
```

### Check Network Connectivity

```powershell
# Test base URL
Test-NetConnection -ComputerName www.testpapersfree.com -Port 443

# Test with curl
curl -I https://www.testpapersfree.com/pdfs/P3_English_2025_WA1_acsjunior.pdf
```

## Getting Help

1. Check `docs/WEBSITE_ANALYSIS.md` for website-specific info
2. Review `config/testpapersfree.json` for configuration
3. Examine download logs in console output
4. Test with a small sample (1 year, 1 page) before full run

## Reporting Issues

When reporting issues, include:
1. PowerShell version (`$PSVersionTable`)
2. Full command used
3. Error messages (full text)
4. Sample titles that failed
5. Year and level being downloaded

## Last Updated

2026-06-04
