# Design System --- App Bancaria

## 1. Propósito

Este Design System define las reglas visuales base para una aplicación
bancaria móvil orientada a transmitir **confianza, seguridad,
estabilidad y sofisticación**, utilizando una identidad visual basada en
verde, crema y dorado.

El sistema debe mantenerse consistente entre pantallas, componentes y
microservicios que tengan una interfaz propia.

------------------------------------------------------------------------

## 2. Principios de diseño

-   **Confianza:** la interfaz debe sentirse estable, clara y
    profesional.
-   **Simplicidad:** reducir elementos innecesarios y evitar sobrecargar
    al usuario.
-   **Legibilidad:** priorizar textos claros y fáciles de leer en
    pantallas pequeñas.
-   **Jerarquía:** destacar primero la información financiera más
    importante.
-   **Consistencia:** los mismos componentes deben comportarse y verse
    igual en toda la aplicación.
-   **Accesibilidad:** mantener suficiente contraste, tamaños legibles y
    áreas táctiles adecuadas.
-   **Seguridad visual:** las acciones sensibles deben ser claras y
    evitar ambigüedades.

------------------------------------------------------------------------

# 3. Tipografía

## Fuente principal

**Inter**

Inter será la tipografía principal de toda la aplicación.

Razones:

-   Excelente legibilidad en dispositivos móviles.
-   Diseñada para interfaces digitales.
-   Amplia variedad de pesos.
-   Apariencia moderna y profesional.
-   Adecuada tanto para Android como para iOS.

### Pesos permitidos

-   `400` --- Regular
-   `500` --- Medium
-   `600` --- Semi Bold
-   `700` --- Bold

Evitar utilizar demasiados pesos dentro de una misma pantalla.

## Escala tipográfica

  Elemento                 Tamaño       Peso
  ------------------- ----------- ----------
  Título principal      24--28 px   600--700
  Título de sección     20--22 px        600
  Saldo principal       28--36 px   600--700
  Texto normal              16 px        400
  Texto secundario          14 px        400
  Labels                    14 px        500
  Botones                   16 px        600
  Inputs                    16 px   400--500
  Texto auxiliar        12--13 px        400

### Reglas

-   El texto normal debe utilizar preferentemente **16 px**.
-   Evitar utilizar tamaños inferiores a **12 px**.
-   Los saldos y cantidades monetarias importantes pueden utilizar
    **28--36 px**.
-   Los títulos deben diferenciarse principalmente mediante tamaño y
    peso, no mediante colores excesivos.
-   No utilizar mayúsculas completas para grandes bloques de texto.

------------------------------------------------------------------------

# 4. Paleta de colores

## Identidad visual

La identidad utiliza:

-   **Verde pino:** confianza, estabilidad y seguridad.
-   **Crema:** calidez y reducción del contraste agresivo del blanco.
-   **Dorado:** valor, sofisticación y elementos destacados.

------------------------------------------------------------------------

## 4.1 Light Mode

> **Nota:** el valor `#FAFSF5` proporcionado originalmente no es un
> color hexadecimal válido porque contiene la letra `S`. Para este
> Design System se utiliza `#FAF9F5` como sustituto recomendado.

  -----------------------------------------------------------------------
  Token                   Color                   Uso
  ----------------------- ----------------------- -----------------------
  `background`            `#FAF9F5`               Fondo general

  `surface`               `#FFFFFF`               Tarjetas, modales y
                                                  contenedores

  `primary`               `#1A4D3A`               Botones principales,
                                                  navegación y elementos
                                                  de marca

  `accent`                `#D4AF37`               Saldos destacados,
                                                  badges y acciones
                                                  secundarias

  `text-primary`          `#333333`               Texto principal

  `text-secondary`        `#707571`               Subtítulos, fechas y
                                                  texto secundario
  -----------------------------------------------------------------------

### Uso recomendado

**Primary `#1A4D3A`**

Utilizar para:

-   Botones principales.
-   Barra de navegación.
-   Cabeceras.
-   Iconos principales.
-   Elementos seleccionados.

**Accent `#D4AF37`**

Utilizar con moderación para:

-   Saldos importantes.
-   Indicadores premium.
-   Badges.
-   Elementos destacados.
-   Acciones secundarias.

No utilizar el dorado como color principal de grandes superficies.

------------------------------------------------------------------------

## 4.2 Dark Mode

  Token              Color       Uso
  ------------------ ----------- ---------------------------------
  `background`       `#121A15`   Fondo general
  `surface`          `#1E382B`   Tarjetas y contenedores
  `primary`          `#D4AF37`   Acciones y elementos destacados
  `accent`           `#D4AF37`   Elementos de énfasis
  `text-primary`     `#FAF9F5`   Texto principal
  `text-secondary`   `#A3B1A8`   Texto secundario

### Nota sobre superficies

`#1A4D3A` puede utilizarse como superficie secundaria o componente
destacado, mientras que `#1E382B` debe ser la superficie predeterminada
para tarjetas y contenedores.

------------------------------------------------------------------------

# 5. Colores semánticos

Además de la paleta de marca, la aplicación debe tener colores
específicos para estados del sistema.

  Estado    Uso recomendado
  --------- ------------------------------------------------
  Success   Operaciones completadas correctamente
  Error     Operaciones fallidas o errores críticos
  Warning   Advertencias o acciones que requieren atención
  Info      Información contextual

Estos colores deben mantenerse suficientemente diferenciados de los
colores de marca y siempre acompañarse, cuando sea necesario, de un
icono o texto para no depender únicamente del color.

Ejemplo:

-   `✓ Transferencia realizada`
-   `! Verifica los datos`
-   `× Transferencia rechazada`

------------------------------------------------------------------------

# 6. Espaciado

Utilizar una escala basada en múltiplos de **4 px**.

  Token          Valor
  ------------ -------
  `space-1`       4 px
  `space-2`       8 px
  `space-3`      12 px
  `space-4`      16 px
  `space-5`      20 px
  `space-6`      24 px
  `space-8`      32 px
  `space-10`     40 px
  `space-12`     48 px

### Reglas

-   Padding interno habitual: **16 px**.
-   Separación entre secciones: **24--32 px**.
-   Separación entre elementos relacionados: **8--16 px**.
-   Evitar colocar elementos importantes demasiado juntos.

------------------------------------------------------------------------

# 7. Bordes y radios

La interfaz debe utilizar bordes suaves para mantener una apariencia
moderna sin perder seriedad.

  Elemento                        Border radius
  ----------------------------- ---------------
  Inputs                               8--12 px
  Botones                             10--12 px
  Cards                               12--16 px
  Modales                             16--20 px
  Elementos pequeños / badges              8 px
  Elementos circulares                      50%

Evitar utilizar radios excesivamente grandes que hagan que la aplicación
parezca una interfaz infantil o poco profesional.

------------------------------------------------------------------------

# 8. Botones

## Primary Button

-   Fondo: `primary`
-   Texto: `surface` o color de alto contraste
-   Tamaño de texto: **16 px**
-   Peso: **600**
-   Altura recomendada: **48--52 px**
-   Border radius: **10--12 px**

Ejemplo:

`Transferir dinero`

## Secondary Button

Debe utilizarse para acciones de menor prioridad.

Puede utilizar:

-   Fondo transparente.
-   Borde `primary`.
-   Texto `primary`.

## Destructive Button

Para acciones como:

-   Cancelar una operación.
-   Eliminar un beneficiario.
-   Bloquear una tarjeta.

Debe utilizar un color semántico de error y no el rojo como elemento
decorativo.

------------------------------------------------------------------------

# 9. Inputs y formularios

Los formularios bancarios deben ser especialmente claros porque pueden
contener información sensible.

### Reglas

-   Altura mínima recomendada: **48 px**.
-   Texto: **16 px**.
-   Label: **14 px / 500**.
-   Border radius: **8--12 px**.
-   Mostrar claramente el estado `default`, `focus`, `error`, `disabled`
    y `success`.
-   No depender únicamente del color para indicar errores.
-   Los campos relacionados deben agruparse visualmente.

Ejemplo:

**Número de cuenta**

`[ 0000 0000 0000 0000 ]`

`Introduce los 16 dígitos de tu cuenta`

------------------------------------------------------------------------

# 10. Cards

Las tarjetas serán utilizadas para agrupar información financiera.

Ejemplos:

-   Cuenta bancaria.
-   Tarjeta de crédito.
-   Tarjeta de débito.
-   Últimos movimientos.
-   Beneficiarios.
-   Resumen financiero.

### Reglas

-   Fondo: `surface`.
-   Border radius: **12--16 px**.
-   Padding: **16--20 px**.
-   Utilizar sombras muy sutiles en Light Mode.
-   En Dark Mode, priorizar diferencias de superficie antes que sombras
    fuertes.

------------------------------------------------------------------------

# 11. Iconografía

Utilizar iconos simples, consistentes y fácilmente reconocibles.

Recomendaciones:

-   Estilo principalmente **outlined** para navegación.
-   Tamaño estándar: **24 px**.
-   Iconos pequeños: **20 px**.
-   Iconos destacados: **28--32 px**.
-   Mantener el mismo estilo de iconografía en toda la aplicación.

Ejemplos:

-   Inicio → Home
-   Transferencias → Arrow / Transfer
-   Tarjetas → Credit Card
-   Movimientos → List
-   Perfil → User
-   Seguridad → Shield

------------------------------------------------------------------------

# 12. Navegación móvil

Para la navegación principal se recomienda una **Bottom Navigation Bar**
con aproximadamente 4--5 destinos principales.

Ejemplo:

`Inicio | Transferir | Tarjetas | Movimientos | Perfil`

### Reglas

-   Icono: aproximadamente **24 px**.
-   Label: **12--13 px**.
-   El elemento activo debe diferenciarse claramente.
-   No colocar demasiadas opciones en la navegación principal.
-   Las acciones críticas deben requerir confirmación cuando
    corresponda.

------------------------------------------------------------------------

# 13. Jerarquía para información financiera

La información monetaria es uno de los elementos más importantes de la
aplicación.

Ejemplo:

**Saldo disponible**\
14 px / 400

**S/ 4,250.80**\
32 px / 700

Cuenta de ahorros •••• 4521\
14 px / 400

### Reglas

1.  El monto debe ser visualmente dominante.
2.  La moneda debe ser clara.
3.  Información secundaria debe tener menor peso visual.
4.  Evitar utilizar demasiados colores para diferenciar montos.
5.  Los estados positivos o negativos pueden utilizar colores
    semánticos.

------------------------------------------------------------------------

# 14. Accesibilidad

La aplicación debe intentar cumplir **WCAG 2.1 AA** como referencia de
accesibilidad.

### Contraste

Como referencia:

-   Texto normal: mínimo **4.5:1**.
-   Texto grande: mínimo **3:1**.

Los colores deben validarse en sus combinaciones reales antes de
implementarlos.

### Otros criterios

-   Texto mínimo recomendado: **12 px**, preferiblemente 14--16 px.
-   Áreas táctiles: aproximadamente **44--48 px** como mínimo.
-   No comunicar información únicamente mediante color.
-   Los elementos interactivos deben tener estados visibles de
    focus/pressed/disabled.
-   Los textos importantes deben seguir siendo legibles al aumentar el
    tamaño de fuente del dispositivo.

------------------------------------------------------------------------

# 15. Sombras

Usar sombras de forma discreta.

### Light Mode

Las tarjetas pueden utilizar una sombra suave para crear separación
respecto al fondo crema.

### Dark Mode

Evitar sombras fuertes. Es preferible utilizar:

-   Diferencias de color entre superficies.
-   Bordes sutiles.
-   Contraste de elevación.

------------------------------------------------------------------------

# 16. Estados de componentes

Todo componente interactivo debe contemplar como mínimo:

-   `default`
-   `pressed`
-   `focused`
-   `disabled`
-   `loading`
-   `error`
-   `success`

Para operaciones bancarias también deben contemplarse estados
específicos como:

-   Procesando transferencia.
-   Transferencia completada.
-   Transferencia rechazada.
-   Transferencia pendiente.
-   Sesión expirada.
-   Cuenta bloqueada.

------------------------------------------------------------------------

# 17. Seguridad y UX bancaria

La seguridad debe formar parte de la experiencia visual.

### Confirmaciones

Antes de operaciones sensibles mostrar:

-   Beneficiario.
-   Cuenta destino.
-   Monto.
-   Comisión, si existe.
-   Fecha.
-   Método de confirmación.

Ejemplo:

**Confirma tu transferencia**

Destino\
Juan Pérez

Cuenta\
•••• 4521

Monto\
**S/ 500.00**

Comisión\
S/ 0.00

`[ Confirmar transferencia ]`

### Información sensible

-   Ocultar números completos de tarjetas y cuentas cuando no sea
    necesario mostrarlos.
-   Utilizar `•••• 4521` para información parcialmente oculta.
-   No mostrar información sensible innecesariamente en notificaciones o
    pantallas secundarias.

------------------------------------------------------------------------

# 18. Responsive y dispositivos móviles

Diseñar primero para móvil (**Mobile First**).

### Recomendaciones

-   Priorizar orientación vertical.
-   Utilizar layouts fluidos.
-   Evitar tamaños rígidos innecesarios.
-   Considerar dispositivos pequeños y grandes.
-   Respetar `safe areas` de dispositivos con notch o barras del
    sistema.
-   Mantener botones y controles accesibles con una sola mano cuando sea
    posible.

------------------------------------------------------------------------

# 19. Ejemplo de jerarquía visual

Una pantalla principal puede seguir esta estructura:

``` text
Buenos días, Jheampierre
        ↓
Saldo disponible
        ↓
S/ 4,250.80
        ↓
Cuenta •••• 4521
        ↓
[ Transferir ] [ Pagar ]
        ↓
Últimos movimientos
        ↓
Movimiento 1
Movimiento 2
Movimiento 3
        ↓
Inicio | Transferir | Tarjetas | Movimientos | Perfil
```

La información debe disminuir progresivamente en importancia visual.

------------------------------------------------------------------------

# 20. Tokens recomendados

Para facilitar la implementación, los valores visuales deben tratarse
como **design tokens**.

``` text
Typography
  font-family: Inter

  font-size-xs: 12px
  font-size-sm: 14px
  font-size-md: 16px
  font-size-lg: 20px
  font-size-xl: 24px
  font-size-xxl: 32px

  font-weight-regular: 400
  font-weight-medium: 500
  font-weight-semibold: 600
  font-weight-bold: 700

Colors / Light
  color-background: #FAF9F5
  color-surface: #FFFFFF
  color-primary: #1A4D3A
  color-accent: #D4AF37
  color-text-primary: #333333
  color-text-secondary: #707571

Colors / Dark
  color-background: #121A15
  color-surface: #1E382B
  color-primary: #D4AF37
  color-text-primary: #FAF9F5
  color-text-secondary: #A3B1A8

Spacing
  space-1: 4px
  space-2: 8px
  space-3: 12px
  space-4: 16px
  space-5: 20px
  space-6: 24px
  space-8: 32px
  space-10: 40px
  space-12: 48px
```

------------------------------------------------------------------------

# 21. Regla general

Antes de crear un nuevo componente visual, comprobar si ya existe una
regla o componente equivalente en este Design System.

Si se introduce una nueva decisión visual importante:

1.  Definirla aquí.
2.  Documentar el motivo.
3.  Actualizar los tokens correspondientes.
4.  Aplicarla consistentemente al resto de la aplicación.

El Design System debe ser la **fuente única de verdad visual** del
proyecto.
