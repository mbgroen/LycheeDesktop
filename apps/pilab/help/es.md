# Ayuda de Pi Lab

## Los pines
<!-- pages: pins -->
La Pi tiene 40 pines para conectar LED, pulsadores y sensores. Pi Lab los muestra todos. Haz clic en un pin para ver qué hace.

![Pi Lab con el mapa de pines](images/pins.png)

Para un pin GPIO eliges:

- **Entrada**: medir algo, como un pulsador.
- **Salida**: encender y apagar algo, como un LED.
- **PWM**: atenuar un LED o ajustar la velocidad de un motor.

Con Entrada o Salida ves un ejemplo en Python que puedes **copiar** o abrir en tu editor de código. **Deshacer** devuelve a su estado cada pin que Pi Lab ha cambiado.

Con el teclado, **Tab** lleva a los pines y las **flechas** eligen uno.

## Con seguridad
Los pines funcionan a **3,3 voltios**. No conectes nunca 5 voltios a un pin GPIO y pon siempre una resistencia delante de un LED. Si dudas, apaga la Pi antes de mover cables.

## Interfaces
<!-- pages: interfaces -->
Activa o desactiva **I²C**, **SPI**, **serie** y **1-Wire**: formas en que la Pi habla con sensores y otras piezas. A veces hay que reiniciar para que funcione. A la derecha ves lo conectado: sensores, una cámara, un HAT (placa adicional) o un dispositivo PCIe.

## Primeros proyectos
<!-- pages: projects -->
Proyectos pequeños para empezar, desde un LED parpadeante hasta un sensor de temperatura. Cada uno dice qué necesitas y cómo conectarlo. **Ver en el mapa de pines** marca los pines que usar, y puedes abrir el código directamente en tu editor.

![Los primeros proyectos](images/projects.png)
