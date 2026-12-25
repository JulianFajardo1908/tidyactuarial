# Consolidación de tidyactuarial 0.3.0 sobre 0.2.2 (candidata, sin publicar)

Informe de la rama `audit/0.2.3-consolidation`. Está excluido del paquete por
`.Rbuildignore`. El autor aprobó el número 0.3.0 el
22 de diciembre de 2026 (hora de Colombia). La rama conserva su nombre inicial.

## 1. Identificación

| Dato | Valor |
|---|---|
| Base | `master`, `c9b20c72d71d98dc1b1d8cefaec7f20ce6bb8270` (0.2.2) |
| Último commit de código | `f6d83e3e10d3f9518b2bd194158fd04e02b653db` |
| Ambiente | R 4.3.3, Ubuntu 24.04, x86_64, ggplot2 3.4.4, testthat 3.2.1, roxygen2 8.1.0 |
| Acciones remotas | Ninguna: sin merge, push, tags ni envío a CRAN |

## 2. Resultado de la validación

| Comprobación | 0.2.2 | Esta rama |
|---|---|---|
| Pruebas (expectativas aprobadas) | 7925 | 8978 |
| Fallos | 0 | 0 |
| `R CMD check --as-cran`: errores | 0 | 0 |
| Advertencias | 1 (locale del equipo) | 0 |
| Notas | 2 | 3 |

Con la versión 0.3.0 se repitió el check completo: 0 errores, 0 advertencias y 2 notas (1 y 2 de la
lista). La tercera no sale porque esta vez se omitió la comprobación de URL, que la red no permite.

Las tres notas:

1. Tamaño instalado, 5.2 MB (antes 5.0 MB). Ya existía; los datos ocupan 2.6 MB.
2. No se pudo verificar la hora actual. Ya existía; el equipo no accede al servidor de hora.
3. URL no verificables. Aparece porque la red del equipo no permite esas direcciones; no se
   comprobó que estén vigentes.

La advertencia de 0.2.2 desapareció porque se instaló el locale, no por un cambio del paquete.

**No se comprobó** en Windows, macOS, R-devel ni en R 4.2, el mínimo declarado.

## 3. Hallazgos

| Hallazgo | Resultado | Evidencia y tratamiento |
|---|---|---|
| MORT-01: horizonte de mortalidad distinto entre funciones | Confirmado. Regla única opcional; **el valor predeterminado es decisión del autor** | La misma mortalidad da `e_x` completa 1.6 si el cierre se escribe `qx = 1` y 1.9 si se escribe `lx = 0`. `options(tidyactuarial.mortality_horizon = "strict")` da una sola lectura. Sin la opción nada cambia. |
| APV-01: `apv_life_flow()` sumaba solo lo conocido | Corregido | `apv` conserva su significado; `apv_total` es `NA` si falta algo; hay aviso, `apv_known`, `is_complete` y `n_missing`. |
| `insurance_xy()` ignoraba `i_type = "effective"` y `m = 1` explícitos | Corregido | Con un contrato nominal daba 0.9136 en lugar de 0.9155. |
| `insurance_x()`, `insurance_xy()` y las simulaciones ignoraban el seguro del contrato | Corregido; **cambia resultados** | Temporal de 100 a 2 años: devolvía 0.9004 (vida entera de 1); ahora 37.72. |
| `insurance_variable_k()` rechazaba el último año de una tabla cerrada | Corregido | Acepta el cierre escrito como `px = 0` o `qx = 1`. |
| `solve_value()` fallaba si `args` no tenía números | Corregido | Hallado durante las pruebas del contrato financiero. |
| RISK-01: colas y truncamiento | Ya resuelto en 0.2.2 | Panjer y convolución recuperan el primer momento de la cola; FFT se niega. Se añadieron pruebas con sumas finitas. |
| IMM-01: convexidad e inmunización | Ya documentado | Se añadieron pruebas por diferencias finitas en `i`, `z` y `j`, y de la regla de la cadena. |
| UNIT-01: pago por fecha o por año | Convención válida, dispersa | Nuevo tema `?payment_units` y pruebas con `k = 1, 2, 4, 12`. |
| Manual con temas duplicados y Markdown literal | Corregido | Datos de muestra documentados una vez; 30 temas corregidos. |

## 4. Cambios por función

| Función | Cambio | Llamadas anteriores |
|---|---|---|
| `financial_contract()` | Nueva. Ley de interés constante o por tramos y, si se desea, `n`, `k`, `h`, `timing`. No calcula valores. | |
| `a_angle`, `s_angle`, `annuity_arith`, `annuity_geom`, `present_value`, `future_value`, `pv_flow`, `fv_flow`, `accumulation_factor`, `discount_factor`, `interest_equivalents`, `amort_schedule`, `amort_schedule_general`, `bond_price`, `bond_book_value`, `bond_duration`, `bond_convexity`, `plot_cash_flow` | Aceptan el contrato por tubería o como tasa | Iguales; mismas firmas |
| `add_annuity()` | Nueva. `benefit` es anual: cada pago es `benefit / k` | |
| `contract_cash_flows()` | Nueva. Un renglón por pago: evento, probabilidad, descuento y VPA | |
| `add_insurance()` | `id` y `replace` al final | Sin `id` sigue reemplazando |
| `annuity_x`, `annuity_xy`, `annuity_multi` | Leen la renta del contrato; `component` al final | Iguales |
| `insurance_x`, `insurance_xy` | Leen el seguro del contrato; `component` | **Cambia** si el contrato tiene seguro |
| `simulate_insurance_x`, `simulate_annuity_x` | Leen el beneficio del contrato; rechazan diferimiento | **Cambia** si el contrato tiene seguro |
| `premium_x`, `premium_xy`, `reserve_x`, `reserve_xy` | `component` para elegir entre varios seguros | Iguales |
| `plot_contingent_cash_flow()` | Acepta el contrato; `by_component` | Igual |
| `risk_premium()` | Nueva. Principios neto, valor esperado, varianza y desviación estándar | |

Reglas del contrato financiero: gana lo escrito en la llamada, luego el contrato, luego el
valor predeterminado. Con tasas por tramos,
log A(s,t) es la suma de la fuerza de cada tramo por el tiempo que se solapa con él. No se
extrapola ni se recicla.

Motores: el valor constante usa el código de siempre. En pagos individuales, los tramos entran a
ese mismo código como la fuerza constante equivalente de cada intervalo. En anualidades y bonos
por tramos la suma de pagos se hace aparte, porque la fórmula cerrada exige tasa constante.
`contract_cash_flows()` usa las bases de mortalidad existentes.

## 5. Compatibilidad

| Aspecto | Resultado |
|---|---|
| Funciones públicas eliminadas | 0 |
| Funciones públicas nuevas | 4, y un método `print` |
| Firmas anteriores | 102 comparadas. 11 reciben argumentos nuevos, siempre al final o después de `...`; ningún argumento cambia de posición, nombre ni valor predeterminado |
| 74 llamadas clásicas ejecutadas en ambas versiones | 70 idénticas bit a bit, con clases y atributos |
| Las 4 restantes | 3 son contratos con seguro, la corrección de la sección 3; 1 es `apv_life_flow()`, igual salvo los atributos nuevos |
| Pruebas anteriores | Ninguna eliminada ni debilitada. En `test-b06-life-flow.R` cuatro llamadas esperan ahora el aviso de flujo incompleto |

El script `compatibilidad.R` repite la comparación.

## 6. Decisiones

1. **Número de versión.** Aprobado por el autor: 0.3.0.
2. **Política de mortalidad.** `"strict"` queda opcional y, si no se elige una regla, las
   funciones avisan cuando el resultado depende de una tabla abierta. Hacer
   `"strict"` predeterminada cambiaría cuatro pasajes de los capítulos 9 y 10 del libro.
3. **Lectura del seguro del contrato.** Se conserva. El libro no usa
   `add_insurance() |> insurance_x()`, así que no le afecta.
4. **Pendiente de autorización.** Merge, push, etiqueta, publicación y envío a CRAN.

## 7. Límites y riesgos residuales

- `financial_contract()` no entra en `standardize_interest()`, `sinking_fund_schedule()`,
  `duration_cash_flow()`, `convexity_cash_flow()`, `bond_ytm()`, las curvas ni las funciones de
  vida. Con tasas por tramos no hay perpetuidades, `amort_schedule()`, duración ni convexidad.
- `contract_cash_flows()` cubre una o dos vidas independientes y pagos discretos. No incluye
  gastos, fechas de calendario, escenarios ni simulación conjunta de componentes.
- Con aproximación de Woolhouse lista pagos exactos y lo avisa; su total no coincide con la
  aproximación.
- `annuity_x()` y sus variantes valoran el monto guardado cuando reciben el contrato; con una
  tabla siguen dando el factor de una unidad anual.
- El libro no se tocó. El código de sus 14 capítulos (commit `eee9977`) da lo mismo con 0.2.2 y
  con esta rama. Las notas de clase no se revisaron.

## 8. Auditoría independiente de la 0.3.0

Doce hallazgos revisados sobre `a53ab98`. Las pruebas con valores analíticos están en
`test-audit-life-contracts.R`, `test-audit-financial-law.R` y `test-audit-risk-tails.R`; las 20
fallan con `a53ab98`.

| Hallazgo | Dictamen | Tratamiento |
|---|---|---|
| 1. Extinción conjunta con una tabla abierta | Confirmado, corregido | La extinción cierta de una vida cierra el estado conjunto. En pagos anuales basta conocer la otra tabla hasta el año anterior. Las funciones clásicas lo aplican con `"strict"`; por defecto no cambian. |
| 2. Unidades | Confirmado, corregido | `annuity_x()`, `annuity_xy()` y `annuity_multi()` valoran el `benefit` del contrato. Con tabla siguen dando el factor unitario. |
| 3. Contrato con primas sin monto | Confirmado, corregido | Atributos separados: `apv_benefits`, `premium_factor`, `apv_premiums`, `apv_total`, `premium_status`. |
| 4. Estabilidad de `.annuity_by_interval()` | Confirmado, corregido | Integrales y descuentos en logaritmos hasta la suma final, también con `payment`. |
| 5. Valores innecesarios | Confirmado, corregido | El valor acumulado solo pide tasas desde el primer pago; también en `fv_flow()`. |
| 6. Primas netas inválidas | Confirmado, corregido | Se rechazan las negativas, infinitas e indefinidas. |
| 7. `.financial_call()` | Confirmado en parte, corregido | Solo evalúa el primer argumento sin nombre y la tasa. Sin S3 general. |
| 8. Lectura de contratos | Confirmado, corregido | `.read_contract()` es la única lectura; acepta objetos antiguos. |
| 9. `financial_contract()` en `life_contract()` | Aceptado | `i` admite un contrato de tasa constante sin otros términos. |
| 10. Transición | Confirmado, corregido | Aviso único por sesión y opción `tidyactuarial.contract_benefits`. |
| 11. Componente o contrato completo | Confirmado, corregido | Primas y reservas exigen `component` si hay otros beneficios; `is_complete` y `omitted` en el listado. |
| 12. Colas de riesgo | Auditado; seis defectos corregidos | Panjer con masa inicial nula, `max_loss` en la malla, Burr y log-logística, varianzas, cuantiles empíricos y media omitida. |

## 9. Segunda revisión independiente

Doce observaciones sobre `6e30c3d`, más dos defectos ya conocidos. Las pruebas están en
`test-second-review.R`.

| Observación | Dictamen | Tratamiento |
|---|---|---|
| 1. `add_annuity()` con los tres montos en cero | Confirmado, corregido | La tabla vacía conserva sus columnas; el valor es 0. También en `annuity_xy()` con `n` finito. |
| 2. Beneficios nulos o diferidos tras la extinción | Confirmado, corregido | Un monto 0 vale 0 aunque la probabilidad sea desconocida; un componente sin filas vale 0. |
| 3. Totales con contribuciones extremas | Confirmado, corregido | `.cash_flow_sum()` en todos los totales, con límites documentados y aviso si el total no es finito. |
| 4. Avisos en tablas abiertas | Aceptado por el autor | Aviso por defecto cuando el resultado depende de mortalidad posterior a la última edad de una tabla abierta. Los números y la política no cambian. Fijar la opción en `"compatible"` lo silencia. Pruebas en `test-open-table-warning.R`. |
| 5. Principios que solo usan la esperanza | Ya funcionaba, un caso corregido | Una severidad cuyo segundo momento se detiene ya no impide la prima neta. |
| 6. Media omitida por el tope | Aceptado | `omitted_mean_ratio` en los metadatos y en `print()`; sin aviso. |
| 7 a 11. `plot_contingent_cash_flow()` | Confirmado, corregido | Pagos de una misma fecha lado a lado, factores sin moneda, subtotales nombrados, saldo por redondeo declarado, títulos y notas. |
| 12. Tramo inicial de `plot_km()` | Confirmado, corregido | S = 1 desde el origen; la banda no cambia. |
| `simulate_insurance_x()` con `soa08lt` | Confirmado, corregido | Acepta el cierre registrado con `qx = 1` o `px = 0`; una tabla abierta se sigue rechazando. |
| `"pure_endowment"` para una vida | Confirmado, aclarado | Sin capacidad nueva: la ayuda y el error indican `add_annuity(C, n = 1, h = n - 1)`. |

## 10. Reproducir, revisar y revertir

```sh
git clone tidyactuarial-0.3.0.bundle -b audit/0.2.3-consolidation tidyactuarial
# o, dentro de un clon existente:
git fetch ruta/tidyactuarial-0.3.0.bundle \
  audit/0.2.3-consolidation:audit/0.2.3-consolidation

git log --oneline c9b20c7..audit/0.2.3-consolidation
git diff c9b20c7..audit/0.2.3-consolidation -- R tests

R CMD build . && R CMD check --as-cran tidyactuarial_0.3.0.tar.gz

git revert <commit>                         # deshacer un bloque
git branch -D audit/0.2.3-consolidation     # descartar todo; master no cambia
```

Commits, del más antiguo al más reciente:

- `12d6492` docs: document sample data once and remove literal Markdown from help topics
- `33b28af` fix(two-life): explicit i_type and m override the contract in insurance_xy()
- `7f449a1` fix(life): apv_life_flow() reports whether the valuation is complete
- `967443e` feat(life): single reading of the mortality horizon with an opt-in strict policy
- `bc8af2f` test: independent identities, payment units, sensitivities and collective risk
- `ac7f852` feat(financial): financial_contract() with constant or interval rates
- `2c78705` feat(life): add_annuity(), contract_cash_flows() and named benefits
- `cd3d1c7` feat: contract plots by component and risk_premium()
- `09e3ef5` docs: NEWS, vignettes, README and reference index for contracts and ledgers
- `f6d83e3` fix(simulation): simulations read the stored benefit of a contract
