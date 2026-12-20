# The Logistics Hub: vier schakels, een schok bij één schakel, en hoe die door de keten gaat.
# Dynamiek van het bierspel (Sterman, 1989): elke schakel stuurt te hard bij en negeert wat al onderweg is.
# Schakel 1 = terminal (levert aan de klant), 4 = haven/vervoerder (haalt bij de bron, die altijd kan leveren).
# L = transporttijd (weken), r = hoe snel de planner zijn verwachting bijstelt,
# De planner houdt maar half rekening met wat al onderweg is (pijplijn_gewicht 0,5): dat is de fout uit het bierspel.
# a = hoe sterk een tekort in voorraad wordt rechtgezet, type = "vertraging" of "aanval",
# node = geraakte schakel, duur = weken dat die schakel niets kan versturen (vanaf week 5).
logistics <- function(L, r, a, type = "vertraging", node = 3, duur = 3,
                      weeks = 30, start = 5, vraag = 100, doel = 300, max_bestel = 500, pijplijn_gewicht = 0.5) {
  n <- 4
  S <- rep(doel, n); B <- rep(0, n); Fc <- rep(vraag, n)
  O <- matrix(vraag, n, weeks)                 # bestellingen die schakel i plaatst
  ship <- matrix(vraag, n, weeks + L + 1)      # wat bij schakel i aankomt in week t (start: pijplijn vol)
  ship[, seq_len(L + 1)] <- vraag
  back1 <- numeric(weeks)
  for (t in seq_len(weeks)) {
    shock <- duur > 0 && t >= start && t < start + duur
    D <- c(vraag, O[-n, t])                    # vraag naar schakel i = bestelling van schakel i-1 (vorige ronde)
    if (t > 1) D <- c(vraag, O[-n, t - 1])
    for (i in seq_len(n)) {
      S[i] <- S[i] + ship[i, t]
      want <- D[i] + B[i]
      out  <- if (i == node && shock) 0 else min(S[i], want)
      S[i] <- S[i] - out
      B[i] <- want - out
      if (i == node && shock && type == "aanval") B[i] <- 0   # aanval: bestellingen in deze weken gaan verloren
      if (i > 1) ship[i - 1, t + L] <- out
      Fc[i] <- Fc[i] + r * (D[i] - Fc[i])
      onderweg <- sum(ship[i, (t + 1):(t + L)])          # al besteld, nog niet binnen
      tekort <- doel - (S[i] - B[i]) - pijplijn_gewicht * (onderweg - L * vraag)
      O[i, t] <- min(max_bestel, max(0, Fc[i] + a * tekort))   # verzonnen grens: maximaal 500 per week
    }
    back1[t] <- B[1]
  }
  list(O = O, back1 = back1)
}

# Raster van alle schuifstanden; de pagina zoekt hier de juiste rij uit.
cfg <- expand.grid(L = 1:4, r = c(.2, .5, .8), a = seq(.1, .5, .1),
                   type = c("vertraging", "aanval"), node = 1:4, duur = 1:6,
                   stringsAsFactors = FALSE)
runs <- lapply(seq_len(nrow(cfg)), function(k)
  with(cfg[k, ], logistics(L, r, a, type, node, duur)))
orders <- t(vapply(runs, function(x) as.integer(round(c(t(x$O)))), integer(4 * 30)))  # rij = 4 schakels x 30 weken
cfg$piek1 <- vapply(runs, function(x) round(max(x$O[1, ])), 0)
cfg$piek4 <- vapply(runs, function(x) round(max(x$O[4, ])), 0)
cfg$dal   <- vapply(runs, function(x) round(min(x$O)), 0)
cfg$rustig <- vapply(runs, function(x) {                      # eerste week waarna alles binnen 5% van 100 blijft
  bad <- which(apply(abs(x$O - 100) > 5, 2, any)); if (length(bad)) max(bad) + 1 else 1 }, 0)
cfg$achterstand <- vapply(runs, function(x) round(max(x$back1)), 0)
cfg$id <- seq_len(nrow(cfg)) - 1
