import { renderToStaticMarkup } from 'react-dom/server';
import { describe, expect, it } from 'vitest';
import { App } from './App';

describe('fundação visual', () => {
  it('renderiza a experiência em português e o estado local', () => {
    const html = renderToStaticMarkup(<App />);
    expect(html).toContain('Fundação em andamento');
    expect(html).toContain('Desenvolvimento local');
    expect(html).toContain('aria-label="Navegação principal"');
  });
});
