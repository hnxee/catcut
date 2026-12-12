# CatCut — Documento de diseño

Fecha: 2026-12-12 · Estado: listo para aprobación

## 1. Qué es y por qué existe

CatCut es un editor de video para Mac, de uso personal, pensado para dos
creadores de contenido (el dueño del repo y su pareja) que hoy editan en
CapCut. Lo usan mucho pero de forma irregular: hay meses en que casi no
editan y aun así tienen que pagar la suscripción, porque siempre hay algo que
sacar y conocen CapCut tan bien que cambiar a otro editor les cuesta.

CatCut debe **trabajarse igual que CapCut**: mismo flujo, misma lógica de
línea de tiempo, mismos gestos y atajos, para que no haya que reaprender nada.
**No** copia la marca, el logo, los colores ni los recursos de CapCut. El
diseño visual es propio.

El éxito se mide así: pueden sacar sus videos de redes de principio a fin en
CatCut, con la misma rapidez que en CapCut, y dejar de pagar la suscripción.

## 2. Usuarios y equipos

- Dos personas, creadores de contenido para redes (TikTok, Reels, Shorts).
- Equipos de destino:
  - MacBook Air M5 (dueño; llega en unas 2 semanas, aproximadamente el
    2026-12-26). Es también la máquina de desarrollo y pruebas.
  - MacBook Neo de la pareja (chip A18 Pro, 8 GB de RAM). Usuaria final;
    no se usa para desarrollar ni para pruebas durante la construcción.
- Todo funciona en local: los archivos viven en el disco de cada Mac.
- Interfaz en español. Ambos hablan solo español en sus videos.
- Cada uno edita y publica sus propios videos; no se pasan proyectos entre
  Macs.

## 3. Metas

1. Editar videos cortos para redes con el flujo de trabajo de CapCut.
2. Cortes, subtítulos automáticos y transiciones de calidad. Son las tres
   funciones que más usan.
3. Fiabilidad: no perder trabajo nunca (autoguardado, recuperación tras
   cierre inesperado) y exportes que salgan bien a la primera.
4. Vista previa fluida en una MacBook Neo con 8 GB, con video del celular
   (HEVC, 1080p/4K, 30/60 fps).
5. Gratis y sin conexión: sin cuentas, sin nube, sin suscripción.

## 4. No metas (por ahora)

- Windows, iPhone/iPad o web.
- Plantillas descargables, biblioteca de música o stickers en línea, nube,
  colaboración en tiempo real.
- Efectos con IA más allá de los subtítulos (quitar fondo, mejorar voz,
  avatares). Pueden llegar en fases posteriores.
- Publicar directamente en las redes desde la app.
- Pasar proyectos de una Mac a otra (empaquetar el proyecto con sus medios).
- Subtítulos en otros idiomas que no sean español.

## 5. Anti-metas (sería un fracaso aunque funcione)

- Que se sienta como Final Cut, Premiere, iMovie o Shotcut en vez de CapCut:
  paneles complejos, terminología profesional, demasiados pasos.
- Que pierda trabajo o corrompa un proyecto.
- Que la vista previa vaya a saltos en la Neo con un proyecto típico de
  redes (1 pista principal, 2–3 capas de texto o subtítulos, 1–2 de audio).
- Que dependa de internet para algo esencial.
- Que use la marca o los recursos de CapCut, o que provenga de descompilar
  CapCut.

## 6. Restricciones

- Solo macOS, en Macs con chip Apple. Versión mínima: macOS 26 (la que traen
  la M5 y la Neo). Esto da acceso a las APIs más recientes de video, voz e
  interfaz.
- Hay que respetar el límite de 8 GB de RAM de la Neo, incluido el modelo de
  transcripción.
- El desarrollo y las pruebas se hacen en la MacBook Air M5 conectada a la
  sesión (Remote Control) o con Claude Code ejecutándose en ella. Desde el
  servidor Linux no se puede compilar ni probar.
- Distribución personal, sin cuenta de pago de Apple Developer, salvo que el
  dueño decida lo contrario (ver 10.4).

## 7. Enfoques considerados

| Enfoque | Ventajas | Desventajas |
|---|---|---|
| **A. App nativa en Swift para Mac (elegido)** | Motor de video de Apple (AVFoundation) con decodificación y exportación por hardware. Vista previa fluida. Bajo consumo de memoria y batería. Se siente de Mac. | Solo Mac. Solo se compila en una Mac con Xcode. |
| B. Electron + web + FFmpeg | Un solo código para Mac y Windows. Interfaz rápida de construir. | Más memoria y batería. La vista previa con varias capas es más difícil de hacer fluida. |
| C. Qt + MLT (base de Shotcut/Kdenlive) | Motor de edición maduro. Multiplataforma. | Cuesta mucho que se sienta como CapCut. Desarrollo lento en C++. |

**Elegido: A.** El dueño priorizó lo más pulido posible y decidió que fuera
solo para Mac, ya que la pareja también usa Mac. La PC con Windows queda
fuera del alcance.

## 8. Experiencia de uso (flujo CapCut)

### 8.1 Pantalla de inicio
- Botón grande «Nuevo proyecto» y cuadrícula de proyectos recientes, con
  miniatura, nombre, duración y fecha de modificación.
- Acciones sobre un proyecto: abrir, renombrar, duplicar, eliminar.

### 8.2 Ventana del editor

```
┌──────────────────────────────────────────────────────────────────┐
│ [Medios][Audio][Texto][Subtítulos][Transiciones][Efectos]   Exportar│
├───────────────┬──────────────────────────────┬───────────────────┤
│ Panel de      │                              │ Inspector del     │
│ recursos      │     Vista previa (9:16)      │ elemento elegido  │
│ (según pes-   │                              │ (básico, velocid.,│
│ taña elegida) │   ▶  00:03.12 / 00:27.00     │ animación, audio) │
├───────────────┴──────────────────────────────┴───────────────────┤
│ Barra: deshacer rehacer | dividir eliminar | imán | zoom línea t. │
│ T  [texto]      [sub][sub][sub][sub]                              │
│ ▓▓ [clip 1      ][⧓][clip 2        ][⧓][clip 3   ]   ← pista ppal │
│ ♪  [música ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~]              │
│            ▲ cabezal                                              │
└──────────────────────────────────────────────────────────────────┘
```

- Pestañas superiores: abren el panel de recursos de la izquierda, como en
  CapCut.
- Vista previa en el centro, con el formato del proyecto. Los elementos se
  pueden seleccionar, mover, escalar y rotar directamente sobre la vista
  previa.
- Inspector a la derecha: muestra las propiedades del elemento seleccionado.

### 8.3 Comportamiento de la línea de tiempo (lo más importante)
- **Pista principal con imán**: los clips quedan pegados unos a otros. Al
  borrar uno, los demás se juntan. El imán se puede desactivar.
- **Capas encima** (texto, subtítulos, superposiciones de video o imagen) y
  **pistas de audio debajo**. Se crean solas al soltar un elemento donde no
  cabe.
- Dividir en el cabezal (botón y atajo), recortar arrastrando los bordes,
  arrastrar para reordenar, ajuste (snap) al cabezal y a los bordes de otros
  clips.
- Zoom de la línea de tiempo con pellizco del trackpad y con atajos.
  Desplazamiento con dos dedos.
- Miniaturas en los clips de video y forma de onda en los de audio.
- Selección múltiple. Copiar, pegar y duplicar.
- Deshacer y rehacer ilimitados durante la sesión.
- Atajos de teclado: los mismos que CapCut para escritorio en Mac (espacio
  para reproducir, Cmd+B para dividir, etc.). La lista exacta se arma en la
  fase 1, comprobándola en CapCut.

### 8.4 Funciones de la primera versión (v1)
1. **Proyecto**: formatos 9:16 (predeterminado), 1:1, 16:9 y 4:5. 30 o 60 fps.
   Fondo: negro, color o desenfoque del propio clip (el relleno típico de
   CapCut).
2. **Medios**: importar video, foto y audio desde Finder (botón y arrastrar).
   Panel de medios del proyecto.
3. **Edición de clips**: dividir, recortar, eliminar, reordenar, volumen,
   silenciar, velocidad constante (0.1×–10×, con o sin conservar el tono),
   posición, escala, rotación, encuadre y opacidad.
4. **Transiciones** entre clips de la pista principal: un conjunto inicial de
   aproximadamente 12 (fundido, fundido a negro, deslizar, empujar, zoom,
   desenfoque, barrido, etc.), con duración ajustable y opción de aplicar a
   todos.
5. **Texto**: crear texto con fuente, tamaño, color, contorno, sombra y
   fondo. Estilos predefinidos para redes y animaciones de entrada, salida y
   bucle (unas 10 de cada tipo).
6. **Subtítulos automáticos**:
   - Se generan sin conexión a partir del audio del proyecto o de un clip,
     en español.
   - Aparecen como bloques en su propia pista, uno por frase, con tiempos por
     palabra.
   - Edición: corregir texto, unir y dividir bloques, ajustar tiempos, y un
     editor de lista para corregir todo el texto de una vez.
   - Estilo aplicado a todos los subtítulos a la vez: fuente, colores,
     contorno, posición y resaltado de la palabra que se está diciendo
     (estilo karaoke).
7. **Audio**: importar música o voz, volumen, aparición y desvanecido,
   separar el audio de un clip de video, forma de onda.
8. **Exportar**: MP4, H.264 o HEVC, 720p/1080p/2K/4K, 30/60 fps, calidad
   recomendada predeterminada. Barra de progreso con opción de cancelar. Al
   terminar, «Mostrar en Finder».
9. **Guardado**: autoguardado continuo y recuperación tras un cierre
   inesperado.

### 8.5 Fases posteriores (orden propuesto, a confirmar)
- v1.1: fotogramas clave (posición, escala, opacidad, volumen), curvas de
  velocidad, filtros y ajustes de color, recorte de silencios automático.
- v1.2: stickers y biblioteca local de recursos, efectos de video
  (temblor, brillo, zoom de impacto), plantillas de texto propias.
- v2: IA local (quitar fondo, reducir ruido, mejorar voz), plantillas de
  proyecto.

## 9. Arquitectura (decidido)

- **Lenguaje e interfaz**: Swift 6 y SwiftUI para la estructura general.
  AppKit (NSView) para la línea de tiempo, si hace falta para el rendimiento
  y la precisión de los gestos.
- **Motor de reproducción y exportación**: AVFoundation. El proyecto se
  traduce a una composición (`AVMutableComposition` + `AVVideoComposition`)
  con un compositor propio en Metal o Core Image. Ese compositor dibuja las
  transiciones, el texto, los subtítulos y las capas. Se usa **el mismo
  compositor para la vista previa y para exportar**, para que lo exportado
  sea igual a lo que se ve.
- **Modelo de datos**: el proyecto es un modelo propio (pistas, clips,
  tiempos, propiedades), independiente de AVFoundation. La composición se
  regenera a partir del modelo cuando cambia. Deshacer y rehacer se basan en
  ese modelo.
- **Formato de proyecto**: cada proyecto es una carpeta en
  `~/Movies/CatCut/` con un archivo JSON versionado, miniaturas y caché. Los
  medios se referencian desde su ubicación original (con marcadores de
  seguridad de macOS). Si un medio se mueve o se borra, la app lo indica y
  permite volver a localizarlo.
- **Subtítulos**: motor de transcripción local con tiempos por palabra.

## 10. Lo que queda en manos del constructor

1. **Motor de transcripción**: comparar el `SpeechAnalyzer`/`SpeechTranscriber`
   de Apple (incluido en macOS 26, sin descargar modelos) con whisper.cpp
   (aceleración Metal, modelo de 1–2 GB como máximo por los 8 GB de la Neo).
   Elegir según la precisión en español con audio real de los usuarios y la
   velocidad. Solo se necesita español, así que un modelo afinado o más
   pequeño centrado en español es válido. Se puede ofrecer el otro como
   alternativa.
2. **Texto en el video**: renderizarlo con Core Text sobre Metal o
   Core Image, o con capas de Core Animation (`AVVideoCompositionCoreAnimationTool`).
   Elegir lo que garantice que la vista previa y el exporte sean idénticos.
3. **Estructura del código**: módulos o paquetes Swift, pruebas y nombres.
4. **Distribución**: por defecto, compilar desde el repo con Xcode en cada
   Mac, o generar un `.app` firmado localmente y compartido por GitHub
   Releases. Abrirlo requiere aprobarlo en Ajustes de seguridad la primera
   vez. Si se quiere evitar ese paso, hace falta la cuenta de pago de Apple
   (99 USD/año) para notarizar. Lo decide el dueño cuando llegue el momento.
5. **Inventario de efectos**: qué transiciones y animaciones exactas entran
   en v1, dentro de las cantidades aproximadas de 8.4.

## 11. Fiabilidad y rendimiento (criterios de aceptación)

- **Autoguardado**: como mucho 2 s después de cada cambio, con escritura
  atómica. Nunca se deja un JSON a medio escribir.
- Un proyecto de 3 minutos con 30 clips, subtítulos y música:
  - se abre en menos de 2 s;
  - se reproduce sin saltos a 30 fps en la Neo, con material HEVC 1080p del
    iPhone;
  - se exporta a 1080p más rápido que en tiempo real en la M5.
- **Subtítulos**: 1 minuto de audio se transcribe en menos de 1 minuto en la
  Neo.
- **Pruebas automáticas**: del modelo y de deshacer/rehacer, del
  guardado/carga del proyecto y de la composición (comparación de
  fotogramas de vista previa y exporte con imágenes de referencia).

## 12. Plan por fases (resumen; el detalle va en el plan de implementación)

0. **Ahora, sin Mac**: este diseño, el plan, la lista de atajos y
   comportamientos de CapCut a replicar, y el esqueleto del proyecto Xcode
   escrito (sin compilar).
1. **Con la M5**: preparar el entorno (Xcode, conexión a la sesión), compilar
   el esqueleto, ver la pantalla de inicio y abrir un proyecto vacío.
2. Línea de tiempo y reproducción: importar, pista principal con imán,
   dividir, recortar, reproducir.
3. Exportar MP4.
4. Texto y capas.
5. Transiciones.
6. Subtítulos automáticos.
7. Audio, velocidad, pulido, rendimiento en la Neo y primera entrega a la
   pareja.
