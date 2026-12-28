# Plano de monitoramento e infraestrutura

Base: repositório `oracle-infra` e VPS Oracle, conferidos em 28/12/2026 (somente leitura).

## O que já funciona

- 20 containers no ar. Disco principal em 62%, disco do Docker em 10%.
- 19 monitores do Uptime Kuma no ar.
- Nenhum alerta ativo no Prometheus.
- Backup diário às 02:15 (horário de São Paulo), com cópia externa no R2. Último: 28/12, concluído.
- Grafana tem o webhook do Discord configurado, sem erro de envio registrado em 24h.

## Andamento (28/12)

- Fase 0 concluída: correções no commit `febad0e`, na `main`.
- Fase 1 em parte: 15 regras novas no Grafana (`rules-infra.yml`) e os 19 monitores do Kuma com aviso.
- Falta na Fase 1: verificador externo, monitor de WhatsApp e confirmação de um webhook real.
- Pendência encontrada: o workflow `Infra` já falhava no ShellCheck e por isso pula as validações seguintes.

## Lacunas (antes da Fase 1)

| Prioridade | Lacuna | Impacto |
|---|---|---|
| 0 | As 3 correções de 28/12 não estão commitadas. O deploy pela esteira roda `git reset --hard` em `/opt/infra` | O próximo deploy desfaz as correções |
| 1 | Todo o monitoramento mora na própria VPS | Se a VPS cair, ninguém avisa |
| 1 | 15 das 24 regras do Prometheus não têm equivalente no Grafana, e não há Alertmanager | Alerta dispara e não chega a ninguém (carga, swap, inode, memória crítica, container reiniciando) |
| 1 | WhatsApp: `/health/deep` em produção não traz `whatsappReady`, não há monitor dele no Kuma e `MENSAGERIA_DISCORD_WEBHOOK_URL` está vazio | Falha de envio pode passar despercebida |
| 2 | Não há registro de teste de restauração do backup | Não sabemos se o backup restaura |
| 3 | 3 monitores sem notificação (Kuma, web interno, adm interno) | Baixo |

Pendente de confirmação: nenhum `ENOTFOUND` no WAHA desde a correção, mas também nenhum webhook real chegou para provar a entrega.

## Fases

### Fase 0: proteger as correções

1. Commit e push somente de: `Makefile`, `compose/node-exporter/compose.yml`, `compose/prometheus/rules/storage-alerts.yml`, `compose/waha/resolv.conf`, `compose/prometheus/tests/storage-growth.test.yml`.
2. Deixar de fora as demais mudanças locais.
3. O workflow `infra.yml` só valida, não faz deploy.

Pronto quando: `origin/main` contém os 5 arquivos.

### Fase 1: alerta chega em você (24h, via Discord)

1. Levar ao Grafana as regras críticas sem aviso, usando o contato do Discord que já existe.
2. Ligar notificação nos 3 monitores.
3. Criar um verificador externo da API, do site e do painel (ex.: UptimeRobot ou Healthchecks.io). Exige uma conta sua.
4. WhatsApp: preencher o webhook de mensageria, publicar a API com o indicador `whatsappReady` e então criar o monitor. Deploy de produção só com autorização.
5. Confirmar a entrega de um webhook real do WAHA.

Pronto quando: um alerta de teste chega no Discord.

### Fase 2: OpenBot como analista, sem gastar IA à toa

1. Chave SSH exclusiva, presa a um único script de leitura (estado dos containers, disco, memória, alertas, monitores, backup, contagem de erros). Sem leitura de `.env`.
2. Rotina a cada 5 minutos com verificação por script. Tudo verde: nenhum modelo é chamado. Algo errado: o agente investiga e escreve no canal Monitoramento.
3. Relatório diário junto da rotina das 08:30. Capacidade e crescimento às segundas.
4. Agente leve "Vigia" no Composer para essas rotinas, para não usar Claude alto em tarefa repetitiva.
5. Observar uma semana para calibrar os limites de erro nos logs.

Limite: as rotinas só rodam com o OpenBot ligado no Mac. O alerta 24h continua sendo o Discord.

Pronto quando: uma falha simulada gera um diagnóstico no canal e um dia normal não gera nenhuma chamada de modelo.

### Fase 3: confiança na recuperação

1. Restaurar o dump do Postgres em um banco temporário isolado e conferir contagens.
2. Repetir todo mês e registrar o resultado.
3. Painel de saúde no OpenBot.
4. Roteiros curtos para API fora, WhatsApp parado, disco cheio e restauração.

Pronto quando: existe um teste de restauração aprovado e datado.
