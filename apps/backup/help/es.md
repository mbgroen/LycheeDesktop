# Ayuda de Copia de seguridad

## Mis archivos
<!-- pages: home -->
Son tus documentos, fotos, música y los ajustes de las aplicaciones (tu carpeta personal). Conecta una memoria o un disco USB, haz clic en él en **Paso 1: elige una unidad** y luego en **Hacer copia ahora**. La copia va a la carpeta *Lychee backup*; lo demás de la unidad se conserva. Con **Elegir otra unidad…** eliges otra unidad.

- Los archivos borrados también se quitan de la copia. Los temporales y la papelera se omiten.
- **Restaurar…** recupera archivos. Los más nuevos del ordenador se conservan y no se borra nada.
- Haz clic en **Expulsar** antes de sacar la unidad.
- También puedes elegir un segundo disco integrado. Ojo: si el equipo se estropea o lo roban, esa copia también se pierde.

## El ordenador completo
<!-- pages: system -->
Copia todo a otro disco del que el ordenador puede arrancar: el sistema, tus aplicaciones y los archivos de todos. Úsalo para pasar a un disco más grande o rápido, o para tener uno de reserva.

- Elige el disco. La marca, el tamaño y lo que contiene ahora ayudan a acertar. **Se borra todo lo que tiene**, por eso se pide tu contraseña.
- No se puede elegir un disco demasiado pequeño ni uno que usa el sistema.
- Puedes seguir trabajando mientras copia. Si lo detienes, no se puede arrancar de ese disco.
- *Raspberry Pi*: la copia puede ir a un SSD, una unidad USB o una tarjeta de memoria. En Ajustes → Arranque y velocidad eliges qué prueba primero.
- *PC o portátil*: elige el disco en el menú de arranque del propio ordenador, a menudo con F12, F11, F8 o Esc. La copia no cambia el orden de arranque del ordenador.
- El disco viejo y el nuevo pueden seguir conectados a la vez.

## Un ordenador o dos
- **Este ordenador**: la copia es idéntica, también el nombre, las claves SSH y las conexiones VPN. Es lo adecuado para cambiar de disco o tener uno de reserva. No uses los dos a la vez.
- **Un segundo**: la copia recibe una identidad nueva en la red y claves SSH nuevas. Las conexiones VPN se conservan pero no se inician solas, porque una clave suele servir para un ordenador a la vez. Ponle otro nombre al segundo ordenador en Ajustes → Wi-Fi y red.

El cortafuegos es igual en ambos. Si el ordenador olvida los cambios en cada reinicio (Ajustes → Arranque y velocidad), desactívalo antes de copiar.

## Qué no se puede copiar
Se comprueba antes de borrar nada. En un PC no se puede copiar un sistema

- que arranca con una BIOS antigua en vez de UEFI;
- en un disco cifrado, o dividido con LVM o RAID;
- que comparte el disco con otras particiones, como Windows, o que tiene las carpetas personales en una partición propia.

La memoria de intercambio (swap) pasa a ser un archivo en la copia. Tampoco se puede copiar el sistema de la memoria USB o el DVD del instalador: instálalo primero.
