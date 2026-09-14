<#
.SYNOPSIS
  Helper script to publish legal documents to a dedicated public GitHub repository.
#>

param(
    [string]$RepoUrl = "https://github.com/Pradeep3072/D-s-API-saver-terms-page.git",
    [string]$TargetDir = "$PSScriptRoot\legal_pages_export"
)

Write-Host "=== Setting up Legal Pages Export ===" -ForegroundColor Cyan

# 1. Clean / Create target directory
if (Test-Path $TargetDir) {
    Remove-Item -Recurse -Force $TargetDir
}
New-Item -ItemType Directory -Path $TargetDir | Out-Null

# 2. Copy static HTML files
Copy-Item "$PSScriptRoot\docs\index.html" -Destination "$TargetDir\index.html"
Copy-Item "$PSScriptRoot\docs\privacy_policy.html" -Destination "$TargetDir\privacy_policy.html"
Copy-Item "$PSScriptRoot\docs\terms_and_conditions.html" -Destination "$TargetDir\terms_and_conditions.html"

# 3. Create a clean README for the public repo
@"
# D's API Saver - Legal & Privacy Policy

This repository hosts the official Privacy Policy and Terms of Service for **D's API Saver** via GitHub Pages.

- **Website / Legal Center**: https://pradeep3072.github.io/D-s-API-saver-terms-page/
- **Privacy Policy**: https://pradeep3072.github.io/D-s-API-saver-terms-page/privacy_policy.html
- **Terms & Conditions**: https://pradeep3072.github.io/D-s-API-saver-terms-page/terms_and_conditions.html

Zero telemetry. Radical privacy. 100% offline-first.
"@ | Out-File -Encoding utf8 "$TargetDir\README.md"

Write-Host "Files exported to: $TargetDir" -ForegroundColor Green
Write-Host ""
Write-Host "To push this to your new public repository, run:" -ForegroundColor Yellow
Write-Host "  cd '$TargetDir'" -ForegroundColor White
Write-Host "  git init" -ForegroundColor White
Write-Host "  git branch -M main" -ForegroundColor White
Write-Host "  git add ." -ForegroundColor White
Write-Host "  git commit -m 'Initial commit: legal documents and privacy policy'" -ForegroundColor White
Write-Host "  git remote add origin $RepoUrl" -ForegroundColor White
Write-Host "  git push -u origin main" -ForegroundColor White
Write-Host ""
Write-Host "Then enable GitHub Pages under repo Settings -> Pages -> Deploy from branch (main / root)." -ForegroundColor Green
