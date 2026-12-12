import type { CSSProperties, ReactNode } from "react";
import { Plus } from "lucide-react";

interface AddSlotProps {
  children: ReactNode;
  onClick?: () => void;
  style?: CSSProperties;
}

/** Riquadro tratteggiato (Cartoleria): an empty place to fill — "+ aggiungi articolo". Dashed
 * line border, transparent, the plus in biro. The same shape as an empty meal in the week. */
export function AddSlot({ children, onClick, style }: AddSlotProps) {
  return (
    <button
      type="button"
      onClick={onClick}
      style={{
        display: "flex",
        alignItems: "center",
        gap: 6,
        width: "100%",
        boxSizing: "border-box",
        minHeight: 48,
        padding: "0 14px",
        border: "1px dashed var(--border-quiet)",
        borderRadius: "var(--radius-card, 14px)",
        background: "transparent",
        font: "inherit",
        fontFamily: "var(--font-text)",
        fontSize: 15,
        fontWeight: 500,
        color: "var(--text-secondary)",
        textAlign: "left",
        cursor: "pointer",
        ...style,
      }}>
      <Plus size={16} strokeWidth={2.25} style={{ color: "var(--biro)", flex: "none" }} />
      {children}
    </button>
  );
}
