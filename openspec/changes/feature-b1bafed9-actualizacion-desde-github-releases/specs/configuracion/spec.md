# Spec Delta

## ADDED Requirements

### Requirement: Preferencia de comprobación de actualizaciones

Configuración SHALL ofrecer el interruptor «Comprobar actualizaciones al abrir la app»,
activado por defecto, con un texto que explique que al abrir la app se consulta en GitHub
cuál es la última versión (como mucho una vez al día y sin enviar datos personales) y que
la comprobación manual de Acerca de seguirá disponible si se desactiva. La preferencia
SHALL persistir entre ejecuciones con la misma tolerancia que el resto de ajustes.

#### Scenario: Interruptor visible y activado por defecto

- **WHEN** el usuario abre Configuración por primera vez
- **THEN** el interruptor «Comprobar actualizaciones al abrir la app» aparece activado

#### Scenario: Desactivar la comprobación automática

- **WHEN** el usuario desactiva el interruptor y vuelve a abrir la app
- **THEN** la preferencia se conserva y ningún arranque comprueba versiones en GitHub,
  aunque el botón manual de Acerca de sigue funcionando

#### Scenario: Valor guardado inválido

- **WHEN** la preferencia de comprobación guardada no es legible o no es válida
- **THEN** la app usa activado por defecto sin bloquear el uso

## MODIFIED Requirements

### Requirement: Sección Acerca de

La sección «Acerca de» SHALL mostrar el nombre de la app, su versión instalada, la
explicación de la fuente (datos oficiales del Ministerio para la Transición Ecológica y
el Reto Demográfico, servidos por Gasolina hoy, actualizados dos veces al día y no en
tiempo real), la atribución completa, la licencia CC BY 4.0 de los datos y la licencia
MIT del código, ambas con enlace, además del enlace al repositorio y de la comprobación
manual de actualizaciones («Comprobar ahora») con su resultado. Es el único lugar de la
app donde se muestra la atribución (decisión del proyecto).

#### Scenario: Contenido de Acerca de

- **WHEN** el usuario abre Configuración → Acerca de…
- **THEN** ve el nombre de la app, su versión instalada, la explicación de los datos, la
  atribución a Gasolina hoy y al Ministerio, los enlaces de las licencias CC BY 4.0 y MIT
  y del repositorio, y el botón de comprobación manual de actualizaciones

#### Scenario: Licencias diferenciadas

- **WHEN** el usuario consulta las licencias en «Acerca de»
- **THEN** la licencia CC BY 4.0 aparece asociada a los datos y la licencia MIT al
  código, sin presentarlas como una única licencia

#### Scenario: Versión no disponible

- **WHEN** no se puede leer la versión instalada en el dispositivo
- **THEN** Acerca de lo indica en español sin ocultar el resto del contenido ni el botón
  de comprobación manual
