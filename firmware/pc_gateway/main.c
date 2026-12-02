/*
 * VortexGuard PC gateway
 *
 * Ponte entre a UART do ATmega328P (porta serial do PC) e um broker MQTT,
 * local ou em nuvem.
 *
 *   ATmega --UART/COM--> gateway --MQTT--> broker --Wi-Fi/Internet--> app
 *   app/celular --MQTT--> broker --> gateway --COM--> ATmega (LEDs/buzzer)
 *   simulador do app --vortexguard/command/data--> gateway --> ATmega (RXD)
 *
 * Uso:
 *   vortexguard_gateway [porta_serial] [host_mqtt] [porta_mqtt] [arquivo_csv]
 *
 * Dois modos:
 *   Demonstracao publica (padrao, sem credenciais): broker.hivemq.com:1883,
 *   sem TLS, ou um broker local em 127.0.0.1/localhost. Dados de simulacao;
 *   qualquer pessoa pode ler os topicos.
 *     vortexguard_gateway                      (COM6, broker.hivemq.com:1883)
 *     vortexguard_gateway COM6 127.0.0.1 1883  (broker Mosquitto local)
 *   Seguro (broker privado): defina VG_MQTT_HOST, VG_MQTT_USERNAME,
 *   VG_MQTT_PASSWORD e VG_MQTT_CA_FILE no ambiente. Exige TLS 1.2+ na porta
 *   8883 com verificacao do certificado e do nome do servidor; configuracao
 *   parcial e recusada, sem voltar ao broker publico.
 *   Veja infra/mqtt/README.md e docs/seguranca-mqtt.md.
 *
 * Cada quadro "VG,..." recebido é publicado em vortexguard/telemetry com a
 * flag retain (o broker guarda a última leitura) e também gravado em um
 * arquivo CSV com data e hora (armazenamento local do histórico).
 */

#include <mosquitto.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#ifdef _WIN32
#include <process.h>
#include <windows.h>
#define DEFAULT_SERIAL_PORT "COM6"
static HANDLE serial_handle;
#else
#include <errno.h>
#include <fcntl.h>
#include <termios.h>
#include <unistd.h>
#define DEFAULT_SERIAL_PORT "/dev/ttyUSB0"
static int serial_handle;
#endif

#define PUBLIC_DEMO_HOST "broker.hivemq.com"
#define PUBLIC_DEMO_PORT 1883
#define SECURE_PORT 8883
#define DEFAULT_MQTT_HOST ""
#define DEFAULT_MQTT_PORT 0 /* 0 = porta padrao do modo */
#define DEFAULT_LOG_FILE "vortexguard_log.csv"
#define LINE_CAPACITY 256

#define TOPIC_TELEMETRY "vortexguard/telemetry"
#define TOPIC_ALERT "vortexguard/alert"
#define TOPIC_STATUS "vortexguard/status"
#define TOPIC_COMMANDS "vortexguard/command/#"
#define TOPIC_SIM_DATA "vortexguard/command/data"

typedef struct {
    const char *serial_port;
    const char *mqtt_host;
    int mqtt_port;
    const char *log_path;
} gateway_config_t;

typedef struct {
    const char *topic;
    const char *on_payload;
    const char *off_payload;
    const char *on_command;
    const char *off_command;
} command_route_t;

/* Tabela de comandos remotos aceitos: tópico MQTT -> comando UART. */
static const command_route_t command_routes[] = {
    {"vortexguard/command/buzzer", "ON", "OFF", "CMD,BUZZER,ON", "CMD,BUZZER,OFF"},
    {"vortexguard/command/mode", "AUTO", "SILENT", "CMD,MODE,AUTO", "CMD,MODE,SILENT"},
    {"vortexguard/command/demo", "ON", "OFF", "CMD,DEMO,ON", "CMD,DEMO,OFF"},
    /* Devolve o circuito aos potenciômetros depois do simulador do app. */
    {"vortexguard/command/sensor", "LOCAL", "LOCAL", "CMD,SENSOR,LOCAL",
     "CMD,SENSOR,LOCAL"},
};

static int serial_open(const char *port) {
#ifdef _WIN32
    char device[32];

    /* "\\.\COMx" é necessário para COM10 ou maior. */
    snprintf(device, sizeof(device), "\\\\.\\%s", port);
    serial_handle = CreateFileA(device, GENERIC_READ | GENERIC_WRITE, 0, NULL,
                                OPEN_EXISTING, 0, NULL);
    if (serial_handle == INVALID_HANDLE_VALUE) {
        return 0;
    }
    DCB settings = {0};
    settings.DCBlength = sizeof(settings);
    GetCommState(serial_handle, &settings);
    settings.BaudRate = CBR_9600;
    settings.ByteSize = 8;
    settings.StopBits = ONESTOPBIT;
    settings.Parity = NOPARITY;
    SetCommState(serial_handle, &settings);

    /*
     * Leitura com tempo limite curto: sem isso o ReadFile pode bloquear o
     * handle e atrasar a escrita de comandos remotos vindos do MQTT.
     */
    COMMTIMEOUTS timeouts = {0};
    timeouts.ReadIntervalTimeout = MAXDWORD;
    timeouts.ReadTotalTimeoutMultiplier = MAXDWORD;
    timeouts.ReadTotalTimeoutConstant = 50;
    timeouts.WriteTotalTimeoutConstant = 500;
    SetCommTimeouts(serial_handle, &timeouts);
#else
    serial_handle = open(port, O_RDWR | O_NOCTTY);
    if (serial_handle < 0) {
        return 0;
    }
    struct termios settings;
    tcgetattr(serial_handle, &settings);
    /* Modo bruto: sem eco, sem processamento de linha nem de CR/LF. */
    settings.c_iflag &= ~(IGNBRK | BRKINT | PARMRK | ISTRIP | INLCR | IGNCR |
                          ICRNL | IXON);
    settings.c_oflag &= ~OPOST;
    settings.c_lflag &= ~(ECHO | ECHONL | ICANON | ISIG | IEXTEN);
    cfsetispeed(&settings, B9600);
    cfsetospeed(&settings, B9600);
    settings.c_cflag = (settings.c_cflag & ~CSIZE) | CS8;
    settings.c_cflag |= CLOCAL | CREAD;
    settings.c_cflag &= ~(PARENB | CSTOPB);
#ifdef CRTSCTS
    settings.c_cflag &= ~CRTSCTS;
#endif
    tcsetattr(serial_handle, TCSANOW, &settings);
#endif
    return 1;
}

/*
 * Lê uma linha terminada em LF. Retorna 1 com uma linha completa, 0 se a
 * porta falhou. Linhas maiores que a capacidade são descartadas até o
 * próximo LF, sem encerrar o gateway.
 */
static int serial_read_line(char *line, size_t capacity) {
    size_t length = 0;
    int discarding = 0;

    for (;;) {
        char value;
#ifdef _WIN32
        DWORD received = 0;
        if (!ReadFile(serial_handle, &value, 1, &received, NULL)) {
            return 0;
        }
        if (received == 0) {
            continue;
        }
#else
        ssize_t received = read(serial_handle, &value, 1);
        if (received < 0 && errno == EINTR) {
            continue;
        }
        if (received != 1) {
            return 0;
        }
#endif
        if (value == '\n') {
            if (discarding) {
                discarding = 0;
                length = 0;
                continue;
            }
            line[length] = '\0';
            return 1;
        }
        if (value == '\r' || discarding) {
            continue;
        }
        if (length + 1 < capacity) {
            line[length++] = value;
        } else {
            fprintf(stderr, "Linha serial muito longa descartada\n");
            discarding = 1;
        }
    }
}

static int serial_write_all(const char *buffer, size_t length) {
    while (length > 0) {
#ifdef _WIN32
        DWORD chunk = length > MAXDWORD ? MAXDWORD : (DWORD)length;
        DWORD written = 0;
        if (!WriteFile(serial_handle, buffer, chunk, &written, NULL) ||
            written == 0) {
            return 0;
        }
#else
        ssize_t written = write(serial_handle, buffer, length);
        if (written < 0 && errno == EINTR) {
            continue;
        }
        if (written <= 0) {
            return 0;
        }
#endif
        buffer += written;
        length -= (size_t)written;
    }
    return 1;
}

static int serial_send(const char *text) {
    return serial_write_all(text, strlen(text)) && serial_write_all("\n", 1);
}

/* Converte tópico + payload em comando UART usando a tabela de rotas. */
static const char *route_command(const char *topic, const void *payload,
                                 int payload_length) {
    const size_t count = sizeof(command_routes) / sizeof(command_routes[0]);

    for (size_t index = 0; index < count; ++index) {
        const command_route_t *route = &command_routes[index];
        if (strcmp(topic, route->topic) == 0) {
            const size_t on_length = strlen(route->on_payload);
            const int is_on = payload_length == (int)on_length &&
                              memcmp(payload, route->on_payload, on_length) == 0;
            const size_t off_length = strlen(route->off_payload);
            if (is_on) return route->on_command;
            if (payload_length == (int)off_length &&
                memcmp(payload, route->off_payload, off_length) == 0)
                return route->off_command;
            return NULL;
        }
    }
    return NULL;
}

/*
 * Lê um inteiro sem sinal em text[*pos]; avança *pos. Retorna 0 se não
 * houver dígito ou se o número passar de max.
 */
static int read_number(const char *text, size_t length, size_t *pos,
                       unsigned max, unsigned *value) {
    unsigned result = 0;
    size_t start = *pos;

    while (*pos < length && text[*pos] >= '0' && text[*pos] <= '9') {
        result = result * 10U + (unsigned)(text[*pos] - '0');
        if (result > max) {
            return 0;
        }
        ++*pos;
    }
    *value = result;
    return *pos > start;
}

/*
 * Simulador do app: payload exato "vento=V,pressao=P" (V 0-150 km/h,
 * P 900-1100 hPa). Monta a linha que o firmware do ATmega aceita na UART
 * e que coloca o circuito no modo RXD. Retorna 0 se o payload for inválido.
 */
static int build_simulated_line(const char *payload, int payload_length,
                                char *line, size_t capacity) {
    static const char wind_key[] = "vento=";
    static const char pressure_key[] = "pressao=";
    const size_t length = (size_t)payload_length;
    size_t pos = sizeof(wind_key) - 1;
    unsigned wind = 0;
    unsigned pressure = 0;

    if (length <= pos || memcmp(payload, wind_key, pos) != 0 ||
        !read_number(payload, length, &pos, 150U, &wind) ||
        pos >= length || payload[pos] != ',') {
        return 0;
    }
    ++pos;
    if (length - pos <= sizeof(pressure_key) - 1 ||
        memcmp(payload + pos, pressure_key, sizeof(pressure_key) - 1) != 0) {
        return 0;
    }
    pos += sizeof(pressure_key) - 1;
    if (!read_number(payload, length, &pos, 1100U, &pressure) ||
        pos != length || pressure < 900U) {
        return 0;
    }
    snprintf(line, capacity, "vento=%u,pressao=%u", wind, pressure);
    return 1;
}

static void send_to_atmega(const char *command) {
    if (!serial_send(command)) {
        fprintf(stderr, "Nao foi possivel enviar comando pela porta serial\n");
    } else {
        fprintf(stdout, "Enviado ao ATmega: %s\n", command);
    }
}

static void on_message(struct mosquitto *client, void *userdata,
                       const struct mosquitto_message *message) {
    (void)client;
    (void)userdata;
    if (message->payload == NULL || message->payloadlen <= 0 ||
        message->payloadlen > LINE_CAPACITY || message->retain) {
        return;
    }
    fprintf(stdout, "Comando remoto em %s: %.*s\n", message->topic,
            message->payloadlen, (const char *)message->payload);

    if (strcmp(message->topic, TOPIC_SIM_DATA) == 0) {
        char line[48];
        if (build_simulated_line((const char *)message->payload,
                                 message->payloadlen, line, sizeof(line))) {
            send_to_atmega(line);
        } else {
            fprintf(stderr, "Dados simulados invalidos (use vento=0-150,"
                            "pressao=900-1100)\n");
        }
        return;
    }
    const char *command =
        route_command(message->topic, message->payload, message->payloadlen);
    if (command == NULL) {
        fprintf(stderr, "Topico ou payload de comando invalido: %s\n", message->topic);
        return;
    }
    send_to_atmega(command);
}

static void on_connect(struct mosquitto *client, void *userdata, int result) {
    (void)userdata;
    if (result == 0) {
        /* Refeito a cada reconexão automática. */
        mosquitto_subscribe(client, NULL, TOPIC_COMMANDS, 1);
        mosquitto_publish(client, NULL, TOPIC_STATUS, 6, "ONLINE", 1, true);
        fprintf(stdout, "Conectado ao broker MQTT\n");
    } else {
        fprintf(stderr, "Broker recusou a conexao (%d)\n", result);
    }
}

/* Grava "data_hora;quadro" no CSV. Retorna 0 se não conseguiu gravar. */
static int log_frame(FILE *log_file, const char *line) {
    char timestamp[32];
    const time_t now = time(NULL);
    const struct tm *local = localtime(&now);

    if (log_file == NULL || local == NULL) {
        return 0;
    }
    strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M:%S", local);
    if (fprintf(log_file, "%s;%s\n", timestamp, line) < 0) {
        return 0;
    }
    fflush(log_file);
    return 1;
}

static void publish_alert(struct mosquitto *client, const char *line) {
    char alert[32];
    const char *start = strstr(line, "alerta=");

    if (start == NULL) {
        return;
    }
    start += strlen("alerta=");
    size_t length = strcspn(start, ",");
    if (length >= sizeof(alert)) {
        length = sizeof(alert) - 1;
    }
    memcpy(alert, start, length);
    alert[length] = '\0';
    mosquitto_publish(client, NULL, TOPIC_ALERT, (int)length, alert, 1, true);
}

static gateway_config_t parse_arguments(int argc, char **argv) {
    gateway_config_t config = {DEFAULT_SERIAL_PORT, DEFAULT_MQTT_HOST,
                               DEFAULT_MQTT_PORT, DEFAULT_LOG_FILE};

    const char *host = getenv("VG_MQTT_HOST");
    if (host != NULL) config.mqtt_host = host;
    if (argc > 1) {
        config.serial_port = argv[1];
    }
    if (argc > 2) {
        config.mqtt_host = argv[2];
    }
    if (argc > 3) {
        const int port = atoi(argv[3]);
        if (port > 0 && port <= 65535) {
            config.mqtt_port = port;
        }
    }
    if (argc > 4) {
        config.log_path = argv[4];
    }
    return config;
}

static int env_set(const char *value) { return value != NULL && *value != '\0'; }

static int is_loopback(const char *host) {
    return strcmp(host, "127.0.0.1") == 0 || strcmp(host, "localhost") == 0 ||
           strcmp(host, "::1") == 0;
}

int main(int argc, char **argv) {
    char line[LINE_CAPACITY];
    char client_id[48];
    struct mosquitto *client;
    gateway_config_t config = parse_arguments(argc, argv);

    if (argc > 1 && (strcmp(argv[1], "-h") == 0 ||
                     strcmp(argv[1], "--help") == 0)) {
        printf("Uso: %s [porta_serial] [host_mqtt] [porta_mqtt] [arquivo_csv]\n",
               argv[0]);
        return EXIT_SUCCESS;
    }
    const char *username = getenv("VG_MQTT_USERNAME");
    const char *password = getenv("VG_MQTT_PASSWORD");
    const char *ca = getenv("VG_MQTT_CA_FILE");
    const int secure = env_set(username) || env_set(password) || env_set(ca);
    if (secure) {
        if (config.mqtt_port == 0) config.mqtt_port = SECURE_PORT;
        if (!config.mqtt_host[0] || config.mqtt_port != SECURE_PORT ||
            strcmp(config.mqtt_host, PUBLIC_DEMO_HOST) == 0 ||
            !env_set(username) || !env_set(password) || !env_set(ca)) {
            fprintf(stderr, "Modo seguro incompleto: defina VG_MQTT_HOST (broker privado), "
                            "VG_MQTT_USERNAME, VG_MQTT_PASSWORD e VG_MQTT_CA_FILE; porta 8883.\n");
            return EXIT_FAILURE;
        }
    } else {
        if (!config.mqtt_host[0]) config.mqtt_host = PUBLIC_DEMO_HOST;
        if (config.mqtt_port == 0) config.mqtt_port = PUBLIC_DEMO_PORT;
        if (strcmp(config.mqtt_host, PUBLIC_DEMO_HOST) != 0 &&
            !is_loopback(config.mqtt_host)) {
            fprintf(stderr, "Sem TLS, so o broker publico de demonstracao ou um broker local "
                            "(127.0.0.1) sao aceitos. Para outro host, use o modo seguro.\n");
            return EXIT_FAILURE;
        }
        fprintf(stderr, "Aviso: modo demonstracao publica, sem TLS nem senha "
                        "(%s:%d). Use apenas com dados de simulacao.\n",
                config.mqtt_host, config.mqtt_port);
    }
    if (!serial_open(config.serial_port)) {
        fprintf(stderr, "Nao foi possivel abrir %s\n", config.serial_port);
        return EXIT_FAILURE;
    }

    FILE *log_file = fopen(config.log_path, "a");
    if (log_file == NULL) {
        fprintf(stderr, "Aviso: sem registro CSV em %s\n", config.log_path);
    }

    mosquitto_lib_init();
#ifdef _WIN32
    snprintf(client_id, sizeof(client_id), "vortexguard-pc-%d", _getpid());
#else
    snprintf(client_id, sizeof(client_id), "vortexguard-pc-%d", (int)getpid());
#endif
    client = mosquitto_new(client_id, true, NULL);
    if (client == NULL) {
        fprintf(stderr, "Nao foi possivel criar o cliente MQTT\n");
        return EXIT_FAILURE;
    }
    if (secure &&
        (mosquitto_username_pw_set(client, username, password) != MOSQ_ERR_SUCCESS ||
         mosquitto_tls_set(client, ca, NULL, NULL, NULL, NULL) != MOSQ_ERR_SUCCESS ||
         mosquitto_tls_opts_set(client, 1, "tlsv1.2", NULL) != MOSQ_ERR_SUCCESS ||
         mosquitto_tls_insecure_set(client, false) != MOSQ_ERR_SUCCESS)) {
        fprintf(stderr, "Configuracao MQTT TLS recusada\n");
        mosquitto_destroy(client);
        mosquitto_lib_cleanup();
        if (log_file != NULL) fclose(log_file);
        return EXIT_FAILURE;
    }
    mosquitto_will_set(client, TOPIC_STATUS, 7, "OFFLINE", 1, true);
    mosquitto_connect_callback_set(client, on_connect);
    mosquitto_message_callback_set(client, on_message);
    if (mosquitto_connect(client, config.mqtt_host, config.mqtt_port, 60) !=
        MOSQ_ERR_SUCCESS) {
        fprintf(stderr, "Nao foi possivel conectar ao broker %s:%d\n",
                config.mqtt_host, config.mqtt_port);
        return EXIT_FAILURE;
    }
    mosquitto_loop_start(client);
    printf("Gateway: %s <-> %s://%s:%d, registro em %s\n",
           config.serial_port, secure ? "mqtts" : "mqtt", config.mqtt_host, config.mqtt_port,
           config.log_path);

    while (serial_read_line(line, sizeof(line))) {
        if (strncmp(line, "VG,", 3) != 0) {
            continue;
        }
        mosquitto_publish(client, NULL, TOPIC_TELEMETRY, (int)strlen(line), line,
                          1, true);
        publish_alert(client, line);
        log_frame(log_file, line);
        printf("%s\n", line);
        fflush(stdout);
    }

    fprintf(stderr, "Porta serial encerrada\n");
    mosquitto_publish(client, NULL, TOPIC_STATUS, 7, "OFFLINE", 1, true);
    mosquitto_loop_stop(client, true);
    mosquitto_disconnect(client);
    mosquitto_destroy(client);
    mosquitto_lib_cleanup();
    if (log_file != NULL) {
        fclose(log_file);
    }
    return EXIT_SUCCESS;
}
