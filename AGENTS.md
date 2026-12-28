# Gymlog

## Antes de cambiar la app

- **Producto.** Lee la sección pertinente de la [especificación](docs/requisitos-app-ios-seguimiento-fuerza.md) y sus criterios de aceptación antes de implementar el cambio.
- **Dominio.** Consulta el [glosario](GLOSSARY.md) al nombrar modelos o flujos. Lee las [decisiones de arquitectura](docs/adr/) antes de cambiar cómo se asignan fechas o cómo se identifican las apariciones y variantes.
- **Plataforma.** Al crear el proyecto o actualizar sus herramientas, consulta la [plataforma de la especificación](docs/requisitos-app-ios-seguimiento-fuerza.md#plataforma-y-herramientas). Contrasta las versiones estables de Xcode, Swift e iOS con las publicaciones oficiales y comprueba el Xcode seleccionado localmente. Conserva el mínimo de iOS definido en la especificación al actualizar el SDK.

## Terminal y verificación

- Prefija los comandos de terminal con `rtk`. Usa `rtk proxy <comando>` cuando necesites la salida sin filtrar.
- Para cambios de código, ejecuta las pruebas afectadas con `rtk xcodebuild test` y el esquema y destino del proyecto. Al cambiar un flujo de usuario, comprueba también sus criterios de aceptación en Simulator. Indica el destino probado y cualquier comprobación pendiente.

## Agent skills

### Issue tracker

Las incidencias se gestionan en Markdown local bajo `.scratch/`. Consulta `docs/agents/issue-tracker.md`.

### Triage labels

El proyecto usa las cinco etiquetas predeterminadas. Consulta `docs/agents/triage-labels.md`.

### Domain docs

Gymlog tiene un solo contexto, con `GLOSSARY.md` en la raíz y los ADR en `docs/adr/`. Consulta `docs/agents/domain.md`.
