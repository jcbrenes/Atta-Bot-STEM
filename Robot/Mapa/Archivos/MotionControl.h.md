---
tags: [indice]
---
# MotionControl.h

Controlador de movimiento V2 (controller=3): rectas y giros con encoders.

Todo está en el namespace atta y no usa nada de Arduino, así que se compila y prueba en PC
(tests/motion_control_test.cpp, tests/turn_control_test.cpp). MotionRuntime.h es la capa
que lo conecta al hardware: lee los encoders, llama a Controller cada vuelta de loop() y
aplica el PWM que calcula.

Cómo se mueve el robot:
1. Controller.begin convierte la orden (mm o grados) en una distancia objetivo por rueda.
2. Cada 25 ms Controller.update mide distancia y velocidad de cada rueda (Controller.sample),
   calcula la velocidad de referencia con rampas de aceleración y frenado
   (Controller.reference), la corrige para que las dos ruedas avancen parejas (sync) y
   obtiene el PWM de cada rueda con un PI por rueda (wheelPWM).
3. Cada rueda se detiene al llegar a su distancia; en los giros, además, se espera a que
   las ruedas queden quietas (asentamiento) para informar si el giro se pasó.
4. Si algo no cuadra (rueda trabada, tiempo agotado, configuración inválida) se detiene y
   deja un Fault que MotionRuntime.h informa por Serial.

Unidades: mm, mm/s, mm/s², ms; PWM de 0 a 255. Guía completa: Control_movimiento_V2.md.
De dónde sale la precisión y qué parámetros la cambian: Movimiento_y_precision.md.

## Funciones
- `clamp` (línea 33)
- [[faultName]] (línea 129)
- `within` (línea 143)
- [[validTurnConfig]] (línea 153)
- [[validWheel]] (línea 169)
- [[validConfig]] (línea 189)
- [[migrateGains]] (línea 210)
- [[wheelPWM]] (línea 250)
- [[Controller.rightReverse]] (línea 297)
- [[Controller.leftReverse]] (línea 303)
- [[Controller.stop]] (línea 308)
- [[Controller.fail]] (línea 320)
- [[Controller.clear]] (línea 324)
- [[Controller.begin]] (línea 346)
- [[Controller.sample]] (línea 389)
- [[Controller.update]] (línea 420)
- [[Controller.reference]] (línea 479)
