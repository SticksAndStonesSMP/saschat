# Changelog

## 1.0.0

Initial stable release.

- Apply effective LuckPerms prefix and suffix to Minecraft's native player display name.
- Preserve legacy colors, hexadecimal colors, formatting resets, personal titles, inherited metadata, whitespace and white usernames.
- Safe vanilla fallback when the provider/user/metadata is unavailable.
- One server-side mixin; no chat interception, rebroadcasting, configuration, commands, scheduled work or network requests.
- One JAR targets Minecraft 26.3, 26.4 and 26.4.1; Java 25.
- Open source, pinned reproducible build and isolated regression harness.

Runtime logic is unchanged from the tested release candidate; version, author, license and public documentation are updated.
