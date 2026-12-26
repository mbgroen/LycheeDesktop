# Pomoc: Dyski

## Co widać
<!-- pages: drives -->
Po lewej są dyski tego komputera. **Podłączone dyski** to dyski USB, pendrive'y i karty pamięci, które można wyjąć lub sformatować. **W tym komputerze** są dyski wbudowane lub używane przez system. Wbudowany dysk, którego system nie używa, też można otworzyć, zmienić mu nazwę i sformatować; może pojawić się prośba o hasło, a dysku nie da się wysunąć. Dysk używany przez system można tylko oglądać.

Po prawej, u góry, widać wolne miejsce oraz przyciski **Otwórz**, **Zmień nazwę…**, **Wysuń** i **Formatuj…**. Gdy na dysku jest więcej niż jedna część, każda ma własny wiersz. **Szczegóły** pokazuje sprawy techniczne: model, urządzenie, system plików, folder i podział dysku.

- **Otwórz** pokazuje pliki.
- **Wysuń** zapisuje ostatnie pliki, aby można było bezpiecznie wyjąć dysk. Zawsze rób to najpierw.
- Zaszyfrowany dysk otwiera się w Plikach, po podaniu hasła.

## Zmiana nazwy
**Zmień nazwę…** nadaje dyskowi inną nazwę. Pliki zostają. Dysk jest na chwilę zamykany, więc najpierw zamknij otwarte na nim pliki.

Nazwa może mieć 11 znaków w FAT32 i exFAT, a 16 w ext4; w FAT32 jest zawsze pisana wielkimi literami.

## Formatowanie
**Formatuj…** opróżnia dysk i przygotowuje go do użycia. **To kasuje wszystko na całym dysku** i nie da się tego cofnąć, więc najpierw sprawdź markę, rozmiar i nazwy.

- **exFAT** działa w Windows, na Macu i w Linuksie: najlepszy wybór dla większości dysków.
- **FAT32** działa też na starych urządzeniach, ale nie z plikami większymi niż 4 GB.
- **ext4** jest tylko dla Linuksa: najlepszy dla dysku, który zostaje podłączony do tego komputera.

## Stan dysku
Wiele dysków samo się pilnuje (SMART). Gdy dysk coś zgłasza, widać to w **Szczegóły**, przy **Stan dysku**. Jeśli zgłasza, że może się wkrótce zepsuć, widać to u góry: od razu skopiuj pliki na inny dysk, na przykład aplikacją Kopia zapasowa. Pendrive'y, karty pamięci i niektóre obudowy USB nic nie zgłaszają; wtedy tego wiersza nie ma.

## Po podłączeniu dysku
Powiadomienie, od razu otwarty folder albo nic: wybierasz to w Ustawieniach, na stronie **Domyślne programy**. Przycisk **Po podłączeniu dysku…** na dole po lewej prowadzi tam.
