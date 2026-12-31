# Pomoc: Dyski

## Co widać
<!-- pages: drives -->
Po lewej są dyski tego Pi. **Podłączone dyski** to dyski USB, pendrive'y i karty pamięci, które można wyjąć lub sformatować. **W tym Pi** są dyski wbudowane lub używane przez system. Wbudowany dysk, którego system nie używa, też można otworzyć, zmienić mu nazwę i sformatować; może pojawić się prośba o hasło, a dysku nie da się wysunąć. Dysk używany przez system można tylko oglądać.

Po prawej, u góry, widać wolne miejsce oraz przyciski **Otwórz**, **Zmień nazwę…**, **Wysuń**, **Sprawdź** i **Formatuj…**. Gdy na dysku jest więcej niż jedna część, każda ma własny wiersz. **Szczegóły** pokazuje sprawy techniczne: model, urządzenie, system plików, folder i podział dysku.

- **Otwórz** pokazuje pliki.
- **Wysuń** zapisuje ostatnie pliki, aby można było bezpiecznie wyjąć dysk. Zawsze rób to najpierw.
- **Podłącz ponownie** przywraca dysk, który został wysunięty, ale nadal jest w Pi.
- Zaszyfrowany dysk otwiera się hasłem: wybierz **Otwórz…**.

## Zmiana nazwy
**Zmień nazwę…** nadaje dyskowi inną nazwę. Pliki zostają. Dysk jest na chwilę zamykany, więc najpierw zamknij otwarte na nim pliki.

Nazwa może mieć 11 znaków w FAT32 i exFAT, a 16 w ext4; w FAT32 jest zawsze pisana wielkimi literami.

## Sprawdzanie i naprawa
**Sprawdź** szuka błędów na dysku, na przykład gdy pliki już się nie otwierają albo gdy dysk wyjęto bez wysunięcia. Nic się na dysku nie zmienia. Jest on na chwilę zamykany, więc najpierw zamknij otwarte na nim pliki. Przy dużym dysku może to potrwać wiele minut.

Jeśli są błędy, można wybrać **Napraw…**. To już zmienia dysk, a uszkodzone pliki mogą zostać utracone: najpierw skopiuj pliki na inny dysk, jeśli jeszcze da się je otworzyć.

- **exFAT**, **FAT32** i **ext4** można sprawdzić i naprawić.
- **NTFS** należy do Windows: tylko Windows może go dobrze sprawdzić.

## Formatowanie
**Formatuj…** opróżnia dysk i przygotowuje go do użycia. **To kasuje wszystko na całym dysku** i nie da się tego cofnąć, więc najpierw sprawdź markę, rozmiar i nazwy.

- **exFAT** działa w Windows, na Macu i w Linuksie: najlepszy wybór dla większości dysków.
- **FAT32** działa też na starych urządzeniach, ale nie z plikami większymi niż 4 GB.
- **ext4** jest tylko dla Linuksa: najlepszy dla dysku, który zostaje podłączony do tego Pi.

## Dysk z hasłem
Podczas formatowania włącz **Zaszyfruj hasłem**. Bez hasła nikt nie odczyta wtedy tego, co zapisujesz na dysku, nawet gdy go zgubisz. **Jeśli zapomnisz hasła, pliki przepadną**: nikt nie może go odzyskać.

Po podłączeniu dysku wybierz **Otwórz…** i wpisz hasło. **Zablokuj** zamyka go z powrotem, tak samo jak wysunięcie.

- Taki dysk używa ext4 i otwiera się tylko w systemie Linux, jak na tym Pi, a nie w Windows ani na Macu.
- Otwarcie wymaga do 1 GB pamięci. Na Pi z małą pamięcią może się nie udać, jeśli dysk utworzono na większym Pi.

## Zapisywanie obrazu na karcie
**Zapisz obraz…** umieszcza obraz na karcie lub pendrivie, na przykład pobrany system dla Raspberry Pi. **To kasuje wszystko na całym dysku**. Program najpierw sprawdza, czy plik jest dobry i się zmieści, a dopiero potem pyta. Wpisujesz hasło, a po zapisie wszystko jest jeszcze raz odczytywane i porównywane.

Po zatrzymaniu w połowie dysku nie można używać, dopóki nie zapiszesz obrazu ponownie albo go nie sformatujesz.

- Działa z plikami .img i .iso, także spakowanymi jako .xz, .zst, .gz, .bz2 lub .zip.
- Chcesz wcześniej ustawić nazwę, hasło lub Wi-Fi? Potrafi to Raspberry Pi Imager.

## Dzielenie dysku na partycje
Partycja to część dysku, która działa jak osobny dysk. Wybierz dysk: rysunek pokazuje wszystkie jego partycje i puste miejsce, od początku do końca. Kliknij blok; pod nim jest to, co możesz z nim zrobić. To, co dotyczy całego dysku, jest pod **Cały dysk**.

- **Nowa partycja…** tworzy partycję w pustym miejscu. Pozostałe zostają bez zmian.
- **Usuń…** po pytaniu wymazuje jedną partycję ze wszystkim, co na niej jest.
- **Zmień rozmiar…** powiększa lub zmniejsza partycję ext4; Twoje pliki zostają. Powiększyć ją można tylko wtedy, gdy tuż za nią jest puste miejsce. Ważne pliki najpierw skopiuj na inny dysk.

Pi nie potrafi zmienić rozmiaru partycji exFAT, FAT32, NTFS ani zaszyfrowanych. Skopiuj wtedy pliki, usuń partycję i utwórz nową.

## Stan dysku
Wiele dysków samo się pilnuje (SMART). Gdy dysk coś zgłasza, widać to w **Szczegóły**, przy **Stan dysku**. Jeśli zgłasza, że może się wkrótce zepsuć, widać to u góry: od razu skopiuj pliki na inny dysk, na przykład aplikacją Kopia zapasowa. Pendrive'y, karty pamięci i niektóre obudowy USB nic nie zgłaszają; wtedy tego wiersza nie ma.

## Po podłączeniu dysku
Powiadomienie, od razu otwarty folder albo nic: wybierasz to w Ustawieniach, na stronie **Domyślne programy**. Przycisk **Po podłączeniu dysku…** na dole po lewej prowadzi tam.
