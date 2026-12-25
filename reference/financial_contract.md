# Financial assumptions shared by several valuations

`financial_contract()` stores an interest-rate law and, optionally, the
term, payment frequency, deferment and timing that several financial
functions will share. It validates and prints those assumptions but
computes no value: each function keeps doing its own calculation, and
every classic call keeps working without a contract.

## Usage

``` r
financial_contract(
  i,
  i_type = "effective",
  m = 1,
  k = NULL,
  n = NULL,
  h = NULL,
  timing = NULL,
  breaks = NULL
)
```

## Arguments

- i:

  Numeric rate. One value defines a constant law. Several values define
  one rate for each interval given by `breaks`.

- i_type:

  Rate type: `"effective"`, `"nominal_interest"`, `"nominal_discount"`
  or `"force"`; one value, or one for each interval.

- m:

  Conversion frequency of nominal rates; one value, or one for each
  interval.

- k:

  Optional number of payments per year.

- n:

  Optional term in years.

- h:

  Optional deferment in years.

- timing:

  Optional payment timing: `"immediate"`, `"due"` or `"continuous"`.

- breaks:

  Interval limits in years, strictly increasing, with one more element
  than `i`. Required when `i` has several values. Rates are neither
  recycled nor extended outside these limits.

## Value

An object of class `tidyact_financial_contract` with the rates as
supplied (`i`, `i_type`, `m`), the interval limits (`breaks`, `NULL` for
a constant law without limits), the annual force of each interval
(`growth`) and the terms that were declared (`terms`).

## Details

**Interest law.** Interval \\j\\ has constant force \\\delta_j\\, the
logarithm of its annual accumulation. For \\s \le t\\, \$\$\log
A(s,t)=\sum_j
\delta_j\\\mathrm{length}\left(\[s,t\]\cap\[b\_{j-1},b_j\]\right).\$\$ A
payment on a limit \\b_j\\ is discounted with the intervals before it.
If a valuation needs a time outside `breaks`, it stops. A present value
needs the rates from time 0; an accumulated value only those from its
first payment.

**Where the contract can be used.** Send it through the pipe, or supply
it as the rate argument (`i`, or `y` in bond functions). It is not
recognized under the name of any other argument:

- cash flows:
  [`present_value()`](https://julianfajardo1908.github.io/tidyactuarial/reference/present_value.md),
  [`future_value()`](https://julianfajardo1908.github.io/tidyactuarial/reference/future_value.md),
  [`pv_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/pv_flow.md),
  [`fv_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/fv_flow.md),
  [`accumulation_factor()`](https://julianfajardo1908.github.io/tidyactuarial/reference/accumulation_factor.md),
  [`discount_factor()`](https://julianfajardo1908.github.io/tidyactuarial/reference/discount_factor.md),
  [`plot_cash_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/plot_cash_flow.md);

- annuities:
  [`a_angle()`](https://julianfajardo1908.github.io/tidyactuarial/reference/a_angle.md),
  [`s_angle()`](https://julianfajardo1908.github.io/tidyactuarial/reference/s_angle.md),
  [`annuity_arith()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_arith.md),
  [`annuity_geom()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_geom.md);

- loans:
  [`amort_schedule()`](https://julianfajardo1908.github.io/tidyactuarial/reference/amort_schedule.md)
  (constant law) and
  [`amort_schedule_general()`](https://julianfajardo1908.github.io/tidyactuarial/reference/amort_schedule_general.md);

- bonds:
  [`bond_price()`](https://julianfajardo1908.github.io/tidyactuarial/reference/bond_price.md),
  [`bond_book_value()`](https://julianfajardo1908.github.io/tidyactuarial/reference/bond_book_value.md),
  and, with a constant law,
  [`bond_duration()`](https://julianfajardo1908.github.io/tidyactuarial/reference/bond_duration.md)
  and
  [`bond_convexity()`](https://julianfajardo1908.github.io/tidyactuarial/reference/bond_convexity.md);

- equivalent rates:
  [`interest_equivalents()`](https://julianfajardo1908.github.io/tidyactuarial/reference/interest_equivalents.md).

**Precedence.** An argument written in the call wins over the contract,
and the contract wins over the default of the function. With a constant
law, writing only `i` in the call keeps the `i_type` and `m` of the
contract. The rate of a law with `breaks` cannot be replaced in the
call; create another contract. Terms that were not declared are not
transferred.

**Units.** `n` and `h` are always years. The amortization functions
count `n` in periods, so a declared term becomes `n * k` periods; an `n`
written in their call is still a number of periods. Bond coupons are
contractual amounts: the contract supplies the yield law, never the
coupon rate.

With a law by intervals there is no single annual rate. Tidy outputs of
the annuity functions report `i_type = "piecewise"`, the constant force
equivalent over the payment term, and no rate per period. Cash-flow
functions report the constant force equivalent for each valued interval.

## See also

[`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md)
for contracts that depend on survival.

## Examples

``` r
# The same assumptions in several valuations
terms <- financial_contract(
  i = 0.06, i_type = "nominal_interest", m = 12, k = 12, n = 5
)
terms
#> <financial contract>
#>   rate: 0.06 nominal_interest, m = 12
#>   n: 5 years
#>   k: 12 per year
terms |> a_angle()
#> [1] 51.72556
terms |> s_angle()
#> [1] 69.77003
terms |> amort_schedule(principal = 10000) |> head(3)
#> # A tibble: 3 × 14
#>   period ob_start interest payment extra_principal principal total_principal
#>    <int>    <dbl>    <dbl>   <dbl>           <dbl>     <dbl>           <dbl>
#> 1      1   10000      50      193.               0      143.            143.
#> 2      2    9857.     49.3    193.               0      144.            144.
#> 3      3    9713.     48.6    193.               0      145.            145.
#> # ℹ 7 more variables: cashflow <dbl>, ob_end <dbl>, i_effective_annual <dbl>,
#> #   i_effective_period <dbl>, k <int>, timing <chr>, adjust <chr>

# Classic call, same value
a_angle(n = 5, k = 12, i = 0.06, i_type = "nominal_interest", m = 12)
#> [1] 51.72556

# Rates that change by year: 1000 at the start of each month for 3 years
law <- financial_contract(
  i = c(0.05, 0.06, 0.07), breaks = 0:3, k = 12, n = 3, timing = "due"
)
1000 * a_angle(law)
#> [1] 33319.18
law |> accumulation_factor(s = 0.5, t = 2.5)
#> [1] 1.12355
```
