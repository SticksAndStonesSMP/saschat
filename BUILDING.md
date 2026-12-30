# Building and testing

The verified build uses Windows, PowerShell 7, JDK 25 and the official Gradle 9.3.1 wrapper. The wrapper's distribution hash and all compile/test JAR hashes are pinned. No Gradle installation is required.

From a fresh checkout:

```powershell
.\Prepare-Dependencies.ps1 -CompileOnly
.\Build-Release.ps1 -SkipProbe
```

This retrieves the original official Minecraft server bundle from Mojang, extracts its compile libraries locally, and fetches pinned Fabric Loader/Mixin and LuckPerms API from their official repositories. Downloaded files are ignored by Git and must not be redistributed. The wrapper may download its pinned Gradle distribution on first invocation. Gradle itself compiles offline. Build output is `release/saschat-1.0.0.jar` and `release/SHA256SUMS.txt`. Re-run the build to compare the artifact's SHA-256 (same pinned JDK and Gradle recommended). No privileged installation, credentials, production files or publishing tokens are needed.

For the complete regression suite, acquire the remaining pinned test dependencies and compile the separate test probe:

```powershell
.\Prepare-Dependencies.ps1
.\Build-Release.ps1
```

Use only disposable local test environments. Read and accept Minecraft's EULA yourself before running tests; supply a path to an existing accepted EULA file, not a production directory. The test runner does not accept an agreement on your behalf. Substitute your local path:

```powershell
$eula = 'C:\path\to\accepted-eula.txt'
.\tests\Run-IsolatedMatrix.ps1 -Version 26.3 -AcceptedEulaFile $eula
.\tests\Run-IsolatedMatrix.ps1 -Version 26.4 -AcceptedEulaFile $eula
.\tests\Run-IsolatedMatrix.ps1 -Version 26.4.1 -AcceptedEulaFile $eula
.\tests\Run-IsolatedMatrix.ps1 -Version 26.3 -NoLuckPerms -AcceptedEulaFile $eula
.\tests\Run-IsolatedMatrix.ps1 -Version 26.3 -NoSasChat -AcceptedEulaFile $eula
```

Test servers bind to localhost on ports 38631–38633, run sequentially using fresh synthetic worlds/accounts, and are stopped in a finally block. No Discord credentials or production records are used. The probe is **test-only: never install it on a real server.** `tests/Verify-Results.ps1` checks suite results, release hashes and closed ports after a second identical build; store the comparison in `test-results/reproducible-build.txt` before running it (this records your two actual build hashes). Test worlds, logs, caches, dependencies and compiled files must never enter the public repository.

## Future Minecraft versions

Use `Prepare-FutureDependencies.ps1` for a separate compile set; never overwrite the known-good pinned set. Inspect official server bytecode for the single call to `PlayerTeam.formatNameForTeam(Team, Component): MutableComponent` in `Player.getDisplayName()`. Confirm the native chat and team/hover paths, and the cached LuckPerms metadata API. Update the one mixin if the method changes. Retain the oldest verified compile target where possible; update the lock/source manifest, version metadata and integration fixtures together; rebuild and repeat the actual matrix against each advertised version. Do not expand compatibility claims based solely on successful compilation.

## Build provenance

Gradle scripts and wrapper are distributed under their original Apache-2.0 license. The compile/test downloads are not bundled in the source repository or mod JAR. `dependency-sources.json` maps pinned artifact paths to public HTTPS originals or a named entry within a verified upstream archive. `dependencies.lock.json` records SHA-256 values for every downloaded/extracted JAR and the wrapper binary.
