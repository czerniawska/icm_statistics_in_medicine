###############################################################################
# WYKŁAD / ZAJĘCIA 1 (90 min) 
#
# Co tu jest:
#  A) Setup projektu i pakietów
#  B) Generowanie danych (macierz geny x próbki + metadane) i zapis CSV
#  C) Import i podstawowe kontrole jakości (QC)
#  D) EDA na jednym genie (statystyki + wykresy)
#  E) "Problem normalności": histogramy i QQ-plot w grupach (+ uwagi)
#  F) SD vs SE + przedziały ufności dla średniej w grupach
#  G) Centralne Twierdzenie Graniczne (CTG) + wariancja średniej (symulacja)
#  H) Wielkość efektu + CI dla różnicy średnich (na przykładzie genu)
#  I) Moc testu (intuicja) — symulacja mocy vs N i efekt

###############################################################################
# A) SETUP 
###############################################################################

# Pakiety: używamy tidyverse (dplyr, ggplot2, readr, tidyr, purrr)
# Instalacja jest jednorazowa. Na zajęciach zwykle już jest zrobiona.
# install.packages("tidyverse")

library(tidyverse)

# Drobne ustawienie: nie chcemy automatycznej zamiany tekstów na faktory
options(stringsAsFactors = FALSE)

# Tworzymy foldery, jeśli ich nie ma (przy pracy w projekcie RStudio)
dir.create("R", showWarnings = FALSE)
dir.create("data", showWarnings = FALSE)


###############################################################################
# B) GENEROWANIE DANYCH 
###############################################################################

set.seed(123)

n_samples <- 24   # liczba próbek (obserwacji)
n_genes   <- 100  # liczba genów (cech)

# Metadane próbek: każda próbka ma ID i cechy kategoryczne
metadata <- tibble(
  sample_id = sprintf("S%02d", 1:n_samples),
  group     = rep(c("Control", "Treatment"), each = n_samples/2),
  sex       = sample(c("F", "M"), n_samples, replace = TRUE),
  batch     = sample(c("B1", "B2"), n_samples, replace = TRUE)
) %>%
  mutate(
    # jawnie ustawiamy faktory (ważne dla kolejności poziomów i wykresów)
    group = factor(group, levels = c("Control", "Treatment")),
    sex   = factor(sex),
    batch = factor(batch)
  )

# Lista genów
genes <- sprintf("gene_%03d", 1:n_genes)

# "Bazowy" poziom ekspresji w log2 dla każdego genu:
# To symuluje, że różne geny mają różne typowe poziomy.
baseline <- rnorm(n_genes, mean = 8, sd = 1)

# Wybieramy 10 genów, które będą miały "efekt grupy" (Treatment wyżej).
de_genes <- genes[1:10]
group_effect <- ifelse(genes %in% de_genes, 0.8, 0)  # +0.8 log2 to ~1.74x w skali liniowej

# Budujemy macierz ekspresji: geny x próbki
# Dla każdej próbki generujemy wektor długości n_genes.
expr_mat <- map_dfc(metadata$group, function(g) {
  # mean (mu) dla każdego genu zależy od tego, czy próbka jest Treatment
  mu <- baseline + ifelse(g == "Treatment", group_effect, 0)
  
  # Dodajemy szum pomiarowy (SD=0.6 w log2) — im większy, tym trudniej wykryć efekt.
  tibble(expr = rnorm(n_genes, mean = mu, sd = 0.6))
})

# Nazwy kolumn w macierzy to sample_id
colnames(expr_mat) <- metadata$sample_id

# Wersja "wide": pierwsza kolumna gene_id, potem kolumny próbek
expr <- bind_cols(tibble(gene_id = genes), expr_mat)

# Wersja "long": jedna obserwacja = (gen, próbka) z dołączonymi metadanymi
expr_long <- expr %>%
  pivot_longer(-gene_id, names_to = "sample_id", values_to = "expr_log2") %>%
  left_join(metadata, by = "sample_id")

# Zapis do CSV (żeby import/QC był realistyczny)
write_csv(metadata,  "data/metadata.csv")
write_csv(expr,      "data/expression.csv")
write_csv(expr_long, "data/expression_long.csv")


###############################################################################
# C) IMPORT + QC 
###############################################################################
# Cel: pokazać "higienę danych" — typy, braki, spójność identyfikatorów

metadata_i <- read_csv("data/metadata.csv", show_col_types = FALSE) %>%
  mutate(
    group = factor(group, levels = c("Control", "Treatment")),
    sex   = factor(sex),
    batch = factor(batch)
  )

expr_i <- read_csv("data/expression.csv", show_col_types = FALSE)

expr_long_i <- read_csv("data/expression_long.csv", show_col_types = FALSE) %>%
  mutate(
    group = factor(group, levels = c("Control", "Treatment")),
    sex   = factor(sex),
    batch = factor(batch)
  )

# Szybki podgląd struktury
glimpse(metadata_i)
glimpse(expr_i)
glimpse(expr_long_i)

# 1) Kontrola: sample_id unikalne?
stopifnot(n_distinct(metadata_i$sample_id) == nrow(metadata_i))
stopifnot(!anyDuplicated(metadata_i$sample_id))

# 2) Braki danych
sum(is.na(metadata_i))
sum(is.na(expr_i))
sum(is.na(expr_long_i))

# 3) Spójność: czy próbki w metadanych pokrywają się z kolumnami w macierzy?
missing_in_expr <- setdiff(metadata_i$sample_id, colnames(expr_i))
extra_in_expr   <- setdiff(colnames(expr_i)[-1], metadata_i$sample_id)  # -1 bo gene_id

missing_in_expr
extra_in_expr

stopifnot(length(missing_in_expr) == 0)
stopifnot(length(extra_in_expr) == 0)

###############################################################################
# D) EDA NA JEDNYM GENIE (ok. 12–15 min)
###############################################################################
# Cel: zanim testy — opis + wykresy + pytania o rozkład/outliery/różnice

gene_pick <- "gene_005"  # w symulacji ma efekt grupy (Treatment wyżej)
df_gene <- expr_long_i %>% filter(gene_id == gene_pick)

# Statystyki ogólne
df_gene %>%
  summarise(
    n = n(),
    mean = mean(expr_log2),
    median = median(expr_log2),
    sd = sd(expr_log2),
    iqr = IQR(expr_log2),
    min = min(expr_log2),
    max = max(expr_log2)
  )

# Statystyki w grupach
df_gene %>%
  group_by(group) %>%
  summarise(
    n = n(),
    mean = mean(expr_log2),
    median = median(expr_log2),
    sd = sd(expr_log2),
    iqr = IQR(expr_log2),
    .groups = "drop"
  )

# Histogram (rozkład wartości)
ggplot(df_gene, aes(x = expr_log2)) +
  geom_histogram(bins = 12) +
  labs(
    title = paste("Histogram ekspresji (log2):", gene_pick),
    x = "Ekspresja (log2)",
    y = "Liczba próbek"
  )

# Boxplot + punkty (porównanie grup + widoczność outlierów)
ggplot(df_gene, aes(x = group, y = expr_log2)) +
  geom_boxplot(outlier.shape = NA) +
  geom_jitter(width = 0.12, height = 0) +
  labs(
    title = paste("Porównanie grup dla genu:", gene_pick),
    x = "Grupa",
    y = "Ekspresja (log2)"
  )


###############################################################################
# E) "PROBLEM NORMALNOŚCI" — CO SPRAWDZAMY NAPRAWDĘ?
###############################################################################
# Nie robimy tu "egzaminu z normalności".
# Cel: nauczyć oglądać dane i rozumieć, kiedy metody oparte o średnią są wrażliwe.

# QQ-plot osobno w grupach (ocena ogonów/outlierów)
df_control   <- df_gene %>% filter(group == "Control") %>% pull(expr_log2)
df_treatment <- df_gene %>% filter(group == "Treatment") %>% pull(expr_log2)

par(mfrow = c(1,2))
qqnorm(df_control, main = "QQ-plot: Control"); qqline(df_control)
qqnorm(df_treatment, main = "QQ-plot: Treatment"); qqline(df_treatment)
par(mfrow = c(1,1))

# (Opcjonalnie) Shapiro-Wilk
# Przy większym N testy normalności łapią drobne odchylenia, a przy małym N mają niską moc.
shapiro.test(df_control)
shapiro.test(df_treatment)


# Ilustracja skośności skali liniowej (tylko dydaktyczna)
# (Ponieważ dane są w log2, "odlogowanie" da rozkład bardziej skośny)
df_gene %>%
  mutate(expr_raw_like = 2^expr_log2) %>%
  ggplot(aes(x = expr_raw_like)) +
  geom_histogram(bins = 20) +
  labs(
    title = paste("Ilustracja skośności po przejściu na skalę liniową:", gene_pick),
    x = "Skala liniowa (2^log2) — ilustracja",
    y = "Liczba próbek"
  )

###############################################################################
# F) SD vs SE + CI DLA ŚREDNIEJ W GRUPACH (ok. 10–12 min)
###############################################################################
# Kluczowe:
# - SD: zmienność obserwacji (jak różnią się próbki)
# - SE: niepewność średniej (jak precyzyjnie oszacowaliśmy średnią)
# - CI: zakres wartości średniej zgodny z danymi (w danym modelu)

tab_sd_se_ci <- df_gene %>%
  group_by(group) %>%
  summarise(
    n = n(),
    mean = mean(expr_log2),
    sd = sd(expr_log2),
    se = sd / sqrt(n),                  # SE maleje z rosnącym n
    tcrit = qt(0.975, df = n - 1),      # krytyczna wartość t dla 95% CI
    ci_low = mean - tcrit * se,
    ci_high = mean + tcrit * se,
    .groups = "drop"
  )

tab_sd_se_ci

# Wizualizacja CI dla średnich w grupach (bez "kolorowania" — default ggplot)
ggplot(tab_sd_se_ci, aes(x = group, y = mean)) +
  geom_point(size = 2) +
  geom_errorbar(aes(ymin = ci_low, ymax = ci_high), width = 0.15) +
  labs(
    title = paste("Średnia i 95% CI dla genu:", gene_pick),
    x = "Grupa",
    y = "Średnia ekspresja (log2)"
  )


###############################################################################
# G) CENTRALNE TWIERDZENIE GRANICZNE + WARIANCJA ŚREDNIEJ 
###############################################################################
# Cel: zbudować intuicję, że:
# - średnie z prób mają tendencję do normalności
# - wariancja średnich maleje ~ 1/n (stąd SE)

set.seed(1)
B <- 3000

n_small <- 5
n_big <- 50

# Rozkład mocno skośny (wykładniczy) — wygodny do pokazania CTG
means_small <- replicate(B, mean(rexp(n_small, rate = 1)))
means_big   <- replicate(B, mean(rexp(n_big, rate = 1)))

par(mfrow = c(1,2))
hist(means_small, breaks = 30, main = "Średnie z prób n=5", xlab = "średnia")
hist(means_big,   breaks = 30, main = "Średnie z prób n=50", xlab = "średnia")
par(mfrow = c(1,1))

var(means_small)
var(means_big)


###############################################################################
# H) WIELKOŚĆ EFEKTU + CI DLA RÓŻNICY ŚREDNICH (ok. 10–12 min)
###############################################################################
# Klucz: p-value samo w sobie nie mówi "ile" ani "czy ważne".
# Raport: efekt + CI + (opcjonalnie) p.

# t.test (Welch) daje:
# - p-value
# - estymaty średnich
# - 95% CI dla różnicy średnich (w standardowej konwencji)
tt <- t.test(expr_log2 ~ group, data = df_gene)
tt$p.value
tt$estimate
tt$conf.int

# Różnica średnich (Treatment - Control) liczona jawnie
summ <- df_gene %>%
  group_by(group) %>%
  summarise(n = n(), mean = mean(expr_log2), sd = sd(expr_log2), .groups = "drop")

m_control <- summ$mean[summ$group == "Control"]
m_treat   <- summ$mean[summ$group == "Treatment"]
sd_control <- summ$sd[summ$group == "Control"]
sd_treat   <- summ$sd[summ$group == "Treatment"]
n1 <- summ$n[summ$group == "Control"]
n2 <- summ$n[summ$group == "Treatment"]

diff_means <- m_treat - m_control
diff_means

# Cohen's d (standaryzowana różnica)
sd_pooled <- sqrt(((n1 - 1) * sd_control^2 + (n2 - 1) * sd_treat^2) / (n1 + n2 - 2))
cohens_d <- diff_means / sd_pooled
cohens_d


###############################################################################
# I) MOC TESTU — INTUICJA + SYMULACJA
###############################################################################
# Moc = P(wykryjemy efekt, jeśli naprawdę istnieje)
# Rośnie z większym efektem, większym n, mniejszym szumem, mniej rygorystycznym alpha.

power_ttest <- function(n_per_group, effect, sd = 1, B = 800, alpha = 0.05) {
  # B razy symulujemy dwie grupy i sprawdzamy, jak często p < alpha
  rejections <- replicate(B, {
    x1 <- rnorm(n_per_group, mean = 0, sd = sd)
    x2 <- rnorm(n_per_group, mean = effect, sd = sd)
    p <- t.test(x2, x1, var.equal = FALSE)$p.value
    p < alpha
  })
  mean(rejections)
}

Ns <- c(6, 10, 15, 25, 40)      # liczebność na grupę
effects <- c(0.3, 0.6)          # efekty (w log2)
sd_noise <- 0.6                  # szum podobny do symulacji danych

res <- expand.grid(n = Ns, effect = effects)
res$power <- mapply(power_ttest, res$n, res$effect,
                    MoreArgs = list(sd = sd_noise, B = 800, alpha = 0.05))
res

# Prosty wykres mocy (base R, bez ustawiania kolorów)
# Uwaga: dwa przebiegi (dla dwóch efektów) narysujemy liniami o różnych typach.
res_e1 <- res %>% filter(effect == effects[1]) %>% arrange(n)
res_e2 <- res %>% filter(effect == effects[2]) %>% arrange(n)

plot(res_e1$n, res_e1$power, type = "b", pch = 1, lty = 1,
     xlab = "n na grupę", ylab = "Szacowana moc",
     main = "Moc testu t: wpływ liczebności i efektu",
     ylim = c(0,1))
lines(res_e2$n, res_e2$power, type = "b", pch = 2, lty = 2)

legend("bottomright",
       legend = c(paste("efekt =", effects[1]), paste("efekt =", effects[2])),
       lty = c(1,2), pch = c(1,2), bty = "n")

