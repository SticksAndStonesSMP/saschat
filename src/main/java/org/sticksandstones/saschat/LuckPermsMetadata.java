package org.sticksandstones.saschat;

import java.util.UUID;
import net.luckperms.api.LuckPermsProvider;

/** Cached effective metadata only; never loads users, writes data or blocks on a future. */
public final class LuckPermsMetadata {
    public record Affixes(String prefix, String suffix) {}
    private LuckPermsMetadata() {}
    public static Affixes get(UUID id) {
        var user = LuckPermsProvider.get().getUserManager().getUser(id);
        if (user == null) return null;
        var metadata = user.getCachedData().getMetaData();
        String prefix = metadata.getPrefix(), suffix = metadata.getSuffix();
        if ((prefix == null || prefix.isEmpty()) && (suffix == null || suffix.isEmpty())) return null;
        return new Affixes(prefix,suffix);
    }
}
