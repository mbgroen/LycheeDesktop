# Biztonsági mentés súgója

## Saját fájlok
<!-- pages: home -->
Ezek a dokumentumai, képei, zenéi és az alkalmazások beállításai (a saját mappája). Csatlakoztasson pendrive-ot vagy lemezt, kattintson rá az **1. lépés: válasszon lemezt** alatt, majd kattintson a **Mentés most** gombra. A mentés a *Lychee backup* mappába kerül; ami még a meghajtón van, megmarad. A **Másik lemez választása…** gombbal másik lemezt választhat.

- A törölt fájlok a mentésből is törlődnek. Az ideiglenes fájlok és a Kuka kimaradnak.
- A **Visszaállítás…** visszahozza a fájlokat. A Pin lévő újabb fájlok megmaradnak, és semmi sem törlődik.
- A **Kiadás** gombbal adja ki a meghajtót, mielőtt kihúzza.
- A Pibe épített második lemez is választható. Figyelem: ha a Pi elromlik vagy ellopják, az a mentés is elvész.

## A teljes Pi
<!-- pages: system -->
Ez mindent átmásol egy másik lemezre, amelyről a Pi elindulhat: a rendszert, az alkalmazásokat és mindenki fájljait. Akkor hasznos, ha nagyobb vagy gyorsabb lemezre vált, vagy tartalékot szeretne.

- Válassza ki a lemezt. A gyártója, mérete és az, ami most rajta van, segít eltalálni a jót. **Minden törlődik róla**, ezért kéri a jelszavát.
- Túl kicsi vagy a rendszer által használt lemez nem választható.
- Másolás közben dolgozhat tovább. Ha leállítja, a lemezről nem lehet indítani.
- A másolat lehet SSD-n, USB-meghajtón vagy memóriakártyán. Azt, hogy a Pi melyiket próbálja először, itt választhatja ki: Beállítások → Indítás és sebesség.
- A régi és az új lemez együtt is csatlakoztatva maradhat.

## Egy vagy két Pi
- **Ez a Pi**: a másolat pontosan ugyanolyan, a neve, az SSH-kulcsai és a VPN-kapcsolatai is. Ez jó költözéshez és tartaléklemeznek. Ne használja egyszerre mindkettőt.
- **Egy második**: a másolat új azonosítót kap a hálózaton és új SSH-kulcsokat. A VPN-kapcsolatok megmaradnak, de nem indulnak el maguktól, mert egy kulcs sokszor egyszerre csak egy Pin működik. A második Pinek adjon másik nevet itt: Beállítások → Wi-Fi és hálózat.

A tűzfal mindkettőben ugyanaz. Ha a Pi minden újraindításkor elfelejti a változásokat (Beállítások → Indítás és sebesség), másolás előtt kapcsolja ki.
