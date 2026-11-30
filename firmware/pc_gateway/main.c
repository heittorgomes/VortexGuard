/*
 * VortexGuard PC gateway
 *
 * Reads the ATmega serial protocol and publishes it to a local MQTT broker.
 * This version uses the Eclipse Mosquitto MQTT C library and a serial port opened
 * by the operating system. Configure SERIAL_PORT before compiling.
 */

#include <mosquitto.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#include <windows.h>
#ifndef SERIAL_PORT
#define SERIAL_PORT "COM6"
#endif
static HANDLE serial_handle;
#else
#include <errno.h>
#include <fcntl.h>
#include <termios.h>
#include <unistd.h>
#ifndef SERIAL_PORT
#define SERIAL_PORT "/dev/ttyUSB0"
#endif
static int serial_handle;
#endif

#define MQTT_HOST "127.0.0.1"
#define MQTT_PORT 1883

static int serial_open(void) {
#ifdef _WIN32
    serial_handle = CreateFileA(
        SERIAL_PORT, GENERIC_READ | GENERIC_WRITE, 0, NULL, OPEN_EXISTING, 0,
        NULL);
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
#else
    serial_handle = open(SERIAL_PORT, O_RDWR | O_NOCTTY);
    if (serial_handle < 0) {
        return 0;
    }
    struct termios settings;
    tcgetattr(serial_handle, &settings);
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

static int serial_read_line(char *line, size_t capacity) {
    size_t length = 0;
    while (length + 1 < capacity) {
        char value;
#ifdef _WIN32
        DWORD received = 0;
        if (!ReadFile(serial_handle, &value, 1, &received, NULL)) {
            return 0;
        }
        if (received == 0) {
            Sleep(10);
            continue;
        }
#else
        if (read(serial_handle, &value, 1) != 1) {
            return 0;
        }
#endif
        if (value == '\n') {
            line[length] = '\0';
            return 1;
        }
        if (value != '\r') {
            line[length++] = value;
        }
    }
    line[0] = '\0';
    return 0;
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

static void on_message(struct mosquitto *client, void *userdata,
                       const struct mosquitto_message *message) {
    (void)client;
    (void)userdata;
    if (message->payload == NULL) {
        return;
    }
    const char *command = NULL;
    fprintf(stdout, "Comando recebido em %s: %.*s\n", message->topic,
            message->payloadlen, (char *)message->payload);
    if (strcmp(message->topic, "vortexguard/command/buzzer") == 0) {
        command = message->payloadlen == 2 &&
                          memcmp(message->payload, "ON", 2) == 0
                      ? "CMD,BUZZER,ON"
                      : "CMD,BUZZER,OFF";
    } else if (strcmp(message->topic, "vortexguard/command/mode") == 0) {
        command = message->payloadlen == 4 &&
                          memcmp(message->payload, "AUTO", 4) == 0
                      ? "CMD,MODE,AUTO"
                      : "CMD,MODE,SILENT";
    }
    if (command != NULL && !serial_send(command)) {
        fprintf(stderr, "Nao foi possivel enviar comando pela porta serial\n");
    }
}

int main(void) {
    char line[160];
    struct mosquitto *client;

    if (!serial_open()) {
        fprintf(stderr, "Nao foi possivel abrir %s\n", SERIAL_PORT);
        return EXIT_FAILURE;
    }
    mosquitto_lib_init();
    client = mosquitto_new("vortexguard-pc", true, NULL);
    if (client == NULL ||
        mosquitto_connect(client, MQTT_HOST, MQTT_PORT, 60) != MOSQ_ERR_SUCCESS) {
        fprintf(stderr, "Nao foi possivel conectar ao broker MQTT\n");
        return EXIT_FAILURE;
    }
    mosquitto_message_callback_set(client, on_message);
    mosquitto_subscribe(client, NULL, "vortexguard/command/#", 1);
    mosquitto_loop_start(client);
    while (serial_read_line(line, sizeof(line))) {
        if (strncmp(line, "VG,", 3) == 0) {
            mosquitto_publish(client, NULL, "vortexguard/telemetry",
                              (int)strlen(line), line, 1, false);
            char *alert = strstr(line, "alerta=");
            if (alert != NULL) {
                alert += strlen("alerta=");
                char *end = strchr(alert, ',');
                if (end != NULL) {
                    *end = '\0';
                }
                mosquitto_publish(client, NULL, "vortexguard/alert",
                                  (int)strlen(alert), alert, 1, false);
            }
        }
    }
    mosquitto_loop_stop(client, true);
    mosquitto_disconnect(client);
    mosquitto_destroy(client);
    mosquitto_lib_cleanup();
    return EXIT_SUCCESS;
}
