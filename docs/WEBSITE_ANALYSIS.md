# Website Analysis - TestPapersFree.com

## Overview

**URL**: https://www.testpapersfree.com  
**Last Analyzed**: 2026-06-04  
**Status**: Active and functional

## Structure

### Main Categories

1. **Primary School** (`/index.php`, various level pages like `/p3/`)
2. **Secondary School** (`/secondary/index.php`)
3. **Junior College** (`/junior-college/index.php`)

### Primary School Levels

- P1 (`/p1/`)
- P2 (`/p2/`)
- P3 (`/p3/`)
- P4 (`/p4/`)
- P5 (`/p5/`)
- P6 (`/p6/`)

## Listing Page Structure

### URL Format

```
https://www.testpapersfree.com/p3/
  ?level=P3
  &year=2025
  &subject=%25          # %25 = all subjects, or specific: English, Chinese, Maths, Science
  &type=%25             # %25 = all types, or specific: WA1, WA2, WA3, SA2, CA1, CA2, SA1
  &school=%25           # %25 = all schools
  &Submit=Show+Test+Papers
  &page=2               # Optional, for pagination
```

### HTML Structure

Test papers are listed in a table:

```html
<table class="alt">
  <tr>
    <td><a href="../show.php?testpaperid=91330">P3 English 2025 WA1 - ACS Junior</a></td>
    <td>
      <form action="../show.php?testpaperid=91330" method="post">
        <input type="hidden" name="testpaperid" value="91330"/>
        <input type="submit" value="  Download testpaper  "/>
      </form>
    </td>
  </tr>
</table>
```

### Pagination

- Pages are numbered: page=1, page=2, page=3, etc.
- Typical: 25 papers per page
- Detection: Look for `page={N+1}` link in HTML
- Stop when no more page links found

## PDF URLs

### Direct PDF Access

PDFs are directly accessible at:

```
https://www.testpapersfree.com/pdfs/{filename}.pdf
```

### Filename Format

```
{Level}_{Subject}_{Year}_{Type}_{school}.pdf
```

**Examples:**
- `P3_English_2025_WA1_acsjunior.pdf`
- `P3_Maths_2024_SA2_catholic.pdf`
- `P3_Science_2022_WA3_rafflesgirls.pdf`

### School Name Mapping

**CRITICAL**: School names in titles DO NOT directly map to PDF filenames!

| Title | PDF Filename Part |
|-------|------------------|
| ACS Junior | acsjunior |
| Catholic High | catholic |
| Raffles Girls | rafflesgirls |
| Methodist Girls | methodistgirls |
| Singapore Chinese Girls | singaporechinesegirls |
| Maha Bodhi | mahabodhi |
| Henry Park | henrypark |
| Tao Nan | taonan |
| Red Swastika | redswastika |

**Pattern**: 
- Remove all spaces
- Convert to lowercase
- Sometimes drop last word (e.g., "Catholic High" → "catholic")
- Must test multiple variations

## Title Formats Over Years

### Modern Format (2022-2025)

```
P{Level} {Subject} {Year} {Type} - {School}
```

**Example**: `P3 English 2025 WA1 - ACS Junior`

**Parsed**:
- Level: P3
- Subject: English
- Year: 2025
- Type: WA1
- School: ACS Junior

### Older Format (2016-2021)

```
Primary {Level} {Subject} {Type} {Year} - {School}
```

**Example**: `Primary 3 Chinese CA1 2016 - Singapore Chinese Girls`

**Parsed**:
- Level: P3 (converted from "Primary 3")
- Subject: Chinese
- Type: CA1
- Year: 2016
- School: Singapore Chinese Girls

**KEY DIFFERENCE**: Type and Year are swapped!

## Assessment Types

### Primary School (New System)

- **WA1**: Weighted Assessment 1 (formerly CA1)
- **WA2**: Weighted Assessment 2 (formerly SA1)
- **WA3**: Weighted Assessment 3 (formerly CA2)
- **SA2**: Semestral Assessment 2

### Primary School (Old System)

- **CA1**: Continual Assessment 1
- **SA1**: Semestral Assessment 1
- **CA2**: Continual Assessment 2
- **SA2**: Semestral Assessment 2

## Data Availability by Year

| Year | Papers Listed | PDFs Available | Notes |
|------|--------------|----------------|-------|
| 2016 | Yes (117 titles) | ❌ No | 404 errors |
| 2017 | Yes (116 titles) | ❌ No | 404 errors |
| 2018 | Yes (115 titles) | ❌ No | 404 errors |
| 2019 | Yes (134 titles) | ⚠️ Partial | Only 1 PDF found |
| 2020 | Yes | ✅ Yes | 14 PDFs |
| 2021 | Yes | ❌ No | 404 errors |
| 2022 | Yes | ✅ Yes | 50 PDFs |
| 2023 | Yes | ❌ No | 404 errors |
| 2024 | Yes | ✅ Yes | 106 PDFs |
| 2025 | Yes | ✅ Yes | 165 PDFs |

**Conclusion**: Only recent years (2019-2025, excluding 2021/2023) have actual PDFs on server.

## Download Strategy

### Algorithm

1. **Fetch listing page** with filters
2. **Extract titles** from `<a href="../show.php?testpaperid=...">` links
3. **Handle pagination** until no more pages
4. **Parse each title** using appropriate regex pattern
5. **Generate school name variations** (10+ per school)
6. **Test each variation** with HTTP HEAD request
7. **Download** when valid URL found (HTTP 200)
8. **Skip** if all variations return 404

### Rate Limiting

- 200-500ms delay between PDF requests
- 15 second timeout for listing pages
- 5 second timeout for PDF HEAD requests
- 30 second timeout for PDF downloads

### Error Handling

- **404**: Try next variation, or skip if all fail
- **Timeout**: Retry once, then skip
- **Network error**: Log and continue

## Extending to Other Levels

### Secondary School

- URL: `/secondary/`
- Levels: S1, S2, S3, S4, O-Level
- Similar structure to primary

### Junior College

- URL: `/junior-college/`
- Levels: A-Level
- Assessment: Prelims mainly

## Notes for Future Implementation

1. **URL discovery is trial-and-error**: No API or sitemap, must test variations
2. **Years are inconsistent**: Don't assume all listed years have PDFs
3. **Rate limiting is important**: Be respectful to server
4. **Resume capability**: Check for existing files before downloading
5. **Logging**: Track which variations work for each school
6. **Database**: Consider storing successful URL patterns for future runs

## Related Websites

Other similar websites (not yet analyzed):
- sgexamfree.com
- testpapersfree.sg
- freemoeexam.com

## Last Updated

2026-06-04
