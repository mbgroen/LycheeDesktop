# Pomoc Sklepu

## Znajdowanie i instalowanie programów
<!-- pages: picks all internet office graphics media education programming games tools -->
Sklep służy do pobierania oprogramowania. **Polecane** to krótka lista dobrych programów; grupy po lewej pokazują resztę, a *Szukaj programów…* znajduje program po nazwie lub zastosowaniu.

![Sklep z polecanymi programami](images/recommended.png)

Kliknij program, aby dowiedzieć się więcej, a potem **Zainstaluj**. **Otwórz** uruchamia zainstalowany program. Do instalacji potrzebny jest internet.

Na górze **Polecanych** jest **Aplikacja tygodnia**: co tydzień inna. Przyciskiem na karcie od razu zainstalujesz lub otworzysz program.

Od razu możesz wybrać następną aplikację: Sklep robi wszystko po kolei. Aplikacja, na którą jeszcze nie przyszła kolej, pokazuje **Czeka**; kliknij, aby ją wyjąć. Wiersz na dole mówi, co jest w toku i ile czeka; kliknięcie otwiera listę na górze strony **Zainstalowane**. Możesz zamknąć Sklep: praca trwa dalej, a gdy wszystko się skończy, przyjdzie powiadomienie. Jeśli coś się nie uda, reszta idzie dalej, a powód jest podany przy tej aplikacji. Usuwanie i aktualizacje też trafiają do kolejki; pakiet z pliku pyta o hasło i może się zacząć, gdy kolejka się skończy.

## Usuwanie programu
<!-- pages: installed lychee -->
W **Zainstalowane** są programy dodane przez Sklep, także te z pliku. Otwórz jeden, kliknij **Usuń**, a potem **Na pewno usunąć?**, aby potwierdzić. Przy każdym widać, skąd pochodzi: ze źródła oprogramowania, takiego jak Debian lub Raspberry Pi, albo z pliku.

W **Od Lychee** są programy samego Lychee Desktop, bez których można się obejść: Zdjęcia, Muzyka, Camera Studio, Pi Lab i Pit Crew. Program usunięty tutaj lub wyłączony podczas pierwszej konfiguracji zainstalujesz ponownie w tym miejscu. Potrzebne jest do tego połączenie z internetem. Twoje pliki pozostaną.

## Instalowanie pakietu z pliku
<!-- pages: file -->
Niektórzy autorzy udostępniają swój program jako plik kończący się na **.deb**. Kliknij go dwukrotnie w Plikach albo wybierz **Z pliku** w Sklepie, a potem **Wybierz plik…**.

Sklep najpierw pokazuje, co zawiera: nazwę, wersję, autora oraz co jeszcze zostanie zainstalowane lub usunięte. Potem wpisz swoje hasło i kliknij **Zainstaluj**.

- Pakiet może zmienić wszystko na twoim Pi, a Debian i Lychee go nie sprawdziły. Instaluj tylko pakiety od autorów, którym ufasz.
- Na stronie internetowej wybierz plik dla **arm64**. Plik dla **amd64** jest przeznaczony dla zwykłego PC.
- Usuwanie: otwórz go w **Zainstalowane** albo wybierz plik ponownie. Pakiet, którego nie ma w menu, też tam jest, pod własną nazwą.

## Programy z Flathuba
**Flathub** to duży zbiór programów, często prosto od producentów i nowszych niż te z Debiana. Włącz **Pokaż programy z Flathuba**, aby widzieć je wśród innych, z napisem *Flathub* i rozmiarem na karcie. Dopóki tego nie zrobisz i nie zainstalujesz żadnego, nic się stamtąd nie pobiera.

- Przełącznik jest w **Źródła oprogramowania**; ta strona pojawia się, gdy **Zaawansowane** jest włączone.
- Gdy aplikację ma i Debian, i Flathub, jest ona na liście tylko raz. Otwórz ją i wybierz w **Która wersja**. Ta z Debiana jest wybrana z góry i często mniejsza; ta z Flathuba jest często nowsza. Obie nie mają wspólnych ustawień.
- Pierwszy program przynosi też części wspólne dla programów z Flathuba, często 1 GB. Sklep mówi z góry, ile to jest i czy jest miejsce.
- Otwórz program, aby zobaczyć, czy Flathub sprawdził, kto go zrobił, i czego może używać, na przykład Twoich plików lub internetu.
- Programy są tylko dla Ciebie, nie dla innych osób na tym Pi, i nie wymagają hasła.
- Gdy usuniesz program, jego ustawienia zostaną, chyba że wybierzesz inaczej. Wspólne części, których nie potrzebuje żaden inny program, też można usunąć.

## Druk 3D z OrcaSlicerem
**OrcaSlicer** robi z modelu 3D plik, który Twoja drukarka rozumie. Pochodzi z Flathuba, więc znajdziesz go dopiero, gdy włączone jest **Pokaż programy z Flathuba**; wtedy jest też wśród polecanych programów. Nazwy przycisków są tu po angielsku.

1. Za pierwszym razem pyta o certyfikaty SSL: wybierz **Yes**. Potem wybierz region, drukarkę (na przykład *Bambu Lab*) i filament. *Bambu Network plug-in* nie jest potrzebny.
2. W Plikach kliknij dwukrotnie plik STL, 3MF lub STEP i kliknij **Slice plate**.
3. Kliknij strzałkę obok **Print plate**, wybierz **Export plate sliced file** i kliknij przycisk. Zapisz plik na pendrivie. Włóż go do drukarki i wybierz plik na jej ekranie.

- Drukarka Bambu Lab czyta pendrive z FAT32 lub exFAT. Programem Dyski możesz go tak sformatować.
- Wysyłanie prosto z Pi do drukarki Bambu Lab nie jest możliwe: Bambu Lab wymaga do tego Bambu Connect, którego jeszcze nie ma dla Linuksa (styczeń 2027). Użyj pendrive’a albo otwórz plik na komputerze z Bambu Studio.

## Aktualizacje
<!-- pages: updates -->
Tu jest wszystko, co można zaktualizować: Twoje aplikacje, system, Lychee Desktop i **program rozruchowy** (program startowy Pi).

![Strona Aktualizacje](images/updates.png)

- **Aktualizuj wszystko** instaluje wszystko.
- **Instaluj aktualizacje automatycznie** robi to codziennie w tle. Program rozruchowy aktualizuje się tylko przez *Aktualizuj wszystko*.
- Czasem Sklep prosi, aby **uruchomić Pi ponownie** i dokończyć.
- Jeśli Pi zapomina zmiany przy każdym uruchomieniu (Ustawienia → Start i szybkość), aktualizacje czekają, aż to wyłączysz.

## Wszystkie pakiety
<!-- pages: packages -->
Dla chętnych: włącz **Zaawansowane** u dołu po lewej, aby szukać we wszystkich pakietach, także tych, które nie są programami, jak biblioteki i narzędzia terminala. Na co dzień nie jest to potrzebne.

## Źródła oprogramowania
<!-- pages: sources -->
Także w **Zaawansowane**: **Źródła oprogramowania** pokazuje, skąd pochodzą programy i aktualizacje. Przy tych, których Lychee potrzebuje, jest napis **Wymagany**; pozostałe można wyłączyć.

**Opcje**, przy Debianie i Raspberry Pi, włączają lub wyłączają części tych źródeł: dodatkowe oprogramowanie, aktualizacje pośrednie, aktualizacje testowe i kod źródłowy. Przy każdej jest napisane, do czego służy. Gdy **Kod źródłowy** jest włączony, `apt source nazwa` w Terminalu pobiera kod źródłowy pakietu. To, czego potrzebuje każde Pi, jest zawsze włączone.

Niektórzy producenci mają własne źródło, dzięki czemu ich program też dostaje aktualizacje:

1. Znajdź na stronie producenta, jak zainstalować program w **Debianie**, i skopiuj wiersze do terminala.
2. Wybierz **Dodaj źródło…**, wklej je i kliknij **Sprawdź**. Sklep tylko je czyta i niczego nie uruchamia.
3. Sklep pokazuje, czyje to źródło i ile ma pakietów. Wpisz hasło i kliknij **Dodaj**. Potem zainstaluj program po nazwie.

- Kto prowadzi źródło, może zmienić wszystko na Twoim Pi, także przy każdej późniejszej aktualizacji. Dodawaj tylko źródła producentów, którym ufasz.
- **Usuń** usuwa źródło dodane tutaj. To, co z niego zainstalowano, zostaje, ale nie dostaje już aktualizacji.
