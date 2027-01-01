# Market yardımı

## Uygulama bulma ve kurma
<!-- pages: picks all internet office graphics media education programming games tools -->
Market, Pi'niz için yazılım aldığınız yerdir. **Önerilen** iyi uygulamaların kısa bir listesidir; soldaki gruplar gerisini gösterir, *Uygulama ara…* ise uygulamayı adıyla veya yaptığı işle bulur.

![Önerilen uygulamalarla Market](images/recommended.png)

Hakkında okumak için bir uygulamaya tıklayın, sonra **Kur** düğmesine basın. **Aç**, kurduğunuz uygulamayı başlatır. Kurmak için internet bağlantısı gerekir.

**Önerilen** sayfasının üstünde **Haftanın uygulaması** vardır: her hafta başka bir uygulama. Karttaki düğme uygulamayı hemen kurar veya açar.

Hemen sonraki uygulamayı seçebilirsiniz: Market her şeyi sırayla yapar. Sırası gelmeyen uygulamada **Bekliyor** yazar; sıradan çıkarmak için ona tıklayın. Alttaki satır neyin yapıldığını ve kaçının beklediğini söyler; tıklayınca **Kurulu** sayfasının üstündeki liste açılır. Market'i kapatabilirsiniz: iş sürer ve her şey bitince bir bildirim gelir. Biri olmazsa diğerleri sürer ve nedeni o uygulamada yazar. Kaldırma ve güncellemeler de sıraya girer; dosyadan yüklenen paket parolanızı sorar ve sıra bittiğinde başlayabilir.

## Uygulama kaldırma
<!-- pages: installed lychee -->
**Kurulu** altında, dosyadan olanlar dahil, Market ile eklediğiniz uygulamalar vardır. Birini açıp **Kaldır** düğmesine, sonra onaylamak için **Kaldırılsın mı?** düğmesine tıklayın. Her biri nereden geldiğini söyler: Debian veya Raspberry Pi gibi bir yazılım kaynağı ya da bir dosya.

**Lychee'den** altında Lychee Desktop'ın vazgeçebileceğiniz kendi uygulamaları vardır: Fotoğraflar, Müzik, Camera Studio, Pi Lab ve Pit Crew. Birini kaldırdıysanız ya da ilk kurulumda kapattıysanız buradan yeniden kurun. Bunun için internet bağlantısı gerekir. Kendi dosyalarınız kalır.

## Dosyadan paket kurma
<!-- pages: file -->
Bazı yapımcılar uygulamalarını sonu **.deb** olan bir dosya olarak sunar. Dosyalar'da ona çift tıklayın ya da Market'te **Dosyadan**, sonra **Dosya seç…** seçeneğini seçin.

Market önce içinde ne olduğunu gösterir: adı, sürümü, kimin yaptığını ve başka neyin kurulacağını veya kaldırılacağını. Sonra parolanızı yazıp **Kur** düğmesine tıklayın.

- Bir paket Pi'nizdeki her şeyi değiştirebilir; Debian ve Lychee onu denetlemedi. Yalnızca güvendiğiniz yapımcıların paketlerini kurun.
- Web sitesinde **arm64** dosyasını seçin. **amd64** dosyası sıradan bir PC içindir.
- Kaldırmak için: **Kurulu** altında açın veya dosyayı yeniden seçin. Menüde yeri olmayan paket de kendi adıyla oradadır.

## Güncellemeler
<!-- pages: updates -->
Güncellenebilen her şey tek yerdedir: uygulamalarınız, sistem, Lychee Desktop ve **Önyükleyici** (Pi'nin kendi açılış programı).

![Güncellemeler sayfası](images/updates.png)

- **Tümünü güncelle** her şeyi kurar.
- **Güncellemeleri otomatik kur** bunu her gün arka planda yapar. Önyükleyici yalnızca *Tümünü güncelle* seçince güncellenir.
- Bazen Market bitirmek için **Pi'yi yeniden başlatmanızı** ister.
- Pi her yeniden başlatmada değişiklikleri unutuyorsa (Ayarlar → Açılış ve hız), güncellemeler siz bunu kapatana kadar bekler.

## Tüm paketler
<!-- pages: packages -->
İsteyenler için: kitaplıklar ve uçbirim araçları gibi uygulama olmayanlar dahil her pakette aramak için sol altta **Gelişmiş** seçeneğini açın. Günlük kullanımda buna gerek yoktur.

## Yazılım kaynakları
<!-- pages: sources -->
Yine **Gelişmiş** altında, **Yazılım kaynakları** yazılımın ve güncellemelerin nereden geldiğini gösterir. Lychee'nin ihtiyaç duyduklarında **Gerekli** yazar; diğerlerini kapatabilirsiniz.

Debian ve Raspberry Pi'deki **Seçenekler**, bu kaynakların bölümlerini açıp kapatır: ek yazılım, ara güncellemeler, deneme güncellemeleri ve kaynak kodu. Her biri ne işe yaradığını söyler. **Kaynak kodu** açıkken uçbirimde `apt source ad` bir paketin kaynak kodunu getirir. Her Pi'nin ihtiyacı olanlar hep açıktır.

Bazı yapımcıların kendi kaynağı vardır, böylece uygulamaları güncelleme de alır:

1. Yapımcının web sitesinde **Debian** üzerine nasıl kurulacağına bakın ve uçbirim satırlarını kopyalayın.
2. **Kaynak ekle…** seçeneğini seçin, yapıştırın ve **Denetle** düğmesine tıklayın. Market bunları yalnızca okur, hiçbir şey çalıştırmaz.
3. Market kaynağın kime ait olduğunu ve kaç paketi olduğunu gösterir. Parolanızı yazıp **Ekle** düğmesine tıklayın. Sonra uygulamayı adıyla kurun.

- Bir kaynağı işleten kişi, sonraki her güncellemeyle de Pi'nizdeki her şeyi değiştirebilir. Yalnızca güvendiğiniz yapımcıların kaynaklarını ekleyin.
- **Kaldır**, buradan eklediğiniz bir kaynağı kaldırır. Ondan kurduklarınız kalır, ama artık güncellenmez.
