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
