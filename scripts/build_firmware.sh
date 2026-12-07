#!/usr/bin/env bash
# Build the firmware with arm-none-eabi-gcc outside STM32CubeIDE.
#
# Usage:
#   CUBE_F4_PATH=/path/to/STM32CubeF4 ./scripts/build_firmware.sh
#
# CUBE_F4_PATH must point to a checkout of STM32CubeF4 v1.28.3 (the version
# this project was generated with). The script compiles the application code
# together with HAL, BSP, FreeRTOS and the USB Host library, then links the
# STM32F429ZITX_FLASH.ld script and writes barcode.elf/.hex/.bin to build/.
set -euo pipefail

CUBE="${CUBE_F4_PATH:?set CUBE_F4_PATH to a checkout of STM32CubeF4 v1.28.3}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$ROOT/build"
OBJ="$BUILD/obj"

CPU_FLAGS=(-mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard)
DEFINES=(-DSTM32F429xx -DUSE_HAL_DRIVER)
WARNINGS=(-Wall -Wextra -Wno-unused-parameter)
INCLUDES=(
    -I"$ROOT/Core/Inc"
    -I"$ROOT/USB_HOST/App"
    -I"$ROOT/USB_HOST/Target"
    -I"$CUBE/Drivers/STM32F4xx_HAL_Driver/Inc"
    -I"$CUBE/Drivers/STM32F4xx_HAL_Driver/Inc/Legacy"
    -I"$CUBE/Drivers/CMSIS/Device/ST/STM32F4xx/Include"
    -I"$CUBE/Drivers/CMSIS/Include"
    -I"$CUBE/Drivers/BSP/STM32F429I-Discovery"
    -I"$CUBE/Middlewares/Third_Party/FreeRTOS/Source/include"
    -I"$CUBE/Middlewares/Third_Party/FreeRTOS/Source/CMSIS_RTOS"
    -I"$CUBE/Middlewares/Third_Party/FreeRTOS/Source/portable/GCC/ARM_CM4F"
    -I"$CUBE/Middlewares/ST/STM32_USB_Host_Library/Core/Inc"
    -I"$CUBE/Middlewares/ST/STM32_USB_Host_Library/Class/HID/Inc"
)

for tool in arm-none-eabi-gcc arm-none-eabi-objcopy arm-none-eabi-size; do
    command -v "$tool" >/dev/null || { echo "error: $tool not found in PATH" >&2; exit 1; }
done
[ -d "$CUBE/Drivers/STM32F4xx_HAL_Driver" ] || {
    echo "error: $CUBE does not look like STM32CubeF4" >&2
    exit 1
}

rm -rf "$OBJ"
mkdir -p "$OBJ"

sources=()
add_sources() {
    local pattern="$1"
    local file
    for file in $pattern; do
        [ -f "$file" ] && sources+=("$file")
    done
}

# Application code.
add_sources "$ROOT/Core/Src/*.c"
add_sources "$ROOT/USB_HOST/App/*.c"
add_sources "$ROOT/USB_HOST/Target/*.c"

# HAL: skip the *_template.c files, they are alternatives, not real modules.
for file in "$CUBE"/Drivers/STM32F4xx_HAL_Driver/Src/*.c; do
    case "$file" in
        *_template.c) ;;
        *) sources+=("$file") ;;
    esac
done

# Board support package for the STM32F429I-DISCO board (LCD, touch, LEDs).
add_sources "$CUBE/Drivers/BSP/STM32F429I-Discovery/*.c"

# Drivers for the display, touch screen and gyroscope chips on the board.
add_sources "$CUBE/Drivers/BSP/Components/ili9341/*.c"
add_sources "$CUBE/Drivers/BSP/Components/stmpe811/*.c"
add_sources "$CUBE/Drivers/BSP/Components/l3gd20/*.c"
add_sources "$CUBE/Drivers/BSP/Components/i3g4250d/*.c"

# FreeRTOS kernel, the Cortex-M4F port, heap_4 and the CMSIS-RTOS v1 wrapper.
add_sources "$CUBE/Middlewares/Third_Party/FreeRTOS/Source/*.c"
add_sources "$CUBE/Middlewares/Third_Party/FreeRTOS/Source/portable/GCC/ARM_CM4F/port.c"
add_sources "$CUBE/Middlewares/Third_Party/FreeRTOS/Source/portable/MemMang/heap_4.c"
add_sources "$CUBE/Middlewares/Third_Party/FreeRTOS/Source/CMSIS_RTOS/cmsis_os.c"

# USB Host core and the HID class used by the barcode scanner.
for file in "$CUBE"/Middlewares/ST/STM32_USB_Host_Library/Core/Src/*.c; do
    case "$file" in
        *_template.c) ;;
        *) sources+=("$file") ;;
    esac
done
add_sources "$CUBE/Middlewares/ST/STM32_USB_Host_Library/Class/HID/Src/*.c"

objects=()
count=0
total=${#sources[@]}
for src in "${sources[@]}"; do
    case "$src" in
        "$ROOT"/*) rel="app/${src#"$ROOT"/}" ;;
        "$CUBE"/*) rel="cube/${src#"$CUBE"/}" ;;
        *) rel="$src" ;;
    esac
    obj="$OBJ/${rel//\//__}"
    obj="${obj%.c}.o"
    arm-none-eabi-gcc \
        "${CPU_FLAGS[@]}" "${DEFINES[@]}" "${INCLUDES[@]}" "${WARNINGS[@]}" \
        -O2 -ffunction-sections -fdata-sections -std=gnu11 \
        -c "$src" -o "$obj"
    objects+=("$obj")
    count=$((count + 1))
    printf '\r[%3d/%3d] %s' "$count" "$total" "$rel"
done
printf '\n'

arm-none-eabi-gcc \
    "${CPU_FLAGS[@]}" -T "$ROOT/STM32F429ZITX_FLASH.ld" \
    -Wl,--gc-sections -Wl,-Map="$BUILD/barcode.map" \
    --specs=nano.specs --specs=nosys.specs -Wl,--print-memory-usage \
    "$ROOT/Core/Startup/startup_stm32f429zitx.s" "${objects[@]}" \
    -o "$BUILD/barcode.elf"

arm-none-eabi-objcopy -O ihex "$BUILD/barcode.elf" "$BUILD/barcode.hex"
arm-none-eabi-objcopy -O binary "$BUILD/barcode.elf" "$BUILD/barcode.bin"
arm-none-eabi-size "$BUILD/barcode.elf"
