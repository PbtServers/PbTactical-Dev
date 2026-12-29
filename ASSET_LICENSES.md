# Inventario de recursos

## Versión 0.12.0-dev

| Recurso | Procedencia | Condiciones |
| --- | --- | --- |
| Personajes, AR-07, P-12 y bastón | Mallas GLB propias en art/, generadas con tools/models.py | MIT del proyecto |
| Interfaz y marcador | Código de scripts/ui/hud.gd | MIT del proyecto |
| Sonido de disparo | Síntesis en game.gd, función shot_sound | MIT del proyecto |
| Controles y tipografía predeterminada del motor | Godot y componentes incluidos | Consultar los [avisos de terceros](THIRD_PARTY_NOTICES.md) |
| Icono geométrico del lanzador Linux | packaging/linux/pbtactical.svg | MIT del proyecto |

## Nuevas incorporaciones externas

Añade una fila por archivo o conjunto con idéntica procedencia. Conserva una copia del permiso o de la licencia de la versión utilizada.

| Ruta | Autor y fuente | Versión o fecha | Licencia y enlace | Cambios | Atribución en la distribución |
| --- | --- | --- | --- | --- | --- |

## Recursos de Motion Update

El generador [tools/models.py](tools/models.py) parte de una escena vacía en Blender 4.3.2. Construye geometría, materiales y patrones de tejido a partir de primitivas, funciones matemáticas y una semilla fija. No carga bibliotecas de modelos ni imágenes descargadas. Las imágenes de los cinco modelos están integradas en los GLB.

| Archivo | Contenido generado para el proyecto | Distribución prevista |
| --- | --- | --- |
| art/dock.glb | Muelle, depósitos, grúas, contenedores y mapas de asfalto, rugosidad y normales generados con tools/dock.py | MIT del proyecto |
| art/operator.glb | Uniforme, máscara, casco, equipo, armas exteriores y extremidades | MIT del proyecto |
| art/ar07.glb | Fusil, guantes y cargador | MIT del proyecto |
| art/p12.glb | Pistola, corredera, cargador y guantes | MIT del proyecto |
| art/baton.glb | Bastón y mano | MIT del proyecto |

La lista [assets.sha256](assets.sha256) fija las versiones revisadas de los modelos, icono, generador y código de efectos. Para incorporar recursos de terceros hay que identificar autor, URL, versión y condiciones de modificación, uso comercial, atribución y redistribución antes de añadirlos. Si faltan permisos, no se incorporan.

## Solar Update

Las superficies del pavimento y los patrones de humedad se calculan con ruido de semilla fija. Las dos herramientas de Blender crean escenas vacías, construyen sus propias mallas y empaquetan las imágenes dentro de los GLB. El recorrido utiliza los mismos modelos que la partida. No necesita música, vídeos ni descargas externas.

## Realism Update

Los guantes y el desgaste se generan con tools/models.py. La ampliación, la carretilla, la vegetación y los talleres proceden de tools/dock.py. Las sombras de contacto, el humo y las poses se definen en scripts/world/contact.gd, yard.gd y handling.gd. Estas incorporaciones usan la licencia MIT del proyecto. No se han importado modelos, mapas, sonidos, marcas ni texturas de otros juegos.

## Harbor Update

Las piezas de los talleres, sus colisiones y las texturas de desgaste se generan con tools/dock.py. El archivo scripts/world/halls.json contiene medidas y materiales de colisión. Los dedos separados proceden de tools/models.py y se animan con scripts/world/handling.gd. Estas incorporaciones usan la licencia MIT del proyecto y no añaden recursos externos.

## Horizon Update

La capa de nubes art/clouds.png se calcula con ruido de semilla fija en tools/clouds.py. El arbolado, las fachadas, las antenas y las instalaciones de cubierta se generan en tools/dock.py. Los materiales de metal cepillado y los cambios del operador proceden de tools/models.py. Estas incorporaciones usan la licencia MIT del proyecto. No se han importado fotos, marcas, modelos ni texturas externas.

## Stride Update

Las bobinas, los palés y los bidones se generan con tools/dock.py. Los guantes articulados y los detalles del uniforme proceden de tools/models.py. La marcha y la flexión de dedos se calculan en scripts/world/operator.gd y scripts/world/handling.gd. Estas incorporaciones usan la licencia MIT del proyecto. No se han importado animaciones ni recursos de terceros.

## Frontline Update

Las pantallas de carga, navegación, pausa y resultados se dibujan mediante controles de Godot en scripts/ui/boot.gd y scripts/ui/hud.gd. El menú usa el operador del proyecto y la tipografía incluida en el motor. No se han añadido recursos gráficos ni sonidos de terceros.

## Última señal

La visera curva, las juntas y los filtros laterales se generan con tools/models.py. Las estaciones, cúpulas, chimeneas, cables y huellas del pavimento proceden de tools/dock.py. La interfaz de misión y el plano se dibujan en scripts/ui/. El humo, las llamas y las brasas se calculan en scripts/world/utility.gd. El aviso sonoro de enlace se sintetiza en scripts/world/operation.gd. Se aplica la licencia MIT del proyecto. Las referencias visuales no se incluyen en el paquete. No se han importado personajes, texturas, logotipos, grabaciones ni mapas de otros juegos.

## Marea · 0.12

Los seis agarres y los dedos de los guantes se generan en tools/models.py. El viento, el agua y los golpes de los cables se sintetizan con ruido filtrado y osciladores en scripts/world/harbour_audio.gd. El plano usa las colisiones del nivel. Los efectos de fragmentación y destello y las texturas de relieve se generan en utility.gd y yard.gd. Estas incorporaciones se distribuyen bajo la licencia MIT del proyecto, sin muestras ni recursos externos nuevos.
