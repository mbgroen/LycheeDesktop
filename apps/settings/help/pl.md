# Pomoc Ustawień

## Poruszanie się
Ustawienia otwierają się na przeglądzie: ten Pi, co wymaga uwagi (np. aktualizacje lub prawie pełny dysk) oraz jak są teraz ustawione sieć, dźwięk i wygląd. Kliknij wiersz, aby go zmienić.

![Przegląd Ustawień](images/overview.png)

- **Wpisz, czego szukasz** w *Szukaj w ustawieniach*, np. „wifi” lub „hasło”. Enter otwiera pierwszy wynik. Pole wyszukiwania jest nad listą na każdej stronie.
- Compass (**Super+Spacja**) też znajduje te strony: wpisz tam słowo i od razu otwórz stronę.
- Kliknij stronę, aby ją otworzyć. Wszystkie grupy zostają po lewej, a otwarta pokazuje swoje strony.
- **Przegląd** na górze listy wraca na początek.

Klawiaturą: strzałki wybierają stronę, Enter otwiera, **Alt+Lewo** wraca, **Ctrl+F** szuka, a **F1** otwiera tę pomoc. Przycisk **?** otwiera pomoc o bieżącej stronie.

## Wygląd
<!-- pages: appearance -->
- **Jasny lub ciemny**: *Automatyczny* jest ciemny od zachodu do wschodu słońca. Miejsce to miasto Twojej strefy czasowej; strefa bez miasta jest ciemna od 20:00 do 7:00.
- **Motyw**: barwi górny pasek, Dock, okna i programy, z pasującym tłem.
- **Rozmiar tekstu** i **Tło**: krajobraz motywu lub własny obraz z folderu Obrazy.
- **Dock**: *Przywróć standardowe programy* cofa zmiany. Aby dodać lub usunąć program, kliknij go prawym przyciskiem w Docku.
- **Kosz**: wybierz, czy widać go w Docku czy na pulpicie. W Plikach widać go zawsze.

![Strona Wygląd](images/appearance.png)

## Własne motywy
**Zmień kolory…** (strona Wygląd) tworzy motyw na podstawie obecnego:

1. Zacznij od **Kolor motywu**: ustaw *Kolor*, *Nasycenie* i *Jasność* lub wpisz kod, np. `#B8304F`. Pozostałe kolory pójdą za nim.
2. Jeszcze nie to? Kliknij inny punkt i zmień też ten kolor. Nie będzie już się dopasowywać. *Dzień* i *Noc* pokazują oba krajobrazy.
3. Wpisz nazwę i wybierz **Zapisz jako mój motyw**. Pojawi się obok wbudowanych i od razu działa. Aby go zmienić, wybierz ponownie *Zmień kolory…* i zostaw nazwę.

![Zmiana kolorów motywu](images/theme-editor.png)

Do czego służą kolory:

- **Kolor motywu**: przyciski i wybrane elementy. Biały tekst musi być na nim czytelny.
- **Ciemny odcień** i **Jasny odcień**: kolorowy tekst i łagodne tło.
- **Niebo**, **Słońce** i **Wzgórza**: krajobraz w dzień. Nocą, w trybie ciemnym, ma własne kolory i księżyc.

Krzyżyk na obrazku własnego motywu usuwa go.

**Udostępnianie motywu**: *Zapisz motyw do pliku* tworzy plik dla kogoś. **Dodaj motyw** dodaje taki plik. Zawiera tylko nazwę i kolory, więc można go bezpiecznie wypróbować.

## Ekrany
<!-- pages: screens -->
Wybierz **rozdzielczość**, **rozmiar tekstu i przycisków** i **obrót** każdego ekranu. Przy dwóch ekranach przeciągnij je tak, jak stoją, wybierz **Ekran główny** (górny pasek i Dock) albo **Powielaj ekrany**, np. dla projektora.

Podłączony ekran działa od razu, obok pozostałych i z pasującym rozmiarem tekstu (★). Ustawienia są pamiętane **dla tych ekranów**: w domu, w pracy i z projektorem mogą być różne. Po zmianie pojawia się pytanie, czy obraz jest dobry; bez odpowiedzi po 15 sekundach wraca poprzedni.

**Super+P** lub klawisz ekranu przełącza: ekrany obok siebie, to samo wszędzie, tylko drugi ekran, tylko własny. **Ułóż automatycznie** zaczyna od nowa.

Na Raspberry Pi 4 opcja **4K z 60 obrazami na sekundę** sprawia, że ekran 4K na pierwszym złączu HDMI działa płynniej.

## Wi-Fi i sieć
<!-- pages: network -->
W części **Sieci Wi-Fi w pobliżu** wybierasz sieć: kliknij ją i wpisz hasło. Kłódka oznacza, że potrzebne jest hasło; hasło sieci *znanej* Pi już ma. **Panel szybki** u góry po prawej pokazuje te same sieci. Poza tym znajdziesz tu:

- **nazwę** Pi i **adres sieciowy**, z kodem do zeskanowania telefonem;
- znane sieci Wi-Fi: używana jest pierwsza dostępna z listy; możesz je zapomnieć lub dołączyć do **ukrytej sieci**;
- **Kraj Wi-Fi**;
- **Wi-Fi oszczędza energię**: wyłącz to, gdy Wi-Fi się rozłącza;
- **Stały adres**, dla Pi działającego jako serwer. Przy złym adresie dostęp tylko z ekranem i klawiaturą.
- **własny adres** dla kabla prosto do innego komputera oraz **serwer proxy**, gdy wymaga go szkoła lub firma.

## VPN
<!-- pages: vpn -->
Z VPN Pi łączy się z internetem przez serwer dostawcy lub z siecią w pracy czy w domu. Jeden naraz.

Pobierz plik od dostawcy (WireGuard, `.conf`, lub OpenVPN, `.ovpn`) i kliknij **Wybierz plik…**. Osobne pliki certyfikatów umieść w tym samym folderze. Po dodaniu kliknij **Połącz**; tarcza na górnym pasku pokazuje, że działa. Dla WireGuard możesz też wypełnić wszystko **Ręcznie…**.

- Poleceń z pliku nigdy się nie uruchamia; Ustawienia pokazują, które pominięto.
- Klucze i hasło są zapisane tak, że czyta je tylko system. Plik możesz potem usunąć.
- Gdy cały ruch idzie przez VPN, nic nie przechodzi obok, dopóki jest połączony. Po zerwaniu ruch wraca zwykłą drogą.
- W OpenVPN wybierasz, czy idzie przez niego cały ruch, czy tylko do sieci VPN.
- To, co włączono w **Dostępie zdalnym**, jest dostępne przez VPN. Resztę zatrzymuje zapora.

## Konta online
<!-- pages: accounts -->
Zaloguj się raz, a **Poczta** i **Kalendarz** będą korzystać z konta. Wybierz rodzaj w **Dodaj konto**:

- **Google**: logujesz się w przeglądarce. Ustawienia nigdy nie widzą hasła.
- **iCloud**: poczta i kalendarz razem, z hasłem dla aplikacji. Utwórz je na account.apple.com, w części Logowanie się i bezpieczeństwo. Hasło do konta Apple nie działa.
- **Nextcloud**: kalendarze, z hasłem aplikacji z Ustawienia → Bezpieczeństwo w twoim Nextcloud.
- **Inna poczta** i **Inny kalendarz**: każdy dostawca z IMAP lub CalDAV. Serwery poczty znajdują się same; do tego tylko część po @ trafia do listy Thunderbirda. Nie znaleziono? Użyj **Serwery ręcznie…**.

Hasło jest najpierw sprawdzane, i tylko przez bezpieczne połączenie. Jest w bazie kluczy tego Pi, nie w pliku. Dla konta z jednym i drugim możesz wybrać **Używaj w Poczcie** i **Używaj w Kalendarzu**.

Zmienione hasło? Kliknij **Nowe hasło…**. Usunięcie konta usuwa je z tego Pi; poczta i spotkania zostają u dostawcy.

Microsoftu (Outlook, Hotmail) nie ma: Microsoft wymaga logowania, którego Poczta nie ma. Czytaj tę pocztę w przeglądarce. Kontakty i pliki konta nie są używane.

## Poczta: nieprzeczytane wiadomości i ustawienia
**Jeszcze nieprzeczytana** wiadomość ma pogrubione litery i kolorowy pasek z przodu. Wiadomość liczy się jako przeczytana, gdy ją otworzysz. Aby zostawić ją na później, kliknij ją prawym przyciskiem i wybierz **Oznacz jako nieprzeczytane**.

Ustawienia są w samej Poczcie: kliknij przycisk z trzema kreskami, a potem **Preferencje**.

- **Automatyczne wybieranie następnej wiadomości** jest tu wyłączone. Gdy jest włączone, Poczta sama otwiera najnowszą wiadomość i ta liczy się wtedy jako przeczytana.
- **Podgląd wątku** pokazuje na liście pierwsze słowa każdej wiadomości.
- **Monitorowanie nowych wiadomości po zamknięciu** powiadamia o nowej poczcie także przy zamkniętym oknie. Poczta działa wtedy dalej i zajmuje trochę pamięci.
- **Konta** w tym samym menu zawierają Twój podpis i to, ile starej poczty jest pobierane.

**Nie widać obrazów w wiadomości?** To celowe: po ich wczytaniu nadawca wie, że czytasz wiadomość. Kliknij **Wyświetl**, jeśli ufasz nadawcy.

## Dostęp z zewnątrz
<!-- pages: access -->
- **SSH** i **VNC**: używaj tego Pi z innego komputera, w terminalu lub z całym pulpitem.
- **Udostępniaj foldery**: otwórz folder na Macu lub PC. Najpierw wybierz **Hasło udostępniania** (inne niż logowania), potem **Wybierz folder…** i czy inni mogą tylko czytać, czy też zmieniać.

Na Macu Pi widać w Finderze w *Sieci*; w Windows wpisz `\\` i nazwę Pi w pasku adresu Eksploratora.

**VNC już się nie łączy albo aplikacja VNC twierdzi, że to inne Pi?** Aplikacja może nadal pamiętać Pi sprzed ponownej instalacji lub zmiany nazwy. Usuń tam Pi z listy i połącz się z nazwą ze strony **Sieć**. Jeśli nic nie zostało zmienione, nie akceptuj ostrzeżenia.

**Kopiowanie i wklejanie przez VNC** działa w obie strony, jeśli twoja aplikacja VNC udostępnia swój schowek. Jeśli nic nie dociera, poszukaj w ustawieniach tej aplikacji słowa *schowek* lub *clipboard*. Niektóre starsze aplikacje przekazują tylko litery zachodnioeuropejskie i żadnych emoji.

![Strona Dostęp zdalny](images/access.png)

## Zapora
<!-- pages: firewall -->
Na stronie *Dostęp z zewnątrz*.

**Zapora** blokuje połączenia z innych komputerów. To, co włączysz w **Dostępie zdalnym** (SSH, VNC, udostępnione foldery), pozostaje dostępne, podobnie drukarki i głośniki. Serwer zainstalowany samodzielnie nie jest dostępny, gdy zapora działa. Masz własną zaporę? Zostaje bez zmian, a przełącznik nie działa.

## Dźwięk
<!-- pages: sound -->
Wybierz wyjście dźwięku i mikrofon, ustaw głośność, balans lewo–prawo i głośność każdego grającego programu. **Dźwięk alertu** gra, gdy przychodzi powiadomienie.

![Strona Dźwięk](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Aby dodać urządzenie**, włącz w nim tryb parowania (zobacz instrukcję) i kliknij obok **Sparuj**. Jeśli prosi o kod, pytanie pojawi się u góry po prawej.

Dodane urządzenie możesz połączyć, rozłączyć, zmienić nazwę albo **Zapomnij to urządzenie**. Aby użyć ponownie, sparuj od nowa.

## Mysz i klawiatura
<!-- pages: input -->
Ustaw szybkość wskaźnika i dwukliku, naturalne przewijanie (jak w telefonie) i zamianę przycisków dla leworęcznych. Dla klawiatury: kiedy i jak szybko powtarza się klawisz. **Układ klawiatury** jest w *Język i czas*.

Jeśli jest **gładzik**, ma własną szybkość i przewijanie: stuknięcie jako kliknięcie (dwa palce: prawy przycisk), stuknij i przeciągnij, sposób kliknięcia prawym przez wciśnięcie, ignorowanie podczas pisania i wyłączanie przy podłączonej myszy. Przewijaj dwoma palcami. Powiększanie szczypnięciem działa w programach, które to obsługują, np. w przeglądarce; przełączanie okien trzema lub czterema palcami nie jest możliwe.

**Klawisze jasności, dźwięku i multimediów** na klawiaturze działają same i na chwilę pokazują zmianę. Klawisze multimediów sterują tym, co gra, np. Muzyką lub filmem w przeglądarce. Klawisz trybu samolotowego wyłącza i włącza Wi-Fi oraz Bluetooth.

**Kopiowanie i wklejanie** działa wszędzie tak samo: zaznacz tekst i naciśnij **Ctrl+C**, aby skopiować, **Ctrl+X**, aby wyciąć, i **Ctrl+V**, aby wkleić, albo kliknij prawym przyciskiem, aby otworzyć menu (z klawiatury: klawisz Menu lub Shift+F10). W terminalu są to **Ctrl+Shift+C** i **Ctrl+Shift+V**. To, co skopiujesz, pozostaje po zamknięciu programu, z którego pochodzi, dopóki nie skopiujesz czegoś innego lub się nie wylogujesz. Hasła nie można skopiować z jego pola, a to, co kopiuje menedżer haseł, nie jest przechowywane.

## Skróty klawiszowe
<!-- pages: shortcuts -->
Na stronie *Mysz i klawiatura*.

Kliknij skrót i naciśnij nowe klawisze. **Esc** anuluje, **Backspace** wyłącza. Użyj Super, Ctrl lub Alt z innym klawiszem. W **Uruchom program** nadasz programowi własny skrót.

Przydatne: **Super+Spacja** otwiera Kompas, **Super+D** pokazuje pulpit, **Super+L** blokuje ekran.

## Drukarki
<!-- pages: printers -->
Drukarki w sieci lub na USB są znajdowane same. Kliknij **Dodaj drukarkę…**, a potem **Dodaj** przy swojej. Tu też wydrukujesz **Stronę testową**, klikniesz **Ustaw domyślną**, zobaczysz tusz i anulujesz wydruki.

Nie ma na liście? Sprawdź, czy drukarka jest włączona i podłączona przez USB lub do tej samej sieci.

## Domyślne programy
<!-- pages: defaults -->
Wybierz program do stron WWW, poczty, muzyki, wideo, obrazów i tekstu. W **Jeden typ pliku** wybierzesz inny program dla wybranego typu. Pliki RTF otwierają się w LibreOffice Writer, jeśli jest zainstalowany, a w przeciwnym razie w programie **Edytor tekstu**.

Poniżej wybierasz, co ma się stać po podłączeniu dysku: powiadomienie, otwarcie w Plikach albo nic. Same dyski są w programie **Dyski**: otwieranie, wysuwanie, zmiana nazwy i formatowanie.

## Powiadomienia
<!-- pages: notifications -->
- **Nie przeszkadzać**: bez okienek i dźwięku. Wiadomości czekają w panelu szybkim u góry po prawej.
- **Pokazuj na ekranie blokady**: każdy, kto widzi ekran, przeczyta program i tytuł.
- **Programy**: wyłącz powiadomienia programu. Program pojawia się tu po pierwszym powiadomieniu.
- **Liczby w Docku**: ikona pokazuje, ile nowych powiadomień ma program, dopóki nie otworzysz programu lub panelu szybkiego. Poczta pokazuje nieprzeczytane e-maile według ostatniego sprawdzenia. Liczb nie ma w trybie *Nie przeszkadzać* ani przy programie wyłączonym tutaj.

## Osoby
<!-- pages: users -->
Dodawaj i usuwaj osoby, zmieniaj imiona i hasła i przypisuj je do **grup** dających dodatkowe prawa. Aby coś zmienić, administrator najpierw klika **Odblokuj, aby zmieniać** i podaje hasło. *Administrator* może zmienić wszystko; *zwykły użytkownik* może używać Pi bez zmiany ustawień.

## Logowanie
<!-- pages: system -->
Na stronie *Osoby*.

Zmień swoje **hasło** i wybierz, czy Pi pyta o nie przy starcie. *Mimo to pytaj o hasło* uruchamia Pi samo, ale na ekranie blokady.

Ktoś inny chce na chwilę skorzystać z Pi? Zablokuj ekran i wybierz **Zmień osobę** w prawym dolnym rogu. Twoje programy pozostają otwarte i nikt inny nie ma do nich dostępu; muzyka gra dalej, dopóki nie zaloguje się ktoś inny. Na ekranie logowania wybierz swoje imię, aby kontynuować od tego samego miejsca. Przed ponownym uruchomieniem lub wyłączeniem Pi mówi, kto jest nadal zalogowany.

Używasz **VNC**? Połączenie kończy się, gdy zaloguje się druga osoba. Połącz się ponownie z nazwą użytkownika i hasłem osoby, która jest na ekranie.

## Zasilanie i blokada
<!-- pages: power -->
Wybierz, po jakim czasie ekran się wyłącza, kiedy potrzebne jest hasło i co robi **Przycisk zasilania**. Przytrzymany kilka sekund zawsze wyłącza Pi. **Super+L** blokuje od razu.

Pi bez ekranu używane przez VNC nie ma czego wyłączać: ekran zostaje włączony, ale i tak blokuje się o wybranym czasie.

Z opcją **Całkowicie wyłączony po zamknięciu** wyłączone Pi nie zużywa prawie żadnej energii. Nie używaj jej z płytką rozszerzeń, która stale potrzebuje prądu.

## Dostępność
<!-- pages: accessibility -->
Ułatwia widzenie, słyszenie i pisanie.

- **Wzrok**: wysoki kontrast, większy tekst, większy wskaźnik i lupa: przytrzymaj **Super** (klawisz Windows) i przewijaj. **Mniej ruchu** wyłącza animacje.
- **Słuch**: czytnik ekranu Orca czyta to, co osiągasz klawiszem Tab i strzałkami. Instaluje się przy pierwszym włączeniu.
- **Pisanie**: klawiatura ekranowa; *klawisze trwałe* pozwalają nacisnąć Shift, Ctrl lub Alt przed drugim klawiszem; *klawisze powolne* liczą klawisz dopiero po chwili przytrzymania. Z opcją **Zawsze przy ekranie dotykowym** klawiatura pojawia się sama.

## O tym Pi
<!-- pages: about -->
Model Pi, pamięć oraz wersje systemu i Lychee Desktop. **Otwórz Market** prowadzi do aktualizacji systemu i programów.

## Język i czas
<!-- pages: region -->
Wybierz **język** menu, dat i liczb, **układ klawiatury**, **strefę czasową** i kraj Wi-Fi. Datę i godzinę ustawia się w kalendarzu pod zegarem.

**Zegar** jest 24-godzinny (14:30) lub 12-godzinny (2:30 PM), a **Pierwszy dzień tygodnia** to poniedziałek, sobota lub niedziela. *Automatycznie* stosuje zasady języka. Oba działają od razu: górny pasek, kalendarz, ekran blokady i logowania. GNOME Kalendarz stosuje też format 12 lub 24 godzin, ale tydzień zaczyna według języka.

## Start i szybkość
<!-- pages: boot -->
Dotyczy tego, co dzieje się podczas startu:

- start do pulpitu lub tekstu, z obrazem lub tekstem;
- **Zachowaj dzienniki po ponownym uruchomieniu**, aby ustalić, dlaczego Pi się zawiesiło;
- **Uruchomiono z**: dysk, z którego Pi teraz działa;
- **Najpierw próbuj**: czy Pi najpierw próbuje karty SD, SSD czy dysku USB;
- aktualizacja **programu rozruchowego**;
- szybszy procesor (tylko z dobrym chłodzeniem) i dodatkowy sprzęt: karta dźwiękowa, odbiornik podczerwieni lub moduł zegara.

Większość zmian działa po ponownym uruchomieniu.

## Wydajność
<!-- pages: performance -->
Na stronie *Start i szybkość*.

Zobacz temperaturę, daj urządzeniom USB więcej prądu na Pi 5 (tylko z oficjalnym zasilaczem 27 W lub 5 A) albo ustaw wentylator obudowy.

**Zapominaj zmiany po uruchomieniu** przywraca Pi przy każdym starcie, np. w klasie. Wszystko zapisane potem przepada, także dokumenty i zdjęcia. Pliki na USB zostają. Wyłączysz to na tej samej stronie; wymaga ponownego uruchomienia.

## Zaawansowane
<!-- pages: advanced risky -->
To, czego potrzebują nieliczni. Zostaw ustawienie bez zmian, jeśli nie wiesz, co robi.

Pierwsza część jest nieszkodliwa: logowanie kablem szeregowym, nazwy kart sieciowych, start lub instalacja przez sieć i stary telewizor. **Uruchamianie z sieci** działa tylko wtedy, gdy na żadnym dysku nie ma systemu.

W części **Może zaszkodzić** błąd może kosztować cały system, dlatego każde ustawienie mówi, co może pójść źle, i pyta jeszcze raz. Najpierw zrób kopię zapasową.

- **Zresetuj program rozruchowy** pomaga, gdy Pi źle się uruchamia po zmianie programu rozruchowego.
- **Wersje testowe (beta)** dają niedokończone aktualizacje. Nie da się tak po prostu wrócić do starych wersji.
- **Administrator bez hasła** pozwala każdemu programowi zmieniać całe Pi. Włączenie wymaga hasła, wyłączenie nie.
