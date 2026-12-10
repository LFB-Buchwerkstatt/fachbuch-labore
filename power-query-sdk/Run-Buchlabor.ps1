$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

if (-not $IsWindows) { throw 'PQTest requires Windows.' }

$version = '2.160.2'
$packageSha256 = '861e4e1dbc60f58b7a8cda5f5364baa9d218ac367f09ad53d4cefa4605151656'
$packageUrl = "https://api.nuget.org/v3-flatcontainer/microsoft.powerquery.sdktools/$version/microsoft.powerquery.sdktools.$version.nupkg"
$work = Join-Path ([IO.Path]::GetTempPath()) ('buchlabor-' + [Guid]::NewGuid())
$null = New-Item -ItemType Directory -Path $work

try {
    $package = Join-Path $work 'sdk.zip'
    Invoke-WebRequest -Uri $packageUrl -OutFile $package
    if ((Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash -ne $packageSha256) {
        throw 'The Microsoft Power Query SDK package checksum did not match.'
    }
    Expand-Archive -LiteralPath $package -DestinationPath $work
    $pqtest = Join-Path $work 'tools/PQTest.exe'
    $connector = Join-Path $PSScriptRoot 'Buchlabor.mez'
    $query = Join-Path $PSScriptRoot 'buchlabor.query.pq'
    $reports = Join-Path $work 'reports'
    $null = New-Item -ItemType Directory -Path $reports

    Write-Host "Buchlabor connector SHA-256 $((Get-FileHash -LiteralPath $connector).Hash)"
    Write-Host "Buchlabor query SHA-256 $((Get-FileHash -LiteralPath $query).Hash)"
    & $pqtest version
    if ($LASTEXITCODE -ne 0) { throw "PQTest version exited with $LASTEXITCODE." }

    $anonymous = & $pqtest credential-template --extension $connector --queryFile $query --authenticationKind Anonymous
    if ($LASTEXITCODE -ne 0) { throw "PQTest credential-template exited with $LASTEXITCODE." }
    $anonymous | & $pqtest set-credential --extension $connector --queryFile $query
    if ($LASTEXITCODE -ne 0) { throw "PQTest set-credential exited with $LASTEXITCODE." }

    & $pqtest run-test --extension $connector --queryFile $query --prettyPrint --trxReportPath $reports
    if ($LASTEXITCODE -ne 0) { throw "PQTest run-test exited with $LASTEXITCODE." }

    $files = @(Get-ChildItem -LiteralPath $reports -Filter '*.trx' -File -Recurse)
    if ($files.Count -ne 1) { throw 'Expected one native PQTest TRX report.' }
    [xml]$report = Get-Content -LiteralPath $files[0].FullName -Raw
    $results = $report.SelectNodes("//*[local-name()='UnitTestResult']")
    if ($results.Count -ne 1 -or $results[0].GetAttribute('outcome') -ne 'Passed') {
        throw 'The required native PQTest result did not pass.'
    }

    $manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'faelle.json') -Raw | ConvertFrom-Json
    Write-Host "$($manifest.prueffaelle.Count) Buchlabor cases passed the connector assertion."
    Write-Host "$($manifest.separate_aufrufe.Count) Sql.Database definitions require a desktop host."
}
finally {
    Remove-Item -LiteralPath $work -Recurse -Force
}
