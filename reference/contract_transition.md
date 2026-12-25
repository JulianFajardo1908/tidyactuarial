# Contracts with insurance: transition from version 0.2.2

Up to version 0.2.2,
[`insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_x.md),
[`insurance_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_xy.md)
and
[`simulate_insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/simulate_insurance_x.md)
took only the life table, ages and rate from a
[`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md):
they ignored the insurance stored with
[`add_insurance()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_insurance.md)
and valued a whole-life benefit of 1.
[`premium_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_x.md),
[`premium_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_xy.md),
[`reserve_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_x.md)
and
[`reserve_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_xy.md)
did read it. All of them now value the insurance that the contract
holds.

## Details

The first time in a session that a stored insurance changes one of those
three functions, a message of class `tidyactuarial_transition` says so.
The option `tidyactuarial.contract_benefits` makes the choice explicit:

- `"stored"`: value the stored insurance, without the message;

- `"ignored"`: the result of version 0.2.2. It is meant for finishing
  old scripts, not for new ones;

- unset (default): value the stored insurance and give the message once.

An argument written in the call always wins, so
`insurance_x(contract, type = "whole", n = Inf, h = 0, benefit = 1)`
gives the old value without any option. Calls with a life table never
change.

## See also

Other life-contingencies:
[`add_annuity()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_annuity.md),
[`add_insurance()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_insurance.md),
[`add_premium_schedule()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_premium_schedule.md),
[`annuity_multi()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_multi.md),
[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md),
[`annuity_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_xy.md),
[`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md),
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
policy <- life_contract(lt, x = 60, i = 0.04) |>
  add_insurance(type = "term", n = 2, benefit = 1000)

old <- options(tidyactuarial.contract_benefits = "ignored")
insurance_x(policy)
#> [1] 0.9003591
options(tidyactuarial.contract_benefits = "stored")
insurance_x(policy)
#> [1] 377.2189
options(old)
```
