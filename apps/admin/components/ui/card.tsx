import type { HTMLAttributes } from "react";

/** Small shared card primitives for the supplied dashboard layout. */
export function Card({
  className = "",
  ...props
}: HTMLAttributes<HTMLElement>) {
  return <section className={`card dashboard-card ${className}`} {...props} />;
}
export function CardHeader({
  className = "",
  ...props
}: HTMLAttributes<HTMLDivElement>) {
  return <div className={`dashboard-card-header ${className}`} {...props} />;
}
export function CardContent({
  className = "",
  ...props
}: HTMLAttributes<HTMLDivElement>) {
  return <div className={`dashboard-card-content ${className}`} {...props} />;
}
