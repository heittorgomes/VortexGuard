CC := gcc
CFLAGS ?= -std=c11 -O2 -Wall -Wextra -Werror
TARGET := vortexguard-gateway

ifeq ($(OS),Windows_NT)
TARGET := $(TARGET).exe
RM := cmd.exe /C del /Q
MOSQUITTO_ROOT ?= C:/msys64/ucrt64
CPPFLAGS += -I$(MOSQUITTO_ROOT)/include
LDFLAGS += -L$(MOSQUITTO_ROOT)/lib
LDLIBS += -lmosquitto -lws2_32 -lssl -lcrypto -lcrypt32
else
RM := rm -f
LDLIBS += -lmosquitto
endif

.PHONY: all clean

all: $(TARGET)

$(TARGET): main.c
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) $< -o $@ $(LDLIBS)

clean:
	$(RM) $(TARGET)
