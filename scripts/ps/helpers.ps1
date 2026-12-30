# PharmaPilot helper functions. Load in each new terminal with:  . .\scripts\ps\helpers.ps1
$script:Org = "pharmapilot-dev"

function Show-Fields($obj, $org = $script:Org) {
  Write-Host "=== $obj ==="
  sf sobject describe --sobject $obj --target-org $org --json |
    ConvertFrom-Json | ForEach-Object { $_.result.fields } |
    Where-Object { $_.createable -eq $true } |
    Select-Object name, type,
      @{n='refTo';e={ $_.referenceTo -join ',' }},
      @{n='picklist';e={ ($_.picklistValues | Where-Object { $_.active } | ForEach-Object { $_.value }) -join '|' }} |
    Format-Table -AutoSize -Wrap | Out-String -Width 220
}

function Show-Picklist($obj, $field, $org = $script:Org) {
  sf sobject describe --sobject $obj --target-org $org --json | ConvertFrom-Json |
    ForEach-Object { $_.result.fields } | Where-Object { $_.name -eq $field } |
    ForEach-Object { $_.picklistValues | Where-Object { $_.active } | ForEach-Object { $_.value } }
}

Write-Host "PharmaPilot helpers loaded: Show-Fields, Show-Picklist"
