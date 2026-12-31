# Pomoc: Camera Studio

## Robienie zdjęcia
<!-- pages: photo -->
Po lewej jest to, co widzi kamera, po prawej są ustawienia. Wybierz **Zdjęcie** na dole po lewej i kliknij okrągły przycisk albo naciśnij spację. Zdjęcie trafia do folderu **Obrazy**. Mały obraz na dole po prawej otwiera ostatnie nagranie lub zdjęcie.

Z **Samowyzwalaczem** masz 3 lub 10 sekund, by stanąć w kadrze. Drugie kliknięcie przycisku go anuluje.

## Nagrywanie wideo
<!-- pages: video -->
Wybierz **Wideo** i kliknij okrągły przycisk; kliknij ponownie, aby zatrzymać. Wideo trafia do folderu **Wideo** jako MP4, które działa na każdym telefonie i komputerze. W polu **Mikrofon** wybierasz źródło dźwięku albo **Bez dźwięku**. Gdy zamkniesz okno podczas nagrywania, wideo zostanie najpierw zapisane.

## Tworzenie time-lapse
<!-- pages: timelapse -->
Time-lapse pokazuje w kilka sekund to, co trwa godziny: chmury, roślinę, drukarkę 3D. Wybierz, jak często robić zdjęcie i kiedy skończyć, i kliknij okrągły przycisk. Na końcu zdjęcia stają się jednym wideo w folderze **Wideo**. Do tego czasu są tam w podfolderze, więc nie przepadną, gdy zabraknie prądu.

Zostaw okno otwarte, a Pi włączone. Ekran może się wyłączyć lub zablokować.

## Obraz
- **Rozmiar obrazu**: większy jest ostrzejszy, ale wymaga więcej od Pi i dysku. 1280 × 720 to dobry wybór dla wideo.
- **fps** to największa liczba obrazów na sekundę, jaką może wysłać kamera. Przy słabym świetle kamera często wysyła ich mniej i wideo wygląda mniej płynnie. Więcej światła pomaga.
- **Jak w lustrze** zmienia tylko to, co widzisz w oknie. Zapisany obraz nigdy nie jest odwrócony.
- W części **Obraz** jest tylko to, co potrafi ustawić twoja kamera, na przykład jasność, ostrość lub powiększenie. **Przywróć normalne** cofa zmiany.

## Gdy nie ma obrazu
- Kamery może używać tylko jeden program naraz. Zamknij na przykład rozmowę wideo w przeglądarce i wybierz **Spróbuj ponownie**.
- Podłącz kamerę USB bezpośrednio do Pi, nie do huba.
- Kamera USB nie jest widoczna? **Szukaj ponownie** wyłącza i włącza puste porty USB, tak jakby kamera została podłączona ponownie.
- Moduł kamery na płaskiej taśmie: wyłącz Pi przed podłączeniem i sprawdź, czy taśma jest prosto i mocno osadzona z obu stron. Jest wykrywany podczas uruchamiania Pi.
- Z modułem kamery zdjęcia mają wybrany rozmiar, najwyżej 1920 × 1080.
