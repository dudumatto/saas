import type { HTMLAttributes } from 'react';
import './primitives.css';

export function Panel({ className = '', ...props }: HTMLAttributes<HTMLElement>) {
  return <section className={`ui-panel ${className}`.trim()} {...props} />;
}
