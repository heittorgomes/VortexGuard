#define F_CPU 16000000UL

#include <avr/interrupt.h>
#include <avr/io.h>
#include <avr/wdt.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <util/delay.h>

/*
 * Proteus profile: potentiometers by default and optional UART host control.
 * The physical LEDs are PD4 green, PD5 yellow, PD7 red and PD2 blue.
 */
#define LED_GREEN PD4
#define LED_YELLOW PD5
#define LED_RED PD7
#define LED_BLUE PD2
#define BUZZER PD6
#define LCD_RS PB0
#define LCD_E PB1

#define WIND_CHANNEL 0       /* PC0/ADC0, pino 23: vento */
#define PRESSURE_CHANNEL 1   /* PC1/ADC1, pino 24: pressão */
#define SERIAL_LINE_SIZE 192
#define STARTUP_LED_TEST_MS 400
#define LOOP_PERIOD_MS 250
#define DEMO_SAMPLE_TICKS 20
#define LCD_COLUMNS 16

static volatile uint8_t buzzer_enabled = 1;
static volatile uint8_t siren_active;
static volatile uint8_t siren_pattern;
static volatile uint16_t siren_elapsed_ms;
static volatile uint8_t serial_line_ready;
static volatile uint8_t serial_line_length;
static volatile uint8_t serial_line_discarding;
static volatile char serial_line[SERIAL_LINE_SIZE];
static uint8_t demo_mode = 0;
static uint8_t demo_step;
static uint8_t demo_hold_ticks = DEMO_SAMPLE_TICKS;

typedef enum {
    RISK_NORMAL,
    RISK_ATTENTION,
    RISK_PREDICTION,
    RISK_DANGER,
    RISK_SENSOR_FAULT,
    RISK_TORNADO,
} risk_level_t;

static void uart_init(void) {
    const uint16_t ubrr = 103;

    UCSR0A &= ~(1 << U2X0);
    UBRR0H = (uint8_t)(ubrr >> 8);
    UBRR0L = (uint8_t)ubrr;
    UCSR0B = (1 << RXEN0) | (1 << TXEN0) | (1 << RXCIE0);
    UCSR0C = (1 << UCSZ01) | (1 << UCSZ00);
}

static void uart_putc(char value) {
    while (!(UCSR0A & (1 << UDRE0))) {
    }
    UDR0 = value;
}

static void uart_puts(const char *text) {
    while (*text != '\0') {
        uart_putc(*text++);
    }
}

static void adc_init(void) {
    ADMUX = (1 << REFS0);
    ADCSRA = (1 << ADEN) | (1 << ADPS2) | (1 << ADPS1) | (1 << ADPS0);
}

static void siren_init(void) {
    TCCR2A = (1 << WGM21);
    TCCR2B = (1 << CS22);
    OCR2A = 124;
    TIMSK2 = (1 << OCIE2A);
    TCCR1A = 0;
    TCCR1B = (1 << WGM12) | (1 << CS11) | (1 << CS10);
    OCR1A = 249;
    TIMSK1 = (1 << OCIE1A);
}

static void siren_stop_tone(void) {
    PORTD &= ~(1 << BUZZER);
}

static void siren_set_tone(uint8_t compare_value) {
    OCR2A = compare_value;
}

ISR(TIMER2_COMPA_vect) {
    if (siren_active) {
        PORTD ^= 1 << BUZZER;
    } else {
        PORTD &= ~(1 << BUZZER);
    }
}

ISR(TIMER1_COMPA_vect) {
    if (!siren_active) {
        siren_elapsed_ms = 0;
        siren_stop_tone();
        return;
    }

    if (siren_pattern == 1) {
        const uint16_t phase = siren_elapsed_ms % 1600;

        if (phase < 400) {
            siren_set_tone(103);
        } else if (phase < 800) {
            siren_set_tone(138);
        } else if (phase < 1200) {
            siren_set_tone(176);
        } else {
            siren_set_tone(138);
        }
        if (siren_elapsed_ms >= 1599) {
            siren_elapsed_ms = 0;
        } else {
            ++siren_elapsed_ms;
        }
    } else {
        const uint16_t phase = siren_elapsed_ms % 1800;

        if (phase < 300) {
            siren_set_tone(103);
        } else if (phase < 600) {
            siren_set_tone(138);
        } else if (phase < 900) {
            siren_set_tone(176);
        } else if (phase < 1200) {
            siren_set_tone(138);
        } else if (phase < 1500) {
            siren_set_tone(103);
        } else {
            siren_set_tone(176);
        }
        if (siren_elapsed_ms >= 1799) {
            siren_elapsed_ms = 0;
        } else {
            ++siren_elapsed_ms;
        }
    }
}

ISR(USART_RX_vect) {
    const char value = UDR0;

    if (serial_line_ready) {
        return;
    }
    if (serial_line_discarding) {
        if (value == '\n') {
            serial_line_length = 0;
            serial_line_discarding = 0;
        }
        return;
    }
    if (value == '\n') {
        serial_line[serial_line_length] = '\0';
        serial_line_ready = 1;
    } else if (value != '\r') {
        if (serial_line_length < SERIAL_LINE_SIZE - 1) {
            serial_line[serial_line_length++] = value;
        } else {
            serial_line_length = 0;
            serial_line_discarding = 1;
        }
    }
}
static uint16_t adc_read(uint8_t channel) {
    ADMUX = (1 << REFS0) | (channel & 0x07);
    uint32_t sum = 0;
    for (uint8_t sample = 0; sample < 8; ++sample) {
        ADCSRA |= 1 << ADSC;
        while (ADCSRA & (1 << ADSC)) {
        }
        sum += ADC;
    }
    return (uint16_t)(sum / 8U);
}

static void lcd_pulse(void) {
    PORTB |= 1 << LCD_E;
    _delay_us(4);
    PORTB &= ~(1 << LCD_E);
    _delay_us(120);
}

static void lcd_nibble(uint8_t value) {
    PORTB = (PORTB & (uint8_t)~0x3C) | ((value & 0x0F) << 2);
    PORTB &= ~(1 << LCD_E);
    lcd_pulse();
}

static void lcd_command(uint8_t command) {
    PORTB &= ~(1 << LCD_RS);
    lcd_nibble(command >> 4);
    lcd_nibble(command);
    if (command == 0x01 || command == 0x02) {
        _delay_ms(2);
    } else {
        _delay_us(150);
    }
}

static void lcd_data(uint8_t value) {
    PORTB |= 1 << LCD_RS;
    lcd_nibble(value >> 4);
    lcd_nibble(value);
}

static void lcd_write_line(const char *text) {
    uint8_t index = 0;

    while (index < 16 && text[index] != '\0') {
        lcd_data((uint8_t)text[index]);
        _delay_us(150);
        ++index;
    }
    while (index < 16) {
        lcd_data(' ');
        _delay_us(150);
        ++index;
    }
}

static void lcd_init(void) {
    _delay_ms(20);
    DDRB |= (1 << LCD_RS) | (1 << LCD_E) | 0x3C;
    PORTB &= ~(1 << LCD_RS);
    lcd_nibble(0x03);
    _delay_ms(5);
    lcd_nibble(0x03);
    _delay_ms(1);
    lcd_nibble(0x03);
    _delay_ms(1);
    lcd_nibble(0x02);
    _delay_ms(1);
    lcd_command(0x28);
    lcd_command(0x0C);
    lcd_command(0x06);
    lcd_command(0x01);
    _delay_ms(5);
    lcd_command(0x02);
    _delay_ms(2);
}

static void lcd_clear(void) {
    lcd_command(0x01);
    _delay_ms(2);
    lcd_command(0x02);
    _delay_ms(2);
}

static uint8_t lcd_line_changed(const char *first, const char *second) {
    return strcmp(first, second) != 0;
}

static void run_indicator_test(void) {
    const uint8_t led_masks[] = {
        (uint8_t)(1 << LED_GREEN),
        (uint8_t)(1 << LED_YELLOW),
        (uint8_t)(1 << LED_RED),
        (uint8_t)(1 << LED_BLUE),
    };

    PORTD &= (uint8_t)~(
        (1 << LED_GREEN) | (1 << LED_YELLOW) | (1 << LED_RED) | (1 << LED_BLUE)
    );
    for (uint8_t index = 0; index < sizeof(led_masks); ++index) {
        PORTD |= led_masks[index];
        _delay_ms(STARTUP_LED_TEST_MS);
        PORTD &= (uint8_t)~led_masks[index];
    }
    siren_active = 0;
}

static const char *risk_name(risk_level_t level) {
    switch (level) {
    case RISK_SENSOR_FAULT:
        return "SENSOR";
    case RISK_TORNADO:
        return "TORNADO";
    case RISK_DANGER:
        return "PERIGO";
    case RISK_PREDICTION:
        return "PREVISAO";
    case RISK_ATTENTION:
        return "ATENCAO";
    default:
        return "NORMAL";
    }
}

static risk_level_t classify_risk(
    uint16_t wind_kmh,
    uint16_t pressure_hpa,
    uint16_t pressure_drop_hpa
) {
    if (wind_kmh > 110 || pressure_hpa < 950) {
        return RISK_DANGER;
    }
    if ((wind_kmh >= 95 && pressure_hpa <= 960) ||
        (wind_kmh >= 80 && pressure_drop_hpa >= 20)) {
        return RISK_TORNADO;
    }
    if ((wind_kmh >= 70 && pressure_drop_hpa >= 8) ||
        (wind_kmh >= 60 && pressure_hpa <= 975)) {
        return RISK_PREDICTION;
    }
    if (wind_kmh > 80 || pressure_hpa < 980) {
        return RISK_ATTENTION;
    }
    return RISK_NORMAL;
}

static void set_outputs(risk_level_t level) {
    const uint8_t leds =
        (1 << LED_GREEN) | (1 << LED_YELLOW) | (1 << LED_RED) | (1 << LED_BLUE);

    PORTD &= ~leds;
    siren_pattern = 0;
    switch (level) {
    case RISK_SENSOR_FAULT:
        PORTD |= 1 << LED_RED;
        siren_pattern = 1;
        break;
    case RISK_TORNADO:
        PORTD |= (1 << LED_RED) | (1 << LED_BLUE);
        siren_pattern = 2;
        break;
    case RISK_DANGER:
        PORTD |= 1 << LED_RED;
        siren_pattern = 1;
        break;
    case RISK_PREDICTION:
        PORTD |= 1 << LED_BLUE;
        break;
    case RISK_ATTENTION:
        PORTD |= 1 << LED_YELLOW;
        break;
    default:
        PORTD |= 1 << LED_GREEN;
        break;
    }

    siren_active =
        (level == RISK_DANGER ||
         level == RISK_TORNADO ||
         level == RISK_SENSOR_FAULT) &&
        buzzer_enabled;
}

static uint8_t risk_confidence(risk_level_t level) {
    switch (level) {
    case RISK_SENSOR_FAULT:
        return 0;
    case RISK_TORNADO:
        return 95;
    case RISK_DANGER:
        return 80;
    case RISK_PREDICTION:
        return 60;
    case RISK_ATTENTION:
        return 35;
    default:
        return 10;
    }
}

static const char *safe_route(risk_level_t level) {
    switch (level) {
    case RISK_SENSOR_FAULT:
        return "CONFERIR_SENSOR";
    case RISK_TORNADO:
        return "ABRIGO";
    case RISK_DANGER:
        return "EVITAR_AREA";
    case RISK_PREDICTION:
        return "MONITORAR";
    default:
        return "NORMAL";
    }
}

static const char *adaptive_shield(risk_level_t level) {
    switch (level) {
    case RISK_SENSOR_FAULT:
        return "MANUTENCAO";
    case RISK_TORNADO:
    case RISK_DANGER:
        return "ABRIGAR";
    case RISK_PREDICTION:
        return "ANTECIPAR";
    case RISK_ATTENTION:
        return "PREPARAR";
    default:
        return "OBSERVAR";
    }
}

static uint16_t reaction_window_seconds(risk_level_t level) {
    switch (level) {
    case RISK_TORNADO:
        return 0;
    case RISK_DANGER:
        return 30;
    case RISK_PREDICTION:
        return 60;
    case RISK_ATTENTION:
        return 180;
    case RISK_SENSOR_FAULT:
        return 0;
    default:
        return 300;
    }
}

static const char *lcd_status(risk_level_t level) {
    switch (level) {
    case RISK_SENSOR_FAULT:
        return "FALHA";
    case RISK_TORNADO:
        return "TORNADO";
    case RISK_DANGER:
        return "PERIGO";
    case RISK_PREDICTION:
        return "PREV.60S";
    case RISK_ATTENTION:
        return "ATENCAO";
    default:
        return "NORMAL";
    }
}

static uint16_t read_field(const char *line, const char *field) {
    const char *value = strstr(line, field);

    if (value == NULL) {
        return 0;
    }
    return (uint16_t)strtoul(value + strlen(field), NULL, 10);
}

typedef enum {
    SERIAL_NONE,
    SERIAL_DATA,
    SERIAL_COMMAND,
    SERIAL_INVALID,
} serial_result_t;

static serial_result_t process_serial_line(
    const char *line,
    uint16_t *wind_kmh,
    uint16_t *pressure_hpa
) {
    if (strcmp(line, "CMD,BUZZER,ON") == 0) {
        buzzer_enabled = 1;
        return SERIAL_COMMAND;
    }
    if (strcmp(line, "CMD,BUZZER,OFF") == 0 ||
        strcmp(line, "CMD,MODE,SILENT") == 0) {
        buzzer_enabled = 0;
        siren_active = 0;
        return SERIAL_COMMAND;
    }
    if (strcmp(line, "CMD,MODE,AUTO") == 0) {
        buzzer_enabled = 1;
        return SERIAL_COMMAND;
    }
    if (strcmp(line, "CMD,DEMO,ON") == 0) {
        demo_mode = 1;
        demo_step = 0;
        demo_hold_ticks = DEMO_SAMPLE_TICKS;
        return SERIAL_COMMAND;
    }
    if (strcmp(line, "CMD,DEMO,OFF") == 0) {
        demo_mode = 0;
        return SERIAL_COMMAND;
    }
    if (strcmp(line, "CMD,STATUS") == 0) {
        return SERIAL_COMMAND;
    }
    if (strcmp(line, "HELP") == 0) {
        return SERIAL_COMMAND;
    }
    if (strcmp(line, "CMD,SENSOR,LOCAL") == 0) {
        return SERIAL_COMMAND;
    }
    if (strstr(line, "vento=") == NULL || strstr(line, "pressao=") == NULL) {
        return SERIAL_NONE;
    }

    *wind_kmh = read_field(line, "vento=");
    *pressure_hpa = read_field(line, "pressao=");
    if (*wind_kmh > 150U || *pressure_hpa < 900U ||
        *pressure_hpa > 1100U) {
        return SERIAL_INVALID;
    }
    return SERIAL_DATA;
}

static void read_demo_values(uint16_t *wind_kmh, uint16_t *pressure_hpa) {
    static const uint16_t demo_wind[] = {
        24, 32, 42, 55, 68, 82, 96, 110, 100, 125, 138, 118, 102, 84, 58, 38,
        25
    };
    static const uint16_t demo_pressure[] = {
        1011, 1008, 1004, 998, 990, 990, 973, 965, 960, 958, 950, 956, 963,
        971, 986, 1001, 1010
    };

    const uint8_t sample_count =
        sizeof(demo_wind) / sizeof(demo_wind[0]);
    *wind_kmh = demo_wind[demo_step];
    *pressure_hpa = demo_pressure[demo_step];
    demo_step = (uint8_t)((demo_step + 1) % sample_count);
}

int main(void) {
    char line[192];
    char received_line[SERIAL_LINE_SIZE];
    char lcd_top[LCD_COLUMNS + 1] = "";
    char lcd_bottom[LCD_COLUMNS + 1] = "";
    uint16_t previous_pressure_hpa = 0;
    uint16_t wind_kmh = 18;
    uint16_t pressure_hpa = 1013;
    uint16_t pressure_drop_hpa = 0;
    uint8_t remote_data = 0;
    uint8_t remote_timeout_ticks = 0;
    uint8_t have_previous_pressure = 0;
    uint8_t sensor_fault_samples = 0;

    MCUSR = 0;
    wdt_disable();
    DDRD |= (1 << LED_GREEN) | (1 << LED_YELLOW) | (1 << LED_RED) |
            (1 << LED_BLUE) | (1 << BUZZER) | (1 << PD1);
    DDRD &= (uint8_t)~(1 << PD0);
    DDRB |= (1 << LCD_RS) | (1 << LCD_E) | 0x3C;
    adc_init();
    uart_init();
    siren_init();
    lcd_init();
    sei();
    lcd_clear();
    lcd_command(0x80);
    lcd_write_line("VORTEXGUARD");
    lcd_command(0xC0);
    lcd_write_line("INICIANDO...");
    uart_puts(
        "VG,BOOT,PROTEUS,MODE=SENSOR,DEMO=OPTIONAL\r\n"
    );
    uart_puts("VG,STATUS=ONLINE,MODE=SENSOR,BAUD=9600,8N1\r\n");
    /* Verify every indicator before normal monitoring begins. */
    run_indicator_test();
    set_outputs(RISK_NORMAL);
    wdt_enable(WDTO_2S);

    for (;;) {
        uint16_t wind_raw;
        uint16_t pressure_raw;
        risk_level_t risk;
        uint8_t sample_updated = 0;

        wdt_reset();
        if (serial_line_ready) {
            uint8_t length;

            cli();
            length = serial_line_length;
            memcpy(received_line, (const void *)serial_line, length + 1);
            serial_line_length = 0;
            serial_line_ready = 0;
            sei();
            received_line[length] = '\0';
            if (strcmp(received_line, "CMD,SENSOR,LOCAL") == 0) {
                remote_data = 0;
                demo_mode = 0;
            }
            const serial_result_t result =
                process_serial_line(received_line, &wind_kmh, &pressure_hpa);

            if (result == SERIAL_DATA) {
                if (!remote_data) {
                    have_previous_pressure = 0;
                    pressure_drop_hpa = 0;
                }
                demo_mode = 0;
                remote_data = 1;
                sensor_fault_samples = 0;
                remote_timeout_ticks = 0;
                sample_updated = 1;
                uart_puts("ACK,DATA\r\n");
            } else if (result == SERIAL_COMMAND) {
                if (strcmp(received_line, "CMD,SENSOR,LOCAL") == 0 ||
                    strcmp(received_line, "CMD,DEMO,OFF") == 0 ||
                    strcmp(received_line, "CMD,DEMO,ON") == 0) {
                    remote_data = 0;
                    remote_timeout_ticks = 0;
                    have_previous_pressure = 0;
                    pressure_drop_hpa = 0;
                }
                if (strcmp(received_line, "HELP") == 0) {
                    uart_puts(
                        "HELP,COMANDOS:"
                        " CMD,BUZZER,ON"
                        " CMD,BUZZER,OFF"
                        " CMD,MODE,AUTO"
                        " CMD,MODE,SILENT"
                        " CMD,SENSOR,LOCAL"
                        " CMD,DEMO,ON"
                        " CMD,DEMO,OFF"
                        " vento=<0-150>,pressao=<900-1100>\r\n"
                    );
                } else if (strcmp(received_line, "CMD,STATUS") == 0) {
                    uart_puts(
                        "VG,STATUS=ONLINE,MODE=");
                    uart_puts(
                        remote_data
                            ? "RXD"
                            : (demo_mode ? "DEMO" : "SENSOR")
                    );
                    uart_puts(",BAUD=9600,8N1\r\n");
                } else {
                    uart_puts("ACK,");
                    uart_puts(received_line);
                    uart_puts("\r\n");
                }
            } else if (result == SERIAL_INVALID) {
                uart_puts(
                    "ACK,ERRO,FAIXA_VENTO_0_150_PRESSAO_900_1100\r\n"
                );
            }
        }

        if (remote_data) {
            if (remote_timeout_ticks < 12U) {
                ++remote_timeout_ticks;
            } else {
                remote_data = 0;
                remote_timeout_ticks = 0;
                demo_mode = 0;
                wind_kmh = 18;
                pressure_hpa = 1013;
                have_previous_pressure = 0;
                pressure_drop_hpa = 0;
                uart_puts("VG,STATUS=TIMEOUT,MODE=SENSOR\r\n");
            }
        }

        if (demo_mode) {
            if (demo_hold_ticks > 1) {
                --demo_hold_ticks;
            } else {
                read_demo_values(&wind_kmh, &pressure_hpa);
                demo_hold_ticks = DEMO_SAMPLE_TICKS;
                sample_updated = 1;
            }
            sensor_fault_samples = 0;
        } else if (!remote_data) {
            wind_raw = adc_read(WIND_CHANNEL);
            pressure_raw = adc_read(PRESSURE_CHANNEL);
            wind_kmh = (uint16_t)((wind_raw * 150UL) / 1023UL);
            pressure_hpa = 900U + (uint16_t)((pressure_raw * 200UL) / 1023UL);
            sample_updated = 1;
            const uint8_t wind_at_limit =
                wind_raw <= 2 || wind_raw >= 1021;
            const uint8_t pressure_at_limit =
                pressure_raw <= 2 || pressure_raw >= 1021;
            if (wind_at_limit || pressure_at_limit) {
                if (sensor_fault_samples < 3) {
                    ++sensor_fault_samples;
                }
            } else {
                sensor_fault_samples = 0;
            }
        }
        if (sample_updated) {
            pressure_drop_hpa =
                have_previous_pressure && previous_pressure_hpa > pressure_hpa
                    ? previous_pressure_hpa - pressure_hpa
                    : 0;
            previous_pressure_hpa = pressure_hpa;
            have_previous_pressure = 1;
        }
        risk = sensor_fault_samples >= 3
            ? RISK_SENSOR_FAULT
            : classify_risk(wind_kmh, pressure_hpa, pressure_drop_hpa);
        char new_top[LCD_COLUMNS + 1];
        char new_bottom[LCD_COLUMNS + 1];
        /* Última coluna: A = simulador do app (RXD), D = demonstração. */
        snprintf(
            new_top,
            sizeof(new_top),
            "VENTO %3u km/h %c",
            wind_kmh,
            remote_data ? 'A' : (demo_mode ? 'D' : ' ')
        );
        snprintf(
            new_bottom,
            sizeof(new_bottom),
            "P:%4u %-7.7s",
            pressure_hpa,
            lcd_status(risk)
        );
        if (lcd_line_changed(lcd_top, new_top)) {
            strncpy(lcd_top, new_top, sizeof(lcd_top));
            lcd_top[sizeof(lcd_top) - 1] = '\0';
            lcd_command(0x80);
            lcd_write_line(lcd_top);
        }
        if (lcd_line_changed(lcd_bottom, new_bottom)) {
            strncpy(lcd_bottom, new_bottom, sizeof(lcd_bottom));
            lcd_bottom[sizeof(lcd_bottom) - 1] = '\0';
            lcd_command(0xC0);
            lcd_write_line(lcd_bottom);
        }
        set_outputs(risk);
        snprintf(
            line,
            sizeof(line),
            "VG,vento=%u,pressao=%u,queda=%u,alerta=%s,confianca=%u,rota=%s,escudo=%s,janela_s=%u,buzzer=%u,fonte=%s\r\n",
            wind_kmh,
            pressure_hpa,
            pressure_drop_hpa,
            risk_name(risk),
            risk_confidence(risk),
            safe_route(risk),
            adaptive_shield(risk),
            reaction_window_seconds(risk),
            buzzer_enabled,
            remote_data ? "RXD" : (demo_mode ? "DEMO" : "ADC")
        );
        uart_puts(line);
        _delay_ms(LOOP_PERIOD_MS);
    }
}

