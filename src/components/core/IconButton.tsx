import type { ButtonHTMLAttributes, CSSProperties } from "react";

type IconButtonTone = "default" | "positive" | "danger";

interface IconButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  /** Required: icon-only buttons need an accessible name. */
  "aria-label": string;
  /** "danger" for actions that take something away (delete): pomodoro icon. "positive" for a
   * state that is done or included: basilico icon. */
  tone?: IconButtonTone;
  style?: CSSProperties;
}

/** Quaderno icon button: a 44px square of card with a 1px line border and radius-riga, biro icon
 * (pomodoro for danger). Page actions in the header, row actions, steppers, close buttons. */
export function IconButton({ tone = "default", style, children, ...rest }: IconButtonProps) {
  return (
    <button
      type="button"
      style={{
        flex: "none",
        width: 44,
        height: 44,
        boxSizing: "border-box",
        borderRadius: "var(--radius-riga, 12px)",
        border: "1px solid var(--border-quiet)",
        background: "var(--surface-card)",
        display: "grid",
        placeItems: "center",
        color: tone === "danger" ? "var(--pomodoro)" : tone === "positive" ? "var(--basilico)" : "var(--biro)",
        cursor: rest.disabled ? "default" : "pointer",
        opacity: rest.disabled ? 0.45 : 1,
        ...style,
      }}
      {...rest}
    >
      {children}
    </button>
  );
}
