$ErrorActionPreference = 'Stop'
$work = Join-Path $env:RUNNER_TEMP 'sql-folding-host'
$media = Join-Path $work 'media'
$null = New-Item -ItemType Directory -Path $media -Force
$bootstrap = Join-Path $work 'SQL2025-SSEI-EntDev.exe'
$url = 'https://download.microsoft.com/download/4ba126fc-a6a0-4810-80e9-c0182d3e1f62/SQL2025-SSEI-EntDev.exe'
Invoke-WebRequest -Uri $url -OutFile $bootstrap
if ((Get-FileHash $bootstrap -Algorithm SHA256).Hash -ne '20dc88a334b8e9344042f3b8780b803bd3ae40c5e38b7da0a13384b8ea5c1ccd') {
    throw 'Unexpected Microsoft installer SHA-256.'
}
if ((Get-AuthenticodeSignature $bootstrap).Status -ne 'Valid') {
    throw 'Microsoft installer signature is invalid.'
}
$downloadOptions = @('/ACTION=Download', '/MEDIATYPE=ISO', "/MEDIAPATH=`"$media`"", '/QUIET', '/IACCEPTSQLSERVERLICENSETERMS')
$downloader = Start-Process -FilePath $bootstrap -ArgumentList $downloadOptions -Wait -PassThru
$iso = @(Get-ChildItem $media -Filter '*.iso' -Recurse -File)
if ($iso.Count -ne 1) {
    Write-Host "Media downloader process exit code: $($downloader.ExitCode)"
    Get-ChildItem $media -Recurse | Select-Object Name, Length | Format-Table | Out-String | Write-Host
    throw "Expected one Enterprise Developer ISO, found $($iso.Count)."
}
$volume = Mount-DiskImage -ImagePath $iso[0].FullName -PassThru | Get-Volume
$setup = "$($volume.DriveLetter):\setup.exe"
if ((Get-AuthenticodeSignature $setup).Status -ne 'Valid') { throw 'SQL Server setup signature is invalid.' }
$user = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
try {
    $options = @(
        '/Q', '/ACTION=Install', '/FEATURES=SQLENGINE,AS', '/ASSERVERMODE=TABULAR',
        '/INSTANCENAME=LABPQ', "/SQLSYSADMINACCOUNTS=`"$user`"", "/ASSYSADMINACCOUNTS=`"$user`"",
        '/TCPENABLED=0', '/NPENABLED=0', '/BROWSERSVCSTARTUPTYPE=Automatic',
        '/UpdateEnabled=False', '/INDICATEPROGRESS', '/IACCEPTSQLSERVERLICENSETERMS'
    )
    $process = Start-Process -FilePath $setup -ArgumentList $options -NoNewWindow -Wait -PassThru
    if ($null -ne $process.ExitCode -and $process.ExitCode -notin @(0, 3010)) { throw "Microsoft SQL Server setup returned $($process.ExitCode)." }
}
finally {
    Dismount-DiskImage -ImagePath $iso[0].FullName
}
Get-Service -Name 'MSSQL$LABPQ', 'MSOLAP$LABPQ', 'SQLBrowser'
Install-Module SqlServer -Repository PSGallery -RequiredVersion 22.4.5.1 -Scope CurrentUser -Force -AllowClobber
