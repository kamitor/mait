# The Truck Factory: een AI stuurt de bouw van vrachtwagens aan, een mens controleert af en toe.
# Monte Carlo: 60 werkdagen, 2.000 runs per instelling, vaste seed (2026), gedeelde toevalsgetallen.
# w = kans per dag op een verkeerde beslissing (instructies in orde), t = kans per dag dat iemand de instructies verandert,
# k = om de k dagen controleert een mens, c = kans dat die controle een probleem vindt.
# Na een verandering is de foutkans 60% per dag (tot de controle het vindt). Een foute beslissing = 20 wagens met een gebrek.
# Vondst: de band staat 2 dagen stil (50 punten per dag), de instructies zijn hersteld, elke gebrekkige wagen wordt nagewerkt (1 punt)
# plus 1 punt voor elke dag dat hij er al lag (wachtkosten). Elke controle kost zelf ook 3 punten (tijd van een mens).
set.seed(2026)
runs <- 2000; days <- 60
u_change <- matrix(runif(runs * days), runs, days)
u_wrong  <- matrix(runif(runs * days), runs, days)
u_find   <- matrix(runif(runs * days), runs, days)

truck <- function(w, t, k, c, batch = 20, w_bad = 0.6, stop_days = 2, stop_cost = 50, check_cost = 3, late = 5) {
  changed <- rep(FALSE, runs)
  bad <- age <- first <- rep(0, runs)           # gebrekkige wagens nu, som van hun leeftijd (dagen), dag van eerste probleem
  has_first <- rep(FALSE, runs)
  defects <- cost <- stops <- n_early <- n_late <- cost_early <- cost_late <- rep(0, runs)
  for (d in seq_len(days)) {
    age <- age + bad                                          # elke gebrekkige wagen is een dag ouder
    newchg <- !changed & u_change[, d] < t                    # iemand verandert de instructies
    changed <- changed | newchg
    wrong <- u_wrong[, d] < ifelse(changed, w_bad, w)         # de AI beslist verkeerd
    bad <- bad + batch * wrong; defects <- defects + batch * wrong
    problem <- (changed | bad > 0)
    first[problem & !has_first] <- d; has_first <- has_first | problem
    if (d %% k == 0) {
      found <- problem & u_find[, d] < c
      ep <- bad + age + stop_cost * stop_days                 # kosten van deze vondst
      delay <- d - first
      cost <- cost + ifelse(found, ep, 0) + check_cost; stops <- stops + ifelse(found, stop_days, 0)
      e <- found & delay <= late; l <- found & delay > late
      n_early <- n_early + e; n_late <- n_late + l
      cost_early <- cost_early + ifelse(e, ep, 0); cost_late <- cost_late + ifelse(l, ep, 0)
      bad[found] <- 0; age[found] <- 0; changed[found] <- FALSE; has_first[found] <- FALSE
    }
  }
  c(defects = mean(defects), stops = mean(stops), cost = mean(cost),
    open = mean(bad > 0 | changed),                           # nog niet gevonden aan het eind
    early = if (sum(n_early)) sum(cost_early) / sum(n_early) else NA,
    late = if (sum(n_late)) sum(cost_late) / sum(n_late) else NA)
}

grid <- expand.grid(w = 0:8, t = 0:5, k = 1:15, c = seq(50, 100, 10))
res <- t(mapply(function(w, t, k, c) truck(w / 100, t / 100, k, c / 100), grid$w, grid$t, grid$k, grid$c))
tf <- data.frame(grid, round(res, 3))
tf$early[is.na(tf$early)] <- -1; tf$late[is.na(tf$late)] <- -1    # -1 = komt niet voor
