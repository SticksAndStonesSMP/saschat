# SASChat 1.0.0 — verified compatibility

Test date: 27 December 2026. All reported cases below refer to the exact stable JAR:

- `saschat-1.0.0.jar` — 9,433 bytes
- SHA-256 `A41B016DEC8C752E54E1AC28C0B3E490CD89DC11B04B7F6F74B278C66CF330F8`
- Java 25; Gradle 9.3.1; Fabric Loader 0.20.1 in every test

All five original runtime classes are byte-identical to the prior tested candidate. Changes for 1.0.0 are limited to release version/author/license metadata, embedded license and public documentation/build/test packaging.

## Actual isolated tests

| Minecraft | Fabric API (test only) | LuckPerms | Carpet | TAB | No Chat Reports | Cases |
| --- | --- | --- | --- | --- | --- | ---: |
| 26.3 | 0.161.0+26.3 | 5.5.85 | 26.3 | 6.2.0 | 2.21.0 | 18/18 |
| 26.4 | 0.170.1+26.4.1 | 5.5.98 | 26.4.1 | 6.3.0 | 2.22.0 | 18/18 |
| 26.4.1 | 0.170.1+26.4.1 | 5.5.98 | 26.4.1 | 6.3.0 | 2.22.0 | 18/18 |

**97/97 cases passed:** 54 actual runtime cases across three versions, 41 formatter/unit cases, two additional vanilla fallback controls (without LuckPerms and without SASChat on 26.3). The same final JAR was SHA-256 matched to each test environment.

Coverage: default names, multiple rank priorities, inherited prefixes and suffixes, combined ranks, arbitrary individual hex/bold titles, explicit spacing, white unbolded usernames, metadata promotion/demotion/removal without reconnection, cached metadata unavailable, colors/resets, unsupported codes and control characters. Each runtime case inspected actual components/styles, native broadcast and exactly one native chat log entry. An example downstream parser successfully consumed the plain native format. Integration testing used actual TAB API group, name and sorting metadata, actual Carpet fake players, and loaded No Chat Reports. All disposable instances reached Ready and terminated normally (exit code 0); localhost test ports 38631–38633 were not listening afterward.

## Reproducible build

A clean checkout-equivalent verification tree downloaded the pinned public dependencies and extracted compile/test libraries from verified upstream archives. The Gradle distribution was reused from the prior verified project-local wrapper cache; the wrapper pins its SHA-256. A forced compile-only build and a forced full build produced the identical final SHA-256 above. All retrieved/extracted dependencies and the wrapper binary were hash checked. No Minecraft binaries, integration mod JARs, build outputs, internal logs or worlds are distributed with source.

## Scope and limitations

- All automated runtime tests used disposable localhost servers and fictional offline test accounts. Test-only probe exercises real native unsigned chat broadcast, not system-chat replacement. The probe is not part of the release.
- No signed authenticated client negotiation, live Discord message delivery or every possible chat mod combination was tested in the public test harness. Public Discord-MC-Chat bytecode was inspected during candidate development; its native display-name path is compatible in principle. The server owner reports successful production use of the earlier byte-identical runtime code, including chat formatting and Discord, but this is owner feedback rather than new independent production verification.
- The newer LuckPerms/Carpet synthetic-test combination required preloading the test-only user metadata to join. No preload/polling is implemented by SASChat. Test existing fake-player automation separately when upgrading these upstream mods.
- The manifest permits Fabric Loader >=0.18.0, but 0.20.1 is the tested runtime. Compatibility with all other loader/mod versions or future Minecraft versions is not asserted.
- SASChat modifies the name before vanilla team/hover decoration, rather than replacing message delivery. It must not be installed alongside a competing native display-name decorator. No claim is made that it overrides scoreboard team formatting or all chat formatting mods.

## Performance

Measured on the isolated host, after 1,000 warmup calls, followed by 1,000 real native display-name lookups per scenario. These include vanilla lookup, LuckPerms and string conversion, not just SASChat. Medians across 18 sample batches:

| Minecraft | Median µs/name | Range µs/name | Allocated bytes/name |
| --- | ---: | ---: | ---: |
| 26.3 | 0.819 | 0.364–4.349 | 584–4,752 |
| 26.4 | 1.036 | 0.192–3.429 | 624–4,816 |
| 26.4.1 | 1.232 | 0.199–3.671 | 624–4,816 |

No-LuckPerms and vanilla-name fallback controls each allocated approximately 696 bytes/name. One-batch timings vary and should not be interpreted as a controlled benchmark or a measured MSPT improvement. The mod has no tick hooks, pollers, persistent cache or background tasks.

**Verdict:** verified stable release artifact for the three listed versions, under the tested integration conditions. Future version changes require retesting. This technical report does not override platform publishing eligibility or owner review.
