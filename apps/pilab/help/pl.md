# Pomoc Pi Lab

## Piny
<!-- pages: pins -->
Pi ma 40 pinów do diod, przycisków i czujników. Pi Lab pokazuje je wszystkie. Kliknij pin, aby zobaczyć, co robi.

![Pi Lab z mapą pinów](images/pins.png)

Dla pinu GPIO wybierasz:

- **Wejście**: mierzy coś, np. przycisk.
- **Wyjście**: włącza i wyłącza coś, np. diodę.
- **PWM**: ściemnia diodę lub ustawia prędkość silnika.

Przy Wejściu lub Wyjściu widzisz przykład w Pythonie, który możesz **skopiować** lub otworzyć w edytorze. **Cofnij** przywraca wszystkie piny zmienione przez Pi Lab.

Na klawiaturze **Tab** przechodzi do pinów, a **strzałki** wybierają jeden z nich.

## Bezpieczeństwo
Piny działają na **3,3 volta**. Nigdy nie podłączaj 5 woltów do pinu GPIO i zawsze wstaw rezystor przed diodą. W razie wątpliwości wyłącz Pi, zanim przełożysz przewody.

## Interfejsy
<!-- pages: interfaces -->
Włączaj i wyłączaj **I²C**, **SPI**, **szeregowy** i **1-Wire**: to sposoby, w jakie Pi rozmawia z czujnikami i innymi częściami. Czasem trzeba uruchomić ponownie. Po prawej widać, co jest podłączone: czujniki, kamera, HAT (nakładka) lub urządzenie PCIe.

## Pierwsze projekty
<!-- pages: projects -->
Małe projekty na początek, od migającej diody po czujnik temperatury. Każdy mówi, czego potrzeba i jak podłączyć. **Pokaż na mapie pinów** zaznacza piny, a kod możesz otworzyć w edytorze.

![Pierwsze projekty](images/projects.png)
