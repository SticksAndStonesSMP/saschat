package org.sticksandstones.saschat.mixin;
import org.sticksandstones.saschat.LegacyFormatting;
import org.sticksandstones.saschat.LuckPermsMetadata;

import java.util.List;
import net.fabricmc.loader.api.FabricLoader;
import net.minecraft.network.chat.Component;
import net.minecraft.network.chat.MutableComponent;
import net.minecraft.network.chat.Style;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.entity.player.Player;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.ModifyArg;

/** The only Minecraft-dependent class. Native team and hover decoration still run afterward. */
@Mixin(value = Player.class, remap = false)
abstract class PlayerDisplayNameMixin {
    @ModifyArg(method = "getDisplayName()Lnet/minecraft/network/chat/Component;",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/world/scores/PlayerTeam;formatNameForTeam(Lnet/minecraft/world/scores/Team;Lnet/minecraft/network/chat/Component;)Lnet/minecraft/network/chat/MutableComponent;", remap = false),
        index = 1, require = 1, remap = false)
    private Component saschat$decorateName(Component vanilla) {
        if (!((Object)this instanceof ServerPlayer player) || !FabricLoader.getInstance().isModLoaded("luckperms")) return vanilla;
        try {
            var affixes = LuckPermsMetadata.get(player.getUUID());
            if (affixes == null) return vanilla;
            var prefix = LegacyFormatting.parse(affixes.prefix());
            var suffix = LegacyFormatting.parse(affixes.suffix());
            if (prefix.isEmpty() && suffix.isEmpty()) return vanilla;
            MutableComponent result = Component.empty();
            saschat$append(result,prefix);
            if (!prefix.isEmpty() && !Character.isWhitespace(prefix.getLast().text().charAt(prefix.getLast().text().length()-1)))
                result.append(Component.literal(" ").setStyle(saschat$style(LegacyFormatting.WHITE,0)));
            result.append(vanilla.copy().setStyle(saschat$style(LegacyFormatting.WHITE,0)));
            if (!suffix.isEmpty() && !Character.isWhitespace(suffix.getFirst().text().charAt(0)))
                result.append(Component.literal(" ").setStyle(saschat$style(LegacyFormatting.WHITE,0)));
            saschat$append(result,suffix);
            return result;
        } catch (IllegalStateException | IllegalArgumentException | LinkageError unavailable) {
            return vanilla;
        }
    }
    private static void saschat$append(MutableComponent target,List<LegacyFormatting.Span> spans) {
        for (var span : spans) target.append(Component.literal(span.text()).setStyle(saschat$style(span.rgb(),span.flags())));
    }
    private static Style saschat$style(int rgb,int flags) {
        return Style.EMPTY.withColor(rgb).withBold((flags & LegacyFormatting.BOLD)!=0)
            .withItalic((flags & LegacyFormatting.ITALIC)!=0).withUnderlined((flags & LegacyFormatting.UNDERLINE)!=0)
            .withStrikethrough((flags & LegacyFormatting.STRIKE)!=0).withObfuscated((flags & LegacyFormatting.OBFUSCATED)!=0);
    }
}
