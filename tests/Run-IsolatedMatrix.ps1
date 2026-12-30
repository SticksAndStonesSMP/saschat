param(
  [Parameter(Mandatory)][ValidateSet('26.3','26.4','26.4.1')][string]$Version,
  [switch]$NoLuckPerms,
  [switch]$NoSasChat,
  [Parameter(Mandatory)][string]$AcceptedEulaFile
)
$ErrorActionPreference='Stop'
if(!(Test-Path -LiteralPath $AcceptedEulaFile -PathType Leaf) -or (Get-Content -LiteralPath $AcceptedEulaFile -Raw) -notmatch '(?m)^eula=true\s*$'){throw 'Supply a file from a prior EULA acceptance; this runner does not accept agreements.'}
$acceptedEula=(Resolve-Path -LiteralPath $AcceptedEulaFile).Path
$root=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location -LiteralPath $root
$tag="$Version-"+(Get-Date -Format 'yyyyMMdd-HHmmss')+$(if($NoLuckPerms){'-no-lp'}elseif($NoSasChat){'-vanilla-name'}else{'-matrix'})
$dir=Join-Path $root "test-environments/$tag"
if(Test-Path -LiteralPath $dir){throw 'Refusing to reuse a test world'}
New-Item -ItemType Directory -Path "$dir/mods" -Force | Out-Null
$jar=Join-Path $root 'release/saschat-1.0.0.jar'
if(!$NoSasChat){Copy-Item -LiteralPath $jar -Destination "$dir/mods"}
Copy-Item -LiteralPath (Join-Path $root 'build/saschat-test-probe.jar') -Destination "$dir/mods"
$patterns=@('fabric-api*.jar','fabric-carpet*.jar','NoChatReports*.jar')
if(!$NoLuckPerms){$patterns+=@('LuckPerms-Fabric*.jar')}
foreach($pattern in $patterns){
    $match=@(Get-ChildItem -LiteralPath (Join-Path $root "deps/mods/$Version") -Filter $pattern)
    if($match.Count -ne 1){throw "Expected one dependency: $pattern"}
    Copy-Item -LiteralPath $match[0].FullName -Destination "$dir/mods"
}
$tab=Join-Path $root $(if($Version -eq '26.3'){'deps/TAB.v6.2.0.jar'}else{'deps/TAB.v6.3.0.jar'})
if(!$NoLuckPerms){Copy-Item -LiteralPath $tab -Destination "$dir/mods"}
$port=@{'26.3'=38631;'26.4'=38632;'26.4.1'=38633}[$Version]
$socket=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,$port)
try{$socket.Start()}finally{$socket.Stop()}
Copy-Item -LiteralPath $acceptedEula -Destination "$dir/eula.txt"
# A locally generated offline UUID, never a real account; prevent profile service lookups.
$expiry=(Get-Date).AddDays(30).ToString('yyyy-MM-dd HH:mm:ss zzz')
$expiry=$expiry.Substring(0,$expiry.Length-3)+$expiry.Substring($expiry.Length-2)
@([pscustomobject]@{uuid='10a69adf-5b4e-3611-9c59-0991d71131c2';name='SasTest';expiresOn=$expiry}) | ConvertTo-Json -AsArray | Set-Content -Encoding ASCII "$dir/usercache.json"
@('server-ip=127.0.0.1',"server-port=$port",'online-mode=false','enable-rcon=false','enable-query=false','enable-status=false','level-name=synthetic-world','level-seed=100773','view-distance=2','simulation-distance=2','max-players=5','spawn-protection=0','enforce-secure-profile=false','max-tick-time=60000','white-list=false','enable-command-block=false','motd=SASChat isolated test') | Set-Content -Encoding ASCII "$dir/server.properties"
# Adapt only the public default TAB templates; no production configurations are used.
if(!$NoLuckPerms){
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $z=[IO.Compression.ZipFile]::OpenRead($tab)
    try {
        $tabDir=Join-Path $dir 'config/TAB'
        New-Item -ItemType Directory -Path $tabDir -Force | Out-Null
        foreach($name in @('config.yml','groups.yml')){
            $rd=[IO.StreamReader]::new($z.GetEntry("config/$name").Open())
            $s=$rd.ReadToEnd(); $rd.Dispose()
            $s=$s.Replace('GROUPS:owner,admin,mod,helper,builder,vip,default','GROUPS:owner,moderator,builder,elite,vip,member,default').Replace('customtabname: "%player%"','customtabname: "&f%player%"')
            [IO.File]::WriteAllText((Join-Path $tabDir $name),$s,[Text.UTF8Encoding]::new($false))
        }
    }finally{$z.Dispose()}
}
$cp=@((Join-Path $root "deps/server-$Version.jar"))+@(Get-ChildItem -LiteralPath (Join-Path $root 'deps/compile') -Filter '*.jar' | Where-Object Name -match '^(asm|sponge-mixin|fabric-loader)' | ForEach-Object FullName)
$cp=$cp -join ';'
$psi=[Diagnostics.ProcessStartInfo]::new()
$psi.FileName=(Get-Command java.exe).Source
$psi.WorkingDirectory=$dir
$psi.UseShellExecute=$false; $psi.CreateNoWindow=$true
$psi.RedirectStandardInput=$true; $psi.RedirectStandardOutput=$true; $psi.RedirectStandardError=$true
foreach($arg in @('-Xms256m','-Xmx1536m','-XX:ActiveProcessorCount=4','--enable-native-access=ALL-UNNAMED','-Djava.awt.headless=true','-cp',$cp,'net.fabricmc.loader.impl.launch.knot.KnotServer','nogui')){ $psi.ArgumentList.Add($arg) }
$process=[Diagnostics.Process]::Start($psi)
$out=$process.StandardOutput.ReadToEndAsync(); $err=$process.StandardError.ReadToEndAsync()
$log=Join-Path $dir 'logs/latest.log'
$results=[Collections.Generic.List[string]]::new()
function Send-Command([string]$cmd){
    if($process.HasExited){throw 'Isolated server exited'}
    $process.StandardInput.WriteLine($cmd)
    $process.StandardInput.Flush()
}
function Get-Log {
    if(Test-Path -LiteralPath $log){return (Get-Content -LiteralPath $log -Raw)}
    return ''
}
function Wait-Log([string]$pattern,[int]$seconds=30){
    $deadline=(Get-Date).AddSeconds($seconds)
    do {
        if($process.HasExited){throw "Isolated server exited waiting for $pattern"}
        $l=Get-Log
        if($l -match $pattern){return $l}
        Start-Sleep -Milliseconds 250
    }while((Get-Date) -lt $deadline)
    throw "Timeout: $pattern"
}
function Test-Name([string]$id,[string]$expected,[string[]]$styles){
    # Give asynchronous LP and TAB refresh enough time; no reconnect.
    Start-Sleep -Milliseconds 1500
    [IO.File]::WriteAllText((Join-Path $dir 'saschat-probe.tmp'),"SasTest|$id",[Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath (Join-Path $dir 'saschat-probe.tmp') -Destination (Join-Path $dir 'saschat-probe.request')
    $l=Wait-Log "SASCHAT_TIMING $id " 25
    $line=@($l -split '\r?\n' | Where-Object {$_ -like "*SASCHAT_NAME $id *"})[-1]
    if(!$line.Contains("SASCHAT_NAME $id $expected || ")){throw "Name mismatch $id : $line"}
    foreach($style in $styles){if(!$line.Contains($style)){throw "Style mismatch $id : wanted $style got $line"}}
    $chat=@($l -split '\r?\n' | Where-Object {$_ -match "<[^>]+> SASCHAT_PROBE_$id$"})
    if($chat.Count -ne 1 -or !$chat[0].EndsWith("<$expected> SASCHAT_PROBE_$id")){throw "Native chat mismatch $id : $($chat -join ' | ')"}
    $match=[regex]::Match($chat[0],'^\[\d\d:\d\d:\d\d\] \[[^\]]+\]: <([^>]+)> (.+)$')
    if(!$match.Success -or $match.Groups[1].Value -notmatch '^(?:\[[^\]]+\]\s*)?([A-Za-z0-9_]{1,16})(?:\s*\[B\])?$'){throw "standard chat parser mismatch $id"}
    $tabLine=($l -split '\r?\n' | Where-Object {$_ -match "SASCHAT_TAB(_UNAVAILABLE)? $id( |$)"}) -join ' '
    $sort=@{member='5';memberbuilder='2';vip='4';vipbuilder='2';elite='3';elitebuilder='2';admin='2';artist='2';moderator='1';moderatorbuilder='1';owner='0';ownerbuilder='0';builder='2';reset='6'}
    if($sort.ContainsKey($id) -and ($tabLine -notmatch "name=SasTest" -or $tabLine -notmatch ("team="+$sort[$id]+"SasTest"))){throw "TAB sorting/name mismatch $id : $tabLine"}
    $results.Add("PASS $id | $line | $($chat[0]) | $tabLine") 
    Write-Output "PASS $Version $id : $expected"
}
try{
    $null=Wait-Log 'Done \(' 150
    if((Get-Log) -notmatch "Starting Minecraft server on 127\.0\.0\.1:$port"){throw 'Localhost binding not verified'}
    $results.Add("READY $Version port=$port releaseSHA256=$((Get-FileHash $jar).Hash)")
    # LuckPerms 5.5.98 rejects fake-player joins unless synthetic user data is preloaded.
    if (!$NoLuckPerms -and $Version -ne '26.3') {
        [IO.File]::WriteAllText((Join-Path $dir 'saschat-probe.tmp'),'SasTest|preloadlp',[Text.UTF8Encoding]::new($false))
        Move-Item -LiteralPath (Join-Path $dir 'saschat-probe.tmp') -Destination (Join-Path $dir 'saschat-probe.request')
        $null=Wait-Log 'SASCHAT_LP_PRELOADED [0-9a-f-]+' 20
    }
    Send-Command 'player SasTest spawn'
    $null=Wait-Log 'SasTest joined the game' 40
    if($NoLuckPerms -or $NoSasChat){Test-Name 'fallback' 'SasTest' @('FFFFFF:0:SasTest;')}
    else {
        Test-Name 'default' 'SasTest' @('FFFFFF:0:SasTest;')
        # Carpet bypasses the ordinary LP login pipeline. Load ONLY this synthetic test UUID.
        [IO.File]::WriteAllText((Join-Path $dir 'saschat-probe.tmp'),'SasTest|loadlp',[Text.UTF8Encoding]::new($false))
        Move-Item -LiteralPath (Join-Path $dir 'saschat-probe.tmp') -Destination (Join-Path $dir 'saschat-probe.request')
        $l=Wait-Log 'SASCHAT_LP_LOADED [0-9a-f-]+' 20
        $uuid=[regex]::Match($l,'SASCHAT_LP_LOADED ([0-9a-f-]+)').Groups[1].Value
        foreach($g in @('member','vip','elite','builder','moderator','owner')){Send-Command "lp creategroup $g"}
        Start-Sleep -Seconds 2
        foreach($c in @('lp group member setweight 10','lp group vip setweight 20','lp group elite setweight 30','lp group builder setweight 35','lp group moderator setweight 40','lp group owner setweight 100',
          'lp group member meta setprefix 10 "&a[MEMBER]&r"','lp group vip meta setprefix 20 "&6[VIP]&f"','lp group elite meta setprefix 30 "&b[ELITE]&f"','lp group moderator meta setprefix 40 "&5[MOD]&f"','lp group owner meta setprefix 100 "&c&l[OWNER]&r"','lp group builder meta setsuffix 10 "&9&l[B]"',
          'lp group vip parent add member','lp group elite parent add vip')){Send-Command $c}
        Start-Sleep -Seconds 3
        Send-Command ('lp user '+$uuid+' parent set member')
        Test-Name 'member' '[MEMBER] SasTest' @('55FF55:0:[MEMBER];','FFFFFF:0:SasTest;')
        Send-Command ('lp user '+$uuid+' parent add builder')
        Test-Name 'memberbuilder' '[MEMBER] SasTest [B]' @('55FF55:0:[MEMBER];','FFFFFF:0:SasTest;','5555FF:1:[B];')
        Send-Command ('lp user '+$uuid+' parent set vip')
        Test-Name 'vip' '[VIP] SasTest' @('FFAA00:0:[VIP];','FFFFFF:0:SasTest;')
        Send-Command ('lp user '+$uuid+' parent add builder')
        Test-Name 'vipbuilder' '[VIP] SasTest [B]' @('FFAA00:0:[VIP];','FFFFFF:0:SasTest;','5555FF:1:[B];')
        Send-Command ('lp user '+$uuid+' parent set elite')
        Test-Name 'elite' '[ELITE] SasTest' @('55FFFF:0:[ELITE];','FFFFFF:0:SasTest;')
        Send-Command ('lp user '+$uuid+' parent add builder')
        Test-Name 'elitebuilder' '[ELITE] SasTest [B]' @('55FFFF:0:[ELITE];','FFFFFF:0:SasTest;','5555FF:1:[B];')
        Send-Command ('lp user '+$uuid+' meta setprefix 41 "&#FF55FF&l[ADMIN]&r&f"')
        Test-Name 'admin' '[ADMIN] SasTest [B]' @('FF55FF:1:[ADMIN];','FFFFFF:0:SasTest;','5555FF:1:[B];')
        Send-Command ('lp user '+$uuid+' meta setprefix 41 "&#FF7A00&l[ARTIST]&r&f"')
        Test-Name 'artist' '[ARTIST] SasTest [B]' @('FF7A00:1:[ARTIST];','FFFFFF:0:SasTest;','5555FF:1:[B];')
        Send-Command ('lp user '+$uuid+' meta removeprefix 41')
        Send-Command ('lp user '+$uuid+' parent set moderator')
        Test-Name 'moderator' '[MOD] SasTest' @('AA00AA:0:[MOD];','FFFFFF:0:SasTest;')
        Send-Command ('lp user '+$uuid+' parent add builder')
        Test-Name 'moderatorbuilder' '[MOD] SasTest [B]' @('AA00AA:0:[MOD];','FFFFFF:0:SasTest;','5555FF:1:[B];')
        Send-Command ('lp user '+$uuid+' parent set owner')
        Test-Name 'owner' '[OWNER] SasTest' @('FF5555:1:[OWNER];','FFFFFF:0:SasTest;')
        Send-Command ('lp user '+$uuid+' parent add builder')
        Test-Name 'ownerbuilder' '[OWNER] SasTest [B]' @('FF5555:1:[OWNER];','FFFFFF:0:SasTest;','5555FF:1:[B];')
        Send-Command ('lp user '+$uuid+' parent set builder')
        Test-Name 'builder' 'SasTest [B]' @('FFFFFF:0:SasTest;','5555FF:1:[B];')
        Send-Command ('lp user '+$uuid+' parent set default')
        Test-Name 'reset' 'SasTest' @('FFFFFF:0:SasTest;')
        Send-Command ('lp user '+$uuid+' meta setprefix 50 "&a&l[SPACE] &r"')
        Send-Command ('lp user '+$uuid+' meta setsuffix 50 " &9&l[B]"')
        Test-Name 'explicitspacing' '[SPACE] SasTest [B]' @('55FF55:1:[SPACE] ;','FFFFFF:0:SasTest;','5555FF:1:[B];')
        Send-Command ('lp user '+$uuid+' meta removesuffix 50')
        Send-Command ('lp user '+$uuid+' meta setprefix 50 "&d[EXPLORER]&f"')
        Test-Name 'customtitle' '[EXPLORER] SasTest' @('FF55FF:0:[EXPLORER];','FFFFFF:0:SasTest;')
        Send-Command ('lp user '+$uuid+' parent add builder')
        Test-Name 'customtitlebuilder' '[EXPLORER] SasTest [B]' @('FF55FF:0:[EXPLORER];','FFFFFF:0:SasTest;','5555FF:1:[B];')
    }
    $results.Add('PASSED all requested runtime cases')
}catch{
    $results.Add("FAILED: $($_.Exception.Message)")
    Write-Output $results[-1]
    throw
}finally{
    if(!$process.HasExited){
        try{Send-Command 'stop'}catch{}
        if(!$process.WaitForExit(30000)){$process.Kill();$process.WaitForExit()}
    }
    $results.Add("Exact isolated process stopped: exit=$($process.ExitCode)")
    $results | Set-Content -Encoding UTF8 (Join-Path $root "test-results/$tag.txt")
    $out.GetAwaiter().GetResult() | Set-Content -Encoding UTF8 (Join-Path $root "test-results/$tag.stdout.log")
    $err.GetAwaiter().GetResult() | Set-Content -Encoding UTF8 (Join-Path $root "test-results/$tag.stderr.log")
    Write-Output "Stopped PID $($process.Id); results $tag"
}
