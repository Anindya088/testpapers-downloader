# Shared helpers for crawling extra paper sources
$ProgressPreference = 'SilentlyContinue'

function Get-Html([string]$Url) {
    for ($i = 1; $i -le 3; $i++) {
        try {
            $r = Invoke-WebRequest $Url -UseBasicParsing -TimeoutSec 30
            $b = $r.RawContentStream.ToArray()
            # Some sgtestpaper pages are UTF-16 with a BOM
            if ($b.Length -gt 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return [Text.Encoding]::Unicode.GetString($b) }
            return [Text.Encoding]::UTF8.GetString($b)
        } catch { Start-Sleep -Seconds $i }
    }
    return $null
}

function Get-Links([string]$Html, [string]$Base) {
    if (-not $Html) { return @() }
    [regex]::Matches($Html, '(?i)(?:href|src)\s*=\s*["'']([^"'']+)["'']') | ForEach-Object {
        $h = [System.Net.WebUtility]::HtmlDecode($_.Groups[1].Value)
        try { [Uri]::new([Uri]$Base, $h).AbsoluteUri } catch { }
    } | Select-Object -Unique
}
