#include "driver/gpio.h"
#include "driver/uart.h"
#include "esp_event.h"
#include "esp_log.h"
#include "esp_wifi.h"
#include "mqtt_client.h"
#include "nvs_flash.h"
#include <string.h>

#define UART_PORT UART_NUM_2
#define UART_TX GPIO_NUM_17
#define UART_RX GPIO_NUM_16
#define MQTT_URI "mqtt://broker.example:1883"
#define WIFI_SSID "ALTERE_SSID"
#define WIFI_PASSWORD "ALTERE_SENHA"

static const char *TAG = "vortexguard";
static esp_mqtt_client_handle_t mqtt_client;

static void uart_send(const char *text) {
    uart_write_bytes(UART_PORT, text, strlen(text));
    uart_write_bytes(UART_PORT, "\n", 1);
}

static void mqtt_event_handler(void *handler_args, esp_event_base_t base,
                               int32_t event_id, void *event_data) {
    esp_mqtt_event_handle_t event = event_data;
    if (event_id == MQTT_EVENT_CONNECTED) {
        esp_mqtt_client_subscribe(mqtt_client, "vortexguard/command/#", 1);
        ESP_LOGI(TAG, "MQTT conectado");
    } else if (event_id == MQTT_EVENT_DATA) {
        if (event->topic_len == strlen("vortexguard/command/buzzer") &&
            strncmp(event->topic, "vortexguard/command/buzzer", event->topic_len) == 0) {
            uart_send(strncmp(event->data, "ON", event->data_len) == 0
                          ? "CMD,BUZZER,ON"
                          : "CMD,BUZZER,OFF");
        } else if (event->topic_len == strlen("vortexguard/command/mode") &&
                   strncmp(event->topic, "vortexguard/command/mode", event->topic_len) == 0) {
            uart_send(strncmp(event->data, "AUTO", event->data_len) == 0
                          ? "CMD,MODE,AUTO"
                          : "CMD,MODE,SILENT");
        }
    }
}

static void wifi_init(void) {
    esp_netif_init();
    esp_event_loop_create_default();
    esp_netif_create_default_wifi_sta();
    wifi_init_config_t config = WIFI_INIT_CONFIG_DEFAULT();
    esp_wifi_init(&config);
    wifi_config_t wifi_config = {
        .sta = {.ssid = WIFI_SSID, .password = WIFI_PASSWORD},
    };
    esp_wifi_set_mode(WIFI_MODE_STA);
    esp_wifi_set_config(WIFI_IF_STA, &wifi_config);
    esp_wifi_start();
    esp_wifi_connect();
}

void app_main(void) {
    char line[160];
    uint8_t index = 0;
    uint8_t value;
    nvs_flash_init();
    uart_config_t uart_config = {
        .baud_rate = 9600,
        .data_bits = UART_DATA_8_BITS,
        .parity = UART_PARITY_DISABLE,
        .stop_bits = UART_STOP_BITS_1,
        .flow_ctrl = UART_HW_FLOWCTRL_DISABLE,
    };
    uart_driver_install(UART_PORT, 1024, 0, 0, NULL, 0);
    uart_param_config(UART_PORT, &uart_config);
    uart_set_pin(UART_PORT, UART_TX, UART_RX, UART_PIN_NO_CHANGE, UART_PIN_NO_CHANGE);
    wifi_init();
    esp_mqtt_client_config_t mqtt_config = {.broker.address.uri = MQTT_URI};
    mqtt_client = esp_mqtt_client_init(&mqtt_config);
    esp_mqtt_client_register_event(mqtt_client, ESP_EVENT_ANY_ID, mqtt_event_handler, NULL);
    esp_mqtt_client_start(mqtt_client);

    for (;;) {
        if (uart_read_bytes(UART_PORT, &value, 1, pdMS_TO_TICKS(100)) > 0) {
            if (value == '\n' || index == sizeof(line) - 1) {
                line[index] = '\0';
                if (strncmp(line, "VG,", 3) == 0 && mqtt_client != NULL) {
                    esp_mqtt_client_publish(mqtt_client, "vortexguard/telemetry",
                                            line, 0, 1, 0);
                    esp_mqtt_client_publish(mqtt_client, "vortexguard/alert",
                                            strstr(line, "alerta=") + 7, 0, 1, 0);
                }
                index = 0;
            } else if (value != '\r') {
                line[index++] = (char)value;
            }
        }
    }
}
