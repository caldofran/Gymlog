# 24 · Compilar Gymlog para un iPhone con firma de desarrollo

Status: resolved

Apple rechazó el identificador original por estar ocupado y Xcode no pudo generar el perfil de desarrollo.

- Usar un identificador disponible y mantener los de las pruebas alineados.
- Conservar la firma automática para el iPhone sin publicar los datos locales del equipo.
- Verificar que la configuración compartida funciona sin el archivo de firma local.

## Comments

Xcode compiló la app en Debug para el iPhone con `io.github.caldofran.gymlog`. Se repitió la compilación con el equipo definido solo en `Local.xcconfig`. Se validó la firma con `codesign` y se comprobó que el perfil vigente incluye el dispositivo y corresponde al equipo y al identificador de la app. La comprobación no instala la app en el teléfono.
