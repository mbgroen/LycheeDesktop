# Pomoc: Kopia zapasowa

## Moje pliki
<!-- pages: home -->
To Twoje dokumenty, zdjęcia, muzyka i ustawienia aplikacji (folder domowy). Podłącz pendrive lub dysk USB, kliknij go w **Krok 1: wybierz dysk**, a potem **Utwórz kopię teraz**. Kopia trafi do folderu *Lychee backup*; reszta na dysku zostaje. **Wybierz inny dysk…** pozwala wybrać inny dysk.

- Usunięte pliki znikają też z kopii. Pliki tymczasowe i kosz są pomijane.
- **Przywróć…** odzyskuje pliki. Nowsze pliki na komputerze zostają i nic nie jest usuwane.
- Kliknij **Wysuń**, zanim odłączysz dysk.
- Można też wybrać drugi, wbudowany dysk. Uwaga: jeśli komputer się zepsuje lub zostanie skradziony, ta kopia również przepadnie.

## Cały komputer
<!-- pages: system -->
Kopiuje wszystko na inny dysk, z którego komputer może startować: system, Twoje aplikacje i pliki wszystkich osób. Przydaje się przy przejściu na większy lub szybszy dysk albo żeby mieć zapasowy.

- Wybierz dysk. Producent, rozmiar i obecna zawartość pomagają wybrać właściwy. **Wszystko na nim zostanie skasowane**, dlatego trzeba podać hasło.
- Nie można wybrać dysku, który jest za mały lub którego używa system.
- Podczas kopiowania możesz pracować. Jeśli je zatrzymasz, z tego dysku nie da się startować.
- *Raspberry Pi*: kopia może być na SSD, dysku USB lub karcie pamięci. W Ustawienia → Start i szybkość wybierasz, co próbuje najpierw.
- *PC lub laptop*: wybierz dysk w menu startowym samego komputera, często klawiszem F12, F11, F8 lub Esc. Kopia nie zmienia kolejności startu komputera.
- Stary i nowy dysk mogą być podłączone jednocześnie.

## Jeden komputer czy dwa
- **Ten komputer**: kopia jest identyczna, także nazwa, klucze SSH i połączenia VPN. Tak jest dobrze przy zmianie dysku i jako zapas. Nie używaj obu jednocześnie.
- **Drugi komputer**: kopia dostaje nową tożsamość w sieci i nowe klucze SSH. Połączenia VPN zostają, ale nie uruchamiają się same, bo klucz często działa tylko na jednym komputerze naraz. Nadaj drugiemu komputerowi inną nazwę w Ustawienia → Wi-Fi i sieć.

Zapora jest w obu taka sama. Jeśli komputer zapomina zmiany przy każdym uruchomieniu (Ustawienia → Start i szybkość), wyłącz to przed kopiowaniem.

## Czego nie można skopiować
Jest to sprawdzane, zanim cokolwiek zostanie skasowane. Na PC nie można skopiować systemu, który

- uruchamia się ze starym BIOS-em zamiast UEFI;
- jest na zaszyfrowanym dysku albo na dysku podzielonym za pomocą LVM lub RAID;
- dzieli dysk z innymi partycjami, na przykład Windows, albo ma foldery domowe na osobnej partycji.

Pamięć wymiany (swap) staje się w kopii plikiem. Nie można też skopiować systemu z pendrive'a lub DVD instalatora: najpierw go zainstaluj.
