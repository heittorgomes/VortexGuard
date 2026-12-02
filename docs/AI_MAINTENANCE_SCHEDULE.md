# Manutenção mensal e inovação experimental

Heittor Araújo Gomes autoriza ChatGPT e Claude a consultar fontes públicas antes de propor ou aplicar qualquer correção ou novo recurso, inclusive fora da revisão mensal. O assistente que atuar na tarefa deve conferir o comportamento atual no repositório, pesquisar a documentação técnica e trabalhos relacionados e registrar no PR a data, os links, os achados e como eles fundamentam a mudança. Para propostas experimentais, indicar o diferencial a testar e o alcance da busca. A implementação segue a autorização do mantenedor e o fluxo abaixo.

- Dia 5: Claude pesquisa e apresenta sugestões, sem editar código.
- Dia 6: ChatGPT revisa sugestões e a versão atual dos arquivos, avalia viabilidade e propõe uma mudança por vez.
- Após aprovação explícita do proprietário: uma única IA implementa a mudança em branch separada, valida e documenta resultados.
- Não alterar pinos, limites, nomes ou reescrever firmware sem aprovação. Preservar E-STOP e testes existentes.
- Status: SUGERIDO, APROVADO, IMPLEMENTADO, TESTADO (somente com evidência real).
- Investigar conceitos experimentais originais sem alegar ineditismo mundial sem evidência. Não tratar protótipos como sistemas de segurança certificados.
- Validar Flutter, AVR, MQTT, Windows e, quando disponível, interface, áudio, buzina e simuladores no PC autorizado.

Este documento serve também como aviso de coordenação ao Claude quando consultar o repositório. Não configura nem comprova uma automação externa do Claude.
