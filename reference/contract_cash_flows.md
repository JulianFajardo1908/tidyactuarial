# Payments of a life contract, one row per possible payment

Lists the insurance benefits, annuity payments, survival benefits and
premiums of a
[`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md),
with the probability, discount and contribution to the actuarial present
value of each one.

## Usage

``` r
contract_cash_flows(
  contract,
  premium = NULL,
  component = NULL,
  perspective = c("insured", "insurer")
)
```

## Arguments

- contract:

  A `tidyact_life_contract` with at least one benefit or premium
  schedule.

- premium:

  Annual premium. `NULL` lists premiums as a unit factor, `"net"` uses
  the annual premium that balances the listed benefits, and a number is
  used as given. Each payment is `premium / k`.

- component:

  Optional names of the components to list. The default lists all of
  them.

- perspective:

  `"insured"` shows benefits as positive and premiums as negative;
  `"insurer"` shows the opposite.

## Value

A tibble with one row per payment and these columns:

- `component_id`, `component_type`: which part of the contract pays;

- `event`: `"death_interval"` if paid because the status ends inside the
  interval, `"survival"` if paid because it is in force at `t`;

- `state_from`, `state_to`: `"in_force"` and `"ended"`, or, for amounts
  by state of two lives, `"both"`, `"x_only"` or `"y_only"`;

- `interval_start`, `interval_end`: the interval of death, `NA` for
  payments on survival;

- `t`: payment time in years from issue;

- `cf`: signed amount if the event occurs;

- `probability`: probability of the event seen from issue;

- `discount`, `expected_cf`, `pv`;

- `known`: whether the life tables determine the probability. An amount
  of zero contributes zero even if the probability is unknown;

- `unit`: `"currency"`, or `"premium factor"` for unresolved premiums.

The tibble carries attributes that keep four results apart:

- `apv_benefits`: value of the listed benefits, `NA` if a probability
  that they need is unknown;

- `premium_factor`: value of one unit of annual premium, a factor and
  not an amount;

- `apv_premiums`: value of the premiums once they have an amount, `NA`
  before; `premium_status` is `"none"`, `"factor"` (no amount yet),
  `"net"` or `"given"`, and `premium` is the annual amount used;

- `apv_total`: signed sum of benefits and premiums. It is `NA` while the
  premiums are factors or a probability that it needs is unknown.

`is_complete` is `TRUE` only for the net valuation of the whole
contract: every contribution known, a finite total, every premium with
an amount and no component left out (`omitted` names those excluded with
`component`). `components` has the value of each component, `apv_known`
the sum of the known monetary rows, `n_missing` the number of nonzero
amounts with unknown probability, and `perspective` the sign used.

## Details

For a contract with interest force \\\delta\\, each row contributes
\$\$C_j\\P(E_j)\\e^{-\delta t_j}.\$\$ The sum of a component equals
[`insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_x.md),
[`insurance_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_xy.md),
[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md),
[`annuity_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_xy.md)
or
[`insurance_variable_k()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_variable_k.md)
for that component, under the same mortality. With `premium = "net"` and
one insurance, the premium equals
[`premium_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_x.md)
or
[`premium_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_xy.md);
with several benefits it balances all of them, and those functions
require `component`. A net premium must be finite and nonnegative.

Payments are exact: a Woolhouse approximation requested for an annuity
or for the premiums is not applied here, and a message says so.

Two lives are independent. The endowment is listed as a term insurance
plus a payment on survival, so its last year has two rows at the same
time; they are exclusive events, never a single one.

**Open life tables.** A table is closed when its last row has `lx = 0`,
`qx = 1` or `px = 0`. If it is open, probabilities past its last age are
unknown: those rows have `known = FALSE`, the total is `NA`, and a
warning reports it. A whole-life benefit on an open table ends with one
unknown row that stands for everything that follows. A certain
extinction in one table settles the joint status even if the other table
ends the year before. The classic functions assume by default that
nobody survives the year after the last age; see
[mortality_horizon](https://julianfajardo1908.github.io/tidyactuarial/reference/mortality_horizon.md).

**Payments that cannot occur.** A benefit whose amounts are all zero, or
that starts after a certain extinction, is worth zero. Such a component
may have no rows; it stays in `components` with value zero.

**Numerical limits.** Totals add amounts of opposite sign in double
precision: their rounding error is about 1e-16 times the sum of the
absolute contributions, so a balanced contract can show a tiny nonzero
total. Contributions too large to be represented cancel only if they
share exactly the same probability and discount; otherwise the total is
not finite and a warning says so.

**Units.** With `premium = NULL` the premium rows hold `1 / k`, their
value is the premium annuity factor, and they are excluded from the
monetary total.

## See also

[`plot_contingent_cash_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/plot_contingent_cash_flow.md),
[`apv_life_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/apv_life_flow.md),
[payment_units](https://julianfajardo1908.github.io/tidyactuarial/reference/payment_units.md)

Other life-contingencies:
[`add_annuity()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_annuity.md),
[`add_insurance()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_insurance.md),
[`add_premium_schedule()`](https://julianfajardo1908.github.io/tidyactuarial/reference/add_premium_schedule.md),
[`annuity_multi()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_multi.md),
[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md),
[`annuity_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_xy.md),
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
policy <- life_contract(lt, x = 60, i = 0.04) |>
  add_insurance(type = "term", n = 3, benefit = 10000) |>
  add_premium_schedule()

flows <- contract_cash_flows(policy, premium = "net")
flows
#> # A tibble: 6 × 15
#>   component_id     component_type   event     state_from state_to interval_start
#>   <chr>            <chr>            <chr>     <chr>      <chr>             <dbl>
#> 1 insurance        insurance        death_in… in_force   ended                 0
#> 2 insurance        insurance        death_in… in_force   ended                 1
#> 3 insurance        insurance        death_in… in_force   ended                 2
#> 4 premium_schedule premium_schedule survival  in_force   in_force             NA
#> 5 premium_schedule premium_schedule survival  in_force   in_force             NA
#> 6 premium_schedule premium_schedule survival  in_force   in_force             NA
#> # ℹ 9 more variables: interval_end <dbl>, t <dbl>, cf <dbl>, probability <dbl>,
#> #   discount <dbl>, expected_cf <dbl>, pv <dbl>, known <lgl>, unit <chr>
attr(flows, "components")
#> # A tibble: 2 × 5
#>   component_id     component_type   unit        apv n_missing
#>   <chr>            <chr>            <chr>     <dbl>     <int>
#> 1 insurance        insurance        currency  6439.         0
#> 2 premium_schedule premium_schedule currency -6439.         0
attr(flows, "apv_benefits")
#> [1] 6439.178
attr(flows, "is_complete")
#> [1] TRUE

# The same value from its definition and from the classic function
10000 * (0.2 / 1.04 + 0.2 / 1.04^2 + 0.3 / 1.04^3)
#> [1] 6439.178
insurance_x(policy)
#> The insurance stored in the contract is being valued with its type, term and benefit.
#> ℹ Up to version 0.2.2 this function ignored it and valued a whole-life unit.
#> ℹ See `?contract_transition` to keep the previous result or to silence this message.
#> This message is displayed once per session.
#> [1] 6439.178

flows |> plot_contingent_cash_flow(view = "expected")

```
