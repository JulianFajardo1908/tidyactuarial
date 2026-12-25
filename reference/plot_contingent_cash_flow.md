# Plot discrete life-contingent cash flows

Separates contractual amounts, unconditional payment probabilities,
expected cash flows and actuarial present-value contributions in
editable panels. Consumes the payment-level output of
[`apv_life_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/apv_life_flow.md)
without recomputing mortality, dates or interest, or an explicitly
specified event table.

## Usage

``` r
plot_contingent_cash_flow(
  .data,
  view = c("all", "contractual", "probability", "expected", "pv"),
  title = NULL,
  subtitle = NULL,
  x_label = NULL,
  show_labels = TRUE,
  label_size = 3.2,
  label_digits = 2L,
  label_format = c("auto", "full", "compact"),
  currency = "",
  col_inflow = "#1B9E77",
  col_outflow = "#D95F02",
  date_labels = "%Y-%m-%d",
  by_component = FALSE
)
```

## Arguments

- .data:

  A nonempty data frame or tibble. Supply an
  [`apv_life_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/apv_life_flow.md)
  result, a
  [`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md)
  result, a
  [`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md)
  whose payments are all resolved, or columns `t`, `cf`, `probability`,
  `discount` and `event`. Optional `date` supplies the horizontal
  calendar axis. Optional `expected_cf` and `pv` are reused after
  consistency checks.

- view:

  One of `"all"`, `"contractual"`, `"probability"`, `"expected"`, or
  `"pv"`. The default shows four panels with separate vertical scales.

- title, subtitle:

  Optional plot title and subtitle.

- x_label:

  Optional horizontal axis label.

- show_labels:

  Logical. Show amount/probability labels, omitting text that overlaps
  at rendering time. All payment rows remain in the plot.

- label_size:

  Positive text size.

- label_digits:

  Integer between 0 and 50 for monetary labels.

- label_format:

  Monetary notation: `"auto"`, `"full"`, or `"compact"`, as in
  [`plot_cash_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/plot_cash_flow.md).
  Probabilities/weights use separate unitless labels.

- currency:

  Monetary prefix; never applied to probabilities, weights or premium
  factors.

- col_inflow, col_outflow:

  Colors for positive and negative monetary flows.

- date_labels:

  Calendar label format for
  [`ggplot2::scale_x_date()`](https://ggplot2.tidyverse.org/reference/scale_date.html).

- by_component:

  Logical. Draw each `component_id` of
  [`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md)
  in its own column of panels. The unnamed components are titled
  "Insurance", "Annuity" and "Premiums"; an `id` is shown as written.

## Value

An editable `ggplot2` object. Its tibble `data` has one row per payment
per selected measure: `row`, `t`, `x`, `event`, `measure`, `value`,
`plot_value`, `label` and `x_plot`. `value` retains original units;
extreme monetary panels use scaled `plot_value` with the power of ten in
the panel title. `x_plot` is the drawn position, equal to `x` unless
several rows share a date.

## Details

For a binary payment event \\E_j\\, contractual signed amount \\C_j\\,
payment date \\t_j\\ and deterministic discount \\d_j\\, the panels show
\$\$C_j,\quad p_j=P(E_j),\quad C_jp_j,\quad C_jp_jd_j.\$\$ Probabilities
are unconditional relative to the common initial actuarial state, not
conditional annual mortality rates. For survival payments,
\\p_j={}\_{t_j}p_x\\. For death in \\(a,b\]\\,
\\p_j={}\_ap_x-{}\_bp_x={}\_ap_x\\{}\_{b-a}q\_{x+a}\\. A benefit payable
at the end of that interval is discounted to its payment date, not the
exact time of death. Continuous death-time benefits require a different
model.

In explicit event tables, `event` contains `"survival"`,
`"death_interval"` or `"certain"` (the last requires probability one).
Interval probabilities must be supplied; the plot never differences
arbitrary rows of a stream. Rows may represent different events at the
same date, as the death benefit and the survival benefit in the last
year of an endowment. They are never added or netted: their stems are
drawn side by side around the common date, from left to right in the
order of the rows, and the caption says so. Only the drawing moves; `t`
and `x` keep the payment date. Negative amounts denote outflows.

For new
[`apv_life_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/apv_life_flow.md)
results, contingency metadata distinguishes binary survival from a
reversionary expected benefit fraction. For the latter, `surv_prob` is
\\P(\text{all alive})+\alpha P(\text{some but not all alive})\\, not
generally a probability: the second panel is labeled **Expected benefit
fraction**. Results lacking metadata use the conservative label
**Payment weight**; no event is inferred from column names alone.
Explicit tables can use `event = "weighted"` for such finite multipliers
as well.

A
[`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md)
with benefits is listed by
[`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md)
and then plotted; the plot itself computes no probability or discount.
[`insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_x.md)/[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md)
return aggregate values, not payments, and cannot be plotted. Monetary
payments and unresolved premiums, which are factors per unit of annual
premium, never share a plot: resolve them with
`contract_cash_flows(premium = "net")` or with an amount, or keep only
some components. Premiums alone are drawn as factors: the panels and the
subtitle say so, without currency or cash-flow colors. An explicit table
can do the same with a column `unit` equal to `"factor"`. Tables with
unknown probabilities are refused.

**Subtitle.** It says "Total APV" unless the attributes of
[`contract_cash_flows()`](https://julianfajardo1908.github.io/tidyactuarial/reference/contract_cash_flows.md)
or
[`apv_life_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/apv_life_flow.md)
show that the rows are only a part: some probability was unknown, some
component was left out, or the sum differs from the recorded total.
Tables that lost those attributes cannot be recognized. A total that is
only the rounding left by amounts that balance is reported as such, with
its computed value, and never as an exact zero.

All required numeric values must be finite, with nonnegative `t` and
`discount`, and probabilities in \\\[0,1\]\\ for binary events. Missing
or inconsistent rows are rejected, never silently removed. Supplied
expected amounts and PVs must agree with the identities to relative
tolerance 1e-10; they are retained, not replaced. The plot always sums
the displayed contributions; cached attributes only decide how that sum
is named. Calendar dates and stored `t` are retained; in particular
[`apv_life_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/apv_life_flow.md)
uses actual days/365.25. All rows must share a valuation origin and
monetary unit.

## See also

[`plot_cash_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/plot_cash_flow.md),
[`apv_life_flow()`](https://julianfajardo1908.github.io/tidyactuarial/reference/apv_life_flow.md),
[`life_contract()`](https://julianfajardo1908.github.io/tidyactuarial/reference/life_contract.md),
[`insurance_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/insurance_x.md),
[`annuity_x()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_x.md)

## Examples

``` r
lt <- tibble::tibble(x = 60:64, lx = c(1000, 800, 600, 300, 0))
apv_life_flow(lt, ages = 60, t = 1:3, cf = rep(1200, 3), i = 0.04) |>
  plot_contingent_cash_flow(currency = "$")


# Three-year term insurance, paid at each year-end of death.
# P(j-1 < T <= j) = (l[x+j-1] - l[x+j]) / l[x], not q[x+j-1].
death_flows <- tibble::tibble(
  t = 1:3, cf = rep(10000, 3),
  probability = c(200, 200, 300) / 1000,
  discount = 1.04^-(1:3), event = "death_interval"
)
death_flows |> plot_contingent_cash_flow(currency = "$")

death_flows |> plot_contingent_cash_flow(view = "pv") +
  ggplot2::labs(title = "Term insurance: contributions to APV")


# From the contract to the plot
life_contract(lt, x = 60, i = 0.04) |>
  add_insurance(type = "endowment", n = 3, benefit = 10000) |>
  add_premium_schedule() |>
  contract_cash_flows(premium = "net") |>
  plot_contingent_cash_flow(view = "expected", by_component = TRUE)
```
