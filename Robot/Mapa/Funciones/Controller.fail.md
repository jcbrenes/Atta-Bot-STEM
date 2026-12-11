---
tags: [metodo]
archivo: MotionControl.h
linea: 320
---
# Controller.fail

> Aborta la maniobra dejando registrado el motivo.
>
> @param f Fallo que se informará.

**Archivo:** [[MotionControl.h]] · línea 320

```cpp
void fail(Fault f)
```

## Llama a
- [[Controller.stop]]

## La llaman
- [[Controller.begin]]
- [[Controller.update]]
- [[runMotion]]
- [[updateMotorTest]]
