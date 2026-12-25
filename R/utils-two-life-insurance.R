# Disjoint annual transitions from initially living independent lives. With
# `settled`, a certain extinction of one life ends the joint status even if the
# other table stops, still open, the year before.
.two_life_insurance_basis <- function(lt_x, lt_y, x, y, status,
                                      settled = .mortality_strict()) {
  marginal <- function(lt, age) {
    .two_life_table(lt)
    lt <- lt[order(lt$x), , drop = FALSE]
    j <- match(age, lt$x)
    if (is.na(j) || lt$lx[j] <= 0)
      stop("Issue ages must have positive `lx`.", call. = FALSE)
    counts <- lt$lx[seq.int(j, nrow(lt))]
    # A terminal p = 0 (or q = 1) declares extinction within the final year,
    # the same closure used by insurance_x(); a bare open lx column does not.
    last <- nrow(lt)
    closes <- (("px" %in% names(lt)) && isTRUE(lt$px[last] == 0)) ||
      (("qx" %in% names(lt)) && isTRUE(lt$qx[last] == 1))
    if (closes && counts[length(counts)] > 0) counts <- c(counts, 0)
    horizon <- length(counts) - 1L
    extinct <- which(counts == 0)
    extinct <- if (length(extinct)) extinct[1L] - 1L else Inf
    survival <- function(t) {
      if (t > horizon) {
        if (extinct == Inf) stop("Cannot extrapolate an open marginal table.", call. = FALSE)
        return(-Inf)
      }
      .single_life_log_ratio(counts[t + 1L], counts[1L])
    }
    dead <- function(t) {
      if (t > horizon) {
        if (extinct == Inf) stop("Cannot extrapolate an open marginal table.", call. = FALSE)
        return(0)
      }
      .single_life_log_ratio(counts[1L] - counts[t + 1L], counts[1L])
    }
    death <- function(t) {
      if (t >= horizon) {
        if (counts[length(counts)] > 0)
          stop("Cannot infer death beyond an open marginal table horizon.", call. = FALSE)
        return(-Inf)
      }
      .single_life_log_ratio(counts[t + 1L] - counts[t + 2L], counts[1L])
    }
    list(s = survival, dead = dead, death = death, horizon = horizon,
         extinct = extinct,
         closed = counts[length(counts)] == 0)
  }
  a <- marginal(lt_x, x)
  b <- marginal(lt_y, y)
  add <- function(z) {
    hi <- max(z)
    if (hi == -Inf) return(-Inf)
    hi + log(sum(exp(z - hi)))
  }
  extinct <- min(a$extinct, b$extinct)
  survival <- function(t) {
    if (status == "joint" && t >= extinct) return(-Inf)
    if (status == "joint") return(a$s(t) + b$s(t))
    add(c(a$s(t) + b$s(t), a$s(t) + b$dead(t), a$dead(t) + b$s(t)))
  }
  death <- function(t) {
    if (status == "joint" && t >= extinct) return(-Inf)
    # The joint status cannot outlive this year: all of its survivors leave.
    if (status == "joint" && t + 1 == extinct) return(survival(t))
    dx <- a$death(t)
    dy <- b$death(t)
    if (status == "joint")
      return(add(c(dx + b$s(t), a$s(t + 1) + dy)))
    add(c(dx + b$dead(t), a$dead(t) + dy, dx + dy))
  }
  joint_years <- min(a$horizon, b$horizon)
  if (settled && joint_years == extinct - 1) joint_years <- extinct
  list(survival = survival, death = death,
       complete = if (status == "last") a$closed && b$closed else joint_years >= extinct,
       horizon = if (status == "joint") joint_years else max(a$horizon, b$horizon))
}

# A pure endowment is a survival payment, not the subtraction of two APVs.
.two_life_pure_endowment <- function(lt,x,y,n,h,benefit,i,i_type,m,status) {
  tables<-if(is.data.frame(lt)) list(lt,lt) else lt
  if (!is.list(tables) || length(tables)!=2L ||
      !all(vapply(tables,is.data.frame,logical(1))))
    stop("`lt` must be one life table or a list of two.",call.=FALSE)
  state<-.two_life_insurance_basis(tables[[1]],tables[[2]],x,y,status)
  start<-state$survival(h)
  if (start == -Inf) return(0)
  if (!is.finite(h+n) || h+n>state$horizon)
    stop("Pure-endowment maturity exceeds the supported status horizon.",call.=FALSE)
  survival<-state$survival(h+n)
  basis<-.interest_basis(i_type,i,m)
  if (survival == -Inf) return(0)
  .cash_flow_value(benefit,survival-basis$growth*(h+n))
}

# A final row declaring p = 0 (or q = 1) with positive lx closes the table:
# append the implied extinct age l(omega + 1) = 0 so that annuities, premiums
# and reserves use the same terminal year as insurance_xy() and annuity_x().
# A bare open lx column is returned unchanged.
.two_life_close_table <- function(lt) {
  lt <- lt[order(lt$x), , drop = FALSE]
  last <- nrow(lt)
  closes <- (("px" %in% names(lt)) && isTRUE(lt$px[last] == 0)) ||
    (("qx" %in% names(lt)) && isTRUE(lt$qx[last] == 1))
  if (!closes || !isTRUE(lt$lx[last] > 0)) return(lt)
  .append_terminal_age(lt, 0)
}
