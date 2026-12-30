param([switch]$CompileOnly,[string]$VerifiedCache)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$lock=@(Get-Content -LiteralPath "$root/dependencies.lock.json" -Raw|ConvertFrom-Json)
$sources=@(Get-Content -LiteralPath "$root/dependency-sources.json" -Raw|ConvertFrom-Json)
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Check([string]$file,[string]$sha){(Test-Path -LiteralPath $file -PathType Leaf) -and (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -eq $sha}
$wrapper=$lock|Where-Object path -eq 'gradle/wrapper/gradle-wrapper.jar'
if(!(Check (Join-Path $root $wrapper.path) $wrapper.sha256)){throw 'Gradle wrapper checksum mismatch'}
foreach($s in $sources){
    if($CompileOnly -and $s.path -notmatch '^deps/(compile/|server-26\.3\.jar$)'){continue}
    if($s.path -notmatch '^deps/[A-Za-z0-9._+/\-]+\.jar$' -or $s.path.Contains('..')){throw 'Invalid dependency path'}
    $hash=($lock|Where-Object path -eq $s.path).sha256
    if($hash -notmatch '^[0-9A-Fa-f]{64}$'){throw "Missing SHA256: $($s.path)"}
    $dest=Join-Path $root $s.path
    if(Check $dest $hash){continue}
    if(Test-Path -LiteralPath $dest){throw "Dependency mismatch: $($s.path). Move the corrupt file aside and rerun."}
    New-Item -ItemType Directory -Path (Split-Path $dest -Parent) -Force|Out-Null
    $temp="$dest.download"
    if(Test-Path -LiteralPath $temp){throw "Stale download exists: $temp"}
    $cacheFile=if($VerifiedCache){Join-Path $VerifiedCache $s.path}else{''}
    if($cacheFile -and (Check $cacheFile $hash)){Copy-Item -LiteralPath $cacheFile -Destination $temp}
    elseif($s.url){
        $uri=[uri]$s.url
        if($uri.Scheme -ne 'https' -or $uri.Host -notin @('piston-data.mojang.com','maven.fabricmc.net','repo.maven.apache.org','cdn.modrinth.com','github.com')){throw 'Unexpected dependency host'}
        & curl.exe -fLsS --retry 2 --max-time 240 $s.url -o $temp
        if($LASTEXITCODE -ne 0){throw "Download failed: $($s.path)"}
    }else{
        $parent=Join-Path $root $s.container
        $containerHash=($lock|Where-Object path -eq $s.container).sha256
        if(!(Check $parent $containerHash)){throw "Container missing or modified: $($s.container)"}
        $zip=[IO.Compression.ZipFile]::OpenRead($parent)
        try{
            $e=$zip.GetEntry($s.entry)
            if(!$e){throw "Missing entry $($s.entry)"}
            [IO.Compression.ZipFileExtensions]::ExtractToFile($e,$temp,$false)
        }finally{$zip.Dispose()}
    }
    if(!(Check $temp $hash)){throw "SHA256 mismatch: $($s.path)"}
    Move-Item -LiteralPath $temp -Destination $dest
    Write-Output "VERIFIED $($s.path)"
}
Write-Output 'Pinned dependencies verified. No dependencies should be committed or redistributed.'
