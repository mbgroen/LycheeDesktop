# Pomocník Camera Studio

## Fotenie
<!-- pages: photo -->
Vľavo je to, čo vidí kamera, vpravo sú voľby. Vľavo dole zvoľte **Fotka** a kliknite na okrúhle tlačidlo alebo stlačte medzerník. Fotka sa uloží do priečinka **Obrázky**. Malý obrázok vpravo dole otvorí poslednú, ktorú ste urobili.

So **Samospúšťou** máte 3 alebo 10 sekúnd, aby ste sa dostali do záberu. Druhé kliknutie na tlačidlo ju zruší.

## Nahrávanie videa
<!-- pages: video -->
Zvoľte **Video** a kliknite na okrúhle tlačidlo; ďalším kliknutím nahrávanie zastavíte. Video sa uloží do priečinka **Videá** vo formáte MP4, ktorý sa prehrá na každom telefóne aj počítači. Pod **Mikrofón** vyberiete zdroj zvuku alebo **Bez zvuku**. Ak okno zavriete počas nahrávania, video sa najprv uloží.

## Vytvorenie časozberu
<!-- pages: timelapse -->
Časozber ukáže za pár sekúnd to, čo trvá hodiny: oblaky, rastlinu, 3D tlačiareň. Vyberte, ako často sa má fotiť a kedy prestať, a kliknite na okrúhle tlačidlo. Na konci sa z fotiek stane jedno video v priečinku **Videá**. Dovtedy sú tam v priečinku, takže sa pri výpadku prúdu nestratia.

Nechajte okno otvorené a Pi zapnuté. Obrazovka sa môže vypnúť alebo zamknúť.

## Obraz
- **Veľkosť obrazu**: väčší je ostrejší, ale viac zaťažuje Pi aj disk. 1280 × 720 je na video dobrá voľba.
- **fps** je, koľko obrázkov za sekundu vie kamera najviac poslať. Pri slabom svetle ich často posiela menej a video je menej plynulé. Pomôže viac svetla.
- **Ako v zrkadle** mení len to, čo vidíte v okne. Uložený obraz sa nikdy nezrkadlí.
- Pod **Obraz** je len to, čo vaša kamera vie nastaviť sama, napríklad jas, ostrosť či priblíženie. **Obnoviť pôvodné** to vráti.

## Keď nie je obraz
- Kameru môže naraz používať len jeden program. Zavrite napríklad videohovor v prehliadači a zvoľte **Skúsiť znova**.
- USB kameru zapojte priamo do Pi, nie do rozbočovača.
- USB kameru nevidno? **Hľadať znova** vypne a zapne prázdne porty USB, akoby ste ju znova pripojili.
- Kamerový modul na plochom kábli: pred pripojením vypnite Pi a skontrolujte, či je kábel na oboch stranách rovno a pevne zasunutý. Nájde sa pri štarte Pi.
- S kamerovým modulom majú fotky zvolenú veľkosť, najviac 1920 × 1080.
