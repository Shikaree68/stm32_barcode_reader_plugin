<p align="center"><sub><b>Русский</b> · <a href="readme.en.md">English</a></sub></p>

# STM32 Barcode Reader

[![CI](https://github.com/Shikaree68/stm32_barcode_reader_plugin/actions/workflows/ci.yml/badge.svg)](https://github.com/Shikaree68/stm32_barcode_reader_plugin/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

Прошивка для **STM32F429Z-DISC**: подключение USB-сканера штрихкодов и вывод
считанного кода на экран платы. Построена на **FreeRTOS** и **STM32 USB Host**.

## Возможности

- Инициализация USB Host и распознавание сканера штрихкодов.
- Приём символов от сканера и накопление строки штрихкода.
- Вывод результата на встроенный дисплей отладочной платы.
- Работа в задачах FreeRTOS: USB-обработка не блокирует вывод.

## Аппаратура и стек

- Отладочная плата **STM32F429Z-DISC** (STM32F429ZI).
- **FreeRTOS**, **STM32Cube HAL**, **USB Host**.
- Сканер штрихкодов, работающий как USB-устройство ввода.
- Среда сборки — **STM32CubeIDE** или `arm-none-eabi-gcc`.

## Сборка и прошивка

1. Откройте файл `barcode.ioc` в STM32CubeIDE.
2. Перегенерируйте код (Project → Generate Code), чтобы восстановить
   сгенерированные файлы под вашу версию CubeMX.
3. Соберите проект и прошейте плату через ST-LINK.

Готовый ELF можно запустить и из отладочной конфигурации
`barcode Debug.launch`.

### Сборка из командной строки

Проект также собирается без IDE, если есть `arm-none-eabi-gcc` и checkout
**STM32CubeF4 v1.28.3** — версии, с которой сгенерирован проект:

```bash
CUBE_F4_PATH=/path/to/STM32CubeF4 ./scripts/build_firmware.sh
```

Скрипт компилирует приложение вместе с HAL, BSP, FreeRTOS и USB Host, компонует
`STM32F429ZITX_FLASH.ld` и кладёт `barcode.elf`, `barcode.hex` и `barcode.bin`
в `build/`. Минимальный набор сабмодулей CubeF4 перечислен в
`.github/workflows/ci.yml`; эта же сборка выполняется в CI на каждый push.

## Структура

```text
Core/
  Inc/, Src/        — пользовательский код и HAL-инициализация
  Startup/          — стартовый файл и таблица векторов
USB_HOST/
  App/              — логика USB Host приложения
  Target/           — настройка USB-периферии
barcode.ioc         — конфигурация STM32CubeMX
STM32F429ZITX_*.ld  — скрипты компоновки (FLASH/RAM)
```

## Лицензия

MIT. Подробности — в файле [LICENSE](LICENSE).
