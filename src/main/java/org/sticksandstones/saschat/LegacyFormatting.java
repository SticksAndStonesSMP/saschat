package org.sticksandstones.saschat;

import java.util.ArrayList;
import java.util.List;

/** Parses legacy LuckPerms text without depending on Minecraft. */
public final class LegacyFormatting {
    private static final String COLORS = "0123456789abcdef";
    private static final int[] RGB = {0x000000,0x0000AA,0x00AA00,0x00AAAA,0xAA0000,0xAA00AA,0xFFAA00,0xAAAAAA,
        0x555555,0x5555FF,0x55FF55,0x55FFFF,0xFF5555,0xFF55FF,0xFFFF55,0xFFFFFF};
    public static final int WHITE = 0xFFFFFF;
    public static final int BOLD=1, ITALIC=2, UNDERLINE=4, STRIKE=8, OBFUSCATED=16;
    public record Span(String text, int rgb, int flags) {}
    private LegacyFormatting() {}

    public static List<Span> parse(String s) {
        List<Span> out = new ArrayList<>();
        if (s == null || s.isEmpty()) return out;
        StringBuilder text = new StringBuilder();
        int rgb = WHITE, flags = 0;
        for (int i=0;i<s.length();i++) {
            char ch = s.charAt(i);
            if (Character.isISOControl(ch)) throw new IllegalArgumentException("Control character in metadata");
            if ((ch == '&' || ch == '\u00a7') && i+1 < s.length()) {
                char code = Character.toLowerCase(s.charAt(i+1));
                if (ch == '&' && code == '&') { text.append('&'); i++; continue; }
                int color = COLORS.indexOf(code), nextRgb = rgb, nextFlags = flags, consumed = 1;
                if (color >= 0) { nextRgb = RGB[color]; nextFlags = 0; }
                else if (code == '#' && i+7 < s.length() && s.substring(i+2,i+8).matches("[0-9a-fA-F]{6}")) {
                    nextRgb = Integer.parseInt(s.substring(i+2,i+8),16); nextFlags = 0; consumed = 7;
                } else {
                    nextFlags = switch(code) {
                        case 'k' -> flags | OBFUSCATED;
                        case 'l' -> flags | BOLD;
                        case 'm' -> flags | STRIKE;
                        case 'n' -> flags | UNDERLINE;
                        case 'o' -> flags | ITALIC;
                        case 'r' -> 0;
                        default -> -1;
                    };
                    if (code == 'r') nextRgb = WHITE;
                    if (nextFlags == -1) { text.append(ch); continue; }
                }
                if (rgb != nextRgb || flags != nextFlags) {
                    if (!text.isEmpty()) { out.add(new Span(text.toString(),rgb,flags)); text.setLength(0); }
                    rgb = nextRgb; flags = nextFlags;
                }
                i += consumed;
            } else text.append(ch);
        }
        if (!text.isEmpty()) out.add(new Span(text.toString(),rgb,flags));
        return out;
    }
}
