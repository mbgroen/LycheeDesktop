# Ayuda de Unidades

## Qué ves
<!-- pages: drives -->
A la izquierda están los discos de esta Pi. **Unidades conectadas** son los discos USB, memorias y tarjetas que puedes sacar o formatear. **En esta Pi** están los discos integrados o que usa el sistema. Un disco integrado que el sistema no usa también se puede abrir, renombrar y formatear; puede que se te pida la contraseña y no se puede expulsar. Un disco que usa el sistema solo se puede mirar.

A la derecha, arriba, ves el espacio libre, con los botones **Abrir**, **Cambiar nombre…**, **Expulsar**, **Comprobar** y **Formatear…**. Si la unidad tiene varias partes, cada una tiene su propia línea. **Detalles** muestra lo técnico: el modelo, el dispositivo, el sistema de archivos, la carpeta y cómo está dividido el disco.

- **Abrir** muestra los archivos.
- **Expulsar** escribe los últimos archivos para que puedas sacar la unidad sin peligro. Hazlo siempre antes.
- **Volver a conectar** recupera una unidad que has expulsado y que sigue en la Pi.
- Una unidad cifrada se abre con su contraseña: elige **Abrir…**.

## Cambiar el nombre
**Cambiar nombre…** da otro nombre a una unidad. Los archivos se quedan. La unidad se cierra un momento, así que cierra antes los archivos que tengas abiertos en ella.

Un nombre puede tener 11 caracteres con FAT32 y exFAT, y 16 con ext4; con FAT32 va siempre en mayúsculas.

## Comprobar y reparar
**Comprobar** busca errores en una unidad, por ejemplo cuando ya no se abren los archivos o cuando se ha sacado sin expulsarla. Nada cambia en la unidad. Se cierra un momento, así que cierra antes los archivos que tengas abiertos en ella. Con una unidad grande puede tardar muchos minutos.

Si hay errores, puedes elegir **Reparar…**. Eso sí cambia la unidad, y los archivos dañados pueden perderse: copia antes tus archivos a otra unidad, si aún puedes abrirlos.

- **exFAT**, **FAT32** y **ext4** se pueden comprobar y reparar.
- **NTFS** es de Windows: solo Windows puede comprobarlo bien.

## Formatear
**Formatear…** deja una unidad vacía y lista para usar. **Esto borra todo lo que hay en la unidad entera** y no se puede deshacer, así que mira antes la marca, el tamaño y los nombres.

- **exFAT** funciona en Windows, Mac y Linux: la mejor opción para la mayoría.
- **FAT32** funciona también en aparatos antiguos, pero no con archivos de más de 4 GB.
- **ext4** es solo para Linux: lo mejor para una unidad que se queda conectada a esta Pi.

## Una unidad con contraseña
Al formatear, activa **Cifrar con una contraseña**. Así nadie puede leer sin la contraseña lo que guardas en la unidad, tampoco si la pierdes. **Si olvidas la contraseña, pierdes tus archivos**: nadie puede recuperarla.

Al conectar la unidad, elige **Abrir…** y escribe la contraseña. **Bloquear** la cierra otra vez, igual que expulsarla.

- Una unidad así usa ext4 y solo se abre en Linux, como esta Pi, no en Windows ni en un Mac.
- Abrirla necesita hasta 1 GB de memoria. En una Pi con poca memoria puede fallar con una unidad creada en una Pi más grande.

## Escribir una imagen en una tarjeta
**Escribir una imagen…** pone una imagen en una tarjeta o memoria, por ejemplo un sistema para una Raspberry Pi que has descargado. **Esto borra todo lo que hay en la unidad entera**. Unidades mira primero si el archivo está bien y cabe, y solo entonces pregunta. Escribes tu contraseña y, después de escribir, todo se vuelve a leer y se compara.

Si lo detienes a medias, la unidad no se puede usar hasta que escribas otra vez una imagen o la formatees.

- Funciona con .img e .iso, también comprimidas como .xz, .zst, .gz, .bz2 o .zip.
- ¿Quieres elegir antes un nombre, una contraseña o el wifi? Eso lo hace Raspberry Pi Imager.

## Dividir una unidad en particiones
Una partición es una parte de una unidad que funciona como una unidad propia. Elige una unidad: el dibujo muestra todas sus particiones y el espacio vacío, de principio a fin. Haz clic en un bloque; debajo está lo que puedes hacer con él. Lo que vale para la unidad completa está en **Toda la unidad**.

- **Nueva partición…** crea una en espacio vacío. Las demás se quedan como están.
- **Quitar…** borra una partición con todo lo que contiene, después de preguntar.
- **Cambiar tamaño…** hace más grande o más pequeña una partición ext4; tus archivos se quedan. Solo puede crecer si hay espacio vacío justo detrás. Copia antes los archivos importantes en otra unidad.

La Pi no puede cambiar el tamaño de exFAT, FAT32, NTFS ni de las particiones cifradas. En ese caso copia los archivos, quita la partición y crea una nueva.

## La salud de un disco
Muchos discos se vigilan a sí mismos (SMART). Cuando un disco informa de algo, lo ves en **Detalles**, en **Estado de salud**. Si avisa de que puede fallar pronto, aparece arriba: copia enseguida tus archivos a otro disco, por ejemplo con la aplicación Copia de seguridad. Las memorias, las tarjetas y algunas cajas USB no informan de nada; entonces no hay esa línea.

## Al conectar una unidad
Una notificación, abrir la carpeta enseguida o nada: lo eliges en Ajustes, en la página **Apps predeterminadas**. El botón **Al conectar una unidad…**, abajo a la izquierda, te lleva allí.
