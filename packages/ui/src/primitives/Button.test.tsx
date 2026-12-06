import { renderToStaticMarkup } from 'react-dom/server';
import { describe, expect, it } from 'vitest';
import { Button } from './Button';

describe('Button', () => {
  it('aplica o estilo primário padrão e respeita estado desabilitado', () => {
    const html = renderToStaticMarkup(<Button disabled>Salvar</Button>);
    expect(html).toContain('ui-button--primary');
    expect(html).toContain('disabled=""');
    expect(html).toContain('Salvar');
  });
});
