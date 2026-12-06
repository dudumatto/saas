import { Activity, Building2, CircleCheck, ShieldCheck } from 'lucide-react';
import { Panel, StatusBadge } from '@business-erp/ui';

export function App() {
  return <div className="shell">
    <aside className="sidebar" aria-label="Navegação principal">
      <a className="brand-mark" href="#inicio" aria-label="Business ERP, início"><strong>business <span>erp</span></strong></a>
      <div className="nav-label">Navegação</div><a className="nav-link active" href="#inicio"><Activity/> Visão geral</a>
      <div className="sidebar-note"><ShieldCheck/><span>Base segura<br/><small>Ambiente local</small></span></div>
    </aside>
    <div className="main-column"><header className="topbar"><div className="company"><Building2/><span>Minha organização</span><span className="chevron">⌄</span></div><span className="environment"><i/> Desenvolvimento local</span></header>
      <main className="content" id="inicio"><div className="eyebrow">Fundamento do produto</div><h1>Uma base pronta<br/>para crescer com clareza.</h1><p className="intro">O espaço de gestão está sendo preparado com segurança, consistência e cuidado em cada detalhe.</p>
        <Panel className="status-panel" id="status"><div className="panel-heading"><div><div className="section-kicker">Status do ambiente</div><h2>Fundação em andamento</h2></div><StatusBadge><CircleCheck/> Ambiente local</StatusBadge></div><div className="progress-meta"><span>Estrutura inicial do projeto</span><span>Fase 1</span></div></Panel>
        <div className="principles"><div><span className="principle-number">01</span><h3>Dados protegidos</h3><p>Isolamento por organização desde a camada de dados.</p></div><div><span className="principle-number">02</span><h3>Operações confiáveis</h3><p>Integridade e rastreabilidade como parte da fundação.</p></div></div>
        <div className="actions"><a className="ui-button ui-button--primary" href="#status">Acompanhar a fundação</a><span>Primeiro, segurança e estrutura.</span></div>
        <footer>Preparado para apoiar decisões melhores, todos os dias.</footer>
      </main></div>
  </div>;
}
