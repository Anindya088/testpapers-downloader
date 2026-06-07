# Test Papers Downloader

Automated downloader for Singapore school test papers from various educational websites.

## Overview

This repository contains scripts to automatically download Primary, Secondary, and JC test papers from Singapore educational websites. The scripts intelligently handle:
- Multiple URL naming variations for school names
- Different title formats across years
- Pagination across multiple pages
- Bulk downloads for multiple years

## Repository Structure

```
testpapers-downloader/
├── README.md                 # This file
├── scripts/                  # PowerShell scripts for downloading
│   ├── download-testpapers.ps1        # Main unified downloader
│   └── lib/                           # Helper functions
├── data/                     # Downloaded PDFs (organized by website and year)
│   └── testpapersfree/      # Papers from testpapersfree.com
│       ├── P3_2016/
│       ├── P3_2017/
│       └── ...
├── config/                   # Configuration files for different websites
│   └── testpapersfree.json
└── docs/                     # Additional documentation
    ├── WEBSITE_ANALYSIS.md   # Analysis of website structures
    └── TROUBLESHOOTING.md    # Common issues and solutions
```

## Current Status

### TestPapersFree.com
- **Website**: https://www.testpapersfree.com
- **Level**: Primary 3 (P3)
- **Years**: 2016-2025 (10 years)
- **Downloaded**: 336 files (137.91 MB)
- **Available Years**: 2019, 2020, 2022, 2024, 2025
- **Unavailable Years**: 2016-2018, 2021, 2023 (listed on website but PDFs not on server)

#### Breakdown by Subject (available years only):
- English: 83 files
- Science: 114 files
- Maths: 82 files
- Chinese: 57 files

#### Breakdown by Year:
- 2019: 1 file (0.85 MB)
- 2020: 14 files (12.61 MB)
- 2022: 50 files (39.93 MB)
- 2024: 106 files (28.52 MB)
- 2025: 165 files (56 MB)

## Quick Start

### Download Test Papers for All Years (2016-2025)

```powershell
cd C:\github-repos\testpapers-downloader\scripts
.\download-testpapers.ps1 -Website testpapersfree -Level P3 -YearStart 2016 -YearEnd 2025
```

### Download Test Papers for a Single Year

```powershell
.\download-testpapers.ps1 -Website testpapersfree -Level P3 -Year 2025
```

### Download Specific Subject Only

```powershell
.\download-testpapers.ps1 -Website testpapersfree -Level P3 -Year 2025 -Subject English
```

## How It Works

### Website Structure (TestPapersFree.com)

#### Listing Pages
- **Base URL**: `https://www.testpapersfree.com/p3/`
- **Query Format**: `?level=P3&year=2025&subject=%25&type=%25&school=%25&Submit=Show+Test+Papers`
- **Pagination**: `&page=2`, `&page=3`, etc.

#### PDF URLs
- **Base URL**: `https://www.testpapersfree.com/pdfs/`
- **Format**: `P3_[Subject]_[Year]_[Type]_[school].pdf`
- **Example**: `P3_English_2025_WA1_acsjunior.pdf`

### Title Formats

The website uses different title formats across years:

**Modern Format (2022-2025)**:
```
P3 English 2025 WA1 - ACS Junior
P3 Maths 2024 SA2 - Catholic High
```

**Older Format (2016-2021)**:
```
Primary 3 Chinese CA1 2016 - Singapore Chinese Girls
Primary 3 Science SA2 2018 - Raffles Girls
```

### School Name Variations

School names in titles don't directly match PDF filenames. The script tests multiple variations:

| Title | PDF Variations Tested |
|-------|----------------------|
| Catholic High | catholic, catholichigh, catholic_high, high |
| ACS Junior | acsjunior, acs_junior, acs, junior |
| Raffles Girls | rafflesgirls, raffles_girls, raffles, girls |
| Methodist Girls | methodistgirls, methodist_girls, methodist, girls |

The script tests all variations and uses the first one that returns a valid PDF (HTTP 200).

## Key Insights

### Why Some Years Have No Files

Years 2016-2018, 2021, and 2023 show test papers on the website listing pages, but the actual PDF files return 404 errors. This indicates:
- PDFs were removed from the server
- Different URL structure was used (not discovered)
- Older papers may be behind authentication or paywall

### URL Discovery Algorithm

1. **Fetch listing page** for the year
2. **Extract all titles** from pagination
3. **Parse titles** to extract: Level, Subject, Year, Type, School Name
4. **Generate school name variations** (10+ variations per school)
5. **Test each PDF URL** with HTTP HEAD request
6. **Download** when valid URL found (HTTP 200)
7. **Skip** if all variations return 404

### Performance Considerations

- **Rate limiting**: 200-500ms delay between requests
- **Timeouts**: 15-20 seconds for page requests, 5 seconds for PDF HEAD requests
- **Parallel testing**: School name variations tested sequentially (to avoid rate limits)
- **Resume capability**: Checks for existing files before downloading

## Configuration

### Website Configuration (config/testpapersfree.json)

```json
{
  "name": "TestPapersFree.com",
  "base_url": "https://www.testpapersfree.com",
  "listing_url_template": "{base_url}/{level_lower}/?level={level}&year={year}&subject=%25&type=%25&school=%25&Submit=Show+Test+Papers",
  "pdf_url_template": "{base_url}/pdfs/{level}_{subject}_{year}_{type}_{school}.pdf",
  "levels": ["P1", "P2", "P3", "P4", "P5", "P6"],
  "subjects": ["English", "Chinese", "Maths", "Science"],
  "types": ["WA1", "WA2", "WA3", "SA2", "CA1", "CA2", "SA1"],
  "title_patterns": [
    "^P(\\d+)\\s+(\\w+)\\s+(\\d+)\\s+(\\w+)\\s*-\\s*(.+)$",
    "^Primary\\s+(\\d+)\\s+(\\w+)\\s+(\\w+)\\s+(\\d+)\\s*-\\s*(.+)$"
  ]
}
```

## Extending to Other Websites

To add support for a new website:

1. **Analyze the website structure**
   - Listing page URL format
   - PDF URL format
   - Title format
   - Pagination pattern

2. **Create configuration** in `config/[website-name].json`

3. **Test with small sample** (1 year, 1 page)

4. **Document findings** in `docs/WEBSITE_ANALYSIS.md`

5. **Run full download**

## Future Enhancements

- [ ] Add support for Secondary and JC levels
- [ ] Add support for other websites (sgexamfree.com, etc.)
- [ ] Implement parallel downloads with thread pool
- [ ] Add GUI for easier configuration
- [ ] Create database to track download history
- [ ] Add automatic retry logic for failed downloads
- [ ] Generate reports (PDFs by school, subject, year)

## Troubleshooting

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for common issues and solutions.

## License

This is a personal utility for educational purposes. Respect the terms of service of the websites you download from.

## Last Updated

2026-06-04
