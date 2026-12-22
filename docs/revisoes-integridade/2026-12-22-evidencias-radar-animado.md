# Revisão de integridade: evidências no radar animado (PR #55)

Escopo: apresentação do índice ambiental já existente sobre a camada de precipitação, apenas para uma leitura API válida da localidade, com marcação de referência, origem e horário de recebimento. A mudança não altera o cálculo do índice, não cria um contorno geográfico de risco e não modifica o firmware nem o sistema de avisos.

Consultas: revisão do PR #54 e documentação pública sobre interpretação de Doppler, observações e marcadores de mapas; revisão dos resultados da análise Flutter e do teste unitário de validade/limiar.
Fontes: [NOAA/NSSL — Tornado Detection](https://www.nssl.noaa.gov/education/svrwx101/tornadoes/detection/), [flutter_map — MarkerLayer](https://docs.fleaflet.dev/layers/marker-layer), [PR #54](https://github.com/heittorgomes/VortexGuard/pull/54).
Similaridades: marcadores de localidade, cartões informativos e indicação da fonte são padrões genéricos de visualização meteorológica. O desenho não reproduz a interface de um produto específico nem reivindica originalidade mundial.
Licencas: nenhuma dependência adicionada, nenhuma imagem ou código de terceiros copiado. Preservada a licença e autoria do projeto.
Limitacoes: marcador representa índice heurístico de leitura ambiental, não probabilidade calibrada, rotação observada, posição do funil, trajetória ou confirmação de tornado. Fonte e hora são da leitura recebida; após dez minutos a marca expira. Não integra Doppler ou câmeras. Validação de compilação e publicação privada pendentes; revisão autoral limitada aos arquivos modificados.
Conclusao: sem pendencias identificadas
