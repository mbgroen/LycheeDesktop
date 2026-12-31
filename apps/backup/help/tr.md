# Yedekleme yardımı

## Dosyalarım
<!-- pages: home -->
Bunlar belgeleriniz, resimleriniz, müziğiniz ve uygulama ayarlarınızdır (ev klasörünüz). Bir USB bellek veya disk bağlayın, **1. adım: disk seçin** altında ona tıklayın ve **Şimdi yedekle** düğmesine basın. Yedek *Lychee backup* klasörüne gider; sürücüdeki diğer şeyler kalır. **Başka disk seç…** başka bir disk seçmenizi sağlar.

- Sildiğiniz dosyalar yedekten de silinir. Geçici dosyalar ve Çöp kutusu atlanır.
- **Geri yükle…** dosyaları geri getirir. Pi'deki daha yeni dosyalar korunur, hiçbir şey silinmez.
- Sürücüyü çekmeden önce **Çıkar** düğmesine basın.
- Pi'ye yerleşik ikinci bir disk de seçilebilir. Dikkat: Pi bozulur veya çalınırsa o yedek de kaybolur.

## Tüm Pi
<!-- pages: system -->
Bu, Pi'nin açılabileceği başka bir diske her şeyi kopyalar: sistemi, uygulamalarınızı ve herkesin dosyalarını. Daha büyük veya hızlı bir diske geçmek ya da yedek bir disk bulundurmak için kullanın.

- Diski seçin. Yapımcısı, boyutu ve şu an üzerinde ne olduğu doğru diski seçmenize yardım eder. **Üzerindeki her şey silinir**, bu yüzden parolanız sorulur.
- Fazla küçük veya sistemin kullandığı bir disk seçilemez.
- Kopyalarken çalışmayı sürdürebilirsiniz. Durdurursanız disk açılış için kullanılamaz.
- Kopya bir SSD, USB sürücü veya bellek kartında olabilir. Önce neyin deneneceğini Ayarlar → Açılış ve hız bölümünden seçin.
- Eski ve yeni disk birlikte bağlı kalabilir.

## Bir Pi mi iki mi
- **Bu Pi**: kopya tıpatıp aynıdır; adı, SSH anahtarları ve VPN bağlantıları da. Taşınmak ve yedek disk için doğrusu budur. İkisini aynı anda kullanmayın.
- **İkincisi**: kopya ağda yeni bir kimlik ve yeni SSH anahtarları alır. VPN bağlantıları saklanır ama kendiliğinden başlamaz, çünkü bir anahtar çoğu kez aynı anda tek Pi için işler. İkinci Pi'ye Ayarlar → Wi-Fi ve ağ bölümünden başka bir ad verin.

Güvenlik duvarı ikisinde de aynıdır. Pi her yeniden başlatmada değişiklikleri unutuyorsa (Ayarlar → Açılış ve hız), kopyalamadan önce bunu kapatın.
