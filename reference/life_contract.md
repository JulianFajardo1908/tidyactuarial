# Create a life-contingency contract specification

Creates a lightweight actuarial contract object that stores common
life-contingency inputs for use in pipe workflows.

## Usage

``` r
life_contract(
  lt,
  lives = c("single", "joint", "last_survivor"),
  x = NULL,
  y = NULL,
  i,
  i_type = "effective",
  m = 1L,
  ...
)
```

## Arguments

- lt:

  A life table or a list of two life tables. For single-life contracts,
  provide one data frame or tibble. For two-life contracts, provide
  either one data frame used for both lives, or `list(lt_x, lt_y)` with
  one table for each life. Each life table must contain columns `x` and
  `lx`.

- lives:

  Character string. Use `"single"` for a single-life contract, `"joint"`
  for a joint-life two-life contract, or `"last_survivor"` for a
  last-survivor two-life contract.

- x:

  Numeric scalar. Age of the single life, or age of the first life in a
  two-life contract.

- y:

  Numeric scalar. Age of the second life in a two-life contract.
  Required when `lives` is `"joint"` or `"last_survivor"`.

- i:

  Numeric scalar. Annual interest-rate input. It may also be a
  [`financial_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/financial_contract.md)
  with one constant rate and nothing else: its `i`, `i_type` and `m` are
  copied. A law with `breaks` or with declared terms is refused, because
  in a life contract the terms belong to each benefit.

- i_type:

  Character string indicating the interest-rate type. Allowed values are
  `"effective"`, `"nominal_interest"`, `"nominal_discount"`, and
  `"force"`.

- m:

  Positive integer. Conversion frequency for nominal rates. Ignored for
  `i_type = "effective"` and `i_type = "force"`.

- ...:

  Reserved for future extensions. Deprecated argument names such as
  `mortality_table`, `age`, `age_x`, `age_y`, `rate`, and `rate_type`
  are not accepted.

## Value

An object of class `"tidyact_life_contract"`.

## Details

This function does not compute actuarial values. It validates and stores
common actuarial inputs such as the life table, life status, ages, and
interest-rate specification. Calculation functions such as
[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md),
[`insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_x.md),
[`premium_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_x.md),
[`reserve_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_x.md),
[`annuity_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_xy.md),
[`insurance_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_xy.md),
[`premium_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_xy.md),
[`reserve_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_xy.md),
and simulation functions can then consume this object.

`life_contract()` follows the compact actuarial notation used throughout
`tidyactuarial`:

- `lt`: life table;

- `x`: age of the first or single life;

- `y`: age of the second life;

- `i`: interest rate;

- `i_type`: type of interest rate;

- `m`: conversion frequency for nominal rates.

The object stores actuarial fields using the compact names above. During
the 0.1.4 API transition, it also stores internal compatibility fields
so that functions not yet migrated can continue to read the contract.
These internal fields are not part of the preferred user-facing
notation.

The original rate and table are retained, without converting the stored
rate to an annual effective rate or altering the table. Rate domains
require `i > -1` for effective rates, `1 + i/m > 0` for nominal interest
and `1 - i/m > 0` for nominal discount; any finite force is allowed.
Table validation here checks structure and numeric `x`/`lx` columns.
Valuation functions additionally check mortality consistency, supported
ages, horizons and payment grids for their particular models.
Integer-valued specifications outside R's integer range are stored as
doubles, never `NA`.

The object also records `ages`, the ages of the lives of one policy (not
scenarios of a portfolio), the `status` that keeps it in force and a
`schema` number for the structure of the object. Benefits and premiums
are added with
[`add_insurance()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_insurance.md),
[`add_annuity()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_annuity.md)
and
[`add_premium_schedule()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_premium_schedule.md),
and
[`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md)
lists the resulting payments.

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
[`mortality_horizon`](https://julianfajardo1908.github.io/tidyactuarial/reference/mortality_horizon.md),
[`premium_gross()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_gross.md),
[`premium_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_x.md),
[`premium_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_xy.md),
[`reserve_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_x.md),
[`reserve_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_xy.md),
[`simulate_annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/simulate_annuity_x.md),
[`simulate_insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/simulate_insurance_x.md)

## Examples

``` r
lt <- data.frame(
  x = 40:90,
  lx = round(100000 * exp(-0.018 * (0:50)^1.35))
)
lt$lx[nrow(lt)] <- 0

life_contract(
  lt = lt,
  lives = "single",
  x = 40,
  i = 0.05
)
#> <tidyact_life_contract>
#>   lives:  single
#>   x:      40
#>   i:      0.05
#>   i_type: effective
#>   m:      1
#>   tables: 1

life_contract(
  lt = lt,
  lives = "joint",
  x = 60,
  y = 58,
  i = 0.05
)
#> <tidyact_life_contract>
#>   lives:  joint
#>   x:      60
#>   y:      58
#>   i:      0.05
#>   i_type: effective
#>   m:      1
#>   tables: 1
```
