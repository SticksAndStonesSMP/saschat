# Run from PowerShell 7+ using an existing JDK 25.
param([switch]$SkipProbe)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
Set-Location -LiteralPath $root
$java=(Get-Command java.exe).Source
$javac=(Get-Command javac.exe).Source
$env:JAVA_HOME=Split-Path (Split-Path $java -Parent) -Parent
if((& $javac -version 2>&1) -notmatch 'javac 25(\.|$)'){throw 'Use JDK 25 on PATH'}
$env:GRADLE_USER_HOME=Join-Path $root '.gradle-home'
# Dependencies are locked to the verified public copies in this project.
$lock=Get-Content -LiteralPath (Join-Path $root 'dependencies.lock.json') -Raw | ConvertFrom-Json
foreach($dep in $lock){
    if($SkipProbe -and $dep.path -notmatch '^(deps/(compile/|server-26\.3\.jar$)|gradle/wrapper/)'){continue}
    $file=Join-Path $root $dep.path
    if(!(Test-Path -LiteralPath $file) -or (Get-FileHash -LiteralPath $file).Hash -ne $dep.sha256){throw "Missing or changed dependency: $($dep.path)"}
}
# Reject any unpinned JAR that could affect compilation.
foreach($j in Get-ChildItem -LiteralPath (Join-Path $root 'deps/compile') -Recurse -File -Filter '*.jar'){
    $relative=$j.FullName.Substring($root.Length+1).Replace('\','/')
    if($relative -notin $lock.path){throw "Unexpected compile dependency: $relative"}
}
& .\gradlew.bat --no-daemon --offline --rerun-tasks jar
if($LASTEXITCODE -ne 0){throw 'Gradle build failed'}
New-Item -ItemType Directory -Force 'build/test-classes','build/probe-classes','release','test-results' | Out-Null
& $javac --release 25 -encoding UTF-8 -cp 'build/classes/java/main' -d 'build/test-classes' 'tests/FormattingTest.java'
if($LASTEXITCODE -ne 0){throw 'Unit test compilation failed'}
& $java -cp 'build/classes/java/main;build/test-classes' org.sticksandstones.saschat.FormattingTest | Tee-Object 'test-results/formatting-tests.txt'
if($LASTEXITCODE -ne 0){throw 'Unit tests failed'}
if(!$SkipProbe){
    $cp=@(Get-ChildItem 'deps/compile','deps/probe' -Filter '*.jar' | ForEach-Object FullName)+@((Join-Path $root 'deps/TAB.v6.2.0.jar'))
    $cp=$cp -join ';'
    & $javac -proc:none --release 25 -encoding UTF-8 -cp $cp -d 'build/probe-classes' 'tests/TestProbe.java'
    if($LASTEXITCODE -ne 0){throw 'Probe compilation failed'}
    Copy-Item -LiteralPath 'tests/probe-fabric.mod.json' 'build/probe-classes/fabric.mod.json' -Force
    & jar --create --file 'build/saschat-test-probe.jar' -C 'build/probe-classes' .
    if($LASTEXITCODE -ne 0){throw 'Probe compilation failed'}
}
$artifact='release/saschat-1.0.0.jar'
Copy-Item -LiteralPath 'build/libs/saschat-1.0.0.jar' -Destination $artifact -Force
$hash=(Get-FileHash -LiteralPath $artifact).Hash.ToLowerInvariant()
"$hash  saschat-1.0.0.jar" | Set-Content -Encoding ASCII 'release/SHA256SUMS.txt'
Write-Output "RELEASE SHA256 $hash"
