# Draait met: Rscript tests/truckfactory.R   (vanuit simulaties/)
source("R/truckfactory.R")

# 1. geen fouten, geen veranderingen: geen gebrekkige wagens, geen stilstand, alleen controlekosten
r <- truck(0, 0, 5, .8)
stopifnot(r["defects"] == 0, r["stops"] == 0, r["open"] == 0, r["cost"] == (days %/% 5) * 3)

# 2. elke dag controle en altijd vinden, geen veranderingen: kosten zijn precies nawerk + stilstand + controles
r <- truck(.05, 0, 1, 1)
stopifnot(abs(r["cost"] - (r["defects"] + 50 * r["stops"] + 60 * 3)) < 1e-6, r["open"] == 0)
stopifnot(abs(r["defects"] - 20 * 60 * .05) < 4 * 20 * sqrt(60 * .05 * .95 / runs))     # ~60 wagens, binnen 4 standaardfouten

# 3. meer fouten geven nooit minder gebrekkige wagens (zonder veranderingen is dit exact, door gedeelde toevalsgetallen)
d <- sapply(0:8, function(w) truck(w / 100, 0, 5, .8)["defects"]); stopifnot(all(diff(d) >= 0))

# 4. met veranderingen: meer kans op veranderen geeft nooit minder gebrekkige wagens bij nooit controleren (k = 61)
d <- sapply(0:5, function(tt) truck(.02, tt / 100, 61, .8)["defects"]); stopifnot(all(diff(d) >= 0))

# 5. niet controleren (k = 61): alles blijft open, nooit stilstand
r <- truck(.05, .02, 61, 1); stopifnot(r["stops"] == 0, r["open"] > .9)

# 6. een vroege vangst kost gemiddeld minder dan een late (bij gewone instellingen)
r <- truck(.02, .01, 10, .8); stopifnot(r["early"] > 0, r["late"] > r["early"])

# 7. de tabel is compleet
stopifnot(nrow(tf) == 9 * 6 * 15 * 6, !anyNA(tf), all(tf$cost >= 0))
cat("truckfactory: alle tests geslaagd\n")
