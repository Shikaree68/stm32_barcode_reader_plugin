<p align="center"><sub><a href="readme.md">Русский</a> · <b>English</b></sub></p>

# STM32 Barcode Reader

[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

Firmware for **STM32F429Z-DISC**: connect a USB barcode scanner and display the
scanned code on the board's screen. Built with **FreeRTOS** and **STM32 USB
Host**.

## Features

- USB Host initialization and barcode scanner detection.
- Receiving characters from the scanner and accumulating the barcode string.
- Displaying the result on the development board's built-in screen.
- FreeRTOS task-based design: USB processing does not block the display.

## Hardware and stack

- **STM32F429Z-DISC** development board (STM32F429ZI).
- **FreeRTOS**, **STM32Cube HAL**, **USB Host**.
- A barcode scanner that enumerates as a USB input device.
- Build environment — **STM32CubeIDE**.

## Build and flash

1. Open `barcode.ioc` in STM32CubeIDE.
2. Regenerate the code (Project → Generate Code) to restore generated files
   for your CubeMX version.
3. Build the project and flash the board via ST-LINK.

The ready ELF can also be launched from the `barcode Debug.launch`
configuration.

## Project layout

```text
Core/
  Inc/, Src/        — application code and HAL initialization
  Startup/          — startup file and vector table
USB_HOST/
  App/              — USB Host application logic
  Target/           — USB peripheral configuration
barcode.ioc         — STM32CubeMX configuration
STM32F429ZITX_*.ld  — linker scripts (FLASH/RAM)
```

## License

MIT. See [LICENSE](LICENSE) for details.
