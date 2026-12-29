# Software de terceros

El código original de PbTactical usa la [licencia MIT](LICENSE). Cada dependencia conserva sus condiciones.

## Godot Engine 4.5.1

La versión 0.11.0-dev usa Godot estándar, su API de red ENet y componentes predeterminados del motor. El repositorio de código se distribuye sin el motor.

Al empaquetar el motor, incluye los avisos correspondientes a la versión exacta distribuida. Para el paquete portátil de Windows 0.1.0-dev:

- [Licencia de Godot 4.5.1](https://github.com/godotengine/godot/blob/4.5.1-stable/LICENSE.txt) en `motor/GODOT-LICENSE.txt`.
- [Avisos de dependencias de Godot 4.5.1](https://github.com/godotengine/godot/blob/4.5.1-stable/COPYRIGHT.txt) en `motor/GODOT-COPYRIGHT.txt`.

Comprueba que ambos archivos estén dentro del paquete final. Actualízalos al cambiar el motor. Revisa por separado los complementos y recursos que añada el proyecto. Consulta la [guía del motor](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html).

## Linux x86-64

El AppImage 0.11.0-dev incluye el motor y sus avisos en `usr/licenses/`. El runtime de [AppImage tipo 2](https://github.com/AppImage/type2-runtime/tree/fedfad51acc2860b2916a1eef32ba4a500ff31ef) mantiene sus propias condiciones y las de sus componentes. Usa `--licencias` para leer los avisos o `--appimage-extract` para inspeccionarlos. El icono y AppRun se conservan en `packaging/linux/`.

## Herramientas de creación

[Blender 4.3.2](https://www.blender.org/about/license/) y NumPy se usan durante la generación. El juego incluye los resultados y el código propio del generador. No empaqueta Blender, bpy ni NumPy. Los avisos del motor y de las bibliotecas del runtime se conservan en el AppImage. El inventario MIT del proyecto no cambia sus licencias independientes.
