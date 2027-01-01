# Pomoc: Pit Crew

## Zadawanie pytań
<!-- pages: chat -->
Wpisz pytanie na dole i naciśnij Enter; Shift+Enter zaczyna nowy wiersz. Odpowiedź pojawia się w trakcie pisania, a **Zatrzymaj** ją przerywa. Po lewej są Twoje rozmowy. **Nowa rozmowa** (Ctrl+N) zaczyna pustą; kosz usuwa rozmowę, ale pliki w Twoim folderze zostają.

## Dodawanie plików i obrazów
<!-- pages: chat -->
Kliknij spinacz, przeciągnij pliki na rozmowę albo wklej skopiowany obraz. Widzisz je nad pytaniem i możesz je usunąć krzyżykiem. Pit Crew dostaje tylko kopię tych plików, a nie folder, w którym są, i nie może ich zmienić. To, co dodasz, trafia do dostawcy modelu. Gdy usuniesz rozmowę, znikną też kopie.

## Pozwalanie
<!-- pages: chat -->
Pit Crew może tworzyć i zmieniać pliki w Twoim folderze oraz uruchamiać tam polecenia. Najpierw pyta i pokazuje dokładnie, co chce zrobić.

- **Pozwól**: tylko tym razem.
- **Zawsze pozwalaj na to w tej rozmowie**: nie pyta tu o to więcej, dopóki nie klikniesz **Pytaj znowu**.
- **Odmów**: to się nie wydarzy.

W razie wątpliwości odmów i zapytaj Pit Crew, do czego to służy.

## Opcje rozmowy
<!-- pages: options -->
Przyciskiem **Opcje** wybierasz, co obowiązuje w tej rozmowie. Nowa rozmowa zaczyna się znowu ze standardowymi ustawieniami.

- **Model**: model tej rozmowy. Nie każdy model potrafi oglądać obrazy.
- **Internet**: **Wyłączony**: nic w rozmowie nie może z niego korzystać. **Tylko rozszerzenia**: ustawienie standardowe; Pit Crew sam nie ma internetu. **Włączony**: mogą z niego korzystać także polecenia i mogłyby wysłać to, co Pit Crew może czytać. Dlatego dobrze sprawdź, o co prosi.
- **Namysł**: dłuższy pomaga przy trudnych pytaniach, ale trwa dłużej i może więcej kosztować.
- **Rozszerzenia**: które biorą udział.

Po zmianie Pit Crew znowu pyta o zgodę na to, co było zawsze dozwolone.

## Zdobycie klucza
<!-- pages: setup -->
Wybierz dostawcę i kliknij **Utwórz klucz…**. Na stronie zakładasz konto i tworzysz klucz. Skopiuj klucz, wklej go w Pit Crew i kliknij **Sprawdź i zapisz**. Nigdy nie dawaj klucza innym.

- **OpenRouter** jest darmowy: wystarczy konto. Masz około 50 pytań dziennie, a jedno zadanie może zużyć kilka. Dostawca może zmienić tę liczbę.
- **Anthropic** i **OpenAI** pobierają opłaty za to, czego używasz. Abonament na ich własną aplikację tu się nie liczy.

Darmowy model bywa zajęty lub wolny; wybierz wtedy inny. Niektóre działają tylko wtedy, gdy w ustawieniach prywatności na stronie OpenRouter pozwolisz używać swoich pytań do ich ulepszania.

## Co może zobaczyć
<!-- pages: setup -->
Pit Crew widzi tylko pliki w wybranym folderze i te, które dodasz do pytania, a nie inne Twoje pliki. Sam nie ma internetu, chyba że włączysz go dla jakiejś rozmowy. To, co czyta, jest wysyłane do dostawcy. Trzymaj więc hasła i prywatne sprawy innych osób poza tym folderem i zachowaj kopię plików, których nie możesz stracić.

## Dodawanie rozszerzenia
<!-- pages: extensions -->
Dzięki rozszerzeniu Pit Crew potrafi coś nowego. Kliknij **Dodaj rozszerzenie** i wklej to, co jego strona podaje dla innych asystentów: polecenie, adres internetowy lub fragment ustawień. Wpisz klucz, jeśli jest potrzebny, wybierz, co mu wolno, i kliknij **Sprawdź i dodaj**. Pit Crew uruchamia je raz i pokazuje, co potrafi. Jeśli to się nie uda, nic nie zostaje zapisane.

Przełącznik włącza je i wyłącza. Kliknij rozszerzenie, aby je zmienić lub usunąć. Niektóre wymagają najpierw programu: dla polecenia, które zaczyna się od `npx`, zainstaluj pakiet `npm`.

## Dodawanie pliku rozszerzenia
<!-- pages: extensions -->
Niektóre rozszerzenia to plik, który kończy się na `.mcpb`. Kliknij go dwukrotnie w Plikach albo kliknij **Dodaj rozszerzenie**, a potem **Wybierz plik…**. Widzisz, kto podaje się za autora i co ono potrafi; nikt tego nie sprawdził. Wypełnij ustawienia i kliknij **Sprawdź i dodaj**. Nowszy plik tego samego rozszerzenia zastępuje stary i zachowuje twoje ustawienia.

Potem jest to osobne rozszerzenie na liście. Kliknij **Ustawienia** obok niego, aby później zmienić jego ustawienia lub je usunąć. Sam plik nie jest już potrzebny.

Jeśli wymaga Node, Pit Crew zainstaluje go jednym kliknięciem. Niektóre pliki są tylko dla Maca lub Windows; wtedy Pit Crew o tym mówi. Gdy ustawienie prosi o ukryty plik, na przykład klucz SSH, wpisz, gdzie on jest, na przykład `~/.ssh/id_ed25519`: wtedy rozszerzenie może czytać tylko ten plik.

## Co wolno rozszerzeniu
<!-- pages: extensions -->
Rozszerzenie to program kogoś innego, dlatego jest odizolowane. Widzi tylko foldery, które wybierzesz, i korzysta z sieci tylko wtedy, gdy na to pozwolisz. Jego klucze są w pęku kluczy. Pit Crew pyta, zanim użyje rozszerzenia; **Zawsze pozwalaj na to w tej rozmowie** dotyczy wtedy jednej rzeczy, którą potrafi rozszerzenie, a nie wszystkich.

Rozszerzenie z adresem internetowym działa na czyimś komputerze i tam trafia to, o co pyta Pit Crew. Dlatego dodawaj tylko rozszerzenia, którym ufasz.

## W terminalu
<!-- pages: terminal -->
Pit Crew działa też w terminalu, a z innego komputera przez SSH: wpisz `pitcrew`. Rozmowy, model i rozszerzenia są takie same jak w oknie. `pitcrew -c` kontynuuje ostatnią rozmowę, a `pitcrew "twoje pytanie"` od razu o coś pyta. Na dole widać klawisze, których możesz użyć. Na samym Pi wklejasz klawiszami **Ctrl+V** lub prawym przyciskiem myszy; przez SSH klawiszami własnego programu terminala. Klawiszem **F6** wybierasz opcje rozmowy, a klawiszami **Ctrl+O** dodajesz plik.

Gdy Pit Crew prosi o pozwolenie, naciśnij **1**, aby pozwolić, **2**, aby zawsze pozwalać w tej rozmowie, albo **3**, aby odmówić. Przez SSH pęk kluczy może być zablokowany: wpisz wtedy jego hasło, zwykle to, którym się logujesz. Rozszerzenia dodaje się w oknie.
