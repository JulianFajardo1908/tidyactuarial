# Open life tables and the mortality horizon

A life table is *closed* when its columns record extinction: a zero
`lx`, or a terminal `px = 0` or `qx = 1`. It is *open* when it ends with
positive survivors and no terminal probability. Mortality after the last
age of an open table is unknown; it is neither zero survival nor certain
death.

## Details

By default the package keeps its documented historical conventions,
which differ between functions, and gives a warning when a result
depends on what happens after the last age of an open table:

- [`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md),
  [`insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_x.md),
  [`premium_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_x.md),
  [`reserve_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_x.md)
  and
  [`commutation_table()`](https://julianfajardo1908.github.io/tidyactuarial/reference/commutation_table.md)
  close an open table one year after its last age;

- [`t_px()`](https://julianfajardo1908.github.io/tidyactuarial/reference/t_px.md),
  [`t_qx()`](https://julianfajardo1908.github.io/tidyactuarial/reference/t_qx.md),
  [`t_pxy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/t_pxy.md),
  [`e_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/e_x.md),
  [`e_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/e_xy.md),
  [`annuity_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_xy.md)
  and
  [`annuity_multi()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_multi.md)
  truncate at the last age, so their whole-life results are restricted
  to the observed ages;

- [`insurance_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_xy.md),
  [`premium_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_xy.md),
  [`reserve_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_xy.md)
  and
  [`insurance_variable_k()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_variable_k.md)
  refuse to go beyond the observed ages;

- [`apv_life_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/apv_life_flow.md)
  returns missing contributions for unknown intervals;

- [`simulate_insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/simulate_insurance_x.md)
  and
  [`simulate_annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/simulate_annuity_x.md)
  refuse a whole-life simulation on an open table and use a recorded
  terminal probability.

The warning does not change any number and appears once per call.
Results that need only the observed ages give none, and neither do
tables that record their closure, such as
[soa08lt](https://julianfajardo1908.github.io/tidyactuarial/reference/soa08lt.md).
To accept the conventions without warnings, set
`options(tidyactuarial.mortality_horizon = "compatible")`.

Setting `options(tidyactuarial.mortality_horizon = "strict")` replaces
them by one rule for all these functions:

- extinction is used only when the table records it, and a recorded
  terminal probability is always used, including within the last year;

- a result that would need unknown mortality is `NA` for probabilities
  and expectancies, and an error for valuations;

- known extinction settles a joint status even if the other life's table
  has ended, and a last-survivor status requires both. When payments are
  annual, the other table must reach only the year before that
  extinction: the joint status has survival zero from there on, whatever
  happens to the second life.

[`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md)
always applies this rule and marks as unknown the payments that the
tables do not determine.

To close an open table on purpose use `lifetable(..., close = TRUE)`. To
value only the observed ages supply a finite `n`. Results on tables with
a final `lx = 0` are the same under both settings, with one exception:
[`annuity_multi()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_multi.md)
on a status that outlives the shortest table is refused or cut at that
table by default and is valued in full under `"strict"`.

When the option is not set the results are those of `"compatible"`, with
the warning.

## See also

Other life-contingencies:
[`add_annuity()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_annuity.md),
[`add_insurance()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_insurance.md),
[`add_premium_schedule()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_premium_schedule.md),
[`annuity_multi()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_multi.md),
[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md),
[`annuity_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_xy.md),
[`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md),
[`contract_transition`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_transition.md),
[`insurance_variable_k()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_variable_k.md),
[`insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_x.md),
[`insurance_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_xy.md),
[`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md),
[`premium_gross()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_gross.md),
[`premium_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_x.md),
[`premium_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_xy.md),
[`reserve_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_x.md),
[`reserve_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_xy.md),
[`simulate_annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/simulate_annuity_x.md),
[`simulate_insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/simulate_insurance_x.md)

## Examples

``` r
open <- data.frame(
  x = 60:65,
  lx = c(100000, 99000, 97500, 95500, 93000, 90000)
)

# Historical convention: everyone alive at 65 is assumed to die that year.
# `insurance_x()` warns about it unless the convention is chosen explicitly.
old <- options(tidyactuarial.mortality_horizon = "compatible")
insurance_x(open, x = 60, i = 0.05)
#> [1] 0.7560732

options(tidyactuarial.mortality_horizon = "strict")

# The five observed years can be valued; the whole life cannot
insurance_x(open, x = 60, i = 0.05, n = 5, type = "term")
#> [1] 0.08447935
try(insurance_x(open, x = 60, i = 0.05))
#> Error : Whole-life insurance needs mortality beyond the last age of an open life table. Close the table explicitly with `lifetable(..., close = TRUE)`, extend it, or request a finite term inside the observed ages. See `?mortality_horizon`.
t_px(open, x = 60, t = c(5, 6))
#> [1] 0.9  NA

# The same table closed explicitly
closed <- lifetable(x = open$x, lx = open$lx, close = TRUE)
insurance_x(closed, x = 60, i = 0.05)
#> [1] 0.7560732

options(old)
```
