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
