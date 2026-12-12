import type { CSSProperties } from "react";
import { ChevronLeft, ChevronRight } from "lucide-react";

const cella: CSSProperties = {
  display: "grid",
  placeItems: "center",
  minWidth: 44,
  height: "100%",
  border: 0,
  background: "none",
  color: "var(--biro)",
  font: "inherit",
  fontFamily: "var(--font-text)",
  cursor: "pointer",
};

/** Week selector (Quaderno): one card group, 44px tall, with the previous week, "Oggi" and the
 * next week separated by line dividers. Used by the week planner and the shopping list. */
export function CycleNavigator({
  onPrecedente,
  onOggi,
  onSuccessivo,
}: {
  onPrecedente: () => void;
  onOggi: () => void;
  onSuccessivo: () => void;
}) {
  return (
    <div
      role="group"
      aria-label="Settimana"
      style={{
        display: "inline-flex",
        alignItems: "stretch",
        flex: "none",
        height: 44,
        boxSizing: "border-box",
        border: "1px solid var(--border-quiet)",
        borderRadius: "var(--radius-riga, 12px)",
        background: "var(--surface-card)",
        overflow: "hidden",
      }}>
      <button type="button" aria-label="Settimana precedente" onClick={onPrecedente} style={cella}>
        <ChevronLeft size={20} strokeWidth={2} />
      </button>
      <button
        type="button"
        onClick={onOggi}
        style={{
          ...cella,
          padding: "0 12px",
          fontSize: 15,
          fontWeight: 600,
          borderLeft: "1px solid var(--border-quiet)",
          borderRight: "1px solid var(--border-quiet)",
        }}>
        Oggi
      </button>
      <button type="button" aria-label="Settimana successiva" onClick={onSuccessivo} style={cella}>
        <ChevronRight size={20} strokeWidth={2} />
      </button>
    </div>
  );
}
