import type { CSSProperties, ReactNode } from "react";

interface MarkerProps {
  children: ReactNode;
  /** Short status labels lean slightly, like a quick marker pass; sentences stay straight. */
  tilt?: boolean;
  style?: CSSProperties;
}

/**
 * Evidenziatore (Cartoleria `highlight`): marks only what is still to do — "ingredienti da
 * inserire", "2 pasti da decidere". Never a selection, a favorite or "today", never over a quantity.
 */
export function Marker({ children, tilt = false, style }: MarkerProps) {
  return (
    <span
      style={{
        display: "inline-block",
        background: "var(--highlight)",
        color: "var(--on-highlight)",
        fontWeight: 600,
        padding: "1px 7px",
        borderRadius: "2px 10px 3px 8px",
        whiteSpace: "nowrap",
        transform: tilt ? "rotate(-1.5deg)" : undefined,
        ...style,
      }}>
      {children}
    </span>
  );
}
