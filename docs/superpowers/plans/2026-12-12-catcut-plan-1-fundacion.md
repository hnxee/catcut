# CatCut — Plan 1: Fundación (proyecto, línea de tiempo y reproducción)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Una app de Mac donde se crea un proyecto, se importan clips, se cortan, recortan y reordenan en la pista principal con imán, se reproducen en la vista previa y todo se autoguarda.

**Architecture:** El paquete `CatCutCore` es Swift puro (solo Foundation) y contiene el modelo del proyecto, las operaciones de edición, deshacer/rehacer, el guardado y la geometría de la línea de tiempo. No depende de AVFoundation, así que se prueba sin la app. La app `CatCut` (SwiftUI + AppKit) traduce el modelo a una composición de AVFoundation con un compositor propio (`CanvasCompositor`). Ese compositor se usa tanto para la vista previa como, en el Plan 2, para exportar.

**Tech Stack:** Swift 6 (concurrencia estricta), SwiftUI, AppKit, AVFoundation, Core Image, Swift Testing (`import Testing`), XcodeGen para generar el proyecto de Xcode.

**Spec:** `docs/superpowers/specs/2026-12-12-catcut-design.md`

## Mapa de planes

Este es el primero de seis planes. Cada uno deja software funcionando:

1. **Fundación** (este): modelo, guardado, pantalla de inicio, importar, pista principal, reproducción.
2. Exportar MP4.
3. Texto, capas superpuestas, transformaciones en la vista previa y fondo (color o desenfoque).
4. Transiciones.
5. Subtítulos automáticos.
6. Audio, velocidad, pulido, rendimiento en la Neo y primera entrega.

Los planes 2–6 se escriben cuando termine el anterior, partiendo del código real.

## Qué se puede hacer sin Mac

Las tareas 1–7 son Swift puro y se escriben ya, desde el servidor. Se compilan y prueban en la MacBook Air M5 en cuanto esté conectada (la tarea 8 lo verifica). Desde la tarea 8 hace falta la Mac.

## Global Constraints

- macOS 26 como mínimo, solo Macs con chip Apple (`arm64`).
- Swift 6 con `SWIFT_STRICT_CONCURRENCY = complete`.
- `CatCutCore` solo importa Foundation. Sin dependencias de terceros en ningún target.
- Interfaz en español (cadenas en `Localizable.xcstrings`, idioma de desarrollo `es`).
- Nada esencial depende de internet. La app no hace peticiones de red.
- Ni la marca, ni el logo, ni los colores, ni los recursos de CapCut.
- Proyectos en `~/Movies/CatCut/`, cada uno en una carpeta `<UUID>.catcut/` con `project.json`.
- Autoguardado como mucho 2 s después de cada cambio, con escritura atómica.
- App sin sandbox (uso personal). Los medios se referencian con bookmarks de macOS, sin copiarlos.
- Formatos: 9:16 (predeterminado), 1:1, 16:9 y 4:5. Velocidad de fotogramas: 30 (predeterminada) o 60.
- Deshacer y rehacer ilimitados durante la sesión.

## Review Focus

1. **Medio movido, borrado o en un disco desconectado**: el proyecto abre igual, el clip se muestra como «Medio no encontrado», la vista previa pinta negro en ese tramo y se puede volver a localizar el archivo. Lo cubre la tarea 10 (`resolveMissingAsset`) y la 11 (`missingAssetRendersBlack`).
2. **`project.json` corrupto, a medio escribir o de una versión de esquema más nueva**: no se cuelga. Recupera desde `project.json.bak`, y nunca sobrescribe un archivo de una versión más nueva. Lo cubre la tarea 6.
3. **Video vertical del iPhone** (rotación en `preferredTransform`, fotogramas variables, HEVC): se ve derecho y encuadrado en la vista previa. Lo cubre la tarea 11 (`rotatedVideoIsUpright`).
4. **Dividir o recortar en los extremos** (en el borde exacto, a menos de un fotograma del borde, en un proyecto vacío o más allá del final): no hace nada y no se cuelga. Nunca deja clips de duración cero. Lo cubre la tarea 4.
5. **Fotos en la pista principal y clips sin pista de audio**: la composición se construye bien y la foto se ve durante toda su duración. Lo cubre la tarea 11 (`imageClipRendersImage`, `clipWithoutAudioBuilds`).

---

## Estructura de archivos

```
project.yml                                   # XcodeGen: targets CatCut y CatCutTests
Packages/CatCutCore/
  Package.swift
  Sources/CatCutCore/
    Time/MediaTime.swift                      # MediaTime, TimeRange
    Model/Project.swift                       # Project, Canvas, AspectRatio, Background, RGBA
    Model/MediaAsset.swift                    # MediaAsset, MediaKind, PixelSize
    Model/Clip.swift                          # Clip
    Editing/MainTrackEditing.swift            # insertar, mover, borrar, empaquetar con imán
    Editing/SplitTrim.swift                   # dividir, recortar, borrar a izq./der. del cabezal
    Editing/EditHistory.swift                 # deshacer/rehacer
    Persistence/ProjectStore.swift            # carpeta de proyectos, cargar/guardar, lista
    Persistence/Autosaver.swift               # autoguardado con retardo
    Timeline/TimelineGeometry.swift           # tiempo <-> píxeles, imán de ajuste (snap)
  Tests/CatCutCoreTests/…                     # una prueba por archivo de Sources
CatCut/
  App/CatCutApp.swift, App/AppState.swift
  Home/HomeView.swift, Home/HomeViewModel.swift, Home/NewProjectSheet.swift
  Editor/EditorView.swift, Editor/EditorViewModel.swift, Editor/Shortcuts.swift
  Media/MediaImporter.swift, Media/ThumbnailProvider.swift
  Playback/CompositionBuilder.swift, Playback/CanvasCompositor.swift,
  Playback/CanvasInstruction.swift, Playback/PlayerController.swift
  Timeline/TimelineView.swift, Timeline/TimelineNSView.swift
  Resources/Localizable.xcstrings, Resources/Assets.xcassets
CatCutTests/
  Fixtures/FixtureFactory.swift               # genera videos de prueba con AVAssetWriter
  CompositionBuilderTests.swift, MediaImporterTests.swift, EditorViewModelTests.swift
docs/capcut-behavior.md                       # atajos y comportamientos de CapCut a replicar
docs/setup-mac.md                             # cómo preparar la Mac para desarrollar
```

---

### Task 1: Paquete `CatCutCore` y tipos de tiempo

**Files:**
- Create: `Packages/CatCutCore/Package.swift`
- Create: `Packages/CatCutCore/Sources/CatCutCore/Time/MediaTime.swift`
- Test: `Packages/CatCutCore/Tests/CatCutCoreTests/MediaTimeTests.swift`

**Interfaces:**
- Produces:
  - `public struct MediaTime: Hashable, Comparable, Codable, Sendable { public var microseconds: Int64 }`, con `static let zero`, `init(seconds: Double)`, `var seconds: Double`, `+`, `-`, `*(MediaTime, Double)`, `/(MediaTime, Double)`, `func rounded(toFPS fps: Int) -> MediaTime` (al fotograma más cercano) y `static func frameDuration(fps: Int) -> MediaTime`.
  - `public struct TimeRange: Hashable, Codable, Sendable { public var start: MediaTime; public var duration: MediaTime }`, con `var end: MediaTime`, `func contains(_ t: MediaTime) -> Bool` (inicio incluido, fin excluido) y `func strictlyContains(_ t: MediaTime) -> Bool` (excluye ambos extremos).
  - Se codifica en JSON como un entero de microsegundos, sin un objeto envolvente.

- [ ] **Step 1: Crear `Package.swift`** con `swift-tools-version: 6.0`, plataforma `.macOS("26.0")`, producto de biblioteca `CatCutCore` y target de pruebas `CatCutCoreTests`.
- [ ] **Step 2: Escribir las pruebas que fallan**

```swift
@Test func secondsRoundTrip() { #expect(MediaTime(seconds: 1.5).microseconds == 1_500_000) }
@Test func roundsToFrame30() { #expect(MediaTime(seconds: 0.06).rounded(toFPS: 30) == MediaTime(microseconds: 66_667)) }
@Test func frameDuration60() { #expect(MediaTime.frameDuration(fps: 60) == MediaTime(microseconds: 16_667)) }
@Test func rangeContainsIsHalfOpen() {
    let r = TimeRange(start: .zero, duration: MediaTime(seconds: 2))
    #expect(r.contains(.zero)); #expect(!r.contains(MediaTime(seconds: 2)))
    #expect(!r.strictlyContains(.zero))
}
@Test func encodesAsBareInteger() throws {
    let data = try JSONEncoder().encode(MediaTime(microseconds: 42))
    #expect(String(decoding: data, as: UTF8.self) == "42")
}
```

- [ ] **Step 3: Ejecutar y comprobar que fallan.** Run: `swift test --package-path Packages/CatCutCore`. Expected: error de compilación (`cannot find 'MediaTime'`).
- [ ] **Step 4: Implementar `MediaTime` y `TimeRange`.** Para redondear al fotograma: `round(µs * fps / 1e6) * 1e6 / fps`, redondeado a entero.
- [ ] **Step 5: Ejecutar las pruebas.** Expected: PASS.
- [ ] **Step 6: Commit** `feat(core): add MediaTime and TimeRange`

### Task 2: Modelo del proyecto

**Files:**
- Create: `Sources/CatCutCore/Model/Project.swift`, `Model/MediaAsset.swift`, `Model/Clip.swift`
- Test: `Tests/CatCutCoreTests/ProjectModelTests.swift`

**Interfaces:**
- Consumes: `MediaTime`, `TimeRange` (tarea 1).
- Produces:
  - `public enum AspectRatio: String, Codable, CaseIterable, Sendable { case r9x16, r1x1, r16x9, r4x5 }` con `var renderSize: PixelSize` (para 1080p: 1080×1920, 1080×1080, 1920×1080, 1080×1350).
  - `public struct PixelSize: Hashable, Codable, Sendable { public var width: Int; public var height: Int }`
  - `public struct RGBA: Hashable, Codable, Sendable { public var r, g, b, a: Double }`
  - `public enum Background: Hashable, Codable, Sendable { case black, color(RGBA), blur }`
  - `public struct Canvas: Hashable, Codable, Sendable { public var aspect: AspectRatio = .r9x16; public var fps: Int = 30; public var background: Background = .black }`
  - `public enum MediaKind: String, Codable, Sendable { case video, image, audio }`
  - `public struct MediaAsset: Identifiable, Hashable, Codable, Sendable { public let id: UUID; public var kind: MediaKind; public var originalPath: String; public var bookmark: Data?; public var duration: MediaTime?; public var naturalSize: PixelSize?; public var hasAudio: Bool }`. `duration` es `nil` en las fotos.
  - `public struct Clip: Identifiable, Hashable, Codable, Sendable { public let id: UUID; public var assetID: UUID; public var sourceRange: TimeRange; public var timelineStart: MediaTime; public var speed: Double = 1; public var volume: Double = 1; public var isMuted = false }`, con `var timelineDuration: MediaTime { sourceRange.duration / speed }` y `var timelineRange: TimeRange`.
  - `public struct Project: Identifiable, Hashable, Codable, Sendable { public static let currentSchemaVersion = 1; public var schemaVersion: Int; public let id: UUID; public var name: String; public var createdAt: Date; public var modifiedAt: Date; public var canvas: Canvas; public var assets: [MediaAsset]; public var mainTrack: [Clip]; public var isMagnetEnabled: Bool = true }`, con `init(name: String, canvas: Canvas = Canvas(), now: Date = .now)`, `var duration: MediaTime` (fin del último clip de la pista principal) y `func asset(_ id: UUID) -> MediaAsset?`.
  - Constante: `public static let defaultImageDuration = MediaTime(seconds: 3)`, en `Clip`.

- [ ] **Step 1: Escribir las pruebas que fallan:** `newProjectDefaults` (9:16, 30 fps, fondo negro, imán activado, `schemaVersion == 1`, pista vacía, `duration == .zero`), `clipTimelineDurationAppliesSpeed` (fuente de 4 s a 2× da 2 s), `projectRoundTripsThroughJSON` (codificar y decodificar da un valor igual) y `renderSizes` (los cuatro tamaños de arriba).
- [ ] **Step 2: Ejecutarlas y comprobar que fallan.** Run: `swift test --package-path Packages/CatCutCore`.
- [ ] **Step 3: Implementar los tipos.** Para `JSONEncoder`, usar `dateEncodingStrategy = .iso8601`. Exponerlo como `Project.jsonEncoder()` y `Project.jsonDecoder()` para reutilizarlo en la tarea 6.
- [ ] **Step 4: Ejecutar las pruebas.** Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): add project model`

### Task 3: Pista principal con imán (insertar, mover, borrar)

**Files:**
- Create: `Sources/CatCutCore/Editing/MainTrackEditing.swift`
- Test: `Tests/CatCutCoreTests/MainTrackEditingTests.swift`

**Interfaces:**
- Consumes: `Project`, `Clip`, `MediaAsset` (tarea 2).
- Produces (todo como `extension Project`, `mutating`):
  - `func makeClip(for asset: MediaAsset) -> Clip`: rango de fuente completo, o `Clip.defaultImageDuration` si es una foto.
  - `mutating func insertClips(_ clips: [Clip], at index: Int)`: los inserta en ese orden y luego llama a `normalizeMainTrack()`.
  - `mutating func moveClip(_ id: UUID, toIndex: Int)`
  - `mutating func deleteClips(_ ids: Set<UUID>)`
  - `mutating func normalizeMainTrack()`: con el imán activado, empaqueta los clips desde 0 sin huecos, en orden. Con el imán desactivado, ordena por `timelineStart` y empuja hacia la derecha los clips que se solapen.
  - `mutating func setMagnet(_ enabled: Bool)`: al activarlo, empaqueta.
  - `func clipIndex(at time: MediaTime) -> Int?`
  - `mutating func touch(now: Date = .now)`: actualiza `modifiedAt`. Toda operación de edición la llama.

- [ ] **Step 1: Escribir las pruebas que fallan:**
  - `insertPacksSequentially`: tres clips de 2 s quedan en 0, 2 y 4 s, y `duration` es 6 s.
  - `deleteClosesGapWithMagnet`: borrar el del medio deja el tercero en 2 s.
  - `deleteLeavesGapWithoutMagnet`: con el imán desactivado, el tercero sigue en 4 s.
  - `moveReorders`: mover el índice 2 al 0 da el orden C, A, B y los inicios 0, 2, 4.
  - `enablingMagnetPacks`.
  - `insertImageUsesDefaultDuration`: 3 s.
  - `clipIndexAtBoundaryPicksLater`: t = 2 s devuelve 1.
  - `deleteUnknownIDIsNoop`.
- [ ] **Step 2: Ejecutarlas y comprobar que fallan.**
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Ejecutar las pruebas.** Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): magnetic main track editing`

### Task 4: Dividir y recortar

**Files:**
- Create: `Sources/CatCutCore/Editing/SplitTrim.swift`
- Test: `Tests/CatCutCoreTests/SplitTrimTests.swift`

**Interfaces:**
- Consumes: tarea 3.
- Produces (`extension Project`):
  - `public enum TrimEdge: Sendable { case leading, trailing }`
  - `@discardableResult mutating func split(at time: MediaTime) -> UUID?`: divide el clip que contiene `time` estrictamente dentro, con al menos un fotograma (`canvas.fps`) a cada lado. Devuelve el id del clip nuevo de la derecha, o `nil` si no hace nada. El clip nuevo hereda velocidad, volumen y silencio. El `sourceRange` se reparte teniendo en cuenta `speed`.
  - `mutating func trim(_ id: UUID, edge: TrimEdge, toTimelineTime t: MediaTime)`: mueve ese borde hasta `t`. Lo limita a los límites del medio (las fotos no tienen límite al alargar) y a una duración mínima de un fotograma. Con el imán activado, normaliza después.
  - `mutating func deleteLeftOfPlayhead(_ time: MediaTime)` y `mutating func deleteRightOfPlayhead(_ time: MediaTime)`: recortan el clip que está bajo el cabezal, por el lado indicado (atajos Q/W de CapCut, a verificar en la tarea 8).

- [ ] **Step 1: Escribir las pruebas que fallan:**
  - `splitMiddle`: un clip de 4 s dividido en 1.5 s da clips de 1.5 s y 2.5 s, y la fuente del derecho empieza en 1.5 s.
  - `splitRespectsSpeed`: a 2×, dividir en el segundo 1 de la línea de tiempo deja la fuente en 2 s.
  - `splitAtBoundaryIsNoop`: t = 2 s entre dos clips devuelve `nil` y la cantidad de clips no cambia.
  - `splitWithinOneFrameOfEdgeIsNoop`: t = 0.02 s a 30 fps.
  - `splitEmptyProjectIsNoop`.
  - `splitBeyondEndIsNoop`.
  - `trimTrailingClampsToSource`: alargar más allá del medio se queda en su duración.
  - `trimLeadingNeverBelowOneFrame`.
  - `trimImageCanExtend`: una foto alargada a 10 s.
  - `deleteLeftOfPlayhead`: un clip de 4 s con el cabezal en 1 s queda en 3 s, empezando en 0.
  - `noClipEverHasZeroDuration`: 200 operaciones aleatorias con semilla fija (dividir, recortar, borrar, mover), comprobando tras cada una que todo `timelineDuration` sea ≥ un fotograma.
- [ ] **Step 2: Ejecutarlas y comprobar que fallan.**
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Ejecutar las pruebas.** Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): split and trim`

### Task 5: Deshacer y rehacer

**Files:**
- Create: `Sources/CatCutCore/Editing/EditHistory.swift`
- Test: `Tests/CatCutCoreTests/EditHistoryTests.swift`

**Interfaces:**
- Consumes: `Project`.
- Produces: `public struct EditHistory: Sendable`, con:
  - `mutating func record(before: Project, label: String)`: guarda el estado anterior y vacía la pila de rehacer.
  - `mutating func undo(current: Project) -> Project?`
  - `mutating func redo(current: Project) -> Project?`
  - `var canUndo: Bool`, `var canRedo: Bool`, `var undoLabel: String?`

  Guarda instantáneas completas de `Project`, sin límite. Un gesto de arrastre se registra una sola vez, al soltar (eso lo hace quien llama, en la tarea 14).

- [ ] **Step 1: Escribir las pruebas que fallan:** `undoRestoresPrevious`, `redoReappliesChange`, `newEditClearsRedo`, `undoOnEmptyReturnsNil` y `undoLabelReflectsLastAction`.
- [ ] **Step 2: Ejecutarlas y comprobar que fallan.**
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Ejecutar las pruebas.** Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): undo/redo history`

### Task 6: Guardado de proyectos y autoguardado

**Files:**
- Create: `Sources/CatCutCore/Persistence/ProjectStore.swift`, `Persistence/Autosaver.swift`
- Test: `Tests/CatCutCoreTests/ProjectStoreTests.swift`, `AutosaverTests.swift`

**Interfaces:**
- Consumes: `Project.jsonEncoder()` y `Project.jsonDecoder()` (tarea 2).
- Produces:
  - `public struct ProjectSummary: Identifiable, Hashable, Sendable { public let id: UUID; public var name: String; public var modifiedAt: Date; public var duration: MediaTime; public var thumbnailURL: URL? }`
  - `public enum ProjectStoreError: Error, Equatable { case notFound, unreadable, newerSchema(found: Int) }`
  - `public struct ProjectStore: Sendable`, con:
    - `init(root: URL)` y `static var defaultRoot: URL` (`~/Movies/CatCut`).
    - `func folder(for id: UUID) -> URL` (`<root>/<id>.catcut`).
    - `func create(name: String, canvas: Canvas) throws -> Project`
    - `func save(_ p: Project) throws`: primero copia el `project.json` actual a `project.json.bak`, luego escribe con `.atomic`.
    - `func load(_ id: UUID) throws -> Project`: si `project.json` no se puede decodificar, intenta con `.bak`. Si `schemaVersion > currentSchemaVersion`, lanza `.newerSchema` y no toca nada.
    - `func list() -> [ProjectSummary]`: ordenada por `modifiedAt`, de la más reciente a la más antigua. Las carpetas ilegibles se saltan sin lanzar error.
    - `func rename(_ id: UUID, to name: String) throws`
    - `func duplicate(_ id: UUID) throws -> Project`: id nuevo y nombre «<nombre> (copia)».
    - `func delete(_ id: UUID) throws`: manda la carpeta a la Papelera en macOS (`FileManager.trashItem`) y la borra en otros sistemas.
    - `func saveThumbnail(_ jpeg: Data, for id: UUID) throws` (`thumbnail.jpg`).
  - `public actor Autosaver`, con:
    - `init(delay: Duration = .seconds(1), save: @escaping @Sendable (Project) async throws -> Void)`
    - `func schedule(_ p: Project)`: reinicia el retardo y se queda con el último estado.
    - `func flush() async throws`: guarda ya si hay algo pendiente.
    - `var lastError: Error?`

- [ ] **Step 1: Escribir las pruebas de `ProjectStore` que fallan** (con una carpeta temporal como `root`):
  - `createThenLoadRoundTrips`
  - `listSortedByModifiedDesc`
  - `corruptJSONFallsBackToBackup`: guardar dos veces y luego escribir basura en `project.json`; `load` devuelve el primer estado guardado.
  - `truncatedJSONFallsBackToBackup`
  - `newerSchemaThrowsAndDoesNotOverwrite`: escribir un JSON con `schemaVersion: 99`; `load` lanza `.newerSchema(found: 99)` y los bytes del archivo no cambian.
  - `listSkipsUnreadableFolders`
  - `duplicateGetsNewIDAndCopyName`
  - `renamePersists`
  - `deleteRemovesFromList`
- [ ] **Step 2: Escribir las pruebas de `Autosaver` que fallan** (`delay: .milliseconds(50)`):
  - `coalescesRapidChanges`: cinco `schedule` seguidos provocan un solo guardado, con el último estado.
  - `flushSavesImmediately`
  - `saveErrorIsKept`: un `save` que lanza error deja `lastError` puesto y el actor no se rompe.
- [ ] **Step 3: Ejecutarlas y comprobar que fallan.**
- [ ] **Step 4: Implementar.**
- [ ] **Step 5: Ejecutar las pruebas.** Expected: PASS.
- [ ] **Step 6: Commit** `feat(core): project store and autosave`

### Task 7: Geometría de la línea de tiempo e imán de ajuste

**Files:**
- Create: `Sources/CatCutCore/Timeline/TimelineGeometry.swift`
- Test: `Tests/CatCutCoreTests/TimelineGeometryTests.swift`

**Interfaces:**
- Produces:
  - `public struct TimelineGeometry: Sendable`, con:
    - `var pointsPerSecond: Double` (valores entre 10 y 2000; valor inicial 100).
    - `var leadingInset: Double = 40`
    - `func x(for t: MediaTime) -> Double` y `func time(forX x: Double) -> MediaTime` (nunca negativo).
    - `mutating func zoom(by factor: Double, anchoredAt x: Double)`: el tiempo que está bajo `x` no se mueve en pantalla.
  - `public func snap(_ t: MediaTime, to targets: [MediaTime], thresholdPoints: Double = 8, geometry: TimelineGeometry) -> MediaTime`
  - `extension Project { func snapTargets(playhead: MediaTime, excluding: Set<UUID>) -> [MediaTime] }`: cero, el cabezal y los bordes de los clips de la pista principal que no estén excluidos.

- [ ] **Step 1: Escribir las pruebas que fallan:** `xTimeRoundTrip`, `timeNeverNegative`, `zoomKeepsAnchor`, `zoomClamped`, `snapsWithinThreshold`, `doesNotSnapOutsideThreshold` y `snapTargetsExcludeDraggedClip`.
- [ ] **Step 2: Ejecutarlas y comprobar que fallan.**
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Ejecutar las pruebas.** Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): timeline geometry and snapping`

---

**Desde aquí hace falta la MacBook Air M5 conectada a la sesión.**

### Task 8: Preparar la Mac, proyecto de Xcode y comportamientos de CapCut

**Files:**
- Create: `docs/setup-mac.md`, `docs/capcut-behavior.md`, `project.yml`, `CatCut/App/CatCutApp.swift`, `CatCut/App/AppState.swift`, `CatCut/Resources/Localizable.xcstrings`, `CatCut/Resources/Assets.xcassets`, `CatCutTests/SmokeTests.swift`
- Modify: `.gitignore` (añadir `*.xcodeproj`, `DerivedData/`, `.build/`)

**Interfaces:**
- Consumes: el paquete `CatCutCore` como dependencia local.
- Produces:
  - Targets `CatCut` (app macOS 26, `arm64`, sin sandbox, bundle id `local.catcut.CatCut`) y `CatCutTests`.
  - `@Observable @MainActor final class AppState { var store: ProjectStore; var openProjectID: UUID? }`
  - Comando de compilación y pruebas usado en todas las tareas siguientes: `xcodegen generate && xcodebuild test -scheme CatCut -destination 'platform=macOS'`.

- [ ] **Step 1: Escribir `docs/setup-mac.md`**:
  - Instalar Xcode 26 desde la App Store y ejecutar `xcode-select --install`.
  - Instalar Homebrew y luego `brew install xcodegen`.
  - Clonar el repo.
  - Conectar la carpeta a la sesión: app de Claude → Ajustes → Claude Code → Remote Control.
  - Dejar unos 60 GB libres.
- [ ] **Step 2: Verificar el core en la Mac.** Run: `swift test --package-path Packages/CatCutCore`. Expected: todas las pruebas de las tareas 1–7 pasan. Si alguna falla, arreglarla aquí antes de seguir.
- [ ] **Step 3: Escribir `docs/capcut-behavior.md`.** Es una tabla con columnas acción | atajo | comportamiento | verificado (sí/no). Incluye: reproducir/pausar (espacio), dividir (Cmd+B), borrar (Supr/Retroceso), borrar a la izquierda/derecha del cabezal (Q/W), deshacer y rehacer (Cmd+Z, Cmd+Shift+Z), copiar/pegar/duplicar, zoom de la línea de tiempo (Cmd+= y Cmd+−, pellizco), avanzar o retroceder un fotograma (← →), ir al inicio o al final (Inicio/Fin), activar el imán y el ajuste (snap), importar (Cmd+I) y exportar (Cmd+E). El dueño marca cada fila como verificada en su CapCut. Las filas que no coincidan se corrigen antes de la tarea 14.
- [ ] **Step 4: Escribir `project.yml` y la app mínima.** `CatCutApp` abre una ventana con el texto «CatCut». La prueba `SmokeTests.appStateStartsWithNoOpenProject` comprueba que `AppState().openProjectID == nil`.
- [ ] **Step 5: Compilar y probar.** Run: `xcodegen generate && xcodebuild test -scheme CatCut -destination 'platform=macOS'`. Expected: `** TEST SUCCEEDED **`.
- [ ] **Step 6: Abrir la app** (`open` sobre el `.app` en DerivedData) y confirmar que aparece la ventana.
- [ ] **Step 7: Commit** `chore: Xcode project, Mac setup and CapCut behavior list`

### Task 9: Pantalla de inicio

**Files:**
- Create: `CatCut/Home/HomeView.swift`, `Home/HomeViewModel.swift`, `Home/NewProjectSheet.swift`
- Test: `CatCutTests/HomeViewModelTests.swift`

**Interfaces:**
- Consumes: `ProjectStore` (tarea 6), `AppState` (tarea 8).
- Produces: `@Observable @MainActor final class HomeViewModel`, con:
  - `init(store: ProjectStore)`
  - `var projects: [ProjectSummary]` y `func refresh()`
  - `func createProject(name: String, aspect: AspectRatio, fps: Int) throws -> UUID`
  - `func rename(_:to:)`, `func duplicate(_:)` y `func delete(_:)`, todas `throws` y todas llaman a `refresh()`.

  La vista muestra el botón «Nuevo proyecto» y una cuadrícula con miniatura, nombre, duración (`m:ss`) y fecha relativa. El menú contextual tiene Abrir, Renombrar, Duplicar y Eliminar (Eliminar pide confirmación). La hoja de nuevo proyecto tiene el nombre (por defecto «Proyecto <fecha>»), el formato (9:16 marcado) y los fps (30 marcado).

- [ ] **Step 1: Escribir las pruebas que fallan:** `createAddsToList`, `deleteRemovesFromList`, `duplicateAppearsFirst` y `defaultsAre9x16At30`.
- [ ] **Step 2: Compilar y probar.** Expected: FAIL.
- [ ] **Step 3: Implementar el modelo de vista y las vistas.** Al abrir un proyecto, se pone `AppState.openProjectID` y la ventana cambia al editor (por ahora, un marcador de posición).
- [ ] **Step 4: Compilar y probar.** Expected: PASS.
- [ ] **Step 5: Comprobación manual:** crear, renombrar, duplicar y eliminar un proyecto, luego cerrar y reabrir la app. La lista se mantiene.
- [ ] **Step 6: Commit** `feat(app): home screen`

### Task 10: Importar medios

**Files:**
- Create: `CatCut/Media/MediaImporter.swift`, `Media/ThumbnailProvider.swift`, `CatCutTests/Fixtures/FixtureFactory.swift`
- Test: `CatCutTests/MediaImporterTests.swift`

**Interfaces:**
- Consumes: `MediaAsset`, `MediaKind`, `PixelSize` (tarea 2).
- Produces:
  - `enum MediaImportError: Error { case unsupportedType, unreadable }`
  - `struct MediaImporter`, con:
    - `func importFile(at url: URL) async throws -> MediaAsset`: tipo con `UTType` (película, imagen o audio). Duración, tamaño natural ya con la rotación de `preferredTransform` aplicada, y si tiene audio, con `AVURLAsset.load(...)`. Bookmark con `url.bookmarkData()`.
    - `func resolve(_ asset: MediaAsset) -> URL?`: intenta el bookmark, luego `originalPath`, y devuelve `nil` si el archivo no existe.
    - `func relocate(_ asset: MediaAsset, to url: URL) async throws -> MediaAsset`: mismo id, con ruta y bookmark nuevos. Rechaza un archivo de otro tipo.
  - `enum FixtureFactory`, con:
    - `static func solidVideo(color: CGColor, seconds: Double, size: CGSize, fps: Int, rotated90: Bool = false, withAudio: Bool = false) async throws -> URL`, generado con `AVAssetWriter` en una carpeta temporal.
    - `static func solidPNG(color: CGColor, size: CGSize) throws -> URL`
  - `actor ThumbnailProvider { func thumbnail(for url: URL, at t: MediaTime, height: Int) async -> CGImage? }`, con caché en memoria por (url, t redondeado a 0.5 s).

- [ ] **Step 1: Escribir las pruebas que fallan:**
  - `importsVideoMetadata`: un video rojo de 2 s, 1920×1080, sin audio da `kind == .video`, `duration ≈ 2 s`, `hasAudio == false`.
  - `rotatedVideoReportsPortraitSize`: `rotated90` da `naturalSize` 1080×1920.
  - `importsImageWithoutDuration`.
  - `rejectsTextFile`: lanza `.unsupportedType`.
  - `resolveMissingAsset`: después de borrar el archivo, `resolve` devuelve `nil`.
  - `resolveFollowsMovedFile`: después de mover el archivo dentro del mismo volumen, `resolve` devuelve la ruta nueva.
  - `relocateKeepsID`.
- [ ] **Step 2: Compilar y probar.** Expected: FAIL.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Compilar y probar.** Expected: PASS.
- [ ] **Step 5: Commit** `feat(app): media import and thumbnails`

### Task 11: Composición y compositor del lienzo

**Files:**
- Create: `CatCut/Playback/CompositionBuilder.swift`, `Playback/CanvasCompositor.swift`, `Playback/CanvasInstruction.swift`
- Test: `CatCutTests/CompositionBuilderTests.swift`

**Interfaces:**
- Consumes: `Project` (tareas 2–4), `MediaImporter.resolve` (tarea 10).
- Produces:
  - `struct BuiltComposition { let composition: AVComposition; let videoComposition: AVVideoComposition; let audioMix: AVAudioMix; let missingAssetIDs: Set<UUID> }`
  - `struct CompositionBuilder { init(resolve: @escaping (MediaAsset) -> URL?); func build(_ project: Project) async throws -> BuiltComposition }`. Cómo se construye:
    - Una pista de video y una de audio de la composición por cada clip de la pista principal, con `sourceRange` escalado con `scaleTimeRange` según `speed`.
    - Fotos, medios no encontrados y huecos: `insertEmptyTimeRange`. El compositor dibuja la foto o el negro.
    - `renderSize` según `canvas.aspect`, `frameDuration` según `canvas.fps`.
    - Volumen y silencio con `AVMutableAudioMixInputParameters`.
  - `final class CanvasInstruction: NSObject, AVVideoCompositionInstructionProtocol, @unchecked Sendable`: lleva por cada tramo el `trackID` del clip activo, su `preferredTransform`, su tamaño natural, la `CGImage` si es una foto y el fondo.
  - `final class CanvasCompositor: NSObject, AVVideoCompositing, @unchecked Sendable`: con Core Image (`CIContext` con Metal) aplica la rotación, encaja el clip en el lienzo (modo «fit», centrado) y rellena con el fondo (`.black` o `.color`; `.blur` se pinta negro hasta el Plan 3). Formato de píxel `kCVPixelFormatType_32BGRA`.

- [ ] **Step 1: Escribir las pruebas que fallan.** Leer fotogramas con `AVAssetImageGenerator` usando `videoComposition` y muestrear el píxel central:
  - `twoClipsInOrder`: rojo de 2 s y azul de 2 s. En t = 1 s el centro es rojo, en t = 3 s es azul, y la duración es 4 s.
  - `renderSizeFollowsAspect`: 9:16 da 1080×1920.
  - `landscapeClipIsLetterboxed`: un clip de 16:9 en un lienzo de 9:16 tiene negro en el píxel (540, 50) y rojo en el centro.
  - `rotatedVideoIsUpright`: un video con `rotated90` y la mitad superior verde llena el lienzo vertical, verde arriba.
  - `imageClipRendersImage`: un PNG amarillo de 3 s da amarillo en t = 1.5 s.
  - `missingAssetRendersBlack`: un clip cuyo `resolve` devuelve `nil` da negro, y su id está en `missingAssetIDs`.
  - `clipWithoutAudioBuilds`: un clip sin audio junto a uno con audio se construye sin error.
  - `speedHalvesDuration`: un clip de 4 s a 2× da una composición de 2 s.
  - `backgroundColorFillsBars`: con fondo `.color` verde, las bandas son verdes.

  Tolerancia de color: ±8 por canal.
- [ ] **Step 2: Compilar y probar.** Expected: FAIL.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Compilar y probar.** Expected: PASS.
- [ ] **Step 5: Commit** `feat(app): composition builder and canvas compositor`

### Task 12: Ventana del editor y vista previa

**Files:**
- Create: `CatCut/Editor/EditorView.swift`, `Editor/EditorViewModel.swift`, `Playback/PlayerController.swift`
- Test: `CatCutTests/EditorViewModelTests.swift`

**Interfaces:**
- Consumes: `ProjectStore`, `Autosaver`, `EditHistory` (tareas 5–6), `CompositionBuilder` (tarea 11), `MediaImporter` (tarea 10).
- Produces:
  - `@Observable @MainActor final class EditorViewModel`, con:
    - `init(project: Project, store: ProjectStore, importer: MediaImporter)`
    - `private(set) var project: Project`, `var playhead: MediaTime`, `var selection: Set<UUID>`, `var missingAssetIDs: Set<UUID>`
    - `func apply(_ label: String, _ edit: (inout Project) -> Void)`: registra en `EditHistory`, aplica el cambio, programa el autoguardado y pide reconstruir la composición. **Todo cambio del proyecto pasa por aquí.**
    - `func undo()`, `func redo()`
    - `func importFiles(_ urls: [URL]) async`: los añade a `assets` e inserta clips al final de la pista principal. Los archivos que no se pueden importar se informan en `var importErrors: [String]`.
    - `func close() async`: hace `flush` del autoguardado.
  - `@MainActor final class PlayerController`, con:
    - `let player: AVPlayer`
    - `func load(_ built: BuiltComposition, keepTime: MediaTime)`
    - `func togglePlay()`, `func seek(_ t: MediaTime)`, `func step(frames: Int, fps: Int)`
    - `var onTime: (MediaTime) -> Void`: observador periódico a 1/fps.
  - `EditorView`: la disposición de la sección 8.2 del diseño:
    - Pestañas arriba. En este plan solo funciona «Medios»: lista de medios del proyecto, botón «Importar» y zona para soltar archivos desde Finder. Las demás pestañas muestran «Próximamente».
    - Vista previa centrada con la proporción del lienzo, con `AVPlayerView` sin controles propios.
    - Barra de transporte con ▶/❚❚ y `mm:ss.cc / mm:ss.cc`.
    - Inspector a la derecha, vacío por ahora. Botón «Exportar» desactivado hasta el Plan 2.
    - Zona de la línea de tiempo (tarea 13).
    - Si `missingAssetIDs` no está vacío, un aviso «Faltan N medios» con el botón «Localizar…». Abre un selector de archivo y llama a `MediaImporter.relocate`, mediante `apply("Localizar medio")`.

- [ ] **Step 1: Escribir las pruebas que fallan:**
  - `applyRecordsUndo`: tras `apply` + `undo`, el proyecto vuelve a ser igual.
  - `applySchedulesAutosave`: con el `store` en una carpeta temporal y `flush`, el proyecto cargado del disco es igual.
  - `importAppendsClips`: dos fixtures dan dos clips seguidos.
  - `importBadFileReportsError`.
  - `closeFlushesPendingSave`.
  - `relocateClearsMissing`: un proyecto con un medio borrado, después de `relocate` a otro fixture, deja `missingAssetIDs` vacío.
- [ ] **Step 2: Compilar y probar.** Expected: FAIL.
- [ ] **Step 3: Implementar.** La reconstrucción de la composición se agrupa: como mucho una a la vez, y si llega un cambio mientras se construye, al terminar se reconstruye con el último estado.
- [ ] **Step 4: Compilar y probar.** Expected: PASS.
- [ ] **Step 5: Comprobación manual:** importar dos videos del iPhone y reproducir. Se ven derechos, encuadrados y fluidos. Espacio reproduce y pausa.
- [ ] **Step 6: Commit** `feat(app): editor window and preview`

### Task 13: Línea de tiempo — dibujo, cabezal y zoom

**Files:**
- Create: `CatCut/Timeline/TimelineView.swift` (`NSViewRepresentable`), `Timeline/TimelineNSView.swift`
- Test: `CatCutTests/TimelineHitTestTests.swift`

**Interfaces:**
- Consumes: `TimelineGeometry` (tarea 7), `ThumbnailProvider` (tarea 10), `EditorViewModel` (tarea 12).
- Produces:
  - `TimelineNSView` (NSView con capas). Dibuja:
    - una regla de tiempo con marcas que se adaptan al zoom;
    - la pista principal con una tira de miniaturas por clip;
    - el clip seleccionado con borde blanco y asas en los bordes;
    - los clips con medio no encontrado en rojo con el texto «Medio no encontrado»;
    - el cabezal.
  - `enum TimelineHit: Equatable { case none, ruler, clip(UUID), leadingHandle(UUID), trailingHandle(UUID) }` y `func hitTest(at point: CGPoint) -> TimelineHit`. Las asas miden 8 pt de ancho.
  - Clic o arrastre en la regla mueve el cabezal. Pellizco del trackpad y Cmd+=/Cmd+− hacen zoom anclado en el puntero o en el cabezal. Desplazamiento horizontal con dos dedos. El cabezal se queda a la vista mientras se reproduce.

- [ ] **Step 1: Escribir las pruebas que fallan:** `hitClipBody`, `hitLeadingHandle`, `hitTrailingHandle`, `hitRuler` y `hitEmptySpace`, con dos clips de 2 s a 100 pt/s.
- [ ] **Step 2: Compilar y probar.** Expected: FAIL.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Compilar y probar.** Expected: PASS.
- [ ] **Step 5: Comprobación manual:** zoom con pellizco y desplazamiento suaves en un proyecto de 30 clips, y el cabezal sigue la reproducción.
- [ ] **Step 6: Commit** `feat(app): timeline rendering, playhead and zoom`

### Task 14: Línea de tiempo — edición y atajos

**Files:**
- Create: `CatCut/Editor/Shortcuts.swift`
- Modify: `CatCut/Timeline/TimelineNSView.swift`, `CatCut/Editor/EditorViewModel.swift`, `CatCut/App/CatCutApp.swift`
- Test: `CatCutTests/EditorCommandsTests.swift`

**Interfaces:**
- Consumes: las operaciones de las tareas 3–4, `snap` (tarea 7), `apply` (tarea 12) y `docs/capcut-behavior.md` ya verificado (tarea 8).
- Produces (en `EditorViewModel`):
  - `func splitAtPlayhead()`, `func deleteSelection()`, `func deleteLeftOfPlayhead()`, `func deleteRightOfPlayhead()`
  - `func copySelection()`, `func paste()` (inserta después del clip bajo el cabezal), `func duplicateSelection()`
  - `func toggleMagnet()`, `var isSnappingEnabled: Bool = true`
  - `func commitTrim(_ id: UUID, edge: TrimEdge, to t: MediaTime)` y `func commitMove(_ id: UUID, toIndex: Int)`: se llaman una sola vez al soltar.

  Durante el arrastre, `TimelineNSView` muestra el resultado en vivo sobre una copia del proyecto y no toca el historial. Si `isSnappingEnabled`, ajusta a los objetivos de `snapTargets`. `Shortcuts.swift` declara los atajos de `docs/capcut-behavior.md` como `Commands` de SwiftUI, con la tecla y la acción exactas de la tabla verificada. El menú Editar muestra «Deshacer <acción>».

- [ ] **Step 1: Escribir las pruebas que fallan:**
  - `splitAtPlayheadThenUndo`
  - `deleteSelectionClosesGap`
  - `copyPasteInsertsAfterPlayheadClip`: el clip nuevo tiene un id distinto.
  - `dragMoveIsSingleUndoStep`: `commitMove` seguido de un `undo` restaura el orden.
  - `trimCommitIsSingleUndoStep`
  - `toggleMagnetOffKeepsPositions`
  - `editsWhilePlayingKeepPlayhead`: el cabezal sigue en el mismo tiempo después de reconstruir la composición.
- [ ] **Step 2: Compilar y probar.** Expected: FAIL.
- [ ] **Step 3: Implementar.** Al cerrar la ventana o salir de la app, llamar a `EditorViewModel.close()` (con `NSApplicationDelegate.applicationShouldTerminate` devolviendo `.terminateLater` hasta que termine el `flush`).
- [ ] **Step 4: Compilar y probar.** Expected: PASS.
- [ ] **Step 5: Comprobación manual,** con todos los atajos de `docs/capcut-behavior.md`: dividir, recortar arrastrando, reordenar arrastrando, borrar, Q/W, deshacer y rehacer varias veces, imán activado y desactivado. Después, forzar el cierre (Cmd+Opción+Esc) justo tras editar y reabrir: el cambio está guardado.
- [ ] **Step 6: Commit** `feat(app): timeline editing and CapCut shortcuts`

### Task 15: Rendimiento y aceptación del Plan 1

**Files:**
- Create: `CatCutTests/PerformanceTests.swift`, `docs/acceptance/plan-1.md`

**Interfaces:**
- Consumes: todo lo anterior.

- [ ] **Step 1: Escribir las pruebas de rendimiento:**
  - `openLargeProjectUnder2s`: un proyecto con 30 clips de fixtures, entre `load` y `build` en menos de 2 s.
  - `buildCompositionUnder300ms` para ese mismo proyecto.
- [ ] **Step 2: Compilar y probar.** Expected: PASS en la M5. Si falla, perfilar con Instruments (Time Profiler) y corregir antes de seguir.
- [ ] **Step 3: Prueba manual en la M5** con material real del iPhone (HEVC, 1080p y 4K, vertical): proyecto de 3 minutos y 30 clips. Reproducir de principio a fin y anotar en `docs/acceptance/plan-1.md` si hubo saltos visibles, el uso de memoria (Monitor de Actividad) y cualquier fallo.
- [ ] **Step 4: Commit** `test: plan 1 performance and acceptance notes`

La prueba en la Neo de la pareja (8 GB) se hace en el Plan 6, cuando la app ya tenga todas las funciones de la v1.
