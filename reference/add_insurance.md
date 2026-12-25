# Add an insurance benefit specification to a life contract

Adds the benefit side of a single-life or two-life insurance contract to
an existing
[`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md)
object. This function stores the specification only; it does not
calculate an actuarial present value.

## Usage

``` r
add_insurance(
  contract,
  type = c("whole", "term", "endowment", "pure_endowment", "variable_k"),
  benefit = 1,
  n = Inf,
  h = 0L,
  k = 1L,
  frac = c("UDD", "CF", "CML", "Balducci"),
  id = NULL,
  replace = FALSE
)
```

## Arguments

- contract:

  A `tidyact_life_contract` object.

- type:

  Insurance type. Single-life contracts support `"whole"`, `"term"`,
  `"endowment"`, and `"variable_k"`. Two-life contracts support
  `"whole"`, `"term"`, `"endowment"`, and `"pure_endowment"`. For one
  life, a pure endowment of `C` at `n` years is one survival payment:
  `add_annuity(benefit = C, n = 1, h = n - 1)`; its value is also
  `C * t_Ex(...)`.

- benefit:

  Benefit amount. For standard products, a single nonnegative numeric
  value. For single-life `type = "variable_k"`, a numeric vector or a
  function of time may be supplied.

- n:

  Insurance term in years. Use `Inf` for whole-life insurance.

- h:

  Nonnegative integer deferment period in years.

- k:

  Positive integer. Benefit frequency for single-life
  `type = "variable_k"`.

- frac:

  Fractional-age assumption: `"UDD"`, `"CF"`, `"CML"`, or `"Balducci"`.

- id:

  Optional name for this benefit. Without it, the contract keeps one
  insurance and a second call replaces it, as always. With names, the
  contract holds several benefits.

- replace:

  Logical. Allow a new benefit to take an `id` already in use.

## Value

The original contract with an `insurance` component, or with the named
benefit in `components`.

## Details

For two-life contracts, the insurance status is inferred from
`contract$lives`: `"joint"` becomes joint-life status and
`"last_survivor"` becomes last-survivor status.

Functions that value one benefit take the only one of its kind, or the
one named in `component`.
[`premium_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_x.md),
[`premium_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_xy.md),
[`reserve_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_x.md)
and
[`reserve_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_xy.md)
stop if the contract holds any other benefit and `component` does not
say which insurance the premium pays for; the premium that pays for
everything is `contract_cash_flows(contract, premium = "net")`.

Components may be added in either order and unrelated contract fields
are retained. Standard finite terms must round to at least one year.
Large integer-valued terms, deferments and frequencies are stored as
doubles when outside R's integer range; feasibility of a valuation
horizon is checked by the consumer. Variable-benefit functions are
stored without being evaluated.

## See also

Other life-contingencies:
[`add_annuity()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_annuity.md),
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
