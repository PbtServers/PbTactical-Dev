# PbTactical

**0.12.0-dev · Última señal · Marea · Dique 07 · Godot 4.5.1 · MIT**

FPS táctico de PbtServers con entrenamiento individual y partidas por equipos en red local. El mapa, las armas y los personajes se construyen por código. El motor usa el renderizador de compatibilidad OpenGL.

## Operación individual · Última señal

Desde el menú, elige Operación, selecciona dificultad e inicia la incursión. Dispones de una vida. Siete guardias patrullan el recinto y reaccionan a la línea de visión. El plano indica tu posición, la dirección de la amenaza al recibir daño y el destino activo.

1. Entra en el círculo del taller este y mantén E durante 1,3 segundos. Soltar la tecla o salir del círculo interrumpe el enlace.
2. Repite en el muelle central y el taller oeste. Cada estación devuelve hasta 30 puntos de vida.
3. Permanece dos segundos en la zona de extracción norte antes de que termine el tiempo.

Exploración da 240 segundos, Normal 180 y Experto 135. El mejor tiempo de cada dificultad se guarda localmente. Esc pausa la operación. Enter permite repetir al terminar.

### Equipo individual

En la preparación de la operación puedes ver el orden de los objetivos sobre el plano del recinto y el equipo disponible. Las líneas muestran la secuencia, sin calcular rutas transitables. Los guardias investigan ruidos cercanos de disparos y granadas, y se apartan de las llamas.

La tecla **6** lanza la granada de fragmentación. El daño disminuye con la distancia hasta un radio de 6 m. La **7** lanza la cegadora. Hasta 13 m interrumpe la puntería y puede velar la pantalla según la orientación. Los muros protegen de ambas y el humo bloquea el destello. Hay una unidad de cada una. Solo se puede lanzar fuera de una recarga. El sonido de fondo del puerto se puede desactivar en Ajustes.

Las teclas 4 y 5 lanzan directamente humo e incendiaria, respectivamente. Hay dos unidades de cada tipo por sesión. El humo dura diez segundos, interrumpe la visión de los guardias y apaga fuego próximo. La incendiaria deja una zona de daño durante seis segundos. También puede dañarte en la operación. El entrenamiento conserva los blancos y permite practicar lanzamientos sin daño propio. La precisión del informe cuenta los ataques directos. El equipo nuevo está limitado al modo individual.

## Inicio y entrenamiento

Abre el menú con `bash ./jugar.sh --portatil`. Tras cargar Dique 07, puedes iniciar Última señal, elegir Entrenar, inspeccionar al operador, ver el recorrido, ajustar vídeo y ratón o acceder a la red local. Esc vuelve desde los submenús. Al abrir el recorrido desde el menú, Esc regresa a la base.

El entrenamiento incluye una cuenta atrás de tres segundos antes de los 90 segundos de práctica. Esc congela el reloj y los objetivos. Puedes reanudar, reiniciar o volver al menú. Al finalizar se muestran bajas, impactos, ataques, porcentaje de acierto y récord local. Enter repite la sesión.

El lanzador acepta los motores de las versiones 0.8, 0.9, 0.10 y 0.11 en sus carpetas originales si no está instalado el AppImage 0.12. En ese caso usa siempre los archivos del repositorio local.

## Iluminación y exposición

La versión 0.8 reduce el brillo del pavimento seco, el hormigón y la pintura. El cielo incorpora una capa estática de nubes. Los charcos, las lentes y los metales tienen acabados diferentes.

Durante la demo, la inspección o la partida, pulsa **F6** para bajar la exposición, **F7** para subirla o **F8** para recuperar el valor inicial. Cada pulsación cambia 1/6 EV, dentro del intervalo de −1 a +1 EV. El ajuste se guarda en `user://settings.cfg`. En la demo puedes pulsar Espacio para comparar el mismo encuadre.

## Dique 07 ampliado

El recinto exterior mide 54 × 64 m. Las dos naves abiertas dan sombra a los recorridos laterales. El centro conserva sus pasos entre contenedores y la carretilla ofrece cobertura junto al carril oeste. Las salidas se han desplazado a los extremos del puerto.

Los dos talleres se pueden cruzar por las puertas opuestas. Los bancos de trabajo están debajo de ventanas abiertas. La pintura y el hormigón tienen texturas de desgaste generadas por código. Las cuatro luces de los talleres se atenúan con la distancia y se desactivan en el perfil portátil.

Las rutas de carga incluyen cuatro bobinas de cable y cuatro palés de bidones. El operador adapta el paso a la velocidad y a la dirección de desplazamiento. Las rodillas se flexionan por cinemática inversa según el recorrido de cada pie. El cálculo supone suelo plano y no detecta escalones.

Los guantes tienen pulgar, cuatro dedos curvados y refuerzos. El fusil y la pistola usan poses de apoyo distintas. La mano sigue al cargador durante la recarga. En primera persona, los cinco dedos de apoyo giran por separado desde la base durante la recarga. Cada dedo de apoyo tiene dos segmentos articulados. En vista externa, cada arma tiene dos poses de mano propias. La posición del codo se calcula a partir de la muñeca y el hombro.

## Linux x86-64

Desde la raíz del repositorio actualizado, ejecuta:

```bash
bash ./jugar.sh --demo
```

El lanzador usa el motor del AppImage situado en `./build/tide/` para abrir los archivos locales. Sin el paquete, busca Godot estándar en el PATH. Puedes indicar otro ejecutable mediante `GODOT=godot4 bash ./jugar.sh`. El modo portátil arranca a 960 × 540 con límite de 30 FPS. En el menú puedes cambiar la resolución en ventana, la sensibilidad y el límite de FPS.

Para jugar sin repositorio, da permiso de ejecución al AppImage y ábrelo directamente. Si falla el montaje FUSE, antepón `APPIMAGE_EXTRACT_AND_RUN=1` al comando. El paquete es para Linux x86-64 con glibc. No incluye los controladores gráficos del sistema.

| Opción del lanzador | Función |
| --- | --- |
| `--operacion` | Misión individual con la última dificultad guardada |
| `--demo` | Recorrido gráfico automático de 119 s en bucle sin partida ni red |
| Sin opciones | Menú con los ajustes guardados |
| `--portatil` | Perfil de bajo consumo |
| `--entrenar` | Entrenamiento de 90 segundos, cuatro blancos y récord local |
| `--servidor` | Servidor dedicado sin interfaz gráfica |
| `--prueba` | Arranque breve sin gráficos |
| `--tests` | Simulación y dos clientes locales con UDP 27807 libre |

## Windows y desarrollo

Importa `project.godot` con [Godot 4.5.1 estándar](https://godotengine.org/download/archive/4.5.1-stable/) y pulsa F5. No necesitas .NET. El paquete portátil Windows 0.1.0-dev corresponde a la versión anterior. Todos los participantes deben usar la misma versión 0.12.0-dev.

## Red local

1. Una persona elige **Crear partida LAN** o inicia un servidor dedicado con `godot --headless --path . -- --server`. En Linux puede consultar la IPv4 de su red con `hostname -I`.
2. Los demás introducen esa dirección y pulsan **Unirse a partida**. Para probar en el mismo ordenador usa `127.0.0.1`. Usa solo una LAN de confianza. ENet utiliza UDP 27807 y no hay autenticación.
3. Los equipos Marea (turquesa) y Óxido (naranja) se asignan por número de jugadores. Hay hasta cinco plazas por equipo y se necesita un jugador de cada lado para empezar.
4. Cada ronda empieza tras tres segundos. Gana quien elimine al rival o conserve más jugadores al terminar 90 segundos. El empate no da puntos. No hay daño aliado. Tras morir o entrar tarde se espera a la próxima ronda.
5. Gana el primer equipo en lograr cinco puntos. Si un equipo se queda vacío la partida se reinicia. Si el anfitrión sale, se desconectan sus clientes.

## Controles

| Acción | Tecla |
| --- | --- |
| Moverse, mirar, caminar despacio y saltar | WASD, ratón, Mayús y Espacio |
| AR-07, P-12 y bastón | 1, 2 y 3 |
| Humo, incendiaria, fragmentación y cegadora en solitario | 4, 5, 6 y 7 |
| Atacar, apuntar y recargar | Botones izquierdo y derecho, R |
| Marcador | Mantener Tab |
| Límite 30/60 FPS y pantalla completa | F3 y F11 |
| Liberar el ratón, volver al menú | Esc y luego M |
| Repetir entrenamiento terminado | Enter |

El AR-07 tiene 30 balas y la P-12 tiene 12. Cada arma conserva su cargador. Cambiar durante una recarga la cancela. El bastón alcanza 2,1 metros. Caminar despacio y apuntar reducen la dispersión. Esc pausa el entrenamiento individual. En LAN la simulación sigue activa.

## Estructura y pruebas

- `game.gd` coordina la sesión, la cámara, la entrada y el sonido.
- `scripts/network/` gestiona las rondas, el movimiento, las colisiones y el daño.
- `scripts/combat/arsenal.gd` define las armas y la dispersión.
- `scripts/world/yard.gd` y `scripts/ui/hud.gd` construyen el mapa y la interfaz.
- `tests/test.sh` ejecuta las comprobaciones sin gráficos. Se incluye un flujo de GitHub Actions para Linux.

Quedan pendientes la medición de rendimiento en portátiles físicos, la economía, los objetivos de ronda y el despliegue en contenedores.

## Licencia

El código y los recursos originales generados por este proyecto se distribuyen bajo la [licencia MIT](LICENSE). Conserva el aviso de copyright y el texto de la licencia al redistribuirlos. [Godot Engine](https://godotengine.org/license/) y sus dependencias conservan sus propios avisos y licencias. El repositorio de código fuente no incluye los binarios del motor.

<!-- pbtactical-docs-v1 -->
## Documentación del proyecto

- [Cómo contribuir](CONTRIBUTING.md)
- [Inventario y licencias de recursos](ASSET_LICENSES.md)
- [Avisos de terceros](THIRD_PARTY_NOTICES.md)
- [Identidad y marcas](TRADEMARKS.md)
- [Historial de cambios](CHANGELOG.md)

## Gráficos de la versión 0.11

El perfil normal activa sombras solares, MSAA 2×, casquillos y luz de fogonazo. El perfil portátil mantiene los modelos, la animación, las marcas de impacto y la atmósfera con menos partículas. El botón de resolución del menú alterna ambos perfiles. El visor del fusil se alinea al mantener pulsado el botón derecho.

Los modelos originales se incluyen en `art/`. Para regenerarlos con Blender 4.3.2 desde la raíz usa `blender -b -t 4 -P tools/models.py`. Se sobrescribirán los cuatro GLB generados. No se necesita Blender para jugar. El operador tiene 12 huesos con piezas rígidas. La vista externa cambia de arma según la partida. El perfil gráfico todavía está pendiente de medición en hardware real.

## Inspección y procedencia

En el menú principal pulsa **F4** para inspeccionar el equipo. Arrastra con el botón izquierdo para girar, usa la rueda para acercar, 1/2/3 para cambiar de arma, R para ver la recarga y Esc para volver. El visor usa el mismo operador que las partidas.

Tras cambiar recursos, revisa [ASSET_LICENSES.md](ASSET_LICENSES.md) y ejecuta `bash tests/assets.sh`. Verifica la procedencia y el permiso antes de actualizar la lista de huellas. Las huellas detectan diferencias en los archivos y no acreditan titularidad.

## Demo gráfica

Ejecuta `bash ./jugar.sh --demo` o usa `--demo` directamente con el AppImage. La demo abre con humo, fuego y los dos nuevos efectos. Pulsa **P** para ver la recarga de la pistola. Pulsa **H** para repetir ese plano o **B** para ver la estación central al atardecer. Los diecisiete planos muestran la marcha del operador, la zona de carga, el horizonte, un primer plano del operador, el interior de un taller, los guantes en movimiento, el puerto ampliado, la carretilla con el operador, el agarre y la recarga, el fusil en primera persona, el muelle, el equipo del personaje, la pistola y el pavimento húmedo. Pulsa **M** para ver la marcha, **T** para volver al taller, **G** para repetir la recarga del fusil y **C** para alternar velocidad normal y cámara lenta (¼). Las flechas saltan de plano, Espacio pausa, la tecla punto avanza un fotograma y deja la demo en pausa, F11 alterna pantalla completa y Esc cierra. La demo usa una ventana de 960 × 540 con un límite de 24 FPS y sin MSAA. Conserva sombras solares y una sonda de reflexión estática. Los reflejos representan el entorno fijo, no los jugadores en movimiento. El rendimiento depende de la GPU.

La textura `art/clouds.png` se regenera con `blender -b -t 4 -P tools/clouds.py`. El escenario `art/dock.glb` se regenera por separado con `blender -b -t 4 -P tools/dock.py`. El script sobrescribe el mapa y las colisiones de los talleres en `scripts/world/halls.json`. El cliente y el servidor leen el mismo archivo desde `scripts/world/yard.gd`.
