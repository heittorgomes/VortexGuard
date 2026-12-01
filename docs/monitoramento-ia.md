# Monitoramento independente das automações

O workflow `.github/workflows/monitor-ia.yml` verifica diariamente às 10h17 de Brasília (13h17 UTC) a presença do cronograma e, a partir do dia 6, do relatório mensal do Claude. Também verifica arquivos críticos em PRs e permite execução manual. Falhas aparecem no GitHub Actions; notificações dependem das preferências do proprietário.

Não usa APIs pagas de IA nem depende do PC. Não reativa automações externas, não comprova execução do ChatGPT, não valida conteúdo dos relatórios nem impede administradores de desativar Actions. Agendamentos do GitHub podem atrasar ou ser desativados por inatividade. Para proteção adicional, o proprietário deve configurar regras de branch e exigir o check integrity após sua primeira execução bem-sucedida. Preserve o cronograma e histórico de melhorias; alterações exigem aprovação do proprietário.
