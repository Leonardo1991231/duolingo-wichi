# Editor de contenido

El editor funciona en la computadora desde una copia local del repositorio. Requiere Python 3, Git y acceso de escritura al repositorio de GitHub.

1. Abrí una copia actualizada del proyecto en la rama `main`. Antes de publicar, verificá que no haya cambios preparados en Git.
2. En Windows abrí `tools/editorial/abrir-panel.bat`. También podés ejecutar `python tools/editorial/servidor.py` desde la carpeta del proyecto.
3. En el navegador, creá una palabra, agregá archivos o enlaces HTTPS y guardá el borrador.
4. Usá **Vista previa** para revisar el texto y los medios. Después elegí **Publicar en GitHub** y confirmá.
5. El editor guarda los archivos en el catálogo, crea un commit y lo envía a `main`. Las publicaciones automáticas del repositorio generan la nueva versión. Revisá la pestaña Actions para comprobar su resultado.

El botón de publicación modifica la rama principal. Si GitHub rechaza el envío, el editor conserva el commit local y permite reintentar. Si hubo cambios remotos simultáneos, actualizá la copia local y resolvé la diferencia con Git antes de reintentar.

Los borradores quedan en `tools/editorial/.local`, únicamente en esa computadora. Cada archivo admite hasta 20 MB. Los archivos y las palabras publicados se incluyen en la aplicación, por lo que los videos grandes aumentan el tamaño de la descarga. También se admiten enlaces HTTPS directos y enlaces de YouTube para video. La pantalla **Catálogo editorial** se abre desde el diccionario.

El editor es una herramienta local para quien tenga una copia del proyecto y pueda publicar en GitHub. No se distribuye como panel web compartido. Los aportes comunitarios existentes siguen su flujo habitual.

## Preparar desde el celular

Abrí la página `editorial/` de la web publicada de Wichí Fácil. Podés escribir una entrada, elegir fotos, audio o video y grabar audio si el navegador lo permite. Los borradores quedan en ese navegador. Usá **Exportar entrada** y compartí el archivo JSON con la persona que revisa el contenido.

En el editor de la computadora, elegí **Importar borrador móvil**, revisá la vista previa y publicá cuando corresponda. La página móvil es un preparador local. No tiene acceso privado ni publica directamente en GitHub.

## Corregir y retirar entradas

En el editor local, seleccioná una entrada para corregirla y publicarla de nuevo. **Retirar del catálogo** elimina la entrada de la aplicación en la siguiente publicación. Los archivos multimedia quedan en el repositorio para conservar el historial. Podés quitar borradores locales con **Quitar borrador**. Si falla el envío, usá **Reintentar envío a GitHub** después de resolver el problema de conexión.

En el preparador móvil también podés eliminar borradores del navegador. La gestión y publicación del catálogo siguen realizándose en el editor local.
