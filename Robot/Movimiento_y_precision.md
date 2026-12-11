# Movimiento del Atta: qué pasa, de dónde sale la precisión y cómo se calibra

Nota de referencia para entender el movimiento antes de tocar un parámetro. Resume el
firmware actual (controlador 3, `CodigoESP32/`) y lo medido en la flota el 2026-10-15.
El detalle de cada comando está en [Control_movimiento_V2.md](Control_movimiento_V2.md); el
de cada campo `SET`, en [Guia_parametros_SET.md](Guia_parametros_SET.md); el orden de trabajo,
en [Calibracion_paso_a_paso.md](Calibracion_paso_a_paso.md).

En cada afirmación se indica de dónde sale: **medido** (en robots, con lápiz y regla),
**calculado** (geometría a partir del código) o **simulado** (el controlador real sobre un
modelo de motor en `tests/` y `tools/`, sin deslizamiento).

---

## Lo esencial

1. El Atta **solo tiene odometría**: dos encoders, uno por rueda. No tiene IMU, cámara ni
   referencia externa. Sabe cuánto giró cada rueda, no dónde quedó el chasis.
2. Cada instrucción es independiente: toma un origen nuevo y no corrige el error de la
   anterior. En un dibujo, los errores **se acumulan**.
3. Casi todo el error sistemático viene de **dos números por robot**: el PPR de cada rueda y
   el `track` (separación efectiva entre ruedas). El `track` es el que más pesa en las figuras.
4. El controlador aporta que **cada rueda llega a su distancia** y que llega **despacio**
   (rampa de frenado y, en giros, tramo final lento). Eso quita el error de parada.
5. Lo que ningún parámetro corrige: deslizamiento, holguras mecánicas, roce del lápiz, piso.
   En los robots sanos la dispersión entre corridas es de unos **3 mm** en un octágono de
   20 cm; en los que tienen holgura llega a **7 cm**.
6. Hay muchos campos `SET`, pero solo **seis** cambian la precisión en la práctica:
   `rppr`, `lppr`, `track`, `speed`, `accel`, `decel` (y, en teoría, el perfil de giro).
   El resto es seguridad, redundante o está en un valor que no se toca.

---

## 1. Qué pasa cuando el robot recibe "Avanzar 20"

La app manda un texto por Bluetooth, p. ej. `ATINIAV020GD090ATFIN`. El firmware lo guarda
en `lista_instrucciones` (máx. 100) y la máquina de estados lo ejecuta en orden:

| paso | dónde | qué hace |
|---|---|---|
| 1 | `LEE_MEMORIA` | `AV`/`RE` van a `MOVERSE`; `GD`/`GI` a `GIRAR`. `AV` está en **cm**: se multiplica por 10. Los giros en grados enteros. `RE` y `GI` cambian el signo. |
| 2 | `Controller.begin` | Convierte la orden en una **distancia objetivo por rueda**. Recta: `mm`. Giro en el sitio: arco `grados · π · track / 360` (90° con `track 120` = 94,25 mm por rueda, cada una en un sentido). Toma la cuenta actual de cada encoder como origen. |
| 3 | `Controller.update`, cada 25 ms | Mide cada rueda, calcula la velocidad que debería llevar, corrige la diferencia entre ruedas y saca el PWM de cada una. |
| 4 | llegada | Cada rueda se apaga **por separado** cuando le faltan ≤ `tolerance` (0,5 mm). Recta: termina cuando llegan las dos. Giro: corta el PWM y espera reposo (ver abajo). |
| 5 | `DETENERSE` | Espera 500 ms y lee la siguiente instrucción. Tras un giro asentado no repite la espera. |

### 1.1 Medición: encoders

- Cada rueda tiene un encoder de cuadratura A/B. Las interrupciones cuentan **todos los
  flancos de A y de B** (×4) y **solo suman**: no distinguen sentido.
- `mm por cuenta = 2·π·radius / ppr`. Con `radius 22` y `ppr 820`: **0,169 mm por cuenta**.
  En un giro, una cuenta de una rueda equivale a **0,08°** (calculado). La resolución no limita.
- La velocidad es la diferencia de cuentas entre muestras, filtrada con `filterms` (50 ms).
  La **distancia no pasa por el filtro**: sale directo de las cuentas.

### 1.2 Referencia de velocidad (perfil)

Para cada rueda, la velocidad pedida es la menor de:

- la de crucero (`speed` en rectas, `turnspeed` en giros);
- la de **frenado** `√(2 · decel · distancia_restante)`: la que permite parar justo en el objetivo;
- en giros, además, la de **aproximación**: baja a `turnapproach` (40 mm/s) al entrar a los
  últimos `turnzone` mm (5 mm) y sigue bajando con la raíz de lo que falta.

Y no puede subir más rápido que `accel` ni bajar más rápido que `decel` (en giros,
`turnaccel`/`turndecel`). Consecuencias (calculado):

- Al llegar, a cada rueda se le pide **≤ 20 mm/s** en recta y **≤ 13 mm/s** en giro, así que
  casi no rueda ni se desliza tras el corte (la medida real va un poco detrás de lo pedido).
- En giros cortos `turnspeed` **no se alcanza**: con `turnaccel 120` un giro de 45° llega a
  ~75 mm/s y uno de 90° a ~107 mm/s. `turnspeed 120` solo se alcanza en giros de más de ~115°.
- Una recta de 20 cm sí llega a `speed 150` (acelera en ~32 mm, frena en ~28 mm).

### 1.3 Sincronización de ruedas (`sync`)

En cada paso se compara cuánto lleva cada rueda. Por cada mm de diferencia se le quita
1 mm/s a la adelantada (`sync 1`). La atrasada no puede pasar de la velocidad de crucero,
así que en la práctica **se frena la que va adelante**. Esto mantiene derecha la trayectoria
**durante** el movimiento; el punto final lo asegura que cada rueda llegue a su distancia.

### 1.4 PWM: PI por rueda

`PWM = kp·error + integral + feedforward + kd·derivada`, limitado entre un piso y `maxpwm`:

- `error` = velocidad pedida − medida (mm/s). `kp 2.1`, `ki 2.1` en toda la flota.
- Piso: durante los primeros `startms` (200 ms), mientras la rueda no se haya movido,
  `*start` (60) para vencer la zona muerta del motor. Después, `*hold` (0).
- La integral no crece si la salida ya está saturada (anti-windup).
- Salida a 8 bits (0–255) y **20 kHz** (`pwmhz`). `maxpwm 230` deja ~10 % de margen.

El PI **no decide dónde para el robot**: sigue la velocidad. Dónde para lo deciden las
cuentas del encoder. Por eso las ganancias afectan poco el resultado final del dibujo.

### 1.5 Fin del giro: asentamiento

Al llegar las dos ruedas se corta el PWM pero se sigue midiendo: mínimo 500 ms y 150 ms sin
cuentas nuevas (máx. 2 s, si no → `NOT_SETTLED`). Por Serial sale
`TURN_RESULT,COMPLETE|OVERSHOOT|INCOMPLETE` con el ángulo según los encoders y cuánto siguió
rodando cada rueda tras el corte (`coast_r_mm`, `coast_l_mm`). **El exceso se informa, no se
corrige**: el motor nunca invierte para volver.

### 1.6 Fallos dentro de un programa

Si una maniobra de la app falla (`STALL`, `TIMEOUT`, `CONTROL_LATE`, `NOT_SETTLED`), el robot
para, imprime `FAULT,...` y `PROGRAM_CONTINUE` y **sigue con la siguiente instrucción sin
completar la que falló**. El dibujo sigue, pero torcido. Si una figura sale rara, mirar el
Serial antes de recalibrar.

---

## 2. De dónde sale la precisión

El error final de una figura tiene tres partes, y cada una se ataca distinto:

| parte | origen | quién la quita |
|---|---|---|
| **sistemática** | el robot cree que su rueda mide algo distinto de lo real: PPR o `track` mal | la calibración, una vez por robot |
| **de parada** | inercia al cortar: la rueda sigue rodando o se desliza | el perfil (rampas, frenado, aproximación) — ya resuelto en el firmware |
| **aleatoria** | deslizamiento, holgura de reductoras y rueda loca, presión del lápiz, piso, batería | nadie: se mide repitiendo la misma prueba |

### 2.1 Cómo se traduce un error de calibración en el dibujo

El ángulo real de un giro es (calculado):

```text
ángulo_real = ángulo_pedido · (track_configurado / track_real) · (PPR_configurado / PPR_real)
```

El giro sale **corto** si el `track` configurado es menor que el real, o si el PPR configurado
es menor que el real (el robot cree que cada cuenta es más larga y corta antes). Un 1 % de error
en el PPR medio equivale a 1,2 mm de `track`. **Por eso el PPR se calibra primero y el `track` después**: si se cambia el PPR de un
robot ya calibrado, sus giros cambian.

En un polígono regular cerrado (cualquier número de lados, giro total 360°), el error de los
giros abre la figura:

```text
cierre ≈ 2·π·R · (Δtrack / track)        R = lado / (2·sen(180°/n))   (radio del polígono)
```

El cierre depende del **tamaño** del polígono, no del número de lados. Valores para el
octágono de prueba (20 cm × 45°, R = 26,1 cm, `track 120`):

| error | efecto en el octágono 20 cm | fuente |
|---|---|---|
| `track` 1 mm | **1,37 cm** de cierre | calculado; medido 0,95–1,7 cm por mm en 8 robots |
| PPR medio 1 % (≈ 8 cuentas) | 1,6 cm de cierre y lados 2 mm más largos/cortos | calculado |
| diferencia `rppr`/`lppr` 1 % | **3,5 cm** de cierre (equivale a 2,5 mm de `track` en un sentido y −2,5 mm en el otro) | calculado |
| `speed 150 → 190` con rampas más fuertes | 1,2 → 3,4 cm | medido en V-02 |
| repetir la misma prueba | ±3 mm (robot sano); hasta 7 cm (V-01, Az-04) | medido |

Para un cuadrado de 20 cm (R = 14,1 cm), 1 mm de `track` da 0,7 cm; para uno de 50 cm, 1,8 cm.

En rectas (calculado): una diferencia de 1 % entre la proporción real y la configurada de las
dos ruedas curva el camino: en 40 cm el rumbo cambia 1,9° y el robot termina 6,7 mm de lado.

### 2.2 Una trampa de la calibración por octágono

Si el octágono se corre **siempre en el mismo sentido**, la curvatura de las rectas (error de
proporción `rppr`/`lppr`) se ve igual que un giro corto o largo, y el `track` la absorbe. El
octágono cierra, pero las figuras que giran **hacia el otro lado** quedan con el doble del
error. Ese es probablemente el motivo de que los `track` calibrados (118,6–129 mm) se separen
de los medidos con regla (118–126 mm) más de lo que explica el chasis. Para separar las dos
cosas está la prueba del cuadrado en ambos sentidos ([Calibracion_cuadrado.md](Calibracion_cuadrado.md)).

---

## 3. Qué variables importan y cuáles no

Valores de la flota al 2026-10-15. "Común" = igual en todos, lo fija `cargar_firmware_attas.sh`.

### Impacto alto: calibrar en cada robot

| campo | qué hace en el movimiento | evidencia |
|---|---|---|
| `track` | convierte grados en mm de arco. Es el que más pesa en figuras. | 1 mm ≈ 1,4 cm de cierre (medido). Flota: 118,6–129. |
| `rppr`, `lppr` | convierten cuentas en mm. La media da la escala (distancias y giros); la proporción entre ambos, la curvatura de las rectas. | V-03 y Az-02 no cerraban con ningún `track`; se arreglaron corrigiendo PPR (medido). |

Hay dos familias de motor: **~820–850** cuentas/vuelta (la mayoría) y **~575** (A-01). Lo medido
en la flota: 804–840 y 555. Ver `Docs/Motores_PPR.pdf`. Un PPR muy distinto de esos valores es
un error de medición o un encoder con problemas.

### Impacto medio: perfil común

| campo | valor | efecto |
|---|---|---|
| `speed` | 150 | Por encima de 150 el error crece rápido (medido). 110 da algo menos (~1 cm vs 1,2) pero tarda más. |
| `accel`, `decel` | 350 / 400 | Solo rectas. Más alto → patina al arrancar o frenar. Se midieron junto con `speed`, no por separado. |
| `turnaccel`, `turndecel` | 120 / 120 | Solo giros. Definen la velocidad real de giros cortos. No se probó en robots otro valor; subirlos (p. ej. 200) acelera los giros, está pendiente medir si pierde precisión. |
| `turnapproach`, `turnzone` | 40 / 5 | El tramo final lento del giro. En simulación bajan el peor error de 9,4° a 2,4° frente a no tenerlos. No se midió en robots otro valor. |
| `kp`, `ki` | 2,1 / 2,1 | Cómo sigue cada rueda su velocidad. Afectan la trayectoria durante el movimiento, no dónde para. Se cambió `ki` 0,8 → 2,1 en la flota sin medición aislada. Si una rueda zumba u oscila, bajar `kp`. |

### Impacto bajo o nulo: no tocar para corregir el dibujo

| campo | por qué no cambia la precisión |
|---|---|
| `rradius`, `lradius` | Redundantes con el PPR: solo importa `radius/ppr`. Se dejan en 22 y se calibra el PPR. |
| `turnspeed` | No se alcanza en giros de menos de ~115°. |
| `sync` | 1 en todos. Mantiene recta la trayectoria durante el movimiento; el final lo fija la llegada de cada rueda. No se probó otro valor. |
| `tolerance` | 0,5 mm por rueda (≈ 0,5° como máximo en un giro). Bajarlo no sirve: una cuenta es 0,17 mm y la inercia suma más. |
| `*start` | 60 en todos. Solo actúa los primeros 200 ms y si la rueda no se movió. Recalibrar si se cambia `pwmhz`. |
| `*hold`, `*ff`, `kd` | En 0: apagados. Solo tienen sentido con una curva PWM/velocidad medida. |
| `maxpwm` | 230. Solo importa si el controlador satura (batería baja, rueda trabada). |
| `filterms` | Suaviza la velocidad medida, no la distancia. |
| `stallms`, `startms` | Seguridad: cuándo declarar una rueda trabada. |
| `pwmhz` | 20000: que los motores no se oigan. A 1000 Hz zumban. Cambia la zona muerta (recalibrar `*start`), no la precisión. |
| servos (`active`, `inactive`, ...) | No intervienen en el movimiento, salvo la **presión del lápiz**: si aprieta de más, frena y desvía. |

### Lo que no es un parámetro y sí pesa

- **Holguras y rueda loca.** V-01 y Az-04 no repiten: la misma prueba varía hasta 7 cm. Ningún
  valor lo arregla; es mecánico.
- **Batería.** Con poca carga el PI satura y las ruedas no siguen la rampa. Hay un Atta (V-02)
  cuya batería se apaga sola tras un rato quieto: el firmware responde, los motores no.
- **Piso y lápiz.** Calibrar en la misma superficie y con el mismo lápiz que se usará en clase.
- **Encoders sin sentido.** Como solo suman, una vibración o un rebote al parar cuenta como
  avance. No se detectó que pase, pero es un límite del conteo actual.

---

## 4. Cómo se calibra (lo que se hizo y funcionó)

Orden, de lo que no depende de nada a lo que depende de todo lo anterior:

1. **Firmware y perfil común**: `bash Robot/cargar_firmware_attas.sh compilar` y `continuo`.
   Respalda `SHOW` en `Respaldos_SHOW/` y fija velocidades, rampas, ganancias y `pwmhz`.
   No toca PPR, `track`, `start` ni servos.
2. **Encoders vivos**: `ENCODERS`, girar cada rueda a mano, `ENCODERS`: las dos cuentas suben.
3. **PPR**: `ENCODERS` antes y después de girar la rueda N vueltas completas a mano.
   `PPR = diferencia / N`. Repetir; comparar con las dos familias de motor (~820 y ~575).
4. **Arranque**: `MOTOR R F <pwm> 1000` en el suelo, subiendo de 5 en 5. En la flota, 60 sirve
   para todos.
5. **`track` con el octágono**: programa `Ciclo 8 { Avanzar 20 ; Girar derecha 45 }` con lápiz
   (y una vez con `Girar izquierda 45` para ver si el resultado cambia de un lado al otro, §2.2).
   Medir cuánto le falta (giros cortos) o se pasa (giros largos) para cerrar.
   `Δtrack ≈ cierre_cm / 1,37`. Le falta → subir `track`; se pasa → bajar.
   Empezar en 120 y repetir hasta cerrar a menos de 1–2 cm; en la flota hicieron falta 2–4 rondas.
6. **Comprobar las rectas**: `Avanzar 40 ; Girar 180 ; Avanzar 40` debe volver sobre la misma
   línea. Si se separa mucho, o si el octágono no repite entre corridas, **revisar el PPR antes
   de culpar al hardware** (así se arreglaron V-03 y Az-02).
7. **Si las rectas se curvan**: prueba del cuadrado en ambos sentidos
   ([Calibracion_cuadrado.md](Calibracion_cuadrado.md)); la calculadora `tools/calibrar_cuadrado.cpp`
   da `rppr`, `lppr` y `track` a la vez.
8. **Cerrar**: `VERIFY`, reiniciar, `SHOW`, y guardar ese `SHOW` con el nombre del robot.

Lo que **no** funcionó:

- **Medir el `track` con regla.** Predice el efectivo solo a ±5 mm (≈ ±7 cm de cierre). El
  efectivo salió entre 0 y 4 mm por encima del medido en los robots de rectas limpias, pero sin
  una regla fija. Sirve como punto de partida, no como valor.
- **Copiar el `track` o el PPR de otro robot.** Los chasis varían 118–126 mm.
- **Ajustar giro y curvatura a la vez con dos pruebas en un solo sentido**: salió inestable.
- **Usar el `track` para tapar un `OVERSHOOT`** o el PPR para que el robot vaya más rápido.

---

## 5. Si algo sale mal

| síntoma | causa probable | qué hacer |
|---|---|---|
| Todos los giros cortos o largos, igual hacia los dos lados | `track` | Octágono, paso 5. |
| El octágono cierra hacia un lado y no hacia el otro | proporción `rppr`/`lppr` absorbida por el `track` | Cuadrado en ambos sentidos. |
| Las rectas se curvan siempre hacia el mismo lado | proporción `rppr`/`lppr` | Recontar PPR; cuadrado. |
| Las distancias salen largas o cortas | PPR medio | Recontar PPR; luego revisar el `track` (cambia con el PPR). |
| La misma prueba da resultados muy distintos | holgura, rueda loca, lápiz, batería | Revisar mecánica; no tocar parámetros. |
| Falta un tramo del dibujo | `FAULT` + `PROGRAM_CONTINUE` | Ver Serial; causa de la falla (batería, rueda trabada). |
| Error mayor a más velocidad | `speed`/rampas sobre 150 / 350 / 400 | Volver al perfil común. |
| `TURN_RESULT,OVERSHOOT` frecuente | el giro llega rápido al final | Bajar `turnapproach`; no tocar `track`. |

---

## 6. Pendiente

- Medir el efecto de `turnaccel`/`turndecel` 200 (giros más rápidos) en el octágono.
- Correr el octágono **en ambos sentidos** en toda la flota para ver cuánto `track` está
  compensando curvatura.
- V-01 y Az-04: 4,5 cm sin cerrar, poco repetibles. Revisión mecánica.
- En la telaraña de triángulos inscritos (2026-11) el `Retroceder` final de cada cuña no se
  ejecutó. Sin diagnosticar; mirar si hay `FAULT`/`PROGRAM_CONTINUE` en el Serial.
- Conteo con sentido (decodificar A/B) y, más adelante, un giróscopo: son las dos únicas
  formas de medir lo que hoy no se ve (rebotes y deslizamiento). El AttaBot de enjambre
  (`jcbrenes/Atta-Bot`) usa una IMU ICM-20948 para el rumbo.
