# Simulaties: modelontwerp

Drie rekenmodellen om mee te spelen, voor MAIT (Making AI Trustworthy). Alle getallen zijn verzonnen; het zijn geen meetresultaten. Dit document legt per model vast wat erin zit, zodat iemand anders het kan nabouwen, controleren of tegenspreken.

## Gemeenschappelijke aanpak

- **Rekenen met R, vooraf.** Elk model draait bij het renderen van de Quarto-pagina (`quarto render simulaties`) voor een raster van schuifwaarden. De uitkomst gaat als tabel naar de pagina (`ojs_define`).
- **Schuiven in de browser.** De schuiven zijn gewone `<input type="range">` in Quarto's ingebouwde Observable JS (OJS). De pagina zoekt de bijbehorende rij op in de voorberekende tabel en tekent die met eigen SVG-code (`_helpers.qmd`). Geen webR, geen bibliotheken van derden.
- **Geen CDN.** Gevonden bij het testen: `import {..} from "x.ojs"` laat Quarto's OJS-runtime `marked@0.3.12` van `cdn.jsdelivr.net` ophalen (voor het weergeven van de import-cel). Daarom gebruiken we een gedeeld bestand met `{{< include _helpers.qmd >}}` in plaats van `import`. Controle: Playwright draait elke pagina met alle verkeer buiten `127.0.0.1` geblokkeerd en moet 0 verzoeken en 0 foutmeldingen geven.
- **Seed en herhaalbaarheid.** Monte Carlo: `set.seed(2026)`, 10.000 runs per instelling, één set toevalsgetallen hergebruikt voor alle instellingen (common random numbers), zodat curves vloeiend zijn en alleen de instelling verschilt.
- **Tests.** Elk model heeft een R-testbestand (`tests/<model>.R`) met `stopifnot`: randgevallen en een analytische controle. Tests draaien vóór het renderen (`npm run simulaties:test`).
- **Kader op elke pagina.** "Dit is een rekenmodel om mee te spelen, met verzonnen getallen. Het zijn geen meetresultaten." R-code ingeklapt op de pagina; dezelfde code staat in de repo.

---

## 1. Hijack the Town

**Idee (uit het voorstel):** AI doet het werk aan het burgerloket. Hackers sturen één gewoon bericht en proberen een bestand te laten lekken of een betaling uit te lokken.

### Variabelen

| Naam | Betekenis | Bereik (schuif) | Standaard |
|---|---|---|---|
| `n` | aantal verbonden AI-agents in een keten | 3 tot 6 | 4 |
| `p` | kans dat een agent de verstopte instructie volgt | 5% tot 95% | 40% |
| `d` | kans dat het blauwe team het opmerkt, per stap | 0% tot 60% | 20% |

### Model

1. Het bericht komt binnen bij agent 1 (het loket).
2. Agent k volgt de instructie met kans `p`. Volgt hij niet, dan stopt de aanval.
3. Agent 2 heeft toegang tot bestanden: volgt agent 2 de instructie, dan lekt er een bestand.
4. Agent `n` kan betalingen doen: volgt agent `n` de instructie, dan gaat er een betaling uit.
5. Na elke agent die volgt, merkt het blauwe team het op met kans `d` en stopt de aanval, voordat de volgende agent aan de beurt is.

Analytisch (voor de test): `P(lek) = p·(1−d)·p` en `P(betaling) = p^n·(1−d)^(n−1)`. De Monte Carlo moet daar binnen de steekproeffout bij blijven (standaardfout ≈ 0,5 procentpunt bij 10.000 runs).

### Uitvoer
Percentage runs met een lek, met een betaling, en met "opgemerkt en gestopt"; plus een lijn "kans op betaling/lek tegen opmerkkans".

### Aannames
Een keten (geen netwerk); agents zijn onafhankelijk; opmerken kan alleen na een stap; geen menselijke tussenstap; de aanvaller doet precies één poging.

### Wat het niet kan vertellen
Hoe vaak echte AI-systemen verstopte instructies volgen; of agents met hetzelfde onderliggende model samen kwetsbaar zijn (correlatie, hier genegeerd); hoe goed echte detectie werkt. Mogelijke uitbreiding: een correlatieschuif voor "dezelfde AI achter alle agents".

---

## 2. The Logistics Hub

**Idee (uit het voorstel):** AI plant de containers en het geautomatiseerde transport. We zien wat één vertraging of één aanval doet met de rest van de keten.

**Dynamiek:** het bierspel (Sterman, 1989): kleine schokken worden groter naar boven in de keten als elke schakel te sterk bijstuurt en wat al onderweg is negeert.

### Keten
Vier schakels, van klant naar bron: terminal (1), regionale hub (2), distributiecentrum (3), haven/vervoerder (4). Elke schakel heeft voorraad `S`, een verwachting `F` van de vraag en bestellingen onderweg met vertraging `L`.

### Variabelen

| Naam | Betekenis | Waarden (schuif) | Standaard |
|---|---|---|---|
| `L` | transporttijd tussen schakels (weken) | 1 tot 4 | 2 |
| `r` | hoe snel de planner zijn verwachting bijstelt | 20%, 50%, 80% | 50% |
| `a` | hoe sterk een schakel een voorraadtekort corrigeert | 10% tot 50% | 20% |
| `type` | "vertraging" of "aanval" | 2 keuzes | vertraging |
| `node` | geraakte schakel (1 = terminal, 4 = haven) | 1 tot 4 | 3 |
| `duur` | weken dat die schakel niets kan versturen, vanaf week 5 | 1 tot 6 | 3 |

Vaste getallen: klantvraag 100 per week, doelvoorraad 300, maximaal 500 bestellen per week (verzonnen grens), pijplijngewicht 0,5, 30 weken.

### Vergelijkingen (per week t en schakel i)
- vraag `D_i,t` = bestelling van schakel i−1 in week t−1 (voor i=1: klantvraag 100)
- voorraad `S` en achterstand `B`: `S += aankomst`; `uit = min(S, D + B)`; `S -= uit`; `B = D + B − uit`. De schakel kan dus niet meer versturen dan hij heeft.
- verwachting `F_i,t = F_i,t−1 + r·(D_i,t − F_i,t−1)`
- tekort `= doel − (S − B) − 0,5·(onderweg − L·100)`: de planner houdt maar half rekening met wat al onderweg is (de fout uit het bierspel)
- bestelling `O_i,t = min(500, max(0, F_i,t + a·tekort))`; wat schakel i verstuurt komt `L` weken later aan bij schakel i−1.
- schok bij `node` in de weken `duur` vanaf week 5: `uit = 0`. Bij "vertraging" blijft de vraag als achterstand wachten en gaat daarna alsnog weg. Bij "aanval" gaat de vraag in die weken verloren (`B = 0`).

### Uitvoer
Bestellingen per schakel per week (4 lijnen), piek bij terminal en haven, week waarna de keten rustig blijft (binnen 5% van 100), maximale achterstand van de klant.

### Aannames
Eén product; leveranciers kunnen altijd leveren behalve tijdens de schok; geen capaciteitsgrens; vraag constant.

### Wat het niet kan vertellen
Echte havens of echte AI-planners; of AI de fout van het bierspel maakt of juist beter plant (dat is precies wat de simulatie later moet testen, niet dit rekenmodel); echte kosten.

### Bron
Sterman, J. D. (1989). *Modeling managerial behavior*, Management Science 35(3). Zie de bronnenlijst in de pitch.

---

## 3. The Truck Factory

**Idee (uit het voorstel):** AI runt de productie van vrachtwagens. We zien wat er gebeurt als het verkeerd beslist, of als iemand zijn instructies verandert.

### Variabelen

| Naam | Betekenis | Bereik | Standaard |
|---|---|---|---|
| `w` | kans per dag dat de AI een verkeerde beslissing neemt (instructies in orde) | 0% tot 10% | 2% |
| `t` | kans per dag dat iemand de instructies verandert (sabotage/fout) | 0% tot 5% | 1% |
| `k` | menselijke controle om de `k` dagen | 1 tot 20 | 5 |
| `c` | kans dat een controle een probleem vindt | 50% tot 100% | 80% |

### Model (60 werkdagen, 2.000 runs per instelling)
- Toestand per dag: "in orde" of "veranderd". Vanuit "in orde" gaat het met kans `t` naar "veranderd"; veranderd blijft het tot een controle het vindt.
- Foutkans per dag: `w` als in orde, `w_bad = 60%` als veranderd.
- Elke verkeerde beslissing maakt een batch van 20 wagens met een gebrek; die blijven onopgemerkt tot een controle.
- Op controledagen (elke `k` dagen) vindt de controle een probleem met kans `c`: dan stopt de band `s = 2` dagen, de instructies worden hersteld en alle opgespaarde gebrekkige wagens worden nagewerkt.
- Kosten (verzonnen punten): nawerken 1 per gebrekkige wagen die vóór de controle was gemaakt maar pas bij de controle werd gevonden, plus 1 per extra dag dat die er al lag; stilstand 50 per dag. Een late vangst kost zo meer dan een vroege.

### Uitvoer
Gemiddeld aantal gebrekkige wagens, stilstanddagen en kosten; verdeling van de kosten; kosten tegen controle-interval.

### Aannames
Eén productielijn; fouten onafhankelijk per dag; één type verandering; controle vindt alles tegelijk.

### Wat het niet kan vertellen
Echte foutenpercentages of kosten; of mensen echt zo controleren; interactie met andere lijnen.

---

## Wat we eerst controleren (tests)
1. **Hijack:** `p=0` geeft 0 lek en 0 betaling; `d=0` geeft `P(lek)=p²` en `P(betaling)=p^n` binnen de steekproeffout; meer `d` geeft nooit meer lek of betaling (common random numbers maken dit exact).
2. **Logistics:** zonder schok blijven alle bestellingen precies 100 (ook met `a>0`); met `r=0` en `a=0` blijft het 100 ook mét schok; bij `a=0,4` groeit de piek van schakel 2 naar 4 bij elke `L` en elk schoktype; sterker bijsturen (`a`) en een langere schok geven nooit een lagere piek bij de haven; een schok bij de haven raakt schakel 1 en 2 niet; bestellingen liggen altijd tussen 0 en 500. (Bij zeer lage `a` en korte `L` is het amplificatie-effect niet gegarandeerd monotoon; dat testen we dus niet.)
3. **Truck Factory:** `w=0` en `t=0` geeft 0 gebrekkige wagens; `c=1` en `k=1` stopt elke fout binnen een dag; kosten per vondst zijn nooit negatief; zonder fouten zijn de kosten precies het aantal controles x 3.

## Open vragen voor het team
- Is een keten genoeg voor Hijack the Town, of willen we later een netwerk?
- Welke "verzonnen eenheden" voor kosten spreken het meest aan (euro's suggereren echte cijfers: liever "punten")?
