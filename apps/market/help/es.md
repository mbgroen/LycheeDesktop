# Ayuda de Tienda

## Buscar e instalar apps
<!-- pages: picks all internet office graphics media education programming games tools -->
En Tienda consigues programas para tu Pi. **Recomendadas** es una lista corta de buenas apps; los grupos de la izquierda muestran el resto, y *Buscar apps…* encuentra una app por nombre o por lo que hace.

![Tienda con las apps recomendadas](images/recommended.png)

Haz clic en una app para leer sobre ella y luego en **Instalar**. **Abrir** inicia una app instalada. Para instalar hace falta conexión a internet.

Arriba en **Recomendadas** está la **Aplicación de la semana**: cada semana una distinta. Con el botón de una tarjeta instalas o abres una app directamente.

Puedes elegir enseguida la siguiente aplicación: Tienda lo hace todo una cosa tras otra. Una aplicación a la que aún no le toca dice **En espera**; haz clic ahí para quitarla. La línea de abajo dice qué se está haciendo y cuántas esperan; un clic abre la lista, arriba en **Instaladas**. Puedes cerrar Tienda: sigue adelante y recibes una notificación cuando todo ha terminado. Si una falla, el resto continúa y el motivo aparece en esa aplicación. Eliminar y actualizar también van a la cola; un paquete de un archivo pide tu contraseña y puede empezar cuando la cola termine.

## Quitar una app
<!-- pages: installed lychee -->
En **Instaladas** están las apps que has añadido con Tienda, también las de un archivo. Abre una y haz clic en **Quitar**, y luego en **¿Seguro que quitar?** para confirmar. Cada una indica de dónde viene: una fuente de software, como Debian o Raspberry Pi, o un archivo.

En **De Lychee** están las apps del propio Lychee Desktop de las que puedes prescindir: Fotos, Música, Camera Studio, Pi Lab y Pit Crew. Si quitaste una, o la desactivaste en la configuración inicial, vuelve a instalarla aquí. Para eso hace falta conexión a internet. Tus archivos se conservan.

## Instalar un paquete desde un archivo
<!-- pages: file -->
Algunos autores ofrecen su app como un archivo que termina en **.deb**. Haz doble clic en él en Archivos, o elige **Desde un archivo** en Tienda y luego **Elegir un archivo…**.

Tienda muestra primero lo que contiene: el nombre, la versión, el autor y qué más se instala o se quita. Después escribe tu contraseña y haz clic en **Instalar**.

- Un paquete puede cambiar todo en tu Pi, y ni Debian ni Lychee lo han comprobado. Instala solo paquetes de autores en los que confíes.
- En una web, elige el archivo para **arm64**. Un archivo para **amd64** es para un PC normal.
- Para quitarlo: ábrelo en **Instaladas**, o elige el archivo de nuevo. Un paquete que no está en el menú también aparece ahí, con su propio nombre.

## Apps de Flathub
**Flathub** es una gran colección de apps, muchas directamente de sus creadores y más nuevas que las de Debian. Activa **Mostrar apps de Flathub** para verlas entre las demás, con *Flathub* y su tamaño en la tarjeta. Mientras no lo hagas ni instales ninguna, no se descarga nada de allí.

- El interruptor está en **Fuentes de software**, que aparece cuando **Avanzado** está activado.
- Cuando Debian y Flathub tienen la misma aplicación, aparece una sola vez. Ábrala y elija en **Qué versión**. La de Debian está elegida de antemano y suele ser más pequeña; la de Flathub suele ser más nueva. Las dos no comparten sus ajustes.
- La primera app trae también partes que comparten las apps de Flathub, a menudo 1 GB. Tienda dice antes cuánto es y si hay espacio.
- Abre una app para ver si Flathub ha comprobado quién la hizo y qué puede usar, como tus archivos o internet.
- Las apps son solo para ti, no para otras personas de esta Pi, y no piden contraseña.
- Si quitas una, sus ajustes se quedan, salvo que elijas otra cosa. Las partes compartidas que ninguna otra app necesita también se pueden quitar.

## Imprimir en 3D con OrcaSlicer
**OrcaSlicer** convierte un modelo 3D en un archivo que tu impresora entiende. Viene de Flathub, así que lo encuentras cuando **Mostrar apps de Flathub** está activado; entonces también está entre las apps recomendadas. Los nombres de los botones aparecen aquí en inglés.

1. La primera vez pregunta algo sobre certificados SSL: elige **Yes**. Después elige tu región, tu impresora (por ejemplo *Bambu Lab*) y tu filamento. El *Bambu Network plug-in* no hace falta.
2. En Archivos, haz doble clic en un archivo STL, 3MF o STEP y haz clic en **Slice plate**.
3. Haz clic en la flecha junto a **Print plate**, elige **Export plate sliced file** y haz clic en el botón. Guarda el archivo en una memoria USB. Ponla en la impresora y elige el archivo en su pantalla.

- Una impresora de Bambu Lab lee memorias con FAT32 o exFAT. Con la app Unidades puedes formatear una así.
- Enviar directamente desde una Pi a una impresora de Bambu Lab no es posible: Bambu Lab exige para eso Bambu Connect, que aún no existe para Linux (enero de 2027). Usa la memoria, o abre el archivo en un equipo con Bambu Studio.

## Actualizaciones
<!-- pages: updates -->
Todo lo que se puede actualizar está aquí: tus apps, el sistema, Lychee Desktop y el **cargador de arranque** (el programa de inicio de la Pi).

![La página de actualizaciones](images/updates.png)

- **Actualizar todo** lo instala todo.
- **Instalar actualizaciones automáticamente** lo hace cada día en segundo plano. El cargador de arranque solo se actualiza con *Actualizar todo*.
- A veces Tienda te pide **reiniciar la Pi** para terminar.
- Si la Pi olvida los cambios en cada reinicio (Ajustes → Arranque y velocidad), las actualizaciones esperan hasta que lo desactives.

## Todos los paquetes
<!-- pages: packages -->
Para quien lo quiera: activa **Avanzado** abajo a la izquierda para buscar en todos los paquetes, también los que no son apps, como bibliotecas y herramientas para el terminal. No hace falta para el día a día.

## Fuentes de software
<!-- pages: sources -->
También en **Avanzado**: **Fuentes de software** muestra de dónde vienen el software y las actualizaciones. Las que Lychee necesita dicen **Necesaria**; las demás se pueden desactivar.

**Opciones**, en Debian y Raspberry Pi, activa o desactiva partes de esas fuentes: software adicional, actualizaciones intermedias, actualizaciones de prueba y código fuente. Cada una dice para qué sirve. Con **Código fuente** activado, `apt source nombre` en el Terminal obtiene el código fuente de un paquete. Lo que todo Pi necesita está siempre activado.

Algunos creadores tienen su propia fuente, para que su app también reciba actualizaciones:

1. Busca en el sitio web del creador cómo se instala en **Debian** y copia las líneas para el terminal.
2. Elige **Añadir una fuente…**, pégalas y haz clic en **Comprobar**. Tienda solo las lee y no ejecuta nada.
3. Tienda muestra de quién es la fuente y cuántos paquetes tiene. Escribe tu contraseña y haz clic en **Añadir**. Después instala la app por su nombre.

- Quien gestiona una fuente puede cambiarlo todo en tu Pi, también con cada actualización posterior. Añade solo fuentes de creadores en los que confíes.
- **Quitar** elimina una fuente que añadiste aquí. Lo que instalaste de ella se queda, pero ya no recibe actualizaciones.
