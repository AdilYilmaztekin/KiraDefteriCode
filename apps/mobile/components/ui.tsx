import { ReactNode } from "react";
import { Pressable, StyleProp, StyleSheet, Text, View, ViewStyle } from "react-native";
import { ChevronRight, CircleCheck, CircleAlert, Clock3, LucideIcon } from "lucide-react-native";
import { colors, radius, spacing } from "../constants/tokens";

export function SectionHeader({ title, action, onAction }: { title: string; action?: string; onAction?: () => void }) {
  return <View style={ui.sectionHeader}><Text style={ui.sectionTitle}>{title}</Text>{action && <Pressable onPress={onAction}><Text style={ui.action}>{action} <ChevronRight size={13} color={colors.orange} /></Text></Pressable>}</View>;
}
export function Surface({ children, style }: { children: ReactNode; style?: StyleProp<ViewStyle> }) {
  return <View style={[ui.surface, style]}>{children}</View>;
}
export function Avatar({ name, size = 42 }: { name?: string; size?: number }) {
  const initials = (name || "?").split(" ").slice(0, 2).map((x) => x[0]).join("").toUpperCase();
  return <View style={[ui.avatar, { width: size, height: size, borderRadius: size / 2 }]}><Text style={[ui.avatarText, { fontSize: size * .32 }]}>{initials}</Text></View>;
}
export function StatusBadge({ status }: { status: string }) {
  const late = status.includes("gecik") || status === "gecikti", done = status === "tamamlandı", partial = status.includes("kısmi");
  const Icon = done ? CircleCheck : late ? CircleAlert : Clock3;
  return <View style={[ui.badge, { backgroundColor: done ? colors.successSoft : late ? colors.dangerSoft : partial ? colors.warningSoft : "#EEF2EF" }]}><Icon size={12} color={done ? colors.success : late ? colors.danger : partial ? colors.warning : colors.muted} /><Text style={[ui.badgeText, { color: done ? colors.success : late ? colors.danger : partial ? colors.warning : colors.muted }]}>{status.replace("_", " ")}</Text></View>;
}
export function EmptyState({ icon: Icon, title, text }: { icon?: LucideIcon; title: string; text: string }) {
  return <View style={ui.empty}>{Icon && <Icon size={26} color={colors.muted} />}<Text style={ui.emptyTitle}>{title}</Text><Text style={ui.emptyText}>{text}</Text></View>;
}
export const ui = StyleSheet.create({
  surface: { backgroundColor: colors.surface, borderRadius: radius.md, padding: spacing.md },
  sectionHeader: { flexDirection: "row", alignItems: "center", justifyContent: "space-between", marginBottom: spacing.sm },
  sectionTitle: { color: colors.ink, fontSize: 16, fontWeight: "800", letterSpacing: -.2 },
  action: { color: colors.orange, fontSize: 12, fontWeight: "800" },
  avatar: { alignItems: "center", justifyContent: "center", backgroundColor: colors.sage },
  avatarText: { color: colors.petrol, fontWeight: "800" },
  badge: { flexDirection: "row", alignItems: "center", gap: 5, paddingHorizontal: 9, paddingVertical: 6, borderRadius: radius.pill, alignSelf: "flex-start" },
  badgeText: { fontSize: 10, fontWeight: "800" },
  empty: { alignItems: "center", paddingVertical: spacing.xl, paddingHorizontal: spacing.lg },
  emptyTitle: { color: colors.ink, fontSize: 14, fontWeight: "800", marginTop: 10 },
  emptyText: { color: colors.muted, fontSize: 12, textAlign: "center", lineHeight: 18, marginTop: 6 },
});
