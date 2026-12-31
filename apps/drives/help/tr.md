# Sürücüler yardımı

## Gördükleriniz
<!-- pages: drives -->
Solda bu Pi'nin diskleri vardır. **Bağlı sürücüler**, çıkarabileceğiniz veya biçimlendirebileceğiniz USB sürücüler, bellekler ve bellek kartlarıdır. **Bu Pi'nin içinde** olanlar yerleşik olan veya sistemin kullandığı disklerdir. Sistemin kullanmadığı yerleşik disk de açılabilir, yeniden adlandırılabilir ve biçimlendirilebilir; parolanız sorulabilir ve çıkarılamaz. Sistemin kullandığı diske yalnızca bakılabilir.

Sağda, üstte ne kadar boş yer olduğunu ve **Aç**, **Yeniden adlandır…**, **Çıkar**, **Denetle** ve **Biçimlendir…** düğmelerini görürsünüz. Sürücüde birden fazla şey varsa her bölümün kendi satırı olur. **Ayrıntılar** teknik bilgileri gösterir: model, aygıt, dosya sistemi, klasör ve diskin nasıl bölündüğü.

- **Aç** dosyaları gösterir.
- **Çıkar** son dosyaları yazar ve sürücüyü güvenle çekilebilir yapar. Her zaman önce bunu yapın.
- **Yeniden bağla** çıkardığınız ama hâlâ Pi'ye takılı olan bir sürücüyü geri getirir.
- Şifreli sürücü parolasıyla açılır: **Aç…** seçeneğini kullanın.

## Adı değiştirme
**Yeniden adlandır…** sürücüye başka bir ad verir. Üzerindeki dosyalar kalır. Sürücü bir an kapatılır, bu yüzden önce üzerindeki açık dosyaları kapatın.

Ad, FAT32 ve exFAT ile 11, ext4 ile 16 karakter olabilir; FAT32 ile her zaman büyük harfledir.

## Denetleme ve onarma
**Denetle** bir sürücüde hata arar; örneğin dosyalar artık açılmıyorsa ya da sürücü çıkarılmadan söküldüyse. Sürücüdeki hiçbir şey değişmez. Kısa süreliğine kapatılır, bu yüzden önce üzerindeki açık dosyaları kapatın. Büyük bir sürücü dakikalarca sürebilir.

Hata varsa **Onar…** seçeneğini kullanabilirsiniz. Bu, sürücüyü değiştirir ve hasarlı dosyalar kaybolabilir: hâlâ açabiliyorsanız önce dosyalarınızı başka bir sürücüye kopyalayın.

- **exFAT**, **FAT32** ve **ext4** denetlenip onarılabilir.
- **NTFS**, Windows’a aittir: onu yalnızca Windows düzgün denetleyebilir.

## Biçimlendirme
**Biçimlendir…** sürücüyü boşaltır ve kullanıma hazırlar. **Bu, tüm sürücüdeki her şeyi siler** ve geri alınamaz; bu yüzden önce yapımcıyı, boyutu ve üzerindeki adları denetleyin.

- **exFAT** Windows, Mac ve Linux'ta çalışır: çoğu sürücü için en iyi seçim.
- **FAT32** eski aygıtlarda da çalışır, ama 4 GB'tan büyük dosyalarla çalışmaz.
- **ext4** yalnızca Linux içindir: bu Pi'ye hep bağlı kalacak sürücü için en iyisi.

## Parolalı sürücü
Biçimlendirirken **Parolayla şifrele** seçeneğini açın. O zaman sürücüyü kaybetseniz bile üzerindekileri parola olmadan kimse okuyamaz. **Parolayı unutursanız dosyalarınız kaybolur**: kimse geri getiremez.

Sürücüyü bağladığınızda **Aç…** seçeneğine basıp parolayı yazın. **Kilitle** onu yeniden kapatır, çıkarmak da öyle.

- Böyle bir sürücü ext4 kullanır ve yalnızca bu Pi gibi Linux’ta açılır; Windows’ta veya Mac’te açılmaz.
- Açmak 1 GB’a kadar bellek kullanır. Az bellekli bir Pi’de, daha büyük bir Pi’de hazırlanan sürücü açılmayabilir.

## Karta kalıp yazma
**Kalıp yaz…**, indirdiğiniz bir Raspberry Pi sistemi gibi bir kalıbı bir karta ya da belleğe koyar. **Bu, sürücünün tamamındaki her şeyi siler**. Diskler önce dosyanın sağlam olup olmadığına ve sığıp sığmadığına bakar, ancak sonra sorar. Parolanızı yazarsınız; yazma bitince her şey yeniden okunup karşılaştırılır.

Yarıda durdurursanız, kalıbı yeniden yazana ya da biçimlendirene dek sürücü kullanılamaz.

- .img ve .iso ile çalışır; .xz, .zst, .gz, .bz2 veya .zip olarak paketlenmiş olanlarla da.
- Önceden ad, parola veya Wi-Fi ayarlamak mı istiyorsunuz? Bunu Raspberry Pi Imager yapabilir.

## Sürücüyü bölümlere ayırma
Bölüm, bir sürücünün kendi başına bir sürücü gibi çalışan parçasıdır. Bir sürücü seçin: şekil tüm bölümlerini ve boş alanı baştan sona gösterir. Bir bloğa tıklayın; altında onunla yapabilecekleriniz yer alır. Sürücünün tamamı için olanlar **Tüm sürücü** altındadır.

- **Yeni bölüm…** boş alanda bir bölüm oluşturur. Ötekiler olduğu gibi kalır.
- **Kaldır…** sorduktan sonra bir bölümü üzerindeki her şeyle birlikte siler.
- **Boyutu değiştir…** bir ext4 bölümünü büyütür veya küçültür; dosyalarınız kalır. Yalnızca hemen arkasında boş alan varsa büyüyebilir. Önemli dosyaları önce başka bir sürücüye kopyalayın.

Pi; exFAT, FAT32, NTFS ve şifreli bölümlerin boyutunu değiştiremez. O zaman dosyaları kopyalayın, bölümü kaldırın ve yenisini oluşturun.

## Diskin sağlığı
Birçok disk kendini izler (SMART). Disk bir şey bildirirse bunu **Ayrıntılar** altında, **Sağlık** satırında görürsünüz. Yakında bozulabileceğini bildirirse bu en üstte gösterilir: dosyalarınızı hemen başka bir diske kopyalayın, örneğin Yedekleme uygulamasıyla. Bellekler, bellek kartları ve bazı USB kutuları hiçbir şey bildirmez; o zaman böyle bir satır olmaz.

## Sürücü taktığınızda
Bildirim, klasörü hemen açma veya hiçbir şey: bunu Ayarlar'da **Varsayılan uygulamalar** sayfasında seçersiniz. Sol alttaki **Sürücü takınca…** düğmesi sizi oraya götürür.
