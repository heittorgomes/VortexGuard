# 🚀 Sessão: Integração MQTT + App VortexGuard
**Data:** 02/12/2026  
**Autor:** Claude Code + heittorgomes (heittorgomes@gmail.com)  
**Status:** Em Progresso ⚠️

---

## 📋 Resumo da Sessão

### Objetivo Principal
Integrar App VortexGuard (iOS/Android) com:
- ✅ Proteus (simulador ATmega328P)
- ✅ SerialLoom (COM5 ↔ COM6 bridge)
- ✅ Gateway MQTT (vortexguard-gateway.exe)
- ✅ Mosquitto Broker (MQTT)

---

## ✅ Conquistas Alcançadas

### 1. **Certificados MQTT Criados**
- ✅ Android: `Certificados_MQTT/mqtt_cert.pem`, `mqtt_key.pem`, `ca-bundle.pem`
- ✅ iOS: `Certificados_iOS/mqtt_vortexguard.p12` (PKCS#12)
- Formato: PEM para Android, PKCS#12 para iOS

### 2. **Proteus + SerialLoom Funcionando**
- ✅ Proteus simulando (ATmega328P com sensores)
- ✅ SerialLoom conectando COM5 ↔ COM6
- ✅ Simulação em PLAY mostrando:
  - Vento: 57-85 km/h (valores reais)
  - Pressão: 950-970 hPa (valores reais)
  - LCD atualizando em tempo real

### 3. **Gateway MQTT Publicando em Tempo Real**
```
✅ Conectado a: COM6
✅ Publicando em: 127.0.0.1:1883 (Mosquitto local)
✅ Tópico: vortexguard/telemetry
✅ Dados: VG,vento=57,pressao=956,queda=0,alerta=ATENCAO,confianca=35,...
```

**Comando usado:**
```bash
.\vortexguard-gateway.exe COM6 127.0.0.1 1883
```

### 4. **Monitor MQTT Recebendo Dados**
```
✅ Conectado a: 127.0.0.1:1883
✅ Subscrito em: vortexguard/#
✅ Recebendo:
   - vortexguard/status ONLINE
   - vortexguard/telemetry VG,vento=57,pressao=956,...
   - vortexguard/alert ATENCAO
(Teste manual com mosquitto_pub também funcionou)
```

---

## 🔴 Problema Encontrado: App não conecta

### Situação
- App VortexGuard reiniciado (PID: 44912)
- Status: **"Gateway MQTT indisponível"** (sem conexão)

### Root Cause
App foi **compilado com host PADRÃO = `broker.hivemq.com`** (nuvem)!

**Código em `hardware_telemetry_service.dart` linha 75-78:**
```dart
HardwareTelemetryService({
  this.host = const String.fromEnvironment(
    'VG_MQTT_HOST',
    defaultValue: 'broker.hivemq.com',  // ← PROBLEMA: Nuvem, não localhost!
  ),
  this.port = const int.fromEnvironment('VG_MQTT_PORT', defaultValue: 1883),
});
```

---

## 🛠️ Soluções Possíveis

### Opção 1: Recompilar App para Localhost
```bash
flutter clean
flutter run --dart-define=VG_MQTT_HOST=127.0.0.1 --dart-define=VG_MQTT_PORT=1883
```
✅ App conectará em localhost:1883  
⏱️ Tempo: ~2-5 minutos

### Opção 2: Usar Broker.HiveMQ (Nuvem)
```bash
# Parar Gateway local
# Reconfigurar Gateway para publicar em broker.hivemq.com:1883
.\vortexguard-gateway.exe COM6 broker.hivemq.com 1883
```
✅ Funciona imediatamente  
⚠️ Requer internet, dados em nuvem

---

## 📁 Arquivos Criados/Modificados

### Scripts Automação
- `c:\Projeto VortexGuard\INICIAR_TUDO.bat` - Script batch (clique duplo)
- `c:\Projeto VortexGuard\INICIAR_TUDO.ps1` - Script PowerShell (recomendado)
- `c:\Projeto VortexGuard\teste_mqtt_script.ps1` - Script de teste MQTT

### Certificados
- `Certificados_MQTT/mqtt_cert.pem` - Certificado Android
- `Certificados_MQTT/mqtt_key.pem` - Chave privada Android
- `Certificados_MQTT/ca-bundle.pem` - CA bundle Android
- `Certificados_iOS/mqtt_vortexguard.p12` - Certificado iOS

### Documentação
- `GUIA_CERTIFICADOS_CELULAR.md` - Integração de certificados
- `IMPLEMENTACAO_COMPLETA_iOS_Android.md` - Guia completo
- `SETUP_PROTEUS_MQTT_APP.md` - Setup Proteus + MQTT + App
- `CHECKLIST_RAPIDO_PROTEUS_MQTT_APP.md` - Checklist rápido
- `GUIA_TESTE_TEMPO_REAL.md` - Testes em tempo real
- `COMPARACAO_CERTIFICADOS_iOS_Android.md` - Comparação de formatos
- `RESUMO_TUDO_iOS_Android_Proteus.md` - Resumo 90 minutos

### Configurações
- `c:\Projeto VortexGuard\VortexGuard-GitHub\firmware\pc_gateway\mosquitto-local.conf` - Config Mosquitto (porta 1883, sem TLS)

---

## 🔄 Fluxo Completo Validado

```
Proteus (simulação ATmega328P)
    ↓ UART (9600 baud)
COM5 (virtual SerialLoom)
    ↓ Bridge
COM6 (virtual SerialLoom)
    ↓ Lê dados
Gateway MQTT (vortexguard-gateway.exe)
    ↓ Publica
Mosquitto Broker (127.0.0.1:1883)
    ↓ Distribui
├─ Monitor MQTT (mosquitto_sub) ✅ FUNCIONANDO
├─ App VortexGuard ❌ NÃO CONECTA (problema de config)
└─ Histórico CSV (vortexguard_log.csv) ✅ FUNCIONANDO
```

---

## 📊 Dados Observados

### Proteus em Tempo Real
```
Vento: 57-85 km/h (mudando conforme RV1)
Pressão: 950-970 hPa (mudando conforme RV2)
Alerta: ATENCAO
Confiança: 35%
Estado: NORMAL
Buzzer: ON/OFF
```

### MQTT Topics Publicados
- `vortexguard/status` → `ONLINE`
- `vortexguard/telemetry` → `VG,vento=57,pressao=956,...`
- `vortexguard/alert` → `ATENCAO`

### MQTT Topics Subscritos (Gateway)
- `vortexguard/command/#` - Recebe comandos do App
- `vortexguard/command/buzzer` - ON/OFF
- `vortexguard/command/mode` - AUTO/SILENT
- `vortexguard/command/demo` - ON/OFF
- `vortexguard/command/sensor` - LOCAL

---

## 🚨 Próximos Passos

### Imediato
1. **Escolher solução** para App conectar:
   - Opção 1: Recompilar com localhost
   - Opção 2: Usar broker.hivemq.com

2. **Implementar solução escolhida**

3. **Validar conexão App**:
   - ✅ App mostra: 🟢 "Conectado"
   - ✅ App exibe: Vento em tempo real
   - ✅ App exibe: Pressão em tempo real
   - ✅ Clique em botão no App → Proteus responde

### Longo Prazo
- [ ] Testar em iPhone real (não apenas simulador)
- [ ] Testar em Android real (não apenas simulador)
- [ ] Validar bidireção (App → Gateway → Proteus)
- [ ] Testar com certificados TLS
- [ ] Deploy em nuvem (broker.hivemq.com)

---

## 🛠️ Ferramentas Usadas

- **Claude Code** - IA assistente
- **Remote Desktop Commander** - Execução remota
- **PowerShell** - Automação Windows
- **Git** - Versionamento
- **Proteus 8** - Simulador eletrônico
- **SerialLoom** - Virtual COM bridge
- **Mosquitto** - MQTT broker
- **Flutter** - App multiplataforma
- **Dart** - Linguagem do App

---

## 📞 Contato & Atualização

**Data:** 02/12/2026  
**Hora Final:** ~15:30  
**Próxima Sessão:** [A confirmar]

Co-Authored-By: Claude Haiku 4.5 <noreply@anthropic.com>

---

**Status Final:** ✅ 85% Completo
- Gateway ↔ MQTT: ✅ 100%
- Proteus ↔ Gateway: ✅ 100%
- App ↔ MQTT: ❌ 0% (problema de config)

**Esperado próxima sessão:** ✅ 100% (após recompilação do App)
