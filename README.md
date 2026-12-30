<img src="docs/assets/saschat-icon.png" alt="SASChat" width="104" align="right">

# SASChat

**Your ranks. Native Minecraft chat.**

SASChat is a lightweight server-side Fabric mod that adds your existing LuckPerms prefixes and suffixes to the player's native display name. It was built for server owners who want readable chat ranks without a second chat framework or configuration system.

**Fabric · Java 25 · Minecraft 26.3 / 26.4 / 26.4.1 · MIT**

![Illustrative overview of LuckPerms prefix and suffix formatting](docs/assets/saschat-illustration.png)

*AI-assisted illustration with fictional examples, not an in-game screenshot.*

## Features

- Reads effective cached LuckPerms metadata, including inherited ranks and personal titles.
- Supports legacy colors (`&` and `§`), hexadecimal colors (`&#RRGGBB`), formatting styles and resets.
- Preserves explicit spacing and keeps the username white. Adds a separating space only when needed.
- Updated metadata appears on the next native display-name lookup; no polling or reload command.
- Falls back to Minecraft's original display name when LuckPerms or usable metadata is unavailable.

One mixin. No configuration file, commands, new permissions, database, telemetry, network calls, background workers or advertisements. No client-side mod required. SASChat does not intercept or rebroadcast chat.

## Installation

| Requirement | Supported |
| --- | --- |
| Minecraft Java Edition | 26.3, 26.4, 26.4.1 |
| Fabric Loader | 0.20.1 tested; manifest minimum 0.18.0 |
| Java | 25 |
| LuckPerms | 5.5.85 / 5.5.98 tested; needed for rank formatting |
| Fabric API | Not required by SASChat itself |

1. Back up and stop your Fabric server during normal maintenance.
2. Install the correct LuckPerms release for your Minecraft version, if needed.
3. Download `saschat-1.0.0.jar` from the project's GitHub Releases or CurseForge and place it in `mods`.
4. Remove competing native display-name decorators, such as Fabric Custom Names, if present.
5. Start the server and check chat using your existing LuckPerms metadata.

For example, an administrator can use `/lp group member meta setprefix 10 "&a[MEMBER]&r"` and `/lp group builder meta setsuffix 10 "&9&l[B]"` to configure their own ranks. These are optional examples, not required settings.

## Compatibility and verification

The same stable JAR passed 97 automated checks across the three listed Minecraft versions. The matrix covers formatting, live metadata changes, fallback behavior, native chat logs, Carpet fake players, TAB sorting and No Chat Reports. All five runtime classes are byte-identical to the release candidate used on Sticks & Stones SMP. The stable package adds release metadata and the license, not runtime changes.

Authenticated signed-client chat and every Discord/chat-mod integration were not independently exercised in the public test matrix. The server owner has reported successful production use, including Discord. Other mods that replace the native display name may conflict.

See [COMPATIBILITY.md](COMPATIBILITY.md) for the exact test matrix and limitations. See [BUILDING.md](BUILDING.md) to reproduce the build using pinned dependencies; see [CHANGELOG.md](CHANGELOG.md) for changes.

## Support

GitHub Issues is the primary support channel. Include Minecraft, Loader and LuckPerms versions, relevant mods, and minimal steps to reproduce. Share only sanitized error excerpts; do not post private logs or credentials. See [SECURITY.md](SECURITY.md) for security reporting.

## Development transparency

The implementation, documentation and original vector branding were substantially developed with generative AI under the direction of the Sticks & Stones server owner. Automated tests and owner-reported production use support the release; the maintainers are responsible for reviewing it. SASChat does not use AI at runtime.

## Built for Sticks & Stones SMP

<img src="docs/assets/community-mark.png" alt="Official Sticks &amp; Stones SMP logo" width="72" align="right">

We made SASChat for our own Java survival community: a permanent world, technical Minecraft and a real player-run economy. We wanted a small utility that other Fabric server owners could use too.

If you're curious where it started, visit `sticksandstonessmp.playit.plus` or [meet our community on Discord](https://discord.gg/VhzB2fbskj). Membership is completely optional and never required to use SASChat or receive support.

## License

MIT for the SASChat software to the extent the maintainers hold the rights to license it. See [LICENSE](LICENSE) and [THIRD_PARTY.md](THIRD_PARTY.md). Third-party materials retain their respective licenses; the Sticks & Stones visual identity is separate. Independent project, not affiliated with Mojang or Microsoft.

