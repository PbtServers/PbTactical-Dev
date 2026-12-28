# PbTactical

**0.1.0-dev · Dique 07 · Godot 4.5.1 · MIT**

FPS táctico de PbtServers en desarrollo. En esta primera versión puedes practicar durante 90 segundos contra cuatro blancos móviles o enfrentarte a otros jugadores en una red local. El mapa, las figuras, el fusil y el sonido de disparo se generan por código.

## Jugar en Windows

Si tienes el paquete portátil para Windows x64, extrae el ZIP completo y abre **JUGAR.bat**. Para empezar a 960 × 540 y 30 FPS, abre **PORTATIL.bat**. No hace falta abrir el editor. El paquete portátil incluye el motor y sus avisos de licencia en la carpeta `motor`.

Si has descargado el código desde GitHub, instala [Godot 4.5.1 estándar](https://godotengine.org/download/archive/4.5.1-stable/), importa `project.godot` y pulsa **F5**. También puedes iniciar el juego directamente desde la raíz del proyecto con `godot --path .` si tienes el ejecutable en el PATH.

Esta versión usa GDScript y el renderizador de compatibilidad OpenGL. El diseño inicial contemplaba C# y .NET. El prototipo actual funciona sin ese SDK. La resolución inicial es 1152 × 648 y el límite es de 60 FPS. Las opciones de bajo consumo están pensadas para portátiles de 8 GB, sin una medición de rendimiento en ese hardware.

## Entrenamiento

Selecciona **Entrenar**. Los blancos se mueven y reaparecen, sin devolver el fuego. El AR-07 tiene 30 balas por cargador y recargas ilimitadas de 1,65 segundos. Un impacto en la cabeza o tres en el cuerpo eliminan al blanco. El juego guarda tu mejor número de bajas en `user://practice.cfg`. Pulsa **Enter** al terminar para repetir.

## Partida privada en LAN

1. Un jugador elige **Crear partida LAN**. En Windows puede consultar su IPv4 local con `ipconfig`.
2. Los demás escriben esa dirección en el menú y pulsan **Unirse a partida**. Para probar en el mismo ordenador usa `127.0.0.1`.
3. Si Windows pide acceso para el juego, limítalo a la red privada de confianza. La conexión utiliza ENet sobre UDP en el puerto 27807.

La partida es un todos contra todos continuo con reaparición tras 1,6 segundos. El anfitrión puede jugar y admite hasta nueve invitados. Si sale, se cierra la partida. El servidor calcula movimiento, disparos, munición, daño y puntuaciones. No hay contraseñas ni autenticación. Usa esta versión solo en una LAN de confianza.

### Servidor dedicado

En el paquete Windows, abre **SERVIDOR.bat** y deja la consola abierta. Con el código fuente y Godot en el PATH, ejecuta desde la carpeta del proyecto en Windows o Linux:

```sh
godot --headless --path . -- --server
```

El servidor dedicado admite hasta diez clientes. No inicies a la vez otra partida como anfitrión en el mismo puerto. En los clientes elige **Unirse a partida**. Para cerrar el servidor usa Ctrl+C.

## Controles

| Acción | Tecla |
| --- | --- |
| Moverse y mirar | WASD y ratón |
| Caminar despacio / saltar | Mayús / Espacio |
| Disparar / apuntar | Botón izquierdo / derecho |
| Recargar | R |
| Mostrar marcador | Mantener Tab |
| Cambiar límite de 30 a 60 FPS o viceversa | F3 |
| Pantalla completa | F11 |
| Liberar el ratón o volver a jugar | Esc |
| Volver al menú | Esc y luego M |
| Salir desde el menú principal | Esc |

El reloj y las partidas en red siguen en marcha al liberar el ratón.

## Desarrollo

- `main.tscn` inicia la partida. `game.gd` gestiona la simulación, el combate y la red.
- `yard.gd` construye Dique 07, las colisiones y los modelos.
- `hud.gd` contiene el menú, el marcador y la interfaz de juego.

Probado con Godot 4.5.1 en Linux sin interfaz gráfica, en entrenamiento y con dos clientes locales conectados al servidor dedicado. Quedan por validar la ejecución gráfica en Windows, el rendimiento del portátil y las partidas entre equipos físicos.

**Próximos objetivos** — Equipos y rondas 5 contra 5, economía, objetivos de colocación y desactivación, espectadores y despliegue en Docker y Pterodactyl. Estas funciones siguen pendientes.

## Licencia

El código y los recursos originales generados por este proyecto se distribuyen bajo la [licencia MIT](LICENSE). Conserva el aviso de copyright y el texto de la licencia al redistribuirlos. [Godot Engine](https://godotengine.org/license/) y sus dependencias conservan sus propios avisos y licencias. El repositorio de código fuente no incluye los binarios del motor.

<!-- pbtactical-docs-v1 -->
## Documentación del proyecto

- [Cómo contribuir](CONTRIBUTING.md)
- [Inventario y licencias de recursos](ASSET_LICENSES.md)
- [Avisos de terceros](THIRD_PARTY_NOTICES.md)
- [Identidad y marcas](TRADEMARKS.md)
- [Historial de cambios](CHANGELOG.md)
