package org.sticksandstones.saschat.test;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Optional;
import net.fabricmc.api.ModInitializer;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.minecraft.network.chat.ChatType;
import net.minecraft.network.chat.PlayerChatMessage;
import net.minecraft.network.chat.Style;

/** Isolated test instrument only, never included in the release. */
public final class TestProbe implements ModInitializer {
    private int ticks;
    @Override public void onInitialize() {
        ServerTickEvents.END_SERVER_TICK.register(server -> {
            if (++ticks % 10 != 0) return;
            Path request=Path.of("saschat-probe.request");
            if (!Files.isRegularFile(request)) return;
            try {
                String[] args=Files.readString(request).strip().split("\\|",2);
                Files.delete(request);
                if (args[1].equals("preloadlp")) {
                    var uuid=java.util.UUID.nameUUIDFromBytes(("OfflinePlayer:"+args[0].toLowerCase(java.util.Locale.ROOT)).getBytes(java.nio.charset.StandardCharsets.UTF_8));
                    net.luckperms.api.LuckPermsProvider.get().getUserManager().loadUser(uuid,args[0])
                        .whenComplete((user,error)->System.out.println(error==null?"SASCHAT_LP_PRELOADED "+uuid:"SASCHAT_LP_FAILED "+error));
                    return;
                }
                var player=server.getPlayerList().getPlayerByName(args[0]);
                if (player==null) { System.out.println("SASCHAT_MISSING "+args[1]); return; }
                if (args[1].equals("loadlp")) {
                    net.luckperms.api.LuckPermsProvider.get().getUserManager().loadUser(player.getUUID(),args[0])
                        .whenComplete((user,error)->System.out.println(error==null?"SASCHAT_LP_LOADED "+player.getUUID():"SASCHAT_LP_FAILED "+error));
                    return;
                }
                var name=player.getDisplayName();
                StringBuilder styled=new StringBuilder();
                appendStyles(name, Style.EMPTY, styled);
                System.out.println("SASCHAT_NAME "+args[1]+" "+name.getString()+" || "+styled);
                server.getPlayerList().broadcastChatMessage(PlayerChatMessage.unsigned(player.getUUID(),"SASCHAT_PROBE_"+args[1]),player,ChatType.bind(ChatType.CHAT,player));
                if (net.fabricmc.loader.api.FabricLoader.getInstance().isModLoaded("tab")) {
                    var api=me.neznamy.tab.api.TabAPI.getInstance();
                    var tab=api.getPlayer(player.getUUID());
                    if(tab==null || !tab.isLoaded()) System.out.println("SASCHAT_TAB_UNAVAILABLE "+args[1]);
                    else {
                        var manager=api.getTabListFormatManager();
                        System.out.println("SASCHAT_TAB "+args[1]+" group="+tab.getGroup()+" prefix="+manager.getOriginalReplacedPrefix(tab)+" name="+manager.getOriginalReplacedName(tab)+" suffix="+manager.getOriginalReplacedSuffix(tab)+" team="+api.getSortingManager().getOriginalTeamName(tab));
                    }
                }
                // Timing sample, not a Spark/MSPT measurement. Avoid retaining results.
                for(int i=0;i<1000;i++) player.getDisplayName().getString();
                                var management=java.lang.management.ManagementFactory.getThreadMXBean();
                com.sun.management.ThreadMXBean alloc=management instanceof com.sun.management.ThreadMXBean bean && bean.isThreadAllocatedMemorySupported()?bean:null;
                if(alloc!=null && !alloc.isThreadAllocatedMemoryEnabled()) alloc.setThreadAllocatedMemoryEnabled(true);
                long tid=Thread.currentThread().threadId();
                long before=alloc==null?-1:alloc.getThreadAllocatedBytes(tid);
                long start=System.nanoTime(); int sum=0;
                for (int i=0;i<1000;i++) sum+=player.getDisplayName().getString().length();
                long elapsed=System.nanoTime()-start;
                long allocated=alloc==null?-1:alloc.getThreadAllocatedBytes(tid)-before;
                System.out.println("SASCHAT_ALLOC "+args[1]+" "+allocated+" bytes/1000 names");
                System.out.println("SASCHAT_TIMING "+args[1]+" "+elapsed+" ns/1000 names (length sum "+sum+")");
            } catch (Exception e) { System.out.println("SASCHAT_PROBE_ERROR "+e); e.printStackTrace(); }
        });
    }
    // The generic Component.visit signature changed in 26.4. Literal traversal is stable.
    private static void appendStyles(net.minecraft.network.chat.Component component, Style parent, StringBuilder out) {
        Style style=component.getStyle().applyTo(parent);
        if (!(component.getContents() instanceof net.minecraft.network.chat.contents.PlainTextContents literal))
            throw new IllegalStateException("Unexpected non-literal component in synthetic name");
        String text=literal.text();
        if(!text.isEmpty()) {
            int rgb=style.getColor()==null?0xffffff:style.getColor().getValue();
            int flags=(style.isBold()?1:0)|(style.isItalic()?2:0)|(style.isUnderlined()?4:0)|(style.isStrikethrough()?8:0)|(style.isObfuscated()?16:0);
            out.append(String.format("%06X:%d:%s;",rgb,flags,text));
        }
        for(var child:component.getSiblings()) appendStyles(child,style,out);
    }
}
