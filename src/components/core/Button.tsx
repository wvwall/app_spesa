import type { ButtonHTMLAttributes, CSSProperties } from "react";

type ButtonVariant = "primary" | "ghost" | "warn";
type ButtonSize = "regular" | "compact";

interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: ButtonVariant;
  /** "regular": the full-width button of a screen (50px). "compact": inside a card, a row, a
   * sheet or an inline form (44px, radius 10, 15px label). */
  size?: ButtonSize;
  fullWidth?: boolean;
  style?: CSSProperties;
}

/** Quaderno button (Cartoleria `Pulsante`): primary = biro-pieno fill, ghost = biro outline,
 * warn = pomodoro outline for actions that take something away. Never a pill, never bare text.
 * An icon may lead the label (pass it in children). */
export function Button({ variant = "primary", size = "regular", fullWidth, children, style, ...rest }: ButtonProps) {
  const compact = size === "compact";
  const full = fullWidth ?? !compact;
  const outline = variant !== "primary";
  const base: CSSProperties = {
    display: full ? "flex" : "inline-flex",
    alignItems: "center",
    justifyContent: "center",
    gap: 6,
    width: full ? "100%" : "auto",
    boxSizing: "border-box",
    minHeight: compact ? 44 : 50,
    border: 0,
    borderRadius: compact ? 10 : "var(--radius-card,14px)",
    padding: compact ? "0 14px" : "0 16px",
    font: "inherit",
    fontFamily: "var(--font-text)",
    fontWeight: 600,
    fontSize: compact ? 15 : 17,
    lineHeight: compact ? "20px" : "22px",
    cursor: "pointer",
    textAlign: "center",
    background: "var(--biro-pieno)",
    color: "var(--on-biro, #fff)",
  };
  if (outline) {
    const ink = variant === "warn" ? "var(--pomodoro)" : "var(--biro)";
    Object.assign(base, { background: "transparent", color: ink, border: `1.5px solid ${ink}` });
  }
  if (rest.disabled) {
    Object.assign(base, { opacity: 0.45, cursor: "default" });
  }
  return (
    <button type="button" style={{ ...base, ...style }} {...rest}>
      {children}
    </button>
  );
}
