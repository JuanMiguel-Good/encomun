/*
# Precargar términos de uso del espacio "Piscina"

1. Qué cambia
- Solo datos, no estructura: llena `espacios.aforo` e `espacios.ind` de la fila "Piscina",
  que quedó guardada con aforo = 0 e indicaciones vacías, por lo que la sección
  "Cómo usar este espacio" no aparecía a los propietarios.
- aforo: 15 (máximo de personas sugerido para piscina).
- ind: 5 indicaciones base + 3 propias de piscina (ducharse antes, menores con adulto, no vidrios).

2. Seguridad
- Sin cambios: no toca RLS, políticas ni grants.

3. Notas
- Idempotente: solo llena si la fila está vacía (jsonb '[]' o aforo = 0),
  para no pisaar ediciones que la administración haga después.
- Referencia la fila por nombre, no por id.
*/

UPDATE espacios
SET aforo = 15,
    ind = '["No ingresar con vidrios ni botellas de vidrio","Respetar el aforo máximo: 15 personas","Ducharse antes de ingresar a la piscina","Menores de edad solo acompañados de un adulto responsable","Usar ducha y vestidores con moderación","No reservar más de una franja por día","Dejar el espacio limpio y ordenado al terminar","Cumplir el horario de uso indicado por la administración"]'::jsonb
WHERE nombre = 'Piscina'
  AND (aforo IS NULL OR aforo = 0)
  AND (ind IS NULL OR ind = '[]'::jsonb);
