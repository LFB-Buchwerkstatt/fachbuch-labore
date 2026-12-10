param([switch]$StaticSource)

$ErrorActionPreference = 'Stop'
Import-Module SqlServer -RequiredVersion 22.4.5.1
$results = Join-Path $PSScriptRoot 'ergebnisse'
$null = New-Item -ItemType Directory -Path $results -Force
$sourceDir = Join-Path $PSScriptRoot 'labor'
$sqlServer = 'localhost\LABPQ'
$analysisServer = 'localhost\LABPQ'
$database = 'PqBetrieb'
$model = 'BuchlaborFaltung'
$binding = if ($StaticSource) { 'Version mit statischer Quellenbindung' } else { 'Original mit benannten M-Parametern' }
Write-Host $binding

function Invoke-LabSql {
    param([string]$Query, [string]$Target = 'master')
    Invoke-Sqlcmd -ServerInstance $sqlServer -Database $Target -Query $Query -AbortOnError -Encrypt Optional -MaxCharLength 4194304 -DisableCommands -DisableVariables
}

function Invoke-LabModel {
    param([hashtable]$Command)
    $output = Invoke-ASCmd -Server $analysisServer -Query ($Command | ConvertTo-Json -Depth 22 -Compress)
    if ($output -match '<(?:\w+:)?Error\b') { throw ($output | Out-String) }
    $output
}

$identity = (Get-CimInstance Win32_Service -Filter 'Name = "MSOLAP$LABPQ"').StartName
if ($identity -ne 'NT Service\MSOLAP$LABPQ') { throw "Unexpected SSAS identity: $identity" }
$engine = Invoke-LabSql "SELECT CAST(SERVERPROPERTY('Edition') AS nvarchar(100)) AS Edition, CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(100)) AS Version"
$engine | Select-Object Edition, Version | ConvertTo-Json | Set-Content (Join-Path $results 'sqlserver.json')
Invoke-LabSql 'CREATE DATABASE PqBetrieb;'
Invoke-LabSql (Get-Content (Join-Path $sourceDir '13-16-datenbank.sql') -Raw) $database | Format-Table | Out-String | Write-Host
Invoke-LabSql 'CREATE LOGIN [NT SERVICE\MSOLAP$LABPQ] FROM WINDOWS;'
Invoke-LabSql 'CREATE USER [NT SERVICE\MSOLAP$LABPQ] FOR LOGIN [NT SERVICE\MSOLAP$LABPQ]; GRANT SELECT ON OBJECT::dbo.PqBetriebLieferung TO [NT SERVICE\MSOLAP$LABPQ];' $database

$caseList = @(
    @{ name='Quellkontrolle'; source=$null; args=''; columns=@('LieferID','Cent'); rows=10000; cent=51005000 }
    @{ name='Faltversuch'; source='13-faltversuch.pq'; args=''; columns=@('LieferID','ErfasstAm','Cent'); rows=2800; cent=14267400 }
    @{ name='VariantenFaltung'; source='14-faltvarianten.pq'; args=', false'; columns=@('LieferID','ErfasstAm','Cent'); rows=2800; cent=14267400 }
    @{ name='VariantenLokal'; source='14-faltvarianten.pq'; args=', true'; columns=@('LieferID','ErfasstAm','Cent'); rows=2800; cent=14267400 }
    @{ name='WerkOhneNotiz'; source='14-werkfilter.pq'; args=', "NO", false'; columns=@('LieferID','Cent'); rows=1400; cent=7133000 }
    @{ name='WerkMitNotiz'; source='14-werkfilter.pq'; args=', "NO", true'; columns=@('LieferID','Cent','Notiz'); rows=1400; cent=7133000 }
    @{ name='NativeFaltvariante'; source='15-native-faltvariante.pq'; args=''; columns=@('LieferID','ErfasstAm','Cent'); rows=1400; cent=7133000 }
    @{ name='Teilfaltung'; source='15-teilfaltung.pq'; args=''; columns=@('LieferID','ErfasstAm','Cent','Beleg'); rows=2800; cent=14267400 }
)
$types = @{ LieferID='int64'; ErfasstAm='dateTime'; Cent='int64'; Beleg='string'; Notiz='string' }
$literalArguments = ('"' + $sqlServer + '", "' + $database + '"')
$literalSource = "Sql.Database($literalArguments)"
$dynamicSource = 'Sql.Database(Server, Datenbank)'
$tables = foreach ($case in $caseList) {
    if ($case.source) {
        $original = (Get-Content (Join-Path $sourceDir $case.source) -Raw).Trim()
        $sourceBody = $original
        if ($StaticSource) {
            if ([regex]::Matches($original, [regex]::Escape($dynamicSource)).Count -ne 1) {
                throw "Exactly one source call expected in $($case.source)."
            }
            $sourceBody = $original.Replace($dynamicSource, $literalSource)
        }
        $expression = ('(' + $sourceBody + ')(LabServer, LabDatabase' + $case.args + ')')
    }
    else {
        $controlSource = if ($StaticSource) { $literalSource } else { 'Sql.Database(LabServer, LabDatabase)' }
        $expression = ('Table.SelectColumns(' + $controlSource + '{[Schema="dbo",Item="PqBetriebLieferung"]}[Data], {"LieferID","Cent"})')
    }
    $expression | Set-Content (Join-Path $results "$($case.name).expression.pq")
    $columns = foreach ($column in $case.columns) {
        @{ name=$column; sourceColumn=$column; dataType=$types[$column] }
    }
    @{
        name=$case.name; columns=@($columns)
        partitions=@(@{ name='Original'; mode='import'; source=@{ type='m'; expression=$expression } })
    }
}
$source = @{
    type='structured'; name="SQL/$sqlServer;$database"
    connectionDetails=@{ protocol='tds'; address=@{ server=$sqlServer; database=$database } }
    credential=@{ AuthenticationKind='ServiceAccount'; kind='SQL'; path="$sqlServer;$database"; PrivacySetting='Private' }
}
$parameterMeta = ' meta [IsParameterQuery=true, Type="Text", IsParameterQueryRequired=true]'
$expressions = @(
    @{ name='LabServer'; kind='m'; expression=('"' + $sqlServer + '"' + $parameterMeta) }
    @{ name='LabDatabase'; kind='m'; expression=('"' + $database + '"' + $parameterMeta) }
)
$modelInfo = Invoke-ASCmd -Server $analysisServer -Query '<Discover xmlns="urn:schemas-microsoft-com:xml-analysis"><RequestType>DISCOVER_PROPERTIES</RequestType><Restrictions><RestrictionList><PropertyName>ProviderVersion</PropertyName></RestrictionList></Restrictions><Properties /></Discover>'
$modelInfo | Set-Content (Join-Path $results 'ssas-version.xml')
$null = Invoke-LabModel @{ createOrReplace=@{
    object=@{ database=$model }
    database=@{ name=$model; compatibilityLevel=1500; model=@{ culture='en-US'; expressions=$expressions; dataSources=@($source); tables=@($tables) } }
} }

$startCapture = @'
CREATE EVENT SESSION [Buchlabor] ON SERVER
ADD EVENT sqlserver.rpc_completed(ACTION(sqlserver.database_name,sqlserver.sql_text)),
ADD EVENT sqlserver.sql_batch_completed(ACTION(sqlserver.database_name,sqlserver.sql_text)),
ADD EVENT sqlserver.sql_statement_completed(ACTION(sqlserver.database_name,sqlserver.sql_text))
ADD TARGET package0.ring_buffer(SET MAX_MEMORY=1024)
WITH (MAX_DISPATCH_LATENCY=1 SECONDS);
ALTER EVENT SESSION [Buchlabor] ON SERVER STATE=START;
'@
$readCapture = @'
SET QUOTED_IDENTIFIER ON;
SELECT
    CAST(s.dropped_event_count AS int) AS DroppedBySession,
    CAST(t.target_data AS xml).value('(/RingBufferTarget/@truncated)[1]', 'int') AS Truncated,
    CAST(t.target_data AS xml).value('(/RingBufferTarget/@droppedCount)[1]', 'int') AS DroppedByTarget,
    CAST(t.target_data AS nvarchar(max)) AS Capture
FROM sys.dm_xe_sessions s
JOIN sys.dm_xe_session_targets t ON t.event_session_address=s.address
WHERE s.name=N'Buchlabor' AND t.target_name=N'ring_buffer';
'@
$failed = @()
foreach ($case in $caseList) {
    $name = $case.name
    $mHash = if ($case.source) { (Get-FileHash (Join-Path $sourceDir $case.source) -Algorithm SHA256).Hash }
    $record = [ordered]@{
        quelle=$case.source; sha256=$mHash; variante=$case.args; bindungsart=$binding; status='started'
    }
    try {
        Invoke-LabSql $startCapture
        try {
            $null = Invoke-LabModel @{ refresh=@{ type='full'; objects=@(@{ database=$model; table=$name }) } }
        }
        finally {
            Start-Sleep -Seconds 2
            $capture = Invoke-LabSql $readCapture
            $capture.Capture | Set-Content (Join-Path $results "$name-xevents.xml")
            $record.traceLost = ($capture.Truncated -or $capture.DroppedBySession -or $capture.DroppedByTarget)
            [xml]$eventXml = $capture.Capture
            $record.anweisungen = @($eventXml.SelectNodes('/RingBufferTarget/event') | ForEach-Object {
                $databaseNode = $_.SelectSingleNode('action[@name="database_name"]/value')
                $sqlNode = $_.SelectSingleNode('data[@name="statement" or @name="batch_text"]/value')
                if (-not $sqlNode) { $sqlNode = $_.SelectSingleNode('action[@name="sql_text"]/value') }
                if ($databaseNode.InnerText -eq $database -and $sqlNode.InnerText -match 'PqBetriebLieferung') {
                    @{ event=$_.GetAttribute('name'); sql=$sqlNode.InnerText }
                }
            })
            Invoke-LabSql 'DROP EVENT SESSION [Buchlabor] ON SERVER;'
        }
        $dax = "EVALUATE ROW(`"Zeilen`", COUNTROWS('$name'), `"Cent`", SUM('$name'[Cent]))"
        [xml]$data = Invoke-ASCmd -Server $analysisServer -Database $model -Query $dax
        $data.Save((Join-Path $results "$name-dax.xml"))
        $row = $data.SelectSingleNode("//*[local-name()='row']")
        $record.zeilen = [int]($row.ChildNodes[0].InnerText)
        $record.cent = [long]($row.ChildNodes[1].InnerText)
        if ($record.zeilen -ne $case.rows -or $record.cent -ne $case.cent) { throw 'Unexpected imported row count or cents.' }
        if ($record.traceLost -or $record.anweisungen.Count -eq 0) { throw 'Missing or incomplete SQL statement evidence.' }
        $record.status = 'ausgefuehrt'
    }
    catch {
        $record.status = 'fehler'
        $record.fehler = $_.ToString()
        $failed += $name
    }
    $record | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $results "$name.json")
    $record | ConvertTo-Json -Depth 8 | Write-Host
}
if ($failed.Count) { throw "Native cases failed: $($failed -join ', ')" }
