# Add a life-annuity benefit to a life contract

Stores a life annuity paid while the status of an existing
[`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md)
is in force. It computes no value:
[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md),
[`annuity_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_xy.md)
and
[`annuity_multi()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_multi.md)
read the terms, and
[`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md)
lists the payments.

## Usage

``` r
add_annuity(
  contract,
  benefit = 1,
  n = Inf,
  h = 0L,
  k = 1L,
  timing = c("immediate", "due"),
  woolhouse = c("none", "first", "second"),
  frac = NULL,
  id = NULL,
  replace = FALSE
)
```

## Arguments

- contract:

  A `tidyact_life_contract` object.

- benefit:

  Annual amount: each of the `k` yearly payments is `benefit / k`. For
  two lives it may also be a list with the annual amounts `both`,
  `x_only` and `y_only`, paid according to who is alive.

- n:

  Term in years; `Inf` for a whole-life annuity. `n * k` must be an
  integer.

- h:

  Nonnegative integer deferment in years.

- k:

  Positive integer. Payments per year.

- timing:

  `"immediate"` or `"due"`.

- woolhouse:

  Approximation requested from
  [`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md)
  or
  [`annuity_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_xy.md).
  [`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md)
  always lists exact payments.

- frac:

  Fractional-age assumption, or `NULL` for the one recorded in the life
  table (`"UDD"` if there is none).

- id, replace:

  As in
  [`add_insurance()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_insurance.md).

## Value

The original contract with an `annuity` component, or with the named
benefit in `components`.

## Details

The amount is money, as in
[`add_insurance()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_insurance.md):
[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md),
[`annuity_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_xy.md)
and
[`annuity_multi()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_multi.md)
return the value of the stored `benefit` when they receive the contract.
With a life table they keep returning the factor of one unit per year.
See
[payment_units](https://julianfajardo1908.github.io/tidyactuarial/reference/payment_units.md).

## See also

Other life-contingencies:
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
lt <- data.frame(x = 60:64, lx = c(1000, 800, 600, 300, 0))
pension <- life_contract(lt, x = 60, i = 0.04) |>
  add_annuity(benefit = 1200, n = 3)

annuity_x(pension)
#> [1] 1908.796
1200 * annuity_x(lt, x = 60, i = 0.04, n = 3)
#> [1] 1908.796
contract_cash_flows(pension)
#> # A tibble: 3 × 15
#>   component_id component_type event    state_from state_to interval_start
#>   <chr>        <chr>          <chr>    <chr>      <chr>             <dbl>
#> 1 annuity      annuity        survival in_force   in_force             NA
#> 2 annuity      annuity        survival in_force   in_force             NA
#> 3 annuity      annuity        survival in_force   in_force             NA
#> # ℹ 9 more variables: interval_end <dbl>, t <dbl>, cf <dbl>, probability <dbl>,
#> #   discount <dbl>, expected_cf <dbl>, pv <dbl>, known <lgl>, unit <chr>
```
