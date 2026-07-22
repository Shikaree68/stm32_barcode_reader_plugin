/* USER CODE BEGIN Header */
/**
  ******************************************************************************
  * @file            : usb_host.c
  * @version         : v1.0_Cube
  * @brief           : This file implements the USB Host
  ******************************************************************************
  * @attention
  *
  * Copyright (c) 2026 STMicroelectronics.
  * All rights reserved.
  *
  * This software is licensed under terms that can be found in the LICENSE file
  * in the root directory of this software component.
  * If no LICENSE file comes with this software, it is provided AS-IS.
  *
  ******************************************************************************
  */
/* USER CODE END Header */

/* Includes ------------------------------------------------------------------*/

#include "usb_host.h"
#include "usbh_core.h"
#include "usbh_hid.h"

/* USER CODE BEGIN Includes */

/* USER CODE END Includes */

/* USER CODE BEGIN PV */
/* Private variables ---------------------------------------------------------*/
extern osMessageQId barcodeQueueHandle; // Для CMSIS_V1 (зависит от того, какую версию вы выбрали в CubeMX)
// или: extern QueueHandle_t barcodeQueueHandle; // Если чистый FreeRTOS API
/* USER CODE END PV */

/* USER CODE BEGIN PFP */
/* Private function prototypes -----------------------------------------------*/

/* USER CODE END PFP */

/* USB Host core handle declaration */
USBH_HandleTypeDef hUsbHostHS;
ApplicationTypeDef Appli_state = APPLICATION_IDLE;

/*
 * -- Insert your variables declaration here --
 */
/* USER CODE BEGIN 0 */

/* USER CODE END 0 */

/*
 * user callback declaration
 */
static void USBH_UserProcess(USBH_HandleTypeDef *phost, uint8_t id);

/*
 * -- Insert your external function declaration here --
 */
/* USER CODE BEGIN 1 */
/* USER CODE BEGIN 4 */
#include "usbh_hid_keybd.h" // Обязательно подключаем заголовочный файл клавиатуры

// Буфер для сборки строки штрихкода и индекс текущего символа
static char barcode_str[32];
static uint8_t str_idx = 0;

/**
  * @brief  Коллбэк, который вызывается автоматически при получении данных по USB HID
  * @param  phost: Дескриптор хоста
  * @retval None
  */
void USBH_HID_EventCallback(USBH_HandleTypeDef *phost)
{
  HID_HandleTypeDef *HID_Handle = (HID_HandleTypeDef *) phost->pActiveClass->pData;

  // Проверяем, что подключенное устройство — это действительно клавиатура (или сканер в режиме клавиатуры)
  if (HID_Handle->Init == USBH_HID_KeybdInit)
  {
    // Получаем информацию о нажатой клавише
    HID_KEYBD_Info_TypeDef *keybd_info = USBH_HID_GetKeybdInfo(phost);

    // Преобразуем скан-код кнопки в привычный ASCII символ
    char ascii_char = USBH_HID_GetASCIICode(keybd_info);

    // Если символ равен 0, значит кнопка была отпущена или это служебная клавиша (Shift, Ctrl) — игнорируем её
    if (ascii_char != 0)
    {
      // --- НАЧАЛО ВАШЕЙ ФУНКЦИИ USB_Keyboard_Handler ---

      // Сканеры штрихкодов завершают передачу кода символом перевода строки (\r или \n)
      if (ascii_char == '\r' || ascii_char == '\n')
      {
        if (str_idx > 0) // Если мы успели что-то записать в буфер
        {
          barcode_str[str_idx] = '\0'; // Закрываем строку нулевым символом c-string

          // Отправляем указатель на наш заполненный буфер в очередь FreeRTOS
          char *pMessage = barcode_str;

          // Так как этот коллбек вызывается из фонового потока USB, используем FromISR
          // для безопасной передачи данных дисплею
          xQueueSendFromISR(barcodeQueueHandle, &pMessage, NULL);

          str_idx = 0; // Сбрасываем индекс, чтобы быть готовыми к новому сканированию
        }
      }
      else if (str_idx < 30) // Защита от переполнения буфера (максимум 30 символов)
      {
        barcode_str[str_idx++] = ascii_char; // Записываем символ в массив
      }

      // --- КОНЕЦ ВАШЕЙ ФУНКЦИИ ---
    }
  }
}
/* USER CODE END 4 */

/* USER CODE END 1 */

/**
  * Init USB host library, add supported class and start the library
  * @retval None
  */
void MX_USB_HOST_Init(void)
{
  /* USER CODE BEGIN USB_HOST_Init_PreTreatment */

  /* USER CODE END USB_HOST_Init_PreTreatment */

  /* Init host Library, add supported class and start the library. */
  if (USBH_Init(&hUsbHostHS, USBH_UserProcess, HOST_HS) != USBH_OK)
  {
    Error_Handler();
  }
  if (USBH_RegisterClass(&hUsbHostHS, USBH_HID_CLASS) != USBH_OK)
  {
    Error_Handler();
  }
  if (USBH_Start(&hUsbHostHS) != USBH_OK)
  {
    Error_Handler();
  }
  /* USER CODE BEGIN USB_HOST_Init_PostTreatment */

  /* USER CODE END USB_HOST_Init_PostTreatment */
}

/*
 * user callback definition
 */
static void USBH_UserProcess  (USBH_HandleTypeDef *phost, uint8_t id)
{
  /* USER CODE BEGIN CALL_BACK_1 */
  switch(id)
  {
  case HOST_USER_SELECT_CONFIGURATION:
  break;

  case HOST_USER_DISCONNECTION:
  Appli_state = APPLICATION_DISCONNECT;
  BSP_LED_Off(LED4);
  break;

  case HOST_USER_CLASS_ACTIVE:
  Appli_state = APPLICATION_READY;
  BSP_LED_On(LED4);
  break;

  case HOST_USER_CONNECTION:
  Appli_state = APPLICATION_START;
  break;

  default:
  break;
  }
  /* USER CODE END CALL_BACK_1 */
}

/**
  * @}
  */

/**
  * @}
  */

