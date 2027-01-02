# Diseño y contenido desde el panel

La sección **Diseño y contenido** permite preparar una experiencia para Android,
iOS y web. La app utiliza la última publicación disponible y conserva su contenido
incluido cuando no hay una publicación válida.

## Uso

1. Entrá al panel con una cuenta que ya tenga permiso de edición.
2. Abrí **Diseño y contenido**. La primera vez se cargan los valores iniciales.
3. Editá el nombre visible, texto de inicio, logotipo por enlace HTTPS y color de acento.
4. Renombrá, ordená u ocultá botones y elegí sus iconos. Para añadir un destino
   propio, creá primero una página y luego agregá un botón que la abra.
5. Editá las lecciones y juegos. Las actividades de preguntas admiten opciones,
   verdadero/falso y ordenamiento de palabras. Los juegos de memoria usan parejas.
6. Guardá el borrador. La app pública solo cambia al pulsar **Publicar cambios**.
7. **Versiones anteriores** recupera una publicación al borrador para revisarla
   antes de volver a publicar.

El botón Inicio y al menos otro botón deben permanecer visibles. El nombre estable
del progreso permite renombrar una lección sin perder su avance anterior.

## Integración y límites

La configuración utiliza la colección `experiencia_app` de Firestore. Antes de
usar la publicación en producción, el proyecto Firebase debe tener habilitado el
acceso correspondiente para la app y el panel. Si Firebase rechaza la operación,
el panel muestra el error y no publica. No se verificó una publicación real en
el proyecto de producción durante el desarrollo.

Las pantallas originales siguen disponibles si no existe una publicación. La
configuración controla los campos indicados, los destinos existentes y páginas
de texto e imagen. Nuevos tipos de juego, funciones nativas, el icono instalado,
la pantalla de bienvenida del sistema y cambios de código requieren una versión
de la app. El color de acento se aplica al tema de Flutter y no reemplaza todos
los colores fijados por cada pantalla.
