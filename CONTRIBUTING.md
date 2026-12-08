# Como contribuir

1. Abra uma **Issue** descrevendo o problema ou a ideia (use os modelos de bug
   ou de melhoria).
2. Crie um branch a partir de `main` (`fix/...`, `feat/...` ou `docs/...`).
3. Antes do Pull Request, rode localmente:

   ```powershell
   make -B -C firmware/atmega328p          # firmwares AVR, -Wall -Wextra -Werror
   make -B -C firmware/pc_gateway          # gateway C
   cd app/vortex_guard_app; flutter analyze; flutter test
   ```

4. Se mudar circuito, teste no simulador e anexe uma captura ao PR.
5. Abra o **Pull Request** com `Closes #N`; o GitHub Actions precisa passar.

## Regras do projeto

- Edite os arquivos `.pdsprj` somente pelo Proteus (edições externas já
  corromperam o projeto).
- O projeto SimulIDE (`VortexGuard_RXD_4LED_FINAL.sim1`) é o perfil manual de
  referência: não altere sem combinar antes.
- Não versionar credenciais, chaves ou arquivos de build.
- Este é um protótipo didático: não descreva funções como prontas para alertas
  reais.

## Créditos de contribuição assistida por IA

- **Yuttita (ChatGPT, OpenAI):** assistência técnica em documentação, planejamento de manutenção, revisão de validações e monitoramento independente no GitHub Actions (PRs #21, #23, #24 e #26). Também preparou a validação e o registro local dos avisos oficiais do INMET em uma branch de testes; essa integração ainda não faz parte da versão principal.
- **Claude (Anthropic):** colaboração técnica assistida, pesquisa e sugestões de manutenção.

As contribuições de IA não substituem a autoria acadêmica nem a responsabilidade do proprietário. Siga o [protocolo de coordenação](COORDENACAO-IA.md) e preserve o [cronograma de manutenção](docs/AI_MAINTENANCE_SCHEDULE.md).
