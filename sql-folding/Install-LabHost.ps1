$ErrorActionPreference = 'Stop'
$work = Join-Path $env:RUNNER_TEMP 'sql-folding-host'
$null = New-Item -ItemType Directory -Path $work -Force
$iso = Join-Path $work 'SQLServer2025-x64-ENU-EntDev.iso'
$url = 'https://download.microsoft.com/download/dea8c210-c44a-4a9d-9d80-0c81578860c5/ENU/SQLServer2025-x64-ENU-EntDev.iso'
& curl.exe --fail --silent --show-error --location --retry 3 --output $iso $url
if ($LASTEXITCODE -ne 0) { throw "Microsoft Enterprise Developer ISO download failed with $LASTEXITCODE." }
if ((Get-Item -LiteralPath $iso).Length -ne 1265688576) { throw 'Unexpected Microsoft Enterprise Developer ISO size.' }
$hash = (Get-FileHash $iso -Algorithm SHA256).Hash
if ($hash -ne 'f78f869d44e8c2cbf93be16ce6ea52dd811636f046ded29e7a74dd1352134851') {
    throw 'Unexpected Microsoft Enterprise Developer ISO checksum.'
}
Write-Host "Microsoft Enterprise Developer ISO SHA-256 $hash"
$volume = Mount-DiskImage -ImagePath $iso -PassThru | Get-Volume
$setup = "$($volume.DriveLetter):\setup.exe"
$signature = Get-AuthenticodeSignature $setup
if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'Microsoft Corporation') {
    throw 'SQL Server setup does not have a valid Microsoft signature.'
}
$user = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
try {
    $options = @(
        '/Q', '/ACTION=Install', '/FEATURES=SQLENGINE,AS', '/ASSERVERMODE=TABULAR',
        '/INSTANCENAME=LABPQ', "/SQLSYSADMINACCOUNTS=`"$user`"", "/ASSYSADMINACCOUNTS=`"$user`"",
        '/TCPENABLED=0', '/NPENABLED=0', '/BROWSERSVCSTARTUPTYPE=Automatic',
        '/UpdateEnabled=False', '/INDICATEPROGRESS', '/IACCEPTSQLSERVERLICENSETERMS'
    )
    $process = Start-Process -FilePath $setup -ArgumentList $options -NoNewWindow -Wait -PassThru
    if ($null -ne $process.ExitCode -and $process.ExitCode -notin @(0, 3010)) {
        Get-Content 'C:\Program Files\Microsoft SQL Server\170\Setup Bootstrap\Log\Summary.txt' -Tail 100 -ErrorAction Continue | Write-Host
        throw "Microsoft SQL Server setup returned $($process.ExitCode)."
    }
}
finally {
    Dismount-DiskImage -ImagePath $iso
}
Get-Service -Name 'MSSQL$LABPQ', 'MSOLAP$LABPQ', 'SQLBrowser'
Install-Module SqlServer -Repository PSGallery -RequiredVersion 22.4.5.1 -Scope CurrentUser -Force -AllowClobber
