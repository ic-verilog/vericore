
CROSS_COMPILE = riscv64-unknown-elf-
CC = $(CROSS_COMPILE)gcc
OBJCOPY = $(CROSS_COMPILE)objcopy

AS_FILES = $(wildcard *.S)
ELFS = $(AS_FILES:.S=.elf)
BINS = $(AS_FILES:.S=.bin)
HEXS = $(AS_FILES:.S=.hex)

all: $(HEXS)

%.elf: %.S
	$(CC) -nostdlib -Ttext 0x80000000 -march=rv64g -mabi=lp64 -o $@ $<

%.bin: %.elf
	$(OBJCOPY) -O binary $< $@

%.hex: %.bin
	python3 ../bin2hex.py $< $@

clean:
	rm -f *.elf *.bin *.hex
