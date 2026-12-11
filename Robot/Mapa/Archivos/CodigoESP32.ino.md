---
tags: [indice]
---
# CodigoESP32.ino

Firmware del Atta-Bot STEM. Recibe por Bluetooth el programa que arma la app (AV, RE, GD,
GI, ciclos, obstáculos, herramienta, if/while), lo guarda en lista_instrucciones (máx. 100)
y lo ejecuta con la máquina de estados de loop(), una instrucción a la vez.

Archivos del sketch:
- CodigoESP32.ino: pines, BLE, máquina de estados, sensores, LED y servos.
- MotionControl.h: controlador de rectas y giros, sin Arduino (se prueba en PC).
- MotionRuntime.h: encoders, PWM de motores, fallos, telemetría y consola Serial (DEV).
- RobotConfig.h: perfil de cada robot en NVS (PPR, track, ganancias, servos, nombre).

El movimiento es solo odometría: dos encoders, sin IMU ni referencia externa, y cada
instrucción empieza de un origen nuevo, así que el error de un dibujo se acumula. La
precisión la fijan el PPR de cada rueda y el track de cada robot, guardados en NVS con SET.
Qué pasa en cada maniobra, qué parámetros importan y cómo se calibra:
Robot/Movimiento_y_precision.md.

## Funciones
- `ledInterno` (línea 44)
- [[MyServerCallbacks.onConnect]] (línea 174)
- [[MyServerCallbacks.onDisconnect]] (línea 187)
- [[MyCharacteristicCallbacks.onWrite]] (línea 213)
- [[ledcTimerHz]] (línea 314)
- [[rightUpdateEncoder]] (línea 328)
- [[leftUpdateEncoder]] (línea 338)
- [[setup]] (línea 364)
- [[loop]] (línea 495)
- [[verSernsores]] (línea 857)
- [[validacionIf]] (línea 876)
- [[condicionesIF]] (línea 893)
- [[bifurcacionIF]] (línea 934)
- [[validacionWhile]] (línea 976)
- [[validacionNotWhile]] (línea 996)
- [[bifurcacionWHILE]] (línea 1015)
- [[accionarMotorHerramientaSet]] (línea 1078)
- [[accionarHerramientaSet]] (línea 1094)
- [[Interpreta_mensajeBLE]] (línea 1160)
- [[leerBluetooth]] (línea 1291)
- [[controlServo]] (línea 1324)
- [[ConfigurarEstadoLedRgb]] (línea 1351)
