import type { HTMLAttributes } from 'react';
import './primitives.css';

export function StatusBadge({ className = '', ...props }: HTMLAttributes<HTMLSpanElement>) {
  return <span className={`ui-status-badge ${className}`.trim()} {...props} />;
}
