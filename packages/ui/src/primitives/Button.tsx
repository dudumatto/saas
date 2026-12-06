import type { ButtonHTMLAttributes } from 'react';
import './primitives.css';

type Props = ButtonHTMLAttributes<HTMLButtonElement> & { variant?: 'primary' | 'secondary' | 'destructive' };
export function Button({ variant = 'primary', className = '', ...props }: Props) {
  return <button className={`ui-button ui-button--${variant} ${className}`.trim()} {...props} />;
}
