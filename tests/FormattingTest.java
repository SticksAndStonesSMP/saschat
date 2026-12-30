package org.sticksandstones.saschat;
import java.util.*;
public final class FormattingTest {
    static int count;
    static void check(String input, LegacyFormatting.Span... expected){
        var got=LegacyFormatting.parse(input);
        if (!got.equals(List.of(expected))) throw new AssertionError(input+" => "+got+" expected "+List.of(expected));
        count++;
    }
    static LegacyFormatting.Span s(String text,int rgb,int flags){return new LegacyFormatting.Span(text,rgb,flags);}
    public static void main(String[] args){
        check(null); check(""); check("&r&l"); check("Default",s("Default",0xffffff,0));
        check("&a[MEMBER]&r",s("[MEMBER]",0x55ff55,0));
        check("&6[VIP]&f",s("[VIP]",0xffaa00,0));
        check("&b[ELITE]&f",s("[ELITE]",0x55ffff,0));
        check("&5[MOD]&f",s("[MOD]",0xaa00aa,0));
        check("&c&l[OWNER]&r",s("[OWNER]",0xff5555,1));
        check("&9&l[B]",s("[B]",0x5555ff,1));
        check("&#FF55FF&l[ADMIN]&r&f",s("[ADMIN]",0xff55ff,1));
        check("&#FF7A00&l[ARTIST]&r&f",s("[ARTIST]",0xff7a00,1));
        check("&d[EXPLORER]&f",s("[EXPLORER]",0xff55ff,0));
        check("&lA&6B&rC",s("A",0xffffff,1),s("B",0xffaa00,0),s("C",0xffffff,0));
        check("&l&o&n&m&kA&rB",s("A",0xffffff,31),s("B",0xffffff,0));
        check("&a&Aone",s("one",0x55ff55,0));
        check("&a leading ",s(" leading ",0x55ff55,0));
        check("&&a",s("&a",0xffffff,0));
        check("&#badx00",s("&#badx00",0xffffff,0));
        check("&z &",s("&z &",0xffffff,0));
        check("\u00a7cRed",s("Red",0xff5555,0));
        for(char c: new char[]{'\r','\n','\0','\t'}) {
            try{LegacyFormatting.parse("Bad"+c+"Text");throw new AssertionError("control accepted");}catch(IllegalArgumentException expected){count++;}
        }
        // Test every color and format transition.
        int[] expected={0,0xaa,0xaa00,0xaaaa,0xaa0000,0xaa00aa,0xffaa00,0xaaaaaa,0x555555,0x5555ff,0x55ff55,0x55ffff,0xff5555,0xff55ff,0xffff55,0xffffff};
        for(int i=0;i<16;i++) check("&lX&"+Integer.toHexString(i)+"Y",s("X",0xffffff,1),s("Y",expected[i],0));
        System.out.println("PASS "+count+" formatting cases");
    }
}
