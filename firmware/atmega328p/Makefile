MCU := atmega328p
F_CPU := 16000000UL
CC := avr-gcc
OBJCOPY := avr-objcopy
CFLAGS := -std=c11 -mmcu=$(MCU) -DF_CPU=$(F_CPU) -Os -Wall -Wextra -Werror

ifeq ($(OS),Windows_NT)
RM := cmd.exe /C del /Q
else
RM := rm -f
endif

.PHONY: all clean

all: VortexGuard_SimulIDE.hex VortexGuard_Proteus.hex

VortexGuard_SimulIDE.elf: main_simulide.c
	$(CC) $(CFLAGS) $< -o $@

VortexGuard_Proteus.elf: main_proteus.c
	$(CC) $(CFLAGS) $< -o $@

%.hex: %.elf
	$(OBJCOPY) -O ihex -R .eeprom $< $@

clean:
	$(RM) VortexGuard_SimulIDE.elf VortexGuard_SimulIDE.hex
	$(RM) VortexGuard_Proteus.elf VortexGuard_Proteus.hex
