````markdown
# Git + GitHub w RStudio (Posit IDE) — instrukcja dla studentów

Ta instrukcja pokazuje, jak **zainstalować Git**, **podłączyć go do RStudio** i **sklonować repozytorium z GitHub**. Wszystko robimy z poziomu RStudio (menu + Console/Terminal), z jednym wyjątkiem: **Git jest programem systemowym**, więc jego instalacja może otworzyć instalator/okno systemowe.

---

## Wymagania
- Zainstalowane **R** i **RStudio / Posit IDE**
- Konto na **GitHub**
- Dostęp do internetu

---

## 1) Instalacja Gita

### Windows
1. Otwórz **RStudio → Console** i uruchom:
   ```r
   utils::browseURL("https://git-scm.com/download/win")
````

2. Pobierz i zainstaluj **Git for Windows** (instalator może otworzyć osobne okno).
3. Wróć do RStudio.

### macOS

Najczęściej Git jest dostępny po zainstalowaniu narzędzi deweloperskich:

1. **RStudio → Tools → Terminal → New Terminal**
2. Wpisz:

   ```bash
   git --version
   ```
3. Jeśli system zaproponuje instalację narzędzi (Command Line Tools) — zaakceptuj.

### Linux (Ubuntu/Debian)

1. **RStudio → Tools → Terminal → New Terminal**
2. Wpisz:

   ```bash
   sudo apt update
   sudo apt install git
   git --version
   ```

---

## 2) Podłączenie Gita do RStudio

1. Wejdź w **Tools → Global Options → Git/SVN**
2. Sprawdź pole **Git executable**:

   * jeśli jest `(none)` → kliknij **Browse** i wskaż plik `git` / `git.exe`
3. Zrestartuj RStudio
   (często dopiero po restarcie pojawia się zakładka **Git**).

**Szybka weryfikacja (Terminal w RStudio):**

```bash
git --version
```

---

## 3) Pobranie repozytorium z GitHub (klonowanie)

1. Na GitHub wejdź do repozytorium → **Code** → skopiuj URL (HTTPS lub SSH).
2. W RStudio:

   * **File → New Project → Version Control → Git**
   * wklej **Repository URL**
   * wybierz folder docelowy
   * kliknij **Create Project**

Po utworzeniu projektu:

* repozytorium jest pobrane na dysk,
* otwiera się plik `.Rproj`,
* w RStudio pojawia się panel **Git** (Commit / Pull / Push).

---

## 4) Prywatne repo i operacje Push/Pull (HTTPS): token PAT

Jeśli repo jest prywatne albo chcesz wysyłać zmiany na GitHub, najprościej użyć HTTPS + **Personal Access Token (PAT)**.

W **Console** w RStudio uruchom:

```r
install.packages(c("usethis", "gitcreds"))

usethis::create_github_token()  # otworzy stronę tworzenia PAT w przeglądarce
gitcreds::gitcreds_set()        # zapisze token (wklej token, gdy poprosi)
```

Potem używaj w RStudio:

* **Git → Pull** (pobierz zmiany)
* **Git → Commit** (zapisz lokalnie)
* **Git → Push** (wyślij na GitHub)

> Uwaga: **nie wklejaj tokenu do plików projektu** ani do `README`. Token ma być zapisany w magazynie poświadczeń, nie w repo.

---

## 5) Typowy problem: `main` vs `master`

Jeśli zobaczysz błąd, że na GitHub domyślną gałęzią jest `main`, a lokalnie masz `master`, uruchom w konsoli R:

```r
usethis::git_default_branch_rediscover()
```

To zsynchronizuje domyślną gałąź w repozytorium lokalnym z tą na GitHub.

---

## 6) Checklista (gdy coś nie działa)

* [ ] `git --version` działa w **Terminalu** w RStudio
* [ ] **Tools → Global Options → Git/SVN** pokazuje poprawną ścieżkę do Gita
* [ ] Repo klonujesz przez **File → New Project → Version Control → Git**
* [ ] Dla HTTPS masz ustawiony **PAT** (`gitcreds::gitcreds_set()`)

---

## Szybkie FAQ

**Czy da się zainstalować Git „jako pakiet R”?**
Nie. Git to osobny program systemowy.

**Czy muszę używać Terminala?**
Do klonowania wystarcza kreator w RStudio. Terminal przydaje się do sprawdzenia `git --version` i diagnozowania problemów.

**HTTPS czy SSH?**
Na zajęciach najprościej: **HTTPS + PAT**. SSH też jest OK, ale wymaga kluczy SSH.

---

Powodzenia i pamiętaj: **często commituj**, a przed większymi zmianami zrób **Pull**.

```
```
