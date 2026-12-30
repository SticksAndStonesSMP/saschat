# Validate completed reports against the current exact release artifact.
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location -LiteralPath $root
$jar=Join-Path $root 'release/saschat-1.0.0.jar'
$hash=(Get-FileHash -LiteralPath $jar).Hash
$required=@('default','member','memberbuilder','vip','vipbuilder','elite','elitebuilder','admin','artist','moderator','moderatorbuilder','owner','ownerbuilder','builder','reset','explicitspacing','customtitle','customtitlebuilder')
$summary=[Collections.Generic.List[string]]::new()
$summary.Add("Candidate SHA256=$hash")
$summary.Add("Release bytes=$((Get-Item -LiteralPath $jar).Length)")
foreach($version in @('26.3','26.4','26.4.1')){
    $results=Get-ChildItem -LiteralPath (Join-Path $root 'test-results') -Filter "$version-*-matrix.txt" | Sort-Object LastWriteTime -Descending
    $f=$results | Where-Object {
        $l=Get-Content -LiteralPath $_.FullName -Raw
        $l.Contains("releaseSHA256=$hash") -and $l.Contains('PASSED all requested runtime cases') -and $l.Contains("Exact isolated process stopped: exit=0")
    } | Select-Object -First 1
    if(!$f){throw "No successful runtime matrix for $version / current JAR"}
    $lines=Get-Content -LiteralPath $f.FullName
    foreach($id in $required){ if(!($lines -match ("^PASS "+[regex]::Escape($id)+" \|"))){throw "Missing case $version/$id"} }
    $envDir=Join-Path $root ("test-environments/"+$f.BaseName)
    $testedJar=Join-Path $envDir 'mods/saschat-1.0.0.jar'
    if((Get-FileHash -LiteralPath $testedJar).Hash -ne $hash){throw 'Test JAR differs from release'}
    $summary.Add("VERIFIED $version $($required.Count)/$($required.Count) native display-name, style, parser and chat cases: $($f.Name)")
    $stdout=Get-Content -LiteralPath ($f.FullName.Replace('.txt','.stdout.log'))
    $time=@($stdout | ForEach-Object {if($_ -match 'SASCHAT_TIMING \w+ (\d+) ns') {[double]$Matches[1]/1e6}})
    $alloc=@($stdout | ForEach-Object {if($_ -match 'SASCHAT_ALLOC \w+ (\d+) bytes') {[double]$Matches[1]/1000}})
    if($time.Count -and $alloc.Count){
        $ordered=@($time|Sort-Object);$median=($ordered[8]+$ordered[9])/2
        $summary.Add(("  timing median {0:N3} us/name, range {1:N3}–{2:N3}; allocation {3:N0}–{4:N0} B/name (includes native lookup + getString)" -f $median,($time|Measure-Object -Minimum).Minimum,($time|Measure-Object -Maximum).Maximum,($alloc|Measure-Object -Minimum).Minimum,($alloc|Measure-Object -Maximum).Maximum))
    }
}
foreach($control in @('no-lp','vanilla-name')){
    $f=Get-ChildItem 'test-results' -Filter "26.3-*-$control.txt" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $l=Get-Content -LiteralPath $f.FullName -Raw
    if(!$l.Contains("releaseSHA256=$hash") -or !$l.Contains('PASS fallback') -or !$l.Contains('Exact isolated process stopped: exit=0')){throw "Control failed $control"}
    $summary.Add("VERIFIED 26.3 $control control: $($f.Name)")
    $stdout=Get-Content -LiteralPath ($f.FullName.Replace('.txt','.stdout.log'))
    foreach($line in ($stdout|Where-Object {$_ -match 'SASCHAT_(TIMING|ALLOC) fallback'})){ $summary.Add($line) }
}
$summary.Add("Unit test: "+(Get-Content -LiteralPath 'test-results/formatting-tests.txt' -Raw).Trim())
$summary.Add((Get-Content -LiteralPath 'test-results/reproducible-build.txt' -Raw).Trim())
foreach($port in @(38631,38632,38633)){
    $listener=Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
    if($listener){throw "Test port still listening: $port"}
    $summary.Add("VERIFIED test port $port not listening")
}
$summary | Tee-Object 'test-results/verification-summary.txt'
