#' Add an insurance benefit specification to a life contract
#'
#' Adds the benefit side of a single-life or two-life insurance contract to an
#' existing [life_contract()] object. This function stores the specification
#' only; it does not calculate an actuarial present value.
#'
#' For two-life contracts, the insurance status is inferred from
#' `contract$lives`: `"joint"` becomes joint-life status and
#' `"last_survivor"` becomes last-survivor status.
#'
#' Functions that value one benefit take the only one of its kind, or the one
#' named in `component`. [premium_x()], [premium_xy()], [reserve_x()] and
#' [reserve_xy()] stop if the contract holds any other benefit and `component`
#' does not say which insurance the premium pays for; the premium that pays for
#' everything is `contract_cash_flows(contract, premium = "net")`.
#'
#' Components may be added in either order and unrelated contract fields are
#' retained. Standard finite terms must round to at least one year. Large
#' integer-valued terms, deferments and frequencies are stored as doubles when
#' outside R's integer range; feasibility of a valuation horizon is checked by
#' the consumer. Variable-benefit functions are stored without being evaluated.
#'
#' @param contract A `tidyact_life_contract` object.
#' @param type Insurance type. Single-life contracts support `"whole"`,
#'   `"term"`, `"endowment"`, and `"variable_k"`. Two-life contracts support
#'   `"whole"`, `"term"`, `"endowment"`, and `"pure_endowment"`. For one life, a
#'   pure endowment of `C` at `n` years is one survival payment:
#'   `add_annuity(benefit = C, n = 1, h = n - 1)`; its value is also
#'   `C * t_Ex(...)`.
#' @param benefit Benefit amount. For standard products, a single nonnegative
#'   numeric value. For single-life `type = "variable_k"`, a numeric vector or
#'   a function of time may be supplied.
#' @param n Insurance term in years. Use `Inf` for whole-life insurance.
#' @param h Nonnegative integer deferment period in years.
#' @param k Positive integer. Benefit frequency for single-life
#'   `type = "variable_k"`.
#' @param frac Fractional-age assumption: `"UDD"`, `"CF"`, `"CML"`, or
#'   `"Balducci"`.
#'
#' @param id Optional name for this benefit. Without it, the contract keeps one
#'   insurance and a second call replaces it, as always. With names, the
#'   contract holds several benefits.
#' @param replace Logical. Allow a new benefit to take an `id` already in use.
#'
#' @return The original contract with an `insurance` component, or with the
#'   named benefit in `components`.
#'
#' @family life-contingencies
#'
#' @md
#' @export
add_insurance <- function(
    contract,
    type = c(
      "whole",
      "term",
      "endowment",
      "pure_endowment",
      "variable_k"
    ),
    benefit = 1,
    n = Inf,
    h = 0L,
    k = 1L,
    frac = c("UDD", "CF", "CML", "Balducci"),
    id = NULL,
    replace = FALSE
) {
  if (!inherits(contract, "tidyact_life_contract")) {
    stop(
      "`contract` must be a `tidyact_life_contract` object.",
      call. = FALSE
    )
  }

  type <- match.arg(type)
  frac <- match.arg(frac)

  if (identical(frac, "CML")) {
    frac <- "CF"
  }

  is_single <- identical(contract$lives, "single")
  is_two_life <- contract$lives %in% c("joint", "last_survivor")

  if (!is_single && !is_two_life) {
    stop("Unsupported life-contract status.", call. = FALSE)
  }

  allowed_types <- if (is_single) {
    c("whole", "term", "endowment", "variable_k")
  } else {
    c("whole", "term", "endowment", "pure_endowment")
  }

  if (is_single && type == "pure_endowment") {
    stop("`type = 'pure_endowment'` is not supported for a single-life contract. Add the ",
         "survival payment with `add_annuity(benefit, n = 1, h = n - 1)`, or value it ",
         "with `t_Ex()`.", call. = FALSE)
  }

  if (!type %in% allowed_types) {
    stop(
      "`type = '", type, "'` is not supported for a ",
      if (is_single) "single-life" else "two-life",
      " contract.",
      call. = FALSE
    )
  }

  if (!is.numeric(n) ||
      length(n) != 1L ||
      is.na(n) ||
      n <= 0 ||
      (!is.infinite(n) && !is.finite(n))) {
    stop(
      "`n` must be `Inf` or a single positive finite value.",
      call. = FALSE
    )
  }

  if (type %in% c("term", "endowment", "pure_endowment") &&
      is.infinite(n)) {
    stop(
      "`n` must be finite for term, endowment, and pure endowment insurance.",
      call. = FALSE
    )
  }

  if (type != "variable_k" &&
      !is.infinite(n) &&
      (round(n) < 1 || abs(n - round(n)) > 1e-10)) {
    stop(
      "Standard insurance terms must be an integer number of years.",
      call. = FALSE
    )
  }

  if (!is.numeric(h) ||
      length(h) != 1L ||
      is.na(h) ||
      !is.finite(h) ||
      h < 0 ||
      abs(h - round(h)) > 1e-10) {
    stop("`h` must be a single nonnegative integer.", call. = FALSE)
  }

  if (!is.numeric(k) ||
      length(k) != 1L ||
      is.na(k) ||
      !is.finite(k) ||
      k < 1 ||
      abs(k - round(k)) > 1e-10) {
    stop("`k` must be a single positive integer.", call. = FALSE)
  }

  if (identical(type, "variable_k")) {
    if (!(is.function(benefit) ||
          (is.numeric(benefit) &&
           length(benefit) >= 1L &&
           all(is.finite(benefit)) &&
           all(benefit >= 0)))) {
      stop(
        "For `type = 'variable_k'`, `benefit` must be a nonnegative ",
        "numeric vector or a function of time.",
        call. = FALSE
      )
    }

    if (is.function(benefit) && is.infinite(n)) {
      stop(
        "For a functional variable benefit, `n` must be finite.",
        call. = FALSE
      )
    }
  } else {
    if (!is.numeric(benefit) ||
        length(benefit) != 1L ||
        is.na(benefit) ||
        !is.finite(benefit) ||
        benefit < 0) {
      stop(
        "For standard products, `benefit` must be a single finite ",
        "nonnegative number.",
        call. = FALSE
      )
    }
  }

  status <- if (is_single) {
    NULL
  } else if (identical(contract$lives, "joint")) {
    "joint"
  } else {
    "last"
  }

  spec <- list(
    type = type,
    benefit = benefit,
    n = if (!is.infinite(n) && type != "variable_k") {
      if (n <= .Machine$integer.max) as.integer(round(n)) else round(n)
    } else {
      n
    },
    h = if (h <= .Machine$integer.max) as.integer(round(h)) else round(h),
    k = if (k <= .Machine$integer.max) as.integer(round(k)) else round(k),
    frac = frac,
    status = status
  )

  .store_component(contract, "insurance", spec, id, replace)
}


#' Add a life-annuity benefit to a life contract
#'
#' Stores a life annuity paid while the status of an existing
#' [life_contract()] is in force. It computes no value: [annuity_x()],
#' [annuity_xy()] and [annuity_multi()] read the terms, and
#' [contract_cash_flows()] lists the payments.
#'
#' @param contract A `tidyact_life_contract` object.
#' @param benefit Annual amount: each of the `k` yearly payments is
#'   `benefit / k`. For two lives it may also be a list with the annual amounts
#'   `both`, `x_only` and `y_only`, paid according to who is alive.
#' @param n Term in years; `Inf` for a whole-life annuity. `n * k` must be an
#'   integer.
#' @param h Nonnegative integer deferment in years.
#' @param k Positive integer. Payments per year.
#' @param timing `"immediate"` or `"due"`.
#' @param woolhouse Approximation requested from [annuity_x()] or
#'   [annuity_xy()]. [contract_cash_flows()] always lists exact payments.
#' @param frac Fractional-age assumption, or `NULL` for the one recorded in the
#'   life table (`"UDD"` if there is none).
#' @param id,replace As in [add_insurance()].
#'
#' @details
#' The amount is money, as in [add_insurance()]: [annuity_x()], [annuity_xy()]
#' and [annuity_multi()] return the value of the stored `benefit` when they
#' receive the contract. With a life table they keep returning the factor of one
#' unit per year. See [payment_units].
#'
#' @return The original contract with an `annuity` component, or with the named
#'   benefit in `components`.
#'
#' @family life-contingencies
#'
#' @examples
#' lt <- data.frame(x = 60:64, lx = c(1000, 800, 600, 300, 0))
#' pension <- life_contract(lt, x = 60, i = 0.04) |>
#'   add_annuity(benefit = 1200, n = 3)
#'
#' annuity_x(pension)
#' 1200 * annuity_x(lt, x = 60, i = 0.04, n = 3)
#' contract_cash_flows(pension)
#'
#' @md
#' @export
add_annuity <- function(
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
) {
  if (!inherits(contract, "tidyact_life_contract")) {
    stop("`contract` must be a `tidyact_life_contract` object.", call. = FALSE)
  }
  timing <- match.arg(timing)
  woolhouse <- match.arg(woolhouse)
  scalar <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  states <- c("both", "x_only", "y_only")

  if (is.list(benefit)) {
    if (identical(contract$lives, "single")) {
      stop("A `benefit` by state of the lives requires a two-life contract.", call. = FALSE)
    }
    if (!setequal(names(benefit), states) || length(benefit) != 3L ||
        !all(vapply(benefit, scalar, NA))) {
      stop("A `benefit` list must contain the finite amounts `both`, `x_only` and `y_only`.",
           call. = FALSE)
    }
    if (woolhouse != "none") {
      stop("Woolhouse approximations need one `benefit` amount.", call. = FALSE)
    }
    benefit <- benefit[states]
  } else if (!scalar(benefit) || benefit < 0) {
    stop("`benefit` must be one finite nonnegative annual amount.", call. = FALSE)
  }
  if (!scalar(h) || h < 0 || h != round(h)) {
    stop("`h` must be a single nonnegative integer.", call. = FALSE)
  }
  if (!scalar(k) || k < 1 || k != round(k)) {
    stop("`k` must be a single positive integer.", call. = FALSE)
  }
  if (is.null(n)) n <- Inf
  if (!is.numeric(n) || length(n) != 1L || is.na(n) || n <= 0 ||
      (is.finite(n) && (round(n * k) < 1 || abs(n * k - round(n * k)) > 1e-10))) {
    stop("`n` must be `Inf` or a positive term containing a whole number of payments.",
         call. = FALSE)
  }
  if (!is.null(frac)) {
    frac <- match.arg(frac, c("UDD", "CF", "CML", "Balducci"))
    if (frac == "CML") frac <- "CF"
  }

  .store_component(contract, "annuity", list(
    benefit = benefit,
    n = if (is.finite(n)) round(n * k) / k else n,
    h = h,
    k = k,
    timing = timing,
    woolhouse = woolhouse,
    frac = frac
  ), id, replace)
}

# Without `id`, the historical slot of that kind is replaced.
.store_component <- function(contract, kind, spec, id, replace) {
  if (!is.logical(replace) || length(replace) != 1L || is.na(replace)) {
    stop("`replace` must be TRUE or FALSE.", call. = FALSE)
  }
  if (is.null(id)) {
    contract[[kind]] <- spec
    return(contract)
  }
  if (!is.character(id) || length(id) != 1L || is.na(id) || !nzchar(id) ||
      id %in% c("insurance", "annuity", "premium_schedule")) {
    stop("`id` must be one nonempty name other than 'insurance', 'annuity' and ",
         "'premium_schedule'.", call. = FALSE)
  }
  if (id %in% names(contract$components) && !replace) {
    stop("The contract already has a benefit named '", id,
         "'. Use another `id`, or `replace = TRUE`.", call. = FALSE)
  }
  if (is.null(contract$components)) contract$components <- list()
  contract$components[[id]] <- list(kind = kind, spec = spec)
  contract
}

# Every component as list(kind, spec), named by its identifier.
.contract_parts <- function(contract) {
  slots <- c("insurance", "annuity", "premium_schedule")
  slots <- slots[!vapply(contract[slots], is.null, NA)]
  c(stats::setNames(lapply(slots, function(kind) {
    list(kind = kind, spec = contract[[kind]])
  }), slots), contract$components)
}

# Specification that a one-benefit function must value, or NULL if none.
# `pays_all` marks premiums and reserves: a premium schedule finances the whole
# contract, so any other benefit must be left out on purpose with `component`.
# `ignored_before` marks the functions that did not read benefits up to 0.2.2.
.contract_component <- function(contract, kind, component = NULL, pays_all = FALSE,
                                ignored_before = FALSE) {
  parts <- .contract_parts(contract)
  benefits <- names(parts)[vapply(parts, function(part) part$kind != "premium_schedule", NA)]
  parts <- parts[vapply(parts, function(part) part$kind == kind, NA)]
  if (!is.null(component)) {
    if (!is.character(component) || length(component) != 1L ||
        !component %in% names(parts)) {
      stop("`component` must name one ", kind, " of the contract: ",
           if (length(parts)) paste0("'", names(parts), "'", collapse = ", ") else "it has none",
           ".", call. = FALSE)
    }
    return(parts[[component]]$spec)
  }
  if (length(parts) > 1L) {
    stop("The contract has several ", kind, " benefits (",
         paste0("'", names(parts), "'", collapse = ", "),
         "). Choose one with `component`, or list them all with `contract_cash_flows()`.",
         call. = FALSE)
  }
  if (pays_all && length(parts) && length(benefits) > 1L) {
    stop("The contract has more benefits (", paste0("'", benefits, "'", collapse = ", "),
         "), and this function values one insurance. Choose it with `component = \"",
         names(parts), "\"`, or balance the whole contract with ",
         "`contract_cash_flows(premium = \"net\")`.", call. = FALSE)
  }
  if (!length(parts)) return(NULL)
  if (ignored_before && !.reads_stored_benefit()) return(NULL)
  parts[[1L]]$spec
}

#' Contracts with insurance: transition from version 0.2.2
#'
#' @description
#' Up to version 0.2.2, [insurance_x()], [insurance_xy()] and
#' [simulate_insurance_x()] took only the life table, ages and rate from a
#' [life_contract()]: they ignored the insurance stored with [add_insurance()]
#' and valued a whole-life benefit of 1. [premium_x()], [premium_xy()],
#' [reserve_x()] and [reserve_xy()] did read it. All of them now value the
#' insurance that the contract holds.
#'
#' @details
#' The first time in a session that a stored insurance changes one of those
#' three functions, a message of class `tidyactuarial_transition` says so. The
#' option `tidyactuarial.contract_benefits` makes the choice explicit:
#'
#' * `"stored"`: value the stored insurance, without the message;
#' * `"ignored"`: the result of version 0.2.2. It is meant for finishing old
#'   scripts, not for new ones;
#' * unset (default): value the stored insurance and give the message once.
#'
#' An argument written in the call always wins, so
#' `insurance_x(contract, type = "whole", n = Inf, h = 0, benefit = 1)` gives the
#' old value without any option. Calls with a life table never change.
#'
#' @examples
#' lt <- data.frame(x = 60:64, lx = c(1000, 800, 600, 300, 0))
#' policy <- life_contract(lt, x = 60, i = 0.04) |>
#'   add_insurance(type = "term", n = 2, benefit = 1000)
#'
#' old <- options(tidyactuarial.contract_benefits = "ignored")
#' insurance_x(policy)
#' options(tidyactuarial.contract_benefits = "stored")
#' insurance_x(policy)
#' options(old)
#'
#' @family life-contingencies
#' @name contract_transition
#' @md
NULL

# Transition from 0.2.2, where some insurance functions ignored the benefit
# stored in the contract. See `?contract_transition`.
.reads_stored_benefit <- function() {
  policy <- getOption("tidyactuarial.contract_benefits")
  if (is.null(policy)) {
    rlang::inform(c(
      "The insurance stored in the contract is being valued with its type, term and benefit.",
      i = "Up to version 0.2.2 this function ignored it and valued a whole-life unit.",
      i = "See `?contract_transition` to keep the previous result or to silence this message."
    ), class = "tidyactuarial_transition", .frequency = "once",
    .frequency_id = "tidyactuarial_contract_benefits")
    return(TRUE)
  }
  if (!is.character(policy) || length(policy) != 1L || !policy %in% c("stored", "ignored")) {
    stop("Option `tidyactuarial.contract_benefits` must be 'stored' or 'ignored'.", call. = FALSE)
  }
  policy == "stored"
}

# A stored annuity is an amount of money: scale the factor of one unit per year.
.annuity_money <- function(value, benefit) {
  if (!is.data.frame(value)) return(benefit * value)
  value$benefit <- benefit
  value$unit_apv <- value$apv
  value$apv <- benefit * value$apv
  value
}


#' Add a contingent premium-payment schedule to a life contract
#'
#' Adds the premium-payment side of a single-life or two-life insurance
#' contract. The schedule defines when premiums are payable while the selected
#' life status is in force. This function stores the specification only.
#'
#' The fractional-age assumption is resolved when this component is added:
#' later replacement of the insurance component does not change this stored
#' assumption. `n_prem = NULL` remains unresolved until valuation. Finite
#' schedules must contain a finite, positive whole number of payments.
#' Large integer-valued frequencies are stored as doubles when needed.
#'
#' @param contract A `tidyact_life_contract` object.
#' @param k Positive integer. Number of premium payments per year.
#' @param timing Timing of premium payments: `"due"` or `"immediate"`.
#' @param premium_start Start of premium payments: `"issue"` or `"deferred"`.
#' @param n_prem Premium-paying term in years. Use `NULL` to infer the term
#'   from the insurance component. A fractional value is allowed when
#'   `n_prem * k` is an integer.
#' @param woolhouse Woolhouse approximation order: `"none"`, `"first"`, or
#'   `"second"`.
#' @param frac Fractional-age assumption. If `NULL`, the insurance component's
#'   assumption is used when available; otherwise `"UDD"`.
#'
#' @return The original contract with a `premium_schedule` component.
#'
#' @family life-contingencies
#'
#' @md
#' @export
add_premium_schedule <- function(
    contract,
    k = 1L,
    timing = c("due", "immediate"),
    premium_start = c("issue", "deferred"),
    n_prem = NULL,
    woolhouse = c("none", "first", "second"),
    frac = NULL
) {
  if (!inherits(contract, "tidyact_life_contract")) {
    stop(
      "`contract` must be a `tidyact_life_contract` object.",
      call. = FALSE
    )
  }

  timing <- match.arg(timing)
  premium_start <- match.arg(premium_start)
  woolhouse <- match.arg(woolhouse)

  if (!is.numeric(k) ||
      length(k) != 1L ||
      is.na(k) ||
      !is.finite(k) ||
      k < 1 ||
      abs(k - round(k)) > 1e-10) {
    stop("`k` must be a single positive integer.", call. = FALSE)
  }

  k <- if (k <= .Machine$integer.max) as.integer(round(k)) else round(k)

  if (!is.null(n_prem)) {
    if (!is.numeric(n_prem) ||
        length(n_prem) != 1L ||
        is.na(n_prem) ||
        n_prem <= 0 ||
        (!is.infinite(n_prem) && !is.finite(n_prem))) {
      stop(
        "`n_prem` must be `NULL`, `Inf`, or a single positive finite value.",
        call. = FALSE
      )
    }

    if (!is.infinite(n_prem)) {
      n_payments <- n_prem * k

      if (!is.finite(n_payments) || round(n_payments) < 1 ||
          abs(n_payments - round(n_payments)) > 1e-10) {
        stop(
          "`n_prem * k` must be a finite positive integer so that the schedule contains ",
          "a whole number of premium payments.",
          call. = FALSE
        )
      }

      n_prem <- round(n_payments) / k
    }
  }

  if (is.null(frac)) {
    assumed <- unique(unlist(lapply(.contract_parts(contract), function(part) {
      if (part$kind == "insurance") part$spec$frac
    })))
    if (length(assumed) > 1L) {
      stop("The insurance benefits use different `frac` assumptions. Supply `frac` ",
           "for the premiums.", call. = FALSE)
    }
    frac <- if (length(assumed)) assumed else "UDD"
  }

  if (!is.character(frac) ||
      length(frac) != 1L ||
      is.na(frac)) {
    stop(
      "`frac` must be `NULL` or a single character string.",
      call. = FALSE
    )
  }

  frac <- match.arg(frac, c("UDD", "CF", "CML", "Balducci"))

  if (identical(frac, "CML")) {
    frac <- "CF"
  }

  contract$premium_schedule <- list(
    k = k,
    timing = timing,
    premium_start = premium_start,
    n_prem = n_prem,
    woolhouse = woolhouse,
    frac = frac
  )

  contract
}
