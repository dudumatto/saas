# ADR-0012 — OpenTelemetry opcional e coleta local sob demanda

- **Status:** aceita para instrumentação (06/12/2026).
- **Bloqueia:** propagação segura de traces antes de operações assíncronas/integrações.
- **Pode esperar:** escolha de backend de traces, SLOs, alertas, sampling por tenant e retenção operacional.

## Decisão

- Usar Micrometer Tracing com bridge OpenTelemetry e exporter OTLP gerenciados pelo BOM Spring.
- Default sampling é zero e nenhum collector é iniciado. O perfil `otel` ativa sampling 10% e endpoint apenas por env; o destino local padrão é loopback.
- Não registrar corpo, tokens, segredo, PII, dados financeiros ou IDs de tenant como atributo/tag. IDs de alta cardinalidade ficam fora de métricas.
- Health permanece a única rota Actuator exposta. Logs minimizam IDs e usam correlation/traceId sem valores sensíveis.

## Gate operacional

Antes de ativar collector ou enviar telemetria a outro ambiente, documentar destino, acesso, criptografia, retenção, sampling, redaction e custo. Nenhum serviço pago ou collector local entra no Compose padrão.
