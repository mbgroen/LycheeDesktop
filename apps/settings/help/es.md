# Ayuda de Ajustes

## Cómo orientarte
Ajustes empieza con la vista general: este Pi, lo que requiere atención (como actualizaciones o un disco casi lleno) y cómo están ahora la red, el sonido y la apariencia. Haz clic en una línea para cambiarla.

![La vista general de Ajustes](images/overview.png)

- **Escribe lo que buscas** en *Buscar en los ajustes*, por ejemplo «wifi» o «contraseña». Intro abre el primer resultado. El campo de búsqueda está encima de la lista en todas las páginas.
- Compass (**Super+Espacio**) también encuentra estas páginas: escribe allí la palabra y abre la página al momento.
- Haz clic en una página para abrirla. Todos los grupos quedan a la izquierda, y el que está abierto muestra sus páginas.
- **Vista general**, arriba en la lista, te devuelve al principio.

Con el teclado: las flechas eligen una página, Intro la abre, **Alt+Izquierda** vuelve, **Ctrl+F** busca y **F1** abre esta ayuda. El botón **?** abre la ayuda de la página en la que estás.

## Apariencia
<!-- pages: appearance -->
- **Claro u oscuro**: *Automático* es oscuro desde la puesta hasta la salida del sol. El lugar es la ciudad de tu zona horaria; una zona sin ciudad es oscura de 20:00 a 7:00.
- **Tema**: colorea la barra superior, el Dock, las ventanas y las apps, con un fondo a juego.
- **Tamaño del texto** y **Fondo**: el paisaje del tema o tu propia imagen de la carpeta Imágenes.
- **Dock**: *Recuperar las apps estándar* deshace tus cambios. Para añadir o quitar una app, haz clic derecho en ella en el Dock.
- **Papelera**: elige si aparece en el Dock o en el escritorio. En Archivos aparece siempre.

![La página Apariencia](images/appearance.png)

## Tus propios temas
**Cambiar colores…** (en la página Apariencia) crea un tema tuyo a partir del actual:

1. Empieza por el **color del tema**: mueve *Color*, *Intensidad* y *Luminosidad*, o escribe un código como `#B8304F`. Los demás colores le siguen.
2. ¿Aún no está bien? Haz clic en otro punto y cambia también ese color. Ya no seguirá. *Día* y *Noche* muestran los dos paisajes.
3. Escribe un nombre y elige **Guardar como mi tema**. Aparece junto a los incluidos y se usa enseguida. Para cambiarlo luego, elige otra vez *Cambiar colores…* y mantén el nombre.

![Cambiar los colores de un tema](images/theme-editor.png)

Para qué sirven los colores:

- **Color del tema**: botones y lo elegido. El texto blanco debe leerse sobre él.
- **Tono oscuro** y **Tono claro**: texto de color y el fondo suave detrás.
- **Cielo**, **Sol** y **Colinas**: el paisaje de día. De noche, en modo oscuro, tiene sus colores, con luna.

La cruz de la imagen de tu tema lo elimina.

**Compartir un tema**: *Guardar el tema en un archivo* crea un archivo que puedes dar a alguien. **Añadir un tema** añade uno. Solo contiene un nombre y colores, así que probarlo es seguro.

## Pantallas
<!-- pages: screens -->
Elige la **resolución**, el **tamaño de texto y botones** y la **rotación** de cada pantalla. Con dos pantallas, arrástralas a donde están en tu mesa, elige la **pantalla principal** (con la barra superior y el Dock) o **duplica las pantallas** para que muestren lo mismo, por ejemplo con un proyector.

Una pantalla que conectas funciona al momento, junto a las otras y con un tamaño de texto adecuado (★). Lo que cambias se **recuerda para estas pantallas**: en casa, en el trabajo y con proyector puede ser distinto. Tras un cambio se pregunta si se ve bien; sin respuesta vuelve atrás a los 15 segundos.

**Super+P**, o la tecla con una pantalla, cambia entre pantallas una junto a otra, lo mismo en todas, solo la otra pantalla y solo la de la Pi. **Organizar automáticamente** empieza de nuevo.

En una Raspberry Pi 4, **4K a 60 imágenes por segundo** hace más fluida una pantalla 4K en el primer conector HDMI.

## Wi-Fi y red
<!-- pages: network -->
En **Redes Wi-Fi cercanas** eliges una red: haz clic en ella y escribe su contraseña. Un candado significa que hace falta una contraseña; la de una red *conocida* la tiene ya la Pi. El **panel rápido** arriba a la derecha muestra las mismas redes. Aquí encuentras también:

- el **nombre** de la Pi y su **dirección**, con un código que puedes escanear con el móvil;
- las redes Wi-Fi que conoce: se usa la primera de la lista que esté cerca; puedes olvidarlas o entrar en una **red oculta**;
- el **país del Wi-Fi**;
- **El wifi ahorra energía**: desactívalo si el wifi se corta;
- una **dirección fija**, para una Pi que haga de servidor. Con una dirección errónea solo llegarás a la Pi con pantalla y teclado.
- una **dirección propia**, para un cable directo a otro ordenador, y un **servidor proxy**, si tu escuela o empresa lo pide.

## VPN
<!-- pages: vpn -->
Con una VPN la Pi sale a internet por el servidor de un proveedor, o llega a la red de tu trabajo o casa desde fuera. Solo una a la vez.

Descarga el archivo de tu proveedor (WireGuard, `.conf`, u OpenVPN, `.ovpn`) y haz clic en **Elegir archivo…**. ¿Vienen certificados aparte? Ponlos en la misma carpeta. Después de añadirla, haz clic en **Conectar**; un escudo en la barra superior indica que está activa. Con WireGuard también puedes rellenar todo **A mano…**.

- Las órdenes del archivo nunca se ejecutan; Ajustes dice cuáles ha omitido.
- Tus claves y contraseña se guardan de modo que solo el sistema puede leerlas. Después puedes borrar el archivo.
- Cuando todo el tráfico va por la VPN, nada la esquiva mientras está conectada. Si se pierde la conexión, tu tráfico vuelve a ir por el camino normal.
- Con OpenVPN eliges si todo el tráfico pasa por ella o solo el de la red de la VPN.
- Lo activado en **Acceso remoto** también se alcanza por la VPN. El cortafuegos detiene el resto.

## Cuentas en línea
<!-- pages: accounts -->
Inicia sesión una vez, y **Correo** y **Calendario** usan la cuenta. Elige el tipo en **Añadir una cuenta**:

- **Google**: inicias sesión en tu navegador. Ajustes nunca ve tu contraseña.
- **iCloud**: correo y calendario juntos, con una contraseña específica de app. Créala en account.apple.com, en Inicio de sesión y seguridad. La de tu cuenta de Apple no funciona.
- **Nextcloud**: los calendarios, con una contraseña de aplicación de Ajustes → Seguridad en tu Nextcloud.
- **Otro correo** y **Otro calendario**: cualquier proveedor con IMAP o CalDAV. Los servidores de correo se encuentran solos; para eso solo la parte tras la @ va a la lista de Thunderbird. ¿No aparecen? Usa **Servidores a mano…**.

La contraseña se prueba primero, y solo por una conexión segura. Está en el llavero de esta Pi, no en un archivo. En una cuenta con ambos puedes elegir **Usarla en Correo** y **Usarla en Calendario**.

¿Has cambiado la contraseña? Haz clic en **Nueva contraseña…**. Quitar una cuenta la quita de esta Pi; tu correo y tus citas siguen en el proveedor.

Microsoft (Outlook, Hotmail) no está: Microsoft pide un inicio de sesión que Correo no tiene. Lee ese correo en el navegador. Los contactos y archivos de una cuenta no se usan.

## Correo: mensajes sin leer y ajustes
**Sin leer** es un mensaje en negrita con una línea de color delante. Un mensaje cuenta como leído en cuanto lo abres. Para dejarlo para luego, haz clic en él con el botón derecho y elige **Marcar como no leído**.

Los ajustes están en el propio Correo: haz clic en el botón de las tres líneas y luego en **Preferencias**.

- **Seleccionar el siguiente mensaje automáticamente** está desactivado aquí. Si está activado, Correo abre solo el mensaje más nuevo, y ese cuenta entonces como leído.
- **Mostrar la vista previa de la conversación** enseña las primeras palabras de cada mensaje en la lista.
- **Revisar si hay mensajes nuevos al cerrar** te avisa de correo nuevo también con la ventana cerrada. Correo sigue entonces en marcha y usa algo de memoria.
- **Cuentas**, en el mismo menú, tiene tu firma y cuánto correo antiguo se descarga.

**¿No se ven las imágenes de un mensaje?** Es a propósito: al cargarlas, el remitente sabe que lees el mensaje. Haz clic en **Mostrar** si confías en el remitente.

## Acceso desde fuera
<!-- pages: access -->
- **SSH** y **VNC**: usar esta Pi desde otro ordenador, con terminal o con todo el escritorio.
- **Compartir carpetas**: abrir una carpeta de esta Pi en un Mac o PC. Elige primero una **Contraseña para compartir** (distinta de la de inicio de sesión), luego **Elegir carpeta…** y si los demás solo pueden ver o también cambiar archivos.

En un Mac la Pi aparece en el Finder, en *Red*; en Windows escribe `\\` y el nombre de la Pi en la barra de direcciones del Explorador.

**¿VNC ya no se conecta, o tu app de VNC dice que es otra Pi?** Puede que esa app aún recuerde la Pi de antes de reinstalar o de cambiar el nombre. Quita allí la Pi de la lista y conéctate al nombre de la página **Red**. Si no has cambiado nada, no aceptes el aviso.

**Copiar y pegar por VNC** funciona en los dos sentidos si tu aplicación de VNC comparte su portapapeles. Si no llega nada, busca *portapapeles* o *clipboard* en los ajustes de esa aplicación. Algunas aplicaciones antiguas solo pasan letras de Europa occidental, y ningún emoji.

![La página Acceso remoto](images/access.png)

## Cortafuegos
<!-- pages: firewall -->
En la página *Acceso desde fuera*.

El **cortafuegos** impide que otros ordenadores se conecten a este. Lo que actives en **Acceso remoto** (SSH, VNC, carpetas compartidas) sigue accesible, igual que impresoras y altavoces. Un servidor que hayas instalado tú no es accesible con el cortafuegos activado. ¿Tienes un cortafuegos propio? Entonces se queda como está y el interruptor no funciona.

## Sonido
<!-- pages: sound -->
Elige por dónde sale el sonido y qué micrófono se usa, ajusta el volumen, el balance entre izquierda y derecha y el volumen de cada app mientras suena. El **sonido de aviso** suena al llegar una notificación.

![La página Sonido](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Para añadir un dispositivo**, ponlo en modo de emparejamiento (mira su manual) y haz clic en **Emparejar** a su lado. Si pide un código, la pregunta aparece arriba a la derecha.

Un dispositivo que ya tienes puedes conectarlo, desconectarlo, cambiarle el nombre o **Olvidar este dispositivo**. Para volver a usarlo, emparéjalo de nuevo.

## Ratón y teclado
<!-- pages: input -->
Ajusta la velocidad del puntero y lo rápido que debe ser el doble clic, elige el desplazamiento natural (como en un móvil) e intercambia los botones para zurdos. Para el teclado: cuándo y a qué velocidad repite una tecla pulsada. La **distribución** está en *Idioma y hora*.

Si hay **touchpad**, tiene su propia velocidad y desplazamiento: tocar para hacer clic (dos dedos: clic derecho), tocar y arrastrar, cómo hacer clic derecho al pulsarlo, ignorarlo mientras escribes y apagarlo con un ratón conectado. Desplaza con dos dedos. Pellizcar para ampliar funciona en apps que lo admiten, como el navegador; cambiar de ventana deslizando tres o cuatro dedos no es posible.

**Las teclas de brillo, sonido y multimedia** de un teclado funcionan solas y muestran brevemente lo que ha cambiado. Las multimedia controlan lo que suena, como Música o un vídeo del navegador. La tecla de modo avión apaga y enciende el Wi-Fi y el Bluetooth.

**Copiar y pegar** funciona igual en todas partes: selecciona texto y pulsa **Ctrl+C** para copiar, **Ctrl+X** para cortar y **Ctrl+V** para pegar, o haz clic derecho para abrir un menú (con el teclado: la tecla Menú o Mayús+F10). En el terminal es **Ctrl+Mayús+C** y **Ctrl+Mayús+V**. Lo que has copiado se conserva al cerrar el programa de origen, hasta que copies otra cosa o cierres la sesión. Una contraseña no se puede copiar de su campo, y lo que copia un gestor de contraseñas no se conserva.

## Atajos de teclado
<!-- pages: shortcuts -->
En la página *Ratón y teclado*.

Haz clic en un atajo y pulsa las teclas nuevas. **Esc** cancela y **Retroceso** lo desactiva. Usa Super, Ctrl o Alt con otra tecla. En **Abrir una app** das a una app su propio atajo.

Algunos útiles: **Super+Espacio** abre Brújula, **Super+D** muestra el escritorio, **Super+L** bloquea la pantalla.

## Impresoras
<!-- pages: printers -->
Las impresoras de tu red o por USB se encuentran solas. Haz clic en **Añadir impresora…** y luego en **Añadir** junto a la tuya. Aquí también imprimes una **página de prueba**, la haces **Predeterminada**, ves su tinta y cancelas trabajos.

¿No está en la lista? Comprueba que esté encendida y conectada por USB o a la misma red que la Pi.

## Apps predeterminadas
<!-- pages: defaults -->
Elige qué app abre páginas web, correo, música, vídeo, imágenes y texto. En **Un tipo de archivo** puedes elegir otra app para una clase de archivo. Los archivos RTF se abren en LibreOffice Writer si está instalado, y si no en **Editor de texto**.

Debajo eliges qué pasa al conectar una unidad: una notificación, abrirla en Archivos o nada. Las propias unidades están en la app **Unidades**: abrir, expulsar, cambiar el nombre y formatear.

## Notificaciones
<!-- pages: notifications -->
- **No molestar**: sin avisos emergentes ni sonido. Los mensajes esperan en el panel rápido arriba a la derecha.
- **Mostrar en la pantalla de bloqueo**: quien vea la pantalla puede leer la app y el título.
- **Apps**: desactiva las notificaciones de una app. Aparece aquí tras su primera notificación.
- **Números en el Dock**: un icono muestra cuántas notificaciones nuevas tiene su app, hasta que abras la app o el panel rápido. Correo muestra los correos sin leer, según la última vez que los miró. No hay números con *No molestar* ni para una app desactivada aquí.

## Personas
<!-- pages: users -->
Añade personas, elimínalas, cambia nombres y contraseñas y ponlas en **grupos** que les dan permisos extra. Para cambiar algo, un administrador hace clic primero en **Desbloquear para cambiar** con su contraseña. Un *administrador* puede cambiar toda la Pi; un *usuario estándar* puede usarlo, pero no cambiar sus ajustes.

## Inicio de sesión
<!-- pages: system -->
En la página *Personas*.

Cambia tu **contraseña** y elige si la Pi la pide al arrancar. *Pedir la contraseña igualmente* arranca la Pi sola, pero con la pantalla de bloqueo.

¿Otra persona quiere usar la Pi un momento? Bloquea la pantalla y elige **Cambiar de persona** abajo a la derecha. Tus programas siguen abiertos y nadie más puede verlos; la música sigue sonando hasta que otra persona inicia sesión. En la pantalla de inicio de sesión, elige tu nombre para seguir donde estabas. Antes de reiniciarse o apagarse, la Pi dice quién tiene aún la sesión abierta.

¿Usas **VNC**? La conexión termina cuando la otra persona inicia sesión. Conéctate de nuevo con el nombre de usuario y la contraseña de quien está en la pantalla.

## Energía y bloqueo
<!-- pages: power -->
Elige cuándo se apaga la pantalla, cuándo se pide la contraseña y qué hace el **botón de encendido**. Mantenerlo unos segundos siempre apaga la Pi. **Super+L** bloquea al momento.

Una Pi sin monitor usada por VNC no tiene nada que apagar: su pantalla queda encendida y aun así se bloquea a la hora elegida.

Con **Totalmente apagado tras cerrar** la Pi casi no gasta cuando está apagada. No lo uses con una placa adicional que necesite corriente siempre.

## Accesibilidad
<!-- pages: accessibility -->
Hace la Pi más fácil de ver, oír y escribir.

- **Visión**: alto contraste, texto más grande, un puntero mayor y una lupa: mantén **Super** (la tecla Windows) y desplaza. **Menos movimiento** quita las animaciones.
- **Audición**: el lector de pantalla Orca lee en voz alta lo que alcanzas con Tab y las flechas. Se instala la primera vez que lo activas.
- **Escritura**: un teclado en pantalla; las *teclas fijas* dejan pulsar Mayús, Ctrl o Alt antes de la otra tecla en vez de a la vez; las *teclas lentas* solo cuentan una tecla si la mantienes un momento. Con **Siempre con una pantalla táctil** el teclado aparece solo.

## Acerca de esta Pi
<!-- pages: about -->
El modelo de tu Pi, su memoria y las versiones del sistema y de Lychee Desktop. **Abrir Market** te lleva a las actualizaciones del sistema y de las apps.

## Idioma y hora
<!-- pages: region -->
Elige el **idioma** de menús, fechas y números, el **teclado**, la **zona horaria** y el país del Wi-Fi. La fecha y la hora se ajustan en el calendario bajo el reloj.

El **Reloj** es de 24 horas (14:30) o de 12 horas (2:30 PM), y el **Primer día de la semana** es lunes, sábado o domingo. *Automático* hace lo que hace tu idioma. Ambos funcionan al momento: en la barra superior, el calendario y las pantallas de bloqueo e inicio. GNOME Calendar también sigue las 12 o 24 horas, pero empieza la semana según tu idioma.

## Arranque y velocidad
<!-- pages: boot -->
Para lo que pasa al arrancar la Pi:

- arrancar en el escritorio o en una pantalla de texto, con imagen o con texto;
- **Conservar los registros tras reiniciar**, para averiguar por qué falló la Pi;
- **Arrancada desde**: la unidad desde la que funciona ahora la Pi;
- **Probar primero**: si la Pi prueba primero la tarjeta SD, el SSD o una unidad USB;
- actualizar el **cargador de arranque**, el programa de inicio de la Pi;
- un procesador más rápido (solo con buena refrigeración) y hardware adicional como tarjeta de sonido, receptor infrarrojo o módulo de reloj.

La mayoría de los cambios valen tras reiniciar.

## Rendimiento
<!-- pages: performance -->
En la página *Arranque y velocidad*.

Mira la temperatura, da más corriente a los USB en una Pi 5 (solo con la fuente oficial de 27 W o una de 5 A) o configura un ventilador de caja.

**Olvidar los cambios al reiniciar** deja la Pi como estaba en cada reinicio, por ejemplo en un aula. Todo lo que guardes después de activarlo se pierde al reiniciar, también documentos y fotos de tu carpeta personal. Los archivos en un USB se quedan. Desactívalo en la misma página; también hay que reiniciar.

## Avanzado
<!-- pages: advanced risky -->
Lo que solo necesitan unos pocos. Deja un ajuste como está si no sabes qué hace.

La primera parte es inofensiva: iniciar sesión por un cable serie, los nombres de los adaptadores de red, arrancar o instalar por la red y un televisor antiguo. **Arrancar desde la red** solo actúa cuando ninguna unidad tiene un sistema.

En **Puede causar daños** un error puede costarte el sistema, así que cada ajuste dice qué puede salir mal y pregunta otra vez. Haz antes una copia de seguridad.

- **Restablecer el cargador de arranque** ayuda cuando la Pi arranca mal tras un cambio en su programa de arranque.
- **Versiones de prueba (beta)** trae actualizaciones sin terminar. No se puede volver sin más a las versiones antiguas.
- **Administrador sin contraseña** permite que cualquier programa cambie toda la Pi. Activarlo pide tu contraseña; desactivarlo, no.
