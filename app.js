// PDF catalog will be loaded dynamically
let allPapers = [];
let filteredPapers = [];

// Parse PDF filename to extract metadata
function parsePDFFilename(filename) {
    // Format: P3_Subject_Year_Type_School.pdf
    const match = filename.match(/^P(\d+)_(\w+)_(\d+)_(\w+)_(.+)\.pdf$/i);
    if (match) {
        return {
            level: `P${match[1]}`,
            subject: match[2],
            year: match[3],
            type: match[4],
            school: match[5]
                .replace(/_/g, ' ')
                .replace(/([A-Z])/g, ' $1')
                .trim()
                .split(' ')
                .map(word => word.charAt(0).toUpperCase() + word.slice(1).toLowerCase())
                .join(' ')
        };
    }
    return null;
}

// Format file size
function formatFileSize(kb) {
    if (kb < 1024) {
        return `${kb.toFixed(0)} KB`;
    }
    return `${(kb / 1024).toFixed(2)} MB`;
}

// Load papers from catalog
async function loadPapers() {
    try {
        const response = await fetch('papers-catalog.json');
        const data = await response.json();
        // Defensive: drop entries that point at the same paper
        const seen = new Set();
        allPapers = data.filter(p => {
            const key = `${p.level}|${p.subject}|${p.year}|${p.type}|${p.school}`.toLowerCase();
            if (seen.has(key)) return false;
            seen.add(key);
            return true;
        });
        filteredPapers = [...allPapers];
        
        // Populate year filter
        const years = [...new Set(allPapers.map(p => p.year))].sort((a, b) => b - a);
        const yearFilter = document.getElementById('year-filter');
        years.forEach(year => {
            const option = document.createElement('option');
            option.value = year;
            option.textContent = year;
            yearFilter.appendChild(option);
        });
        
        // Update statistics
        updateStatistics();
        
        // Display all papers
        displayPapers();
        
        // Hide loading indicator
        document.getElementById('loading').style.display = 'none';
    } catch (error) {
        console.error('Error loading papers:', error);
        document.getElementById('loading').innerHTML = '<p>❌ Error loading papers. Please refresh the page.</p>';
    }
}

// Update statistics
function updateStatistics() {
    const uniqueYears = new Set(allPapers.map(p => p.year));
    const uniqueSchools = new Set(allPapers.map(p => p.school));
    
    document.getElementById('total-papers').textContent = allPapers.length;
    document.getElementById('total-years').textContent = uniqueYears.size;
    document.getElementById('total-schools').textContent = uniqueSchools.size;
}

// Display papers in grid
function displayPapers() {
    const grid = document.getElementById('papers-grid');
    const noResults = document.getElementById('no-results');
    const resultsCount = document.getElementById('results-count');
    
    grid.innerHTML = '';
    
    if (filteredPapers.length === 0) {
        noResults.style.display = 'block';
        resultsCount.textContent = 'No papers found';
        return;
    }
    
    noResults.style.display = 'none';
    resultsCount.textContent = `Showing ${filteredPapers.length} of ${allPapers.length} papers`;
    
    filteredPapers.forEach(paper => {
        const card = createPaperCard(paper);
        grid.appendChild(card);
    });
}

// Create paper card element
function createPaperCard(paper) {
    const card = document.createElement('div');
    card.className = 'paper-card';
    
    const subjectClass = paper.subject.toLowerCase();
    
    card.innerHTML = `
        <div class="paper-header">
            <span class="subject-badge ${subjectClass}">${paper.subject}</span>
            <span class="year-badge">${paper.year}</span>
        </div>
        <div class="paper-title">${paper.level} ${paper.subject} ${paper.type}</div>
        <div class="paper-details">
            <div class="paper-detail">
                <strong>🏫 School:</strong>
                <span>${paper.school}</span>
            </div>
            <div class="paper-detail">
                <strong>📝 Type:</strong>
                <span>${paper.type}</span>
            </div>
        </div>
        <div class="paper-footer">
            <span class="file-size">📄 ${formatFileSize(paper.sizeKB)}</span>
            <button class="view-btn" onclick="viewPDF('${paper.path}')">View PDF →</button>
        </div>
    `;
    
    // Make entire card clickable
    card.addEventListener('click', (e) => {
        if (!e.target.classList.contains('view-btn')) {
            viewPDF(paper.path);
        }
    });
    
    return card;
}

// View PDF in new tab
function viewPDF(path) {
    // GitHub Pages URL structure
    const baseUrl = window.location.origin + window.location.pathname.replace(/\/[^\/]*$/, '');
    const pdfUrl = `${baseUrl}/${path}`;
    window.open(pdfUrl, '_blank');
}

// Apply filters
function applyFilters() {
    const yearFilter = document.getElementById('year-filter').value;
    const subjectFilter = document.getElementById('subject-filter').value;
    const typeFilter = document.getElementById('type-filter').value;
    const searchText = document.getElementById('search-box').value.toLowerCase();
    
    filteredPapers = allPapers.filter(paper => {
        const matchYear = !yearFilter || paper.year === yearFilter;
        const matchSubject = !subjectFilter || paper.subject === subjectFilter;
        const matchType = !typeFilter || paper.type === typeFilter;
        const matchSearch = !searchText || paper.school.toLowerCase().includes(searchText);
        
        return matchYear && matchSubject && matchType && matchSearch;
    });
    
    displayPapers();
}

// Clear all filters
function clearFilters() {
    document.getElementById('year-filter').value = '';
    document.getElementById('subject-filter').value = '';
    document.getElementById('type-filter').value = '';
    document.getElementById('search-box').value = '';
    
    filteredPapers = [...allPapers];
    displayPapers();
}

// Event listeners
document.addEventListener('DOMContentLoaded', () => {
    // Load papers on page load
    loadPapers();
    
    // Filter event listeners
    document.getElementById('year-filter').addEventListener('change', applyFilters);
    document.getElementById('subject-filter').addEventListener('change', applyFilters);
    document.getElementById('type-filter').addEventListener('change', applyFilters);
    document.getElementById('search-box').addEventListener('input', applyFilters);
    document.getElementById('clear-filters').addEventListener('click', clearFilters);
});
