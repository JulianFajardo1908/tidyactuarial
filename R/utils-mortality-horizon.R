# Single internal reading of where the mortality information of a table ends.
#
# Three situations must not be confused:
#   * extinction that is known: a zero `lx`, or a terminal `px = 0` / `qx = 1`;
#   * survivors known one year past the last age: a terminal 0 < px <= 1;
#   * an open table: positive survivors and nothing said about what follows.
# Columns are the evidence. The `closed` attribute alone is not used, because
# subsetting rows of a closed table keeps the attribute but not the closure.

#' Open life tables and the mortality horizon
#'
#' @description
#' A life table is *closed* when its columns record extinction: a zero `lx`,
#' or a terminal `px = 0` or `qx = 1`. It is *open* when it ends with
#' positive survivors and no terminal probability. Mortality after the last
#' age of an open table is unknown; it is neither zero survival nor certain
#' death.
#'
#' @details
#' By default the package keeps its documented historical conventions, which
#' differ between functions, and gives a warning when a result depends on what
#' happens after the last age of an open table:
#'
#' * [annuity_x()], [insurance_x()], [premium_x()], [reserve_x()] and
#'   [commutation_table()] close an open table one year after its last age;
#' * [t_px()], [t_qx()], [t_pxy()], [e_x()], [e_xy()], [annuity_xy()] and
#'   [annuity_multi()] truncate at the last age, so their whole-life results
#'   are restricted to the observed ages;
#' * [insurance_xy()], [premium_xy()], [reserve_xy()] and
#'   [insurance_variable_k()] refuse to go beyond the observed ages;
#' * [apv_life_flow()] returns missing contributions for unknown intervals;
#' * [simulate_insurance_x()] and [simulate_annuity_x()] refuse a whole-life
#'   simulation on an open table and use a recorded terminal probability.
#'
#' The warning does not change any number and appears once per call. Results that
#' need only the observed ages give none, and neither do tables that record
#' their closure, such as [soa08lt]. To accept the conventions without warnings,
#' set `options(tidyactuarial.mortality_horizon = "compatible")`.
#'
#' Setting `options(tidyactuarial.mortality_horizon = "strict")` replaces them
#' by one rule for all these functions:
#'
#' * extinction is used only when the table records it, and a recorded
#'   terminal probability is always used, including within the last year;
#' * a result that would need unknown mortality is `NA` for probabilities and
#'   expectancies, and an error for valuations;
#' * known extinction settles a joint status even if the other life's table
#'   has ended, and a last-survivor status requires both. When payments are
#'   annual, the other table must reach only the year before that extinction:
#'   the joint status has survival zero from there on, whatever happens to the
#'   second life.
#'
#' [contract_cash_flows()] always applies this rule and marks as unknown the
#' payments that the tables do not determine.
#'
#' To close an open table on purpose use `lifetable(..., close = TRUE)`. To
#' value only the observed ages supply a finite `n`. Results on tables with a
#' final `lx = 0` are the same under both settings, with one exception:
#' [annuity_multi()] on a status that outlives the shortest table is refused or
#' cut at that table by default and is valued in full under `"strict"`.
#'
#' When the option is not set the results are those of `"compatible"`, with the
#' warning.
#'
#' @examples
#' open <- data.frame(
#'   x = 60:65,
#'   lx = c(100000, 99000, 97500, 95500, 93000, 90000)
#' )
#'
#' # Historical convention: everyone alive at 65 is assumed to die that year.
#' # `insurance_x()` warns about it unless the convention is chosen explicitly.
#' old <- options(tidyactuarial.mortality_horizon = "compatible")
#' insurance_x(open, x = 60, i = 0.05)
#'
#' options(tidyactuarial.mortality_horizon = "strict")
#'
#' # The five observed years can be valued; the whole life cannot
#' insurance_x(open, x = 60, i = 0.05, n = 5, type = "term")
#' try(insurance_x(open, x = 60, i = 0.05))
#' t_px(open, x = 60, t = c(5, 6))
#'
#' # The same table closed explicitly
#' closed <- lifetable(x = open$x, lx = open$lx, close = TRUE)
#' insurance_x(closed, x = 60, i = 0.05)
#'
#' options(old)
#'
#' @family life-contingencies
#' @name mortality_horizon
#' @md
NULL

.mortality_strict <- function() {
  policy <- getOption("tidyactuarial.mortality_horizon", "compatible")
  if (!is.character(policy) || length(policy) != 1L ||
      !policy %in% c("compatible", "strict")) {
    stop("Option `tidyactuarial.mortality_horizon` must be 'compatible' or ",
         "'strict'.", call. = FALSE)
  }
  identical(policy, "strict")
}

# Terminal one-year survival probability recorded in the last row, or NA.
.terminal_survival <- function(lt) {
  last <- which.max(lt$x)
  if ("px" %in% names(lt) && !is.na(lt$px[last])) return(lt$px[last])
  if ("qx" %in% names(lt) && !is.na(lt$qx[last])) return(1 - lt$qx[last])
  NA_real_
}

# Append the age following the last one; every other column is missing there.
.append_terminal_age <- function(lt, survival) {
  last <- nrow(lt)
  kept <- attributes(lt)
  kept <- kept[setdiff(names(kept), c("names", "row.names", "class"))]
  extra <- lt[last, , drop = FALSE]
  for (column in names(extra)) extra[[column]] <- extra[[column]][NA_integer_]
  extra$x <- lt$x[last] + 1
  if ("lx" %in% names(lt)) extra$lx <- lt$lx[last] * survival
  out <- rbind(lt, extra)
  rownames(out) <- NULL
  for (a in names(kept)) attr(out, a) <- kept[[a]]
  out
}

# `table` ends at the last age whose survivors are known; `closed` says that
# they are zero there (or, without `lx`, that a zero survival was recorded).
.mortality_horizon <- function(lt) {
  lt <- lt[order(lt$x), , drop = FALSE]
  last <- nrow(lt)
  has_lx <- "lx" %in% names(lt)
  if (has_lx && isTRUE(lt$lx[last] == 0)) return(list(table = lt, closed = TRUE))
  p <- .terminal_survival(lt)
  if (is.na(p)) return(list(table = lt, closed = FALSE))
  list(table = .append_terminal_age(lt, p), closed = p == 0)
}

.stop_open_table <- function(what) {
  stop(what, " needs mortality beyond the last age of an open life table. ",
       "Close the table explicitly with `lifetable(..., close = TRUE)`, extend ",
       "it, or request a finite term inside the observed ages. ",
       "See `?mortality_horizon`.", call. = FALSE)
}

# Is the table open? Same evidence as `.mortality_horizon()`, without a copy.
.open_life_table <- function(lt) {
  last <- which.max(lt$x)
  !isTRUE(lt$lx[last] == 0) && !isTRUE(.terminal_survival(lt) == 0)
}

# Years that the default conventions really follow from `age`: up to the last
# age of an open table and to the extinction of a closed one.
.followed_years <- function(lt, age) {
  ends <- .mortality_horizon(lt)
  c(horizon = max(if (ends$closed) ends$table$x else lt$x) - as.double(age),
    closed = ends$closed)
}

# Results keep the historical conventions, but say so once per call made by the
# user, also when one function values its parts with others. Setting the option,
# to either value, is an explicit choice and gives no warning.
.warn_open_table <- function(what) {
  if (!is.null(getOption("tidyactuarial.mortality_horizon"))) return(invisible(NULL))
  package <- environment(.warn_open_table)
  for (j in seq_len(sys.nframe())) {
    if (identical(environment(sys.function(j)), package)) break
  }
  user_call <- sys.frame(j)
  if (exists(".open_table_warned", envir = user_call, inherits = FALSE)) {
    return(invisible(NULL))
  }
  assign(".open_table_warned", TRUE, envir = user_call)
  warning(what, " depends on mortality after the last age of an open life ",
          "table, which is unknown. The value uses the historical convention of ",
          "the function, which counts no survivors beyond the end of the table. ",
          "Close the table with `lifetable(..., close = TRUE)`, extend it, or ",
          "request a finite term inside the observed ages. ",
          "See `?mortality_horizon`.", call. = FALSE)
}

# Can occupation of a two-life status be followed up to time `t` (NA = for
# life)? `horizon` and `closed` describe each marginal table. Occupation is
# needed only at multiples of `grid` years (0 = at every instant): the last
# multiple before a certain extinction is the last one that can be positive.
.two_life_horizon_known <- function(horizon, closed, status, t = NA_real_, grid = 0) {
  if (is.na(t)) t <- Inf
  if (status == "last") return(all(closed | horizon >= t))
  ended <- if (any(closed)) min(horizon[closed]) else Inf
  all(closed | horizon >= min(t, ended - grid))
}

# Does an annuity on two lives need survival after the end of an open table?
# Its expected payment is a linear combination of the survival of x, of y and of
# both, with the given `amounts`. `last_payment` is infinite for life; `step`
# separates payments (0 when a value at the end of the term is used too).
.annuity_needs_open_table <- function(ends, amounts, last_payment, step, due) {
  horizon <- ends[, "horizon"] + 1e-9 # payment dates carry rounding
  closed <- ends[, "closed"] == 1
  unknown <- !closed & horizon < last_payment
  # For life, a joint annuity stops at the shorter table and leaves out the
  # payment due at its last age, which the extinction of the other life allows.
  only_both <- all(amounts[1:2] == 0)
  grid <- if (only_both && due && is.infinite(last_payment)) 0 else step
  any(amounts[1:2] != 0 & unknown) ||
    (amounts[3] != 0 &&
       !.two_life_horizon_known(horizon, closed, "joint", last_payment, grid))
}
