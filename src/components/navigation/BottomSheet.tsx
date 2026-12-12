import type { CSSProperties, ReactNode } from "react";

interface BottomSheetProps {
  open?: boolean;
  title?: string;
  intro?: string;
  footer?: ReactNode;
  onClose?: () => void;
  children?: ReactNode;
  /** When true, renders inside a relative container (such as a phone preview frame) instead of filling the screen. */
  container?: boolean;
  style?: CSSProperties;
}

export function BottomSheet({ open = false, title, intro, footer, onClose, children, container = false, style }: BottomSheetProps) {
  const pos = container ? "absolute" : "fixed";
  return (
    <>
      <div
        onClick={onClose}
        style={{
          position: pos,
          inset: 0,
          background: "var(--scrim)",
          opacity: open ? 1 : 0,
          pointerEvents: open ? "auto" : "none",
          transition: "opacity .2s",
          zIndex: 5,
        }}
      />
      <div
        role="dialog"
        aria-label={title}
        aria-hidden={!open}
        inert={!open}
        style={{
          position: pos,
          left: 0,
          right: 0,
          bottom: 0,
          zIndex: 6,
          background: "var(--surface-page)",
          borderRadius: "var(--radius-sheet,20px 20px 0 0)",
          padding: "18px 20px 24px",
          transform: open ? "translateY(0)" : "translateY(105%)",
          transition: "transform var(--dur-sheet,300ms) cubic-bezier(.3,.9,.3,1)",
          boxShadow: "var(--shadow-float,0 -8px 30px rgba(0,0,0,.18))",
          fontFamily: "var(--font-text)",
          color: "var(--text-body)",
          ...style,
        }}
      >
        <div style={{ width: 36, height: 4, borderRadius: 99, background: "var(--border-quiet)", margin: "0 auto 14px" }} />
        {title && (
          <h5 style={{ margin: "0 0 2px", fontFamily: "var(--font-display)", fontSize: 18, fontWeight: 800, letterSpacing: "-.01em" }}>
            {title}
          </h5>
        )}
        {intro && <p style={{ margin: "0 0 14px", fontSize: 13.5, color: "var(--text-secondary)" }}>{intro}</p>}
        {children}
        {footer && (
          <p style={{ display: "flex", alignItems: "center", gap: 4, fontSize: 12, color: "var(--basilico)", margin: "10px 0 0" }}>
            {footer}
          </p>
        )}
      </div>
    </>
  );
}

interface AltOptionProps {
  label: ReactNode;
  hint?: ReactNode;
  /** Leading icon (Lucide, 16px). */
  icon?: ReactNode;
  /** "accent": a creating choice in biro (generate, use as typed); "danger": one that takes
   * something away (remove), in pomodoro. */
  tone?: "default" | "accent" | "danger";
  disabled?: boolean;
  onClick?: () => void;
  style?: CSSProperties;
}

/** A choice in a sheet or a picker: a card row with a line border and radius-riga (Quaderno
 * `BottomSheet`). Use it instead of bare text buttons for lists of options. */
export function AltOption({ label, hint, icon, tone = "default", disabled, onClick, style }: AltOptionProps) {
  return (
    <button
      type="button"
      onClick={onClick}
      disabled={disabled}
      style={{
        display: "flex",
        alignItems: "center",
        gap: 10,
        width: "100%",
        minHeight: 48,
        boxSizing: "border-box",
        textAlign: "left",
        font: "inherit",
        fontFamily: "var(--font-text)",
        cursor: disabled ? "default" : "pointer",
        opacity: disabled ? 0.45 : 1,
        background: "var(--surface-card)",
        border: "1px solid var(--border-quiet)",
        borderRadius: "var(--radius-riga, 12px)",
        padding: "12px 14px",
        marginBottom: 8,
        fontSize: 17,
        lineHeight: "22px",
        fontWeight: 600,
        color: tone === "danger" ? "var(--pomodoro)" : tone === "accent" ? "var(--biro)" : "var(--text-body)",
        ...style,
      }}
    >
      {icon && <span style={{ display: "inline-flex", flex: "none" }}>{icon}</span>}
      <span style={{ minWidth: 0 }}>{label}</span>
      {hint && (
        <small style={{ marginLeft: "auto", color: "var(--text-secondary)", fontWeight: 500, fontSize: 13, flex: "none" }}>{hint}</small>
      )}
    </button>
  );
}
