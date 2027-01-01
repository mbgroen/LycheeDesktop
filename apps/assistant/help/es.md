# Ayuda de Pit Crew

## Preguntar algo
<!-- pages: chat -->
Escribe tu pregunta abajo y pulsa Intro; Mayús+Intro empieza una línea nueva. La respuesta aparece mientras se escribe, y **Detener** la interrumpe. A la izquierda están tus conversaciones. **Nueva conversación** (Ctrl+N) empieza una vacía; la papelera borra una, pero los archivos de tu carpeta se quedan.

## Añadir archivos e imágenes
<!-- pages: chat -->
Haz clic en el clip, arrastra archivos a la conversación o pega una imagen copiada. Los ves encima de tu pregunta y los quitas con la cruz. Pit Crew solo recibe una copia de esos archivos, no la carpeta en la que están, y no puede cambiarlos. Lo que añades se envía al proveedor del modelo. Si eliminas la conversación, las copias también desaparecen.

## Permitir algo
<!-- pages: chat -->
Pit Crew puede crear y cambiar archivos en tu carpeta y ejecutar comandos allí. Primero pregunta y muestra exactamente lo que quiere hacer.

- **Permitir**: solo esta vez.
- **Permitir esto siempre en esta conversación**: aquí no vuelve a preguntarlo hasta que pulses **Volver a preguntar**.
- **Rechazar**: no se hace.

En caso de duda, rechaza y pregunta a Pit Crew para qué sirve.

## Opciones de una conversación
<!-- pages: options -->
Con **Opciones** eliges lo que vale para esta conversación. Una conversación nueva empieza otra vez con las opciones estándar.

- **Modelo**: el modelo de esta conversación. No todos los modelos pueden ver imágenes.
- **Internet**: **Desactivado**: nada en la conversación puede usarlo. **Solo extensiones**: lo estándar; Pit Crew no tiene internet. **Activado**: las órdenes también pueden usarlo, y podrían enviar lo que Pit Crew puede leer. Mira bien lo que pide.
- **Reflexión**: una más larga ayuda con preguntas difíciles, pero tarda más y puede costar más.
- **Extensiones**: cuáles participan.

Después de un cambio, Pit Crew vuelve a pedir permiso para lo que siempre estaba permitido.

## Conseguir una clave
<!-- pages: setup -->
Elige un proveedor y pulsa **Crear una clave…**. En la web creas una cuenta y una clave. Copia la clave, pégala en Pit Crew y pulsa **Comprobar y guardar**. No des nunca una clave a otra persona.

- **OpenRouter** es gratis: basta con una cuenta. Tienes unas 50 preguntas al día, y una tarea puede gastar varias. El proveedor puede cambiar ese número.
- **Anthropic** y **OpenAI** cobran por lo que usas. Una suscripción a su propia aplicación no cuenta para esto.

Un modelo gratuito a veces está ocupado o va lento; elige entonces otro. Algunos solo funcionan si permites, en los ajustes de privacidad de la web de OpenRouter, que tus preguntas se usen para mejorarlos.

## Qué puede ver
<!-- pages: setup -->
Pit Crew solo ve los archivos de la carpeta que eliges y los que añades a una pregunta, no tus otros archivos. No tiene internet, salvo que lo actives para una conversación. Lo que lee se envía al proveedor. Por eso, deja fuera de esa carpeta las contraseñas y las cosas privadas de otras personas, y guarda una copia de los archivos que no puedas perder.

## Añadir una extensión
<!-- pages: extensions -->
Una extensión permite a Pit Crew hacer algo nuevo. Haz clic en **Añadir una extensión** y pega lo que da su sitio web para otros asistentes: un comando, una dirección web o un trozo de ajustes. Escribe su clave si la necesita, elige lo que puede hacer y haz clic en **Comprobar y añadir**. Pit Crew la inicia una vez y muestra lo que sabe hacer. Si eso falla, no se guarda nada.

El interruptor la activa y la desactiva. Haz clic en una extensión para cambiarla o quitarla. Algunas necesitan antes un programa: para un comando que empieza por `npx`, instala el paquete `npm`.

## Añadir un archivo de extensión
<!-- pages: extensions -->
Algunas extensiones son un archivo que termina en `.mcpb`. Haz doble clic en él en Archivos, o haz clic en **Añadir una extensión** y luego en **Elegir un archivo…**. Ves quién dice haberla creado y qué puede hacer; nadie lo ha comprobado. Rellena sus ajustes y haz clic en **Comprobar y añadir**. Un archivo más nuevo de la misma extensión sustituye al anterior y conserva tus ajustes.

Después es una extensión propia en la lista. Haz clic en **Ajustes** a su lado para cambiar sus ajustes más adelante o quitarla. El archivo ya no lo necesitas.

Si necesita Node, Pit Crew lo instala con un clic. Algunos archivos son solo para Mac o Windows; entonces Pit Crew lo dice. Si un ajuste pide un archivo oculto, como una clave para SSH, escribe dónde está, por ejemplo `~/.ssh/id_ed25519`: la extensión solo puede leer ese archivo.

## Lo que puede hacer una extensión
<!-- pages: extensions -->
Una extensión es un programa de otra persona, así que está aislada. Solo ve las carpetas que eliges y solo usa la red si lo permites. Sus claves están en el llavero. Pit Crew pregunta antes de usar una extensión; **Permitir esto siempre en esta conversación** vale entonces para una sola cosa que sabe hacer la extensión, no para todas.

Una extensión con una dirección web funciona en el ordenador de otra persona, y lo que pide Pit Crew va allí. Por eso, añade solo una extensión en la que confíes.

## En la terminal
<!-- pages: terminal -->
Pit Crew también funciona en una terminal, y desde otro ordenador por SSH: escribe `pitcrew`. Las conversaciones, el modelo y las extensiones son los mismos que en la ventana. `pitcrew -c` continúa tu última conversación, y `pitcrew "tu pregunta"` pregunta algo enseguida. Abajo están las teclas que puedes usar. En la propia Pi se pega con **Ctrl+V** o con un clic derecho; por SSH, con las teclas de tu propio programa de terminal. Con **F6** eliges las opciones de la conversación, y con **Ctrl+O** añades un archivo.

Cuando Pit Crew pida permiso, pulsa **1** para permitirlo, **2** para permitirlo siempre en esta conversación o **3** para rechazarlo. Por SSH el llavero puede estar bloqueado: escribe entonces su contraseña, normalmente la misma con la que inicias sesión. Las extensiones se añaden en la ventana.
