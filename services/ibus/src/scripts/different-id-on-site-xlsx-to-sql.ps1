# Script to convert Excel data to SQL-friendly format

# Check if ImportExcel module is installed, if not - install it
if (-not (Get-Module -ListAvailable -Name ImportExcel)) {
    Write-Host "ImportExcel module not found. Installing..."
    Install-Module -Name ImportExcel -Force -Scope CurrentUser
}

# Get the full path of the input file
$inputFile = $args[0]
if (-not $inputFile) {
    $inputFile = Read-Host "Please enter the full path to the Excel file"
}

# Validate that the input file exists
if (-not (Test-Path $inputFile)) {
    Write-Host "Error: File not found - $inputFile" -ForegroundColor Red
    exit 1
}

# Generate output filename
$outputFile = "$inputFile-out.txt"

try {
    # Import data from Excel
    $data = Import-Excel -Path $inputFile

    # Transform data to SQL format
    $sqlFormatData = @()
    foreach ($row in $data) {
        # Assuming columns are named appropriately in the Excel file
        # Adjust these property names to match your actual column names
        $subscriptionName = $row.SubscriptionName
        $currentId = $row.CurrentId
        $newId = $row.NewId

        # Format the row in SQL tuple format
        $formattedRow = "('$subscriptionName', $currentId, $newId),"
        $sqlFormatData += $formattedRow
    }

    # Remove the trailing comma from the last line
    if ($sqlFormatData.Count -gt 0) {
        $sqlFormatData[$sqlFormatData.Count - 1] = $sqlFormatData[$sqlFormatData.Count - 1].TrimEnd(',')
    }

    # Write to output file
    $sqlFormatData | Out-File -FilePath $outputFile -Encoding utf8

    Write-Host "Conversion completed. Output saved to: $outputFile" -ForegroundColor Green
}
catch {
    Write-Host "Error processing file: $_" -ForegroundColor Red
    exit 1
}