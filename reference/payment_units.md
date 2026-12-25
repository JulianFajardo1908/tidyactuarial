# Payment units of annuities and premiums

Two conventions coexist in the package, and both are kept. A financial
annuity pays **one unit at each payment date**; a life annuity pays
**one unit per year**, that is, `1 / k` at each of its `k` yearly dates.

## Details

With `k` payments a year:

|  |  |  |
|----|----|----|
| Functions | Amount at each date | Result |
| [`a_angle()`](https://julianfajardo1908.github.io/tidyactuarial/reference/a_angle.md), [`s_angle()`](https://julianfajardo1908.github.io/tidyactuarial/reference/s_angle.md) | 1 | value per unit of each payment |
| [`annuity_arith()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_arith.md), [`annuity_geom()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_geom.md) | first payment `P1`, then the pattern | monetary value |
| [`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md), [`annuity_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_xy.md), [`annuity_multi()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_multi.md) | `1 / k` | value per unit of annual rate |
| the same functions on a [`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md) with an annuity | `benefit / k` | monetary value |
| [`premium_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_x.md), [`premium_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_xy.md) | `P / k` | annualized premium `P` |
| [`premium_gross()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_gross.md) | `G / k` | annualized gross premium |
| [`reserve_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_x.md), [`reserve_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/reserve_xy.md) | `P / k`, with `P` annualized | monetary reserve |
| [`mc_annuity()`](https://julianfajardo1908.github.io/tidyactuarial/reference/mc_annuity.md), [`simulate_annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/simulate_annuity_x.md) | `payment` | present value of those payments |

Hence, without mortality and with the same rate, dates and term, the
life annuity equals `a_angle() / k`. `output = "summary"` in
[`premium_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_x.md)
and
[`premium_xy()`](https://julianfajardo1908.github.io/tidyactuarial/reference/premium_xy.md)
returns both `premium_annualized` and `premium_per_payment`.
[`mc_premium()`](https://julianfajardo1908.github.io/tidyactuarial/reference/mc_premium.md)
returns the coefficient of the simulated annuity in `P`, and the two
amounts under those same names. To simulate the unit of
[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md)
use `payment = 1 / k`.

**Contracts are in money.** A component stored in a
[`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md)
has a `benefit`, so
[`insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_x.md),
[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md),
[`simulate_annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/simulate_annuity_x.md)
and
[`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md)
all value that amount. The classic calls, with a life table, keep
returning the factor of one unit per year.

## See also

Other annuities:
[`a_angle()`](https://julianfajardo1908.github.io/tidyactuarial/reference/a_angle.md),
[`annuity_arith()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_arith.md),
[`annuity_geom()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_geom.md),
[`s_angle()`](https://julianfajardo1908.github.io/tidyactuarial/reference/s_angle.md)

## Examples

``` r
# Nobody dies between 60 and 70: 12 payments a year for 5 years
lt <- data.frame(x = 60:70, lx = 1000)
annuity_x(lt, x = 60, i = 0.05, n = 5, k = 12)
#> [1] 4.42782
a_angle(n = 5, i = 0.05, k = 12) / 12
#> [1] 4.42782

# The factor of one unit a year, and the money of a stored pension of 1200
pension <- life_contract(lt, x = 60, i = 0.05) |> add_annuity(benefit = 1200, n = 5, k = 12)
annuity_x(pension)
#> [1] 5313.384
1200 * annuity_x(lt, x = 60, i = 0.05, n = 5, k = 12)
#> [1] 5313.384

# The same premium, per year and per monthly payment
premium_x(soa08lt, x = 40, i = 0.06, type = "term", n = 20,
          benefit = 100000, k = 12, output = "summary")
#> # A tibble: 1 × 6
#>   premium_annualized premium_per_payment payments_per_year apv_benefits
#>                <dbl>               <dbl>             <int>        <dbl>
#> 1               526.                43.9                12        6013.
#> # ℹ 2 more variables: apv_premium_annuity <dbl>, equivalence_residual <dbl>
```
