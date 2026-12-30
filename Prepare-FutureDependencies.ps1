# Prepare a separate compile dependency set for a future version. Does NOT overwrite existing deps.
param([Parameter(Mandatory)][ValidatePattern('^\d+(\.\d+){1,2}$')][string]$MinecraftVersion,
      [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$LoaderVersion,
      [string]$LuckPermsApiVersion='5.5')
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$dest=Join-Path $root "deps/future-$MinecraftVersion-$LoaderVersion"
if(Test-Path -LiteralPath $dest){throw 'Refusing to overwrite existing dependency directory'}
New-Item -ItemType Directory -Path $dest | Out-Null
function Fetch([string]$url,[string]$path,[string]$expected,[string]$algorithm='SHA256'){
    & curl.exe -fLsS --max-time 180 $url -o $path
    if($LASTEXITCODE -ne 0){throw "Download failed $url"}
    if((Get-FileHash -LiteralPath $path -Algorithm $algorithm).Hash -ne $expected){throw "Checksum mismatch: $path"}
}
$manifest=Invoke-RestMethod 'https://piston-meta.mojang.com/mc/game/version_manifest_v2.json'
$entry=$manifest.versions|Where-Object id -eq $MinecraftVersion
if(!$entry){throw 'No official release'}
$meta=Invoke-RestMethod $entry.url
$server=Join-Path $dest 'server-bundle.jar'
Fetch $meta.downloads.server.url $server $meta.downloads.server.sha1 'SHA1'
$compile=Join-Path $dest 'compile'
New-Item -ItemType Directory -Path $compile | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
$z=[IO.Compression.ZipFile]::OpenRead($server)
try{
    foreach($e in $z.Entries | Where-Object FullName -match '^META-INF/(versions|libraries)/.+\.jar$'){
        [IO.Compression.ZipFileExtensions]::ExtractToFile($e,(Join-Path $compile $e.Name),$false)
    }
}finally{$z.Dispose()}
$l=Invoke-RestMethod "https://meta.fabricmc.net/v2/versions/loader/$MinecraftVersion/$LoaderVersion"
$libs=@($l.launcherMeta.libraries.common)+@([pscustomobject]@{name=$l.loader.maven;url='https://maven.fabricmc.net/'})
foreach($lib in $libs){
    $a=$lib.name.Split(':'); $name="$($a[1])-$($a[2]).jar"
    $url=$lib.url.TrimEnd('/')+'/'+$a[0].Replace('.','/')+'/'+$a[1]+'/'+$a[2]+'/'+$name
    $sha=$lib.sha256
    if(!$sha){ $sha=(& curl.exe -fLsS --max-time 40 "$url.sha256").Trim() }
    if($sha -notmatch '^[a-fA-F0-9]{64}$'){throw "No checksum: $name"}
    Fetch $url (Join-Path $compile $name) $sha
}
$lp="https://repo.maven.apache.org/maven2/net/luckperms/api/$LuckPermsApiVersion/api-$LuckPermsApiVersion.jar"
$sha=(& curl.exe -fLsS --max-time 40 "$lp.sha1").Trim()
Fetch $lp (Join-Path $compile "luckperms-api-$LuckPermsApiVersion.jar") $sha 'SHA1'
Get-ChildItem -LiteralPath $compile -Filter '*.jar' | ForEach-Object {[pscustomobject]@{name=$_.Name; sha256=(Get-FileHash -LiteralPath $_.FullName).Hash}}|ConvertTo-Json|Set-Content -Encoding UTF8 (Join-Path $dest 'compile-lock.json')
Write-Output "Prepared verified independent dependencies in $dest. Review and update build.gradle/lock/manifest/test matrix only after checking hooks."
