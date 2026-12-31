# Pi Lab yardımı

## Pinler
<!-- pages: pins -->
Pi'de LED, düğme ve sensör bağlamak için 40 pin vardır. Pi Lab hepsini gösterir. Ne yaptığını görmek için bir pine tıklayın.

![Pin haritasıyla Pi Lab](images/pins.png)

GPIO pini için şunlardan birini seçersiniz:

- **Giriş**: düğme gibi bir şeyi ölçmek.
- **Çıkış**: LED gibi bir şeyi açıp kapatmak.
- **PWM**: LED'i kısmak veya motorun hızını ayarlamak.

Giriş veya Çıkış seçince bir Python örneği görürsünüz; onu **kopyalayabilir** veya kod düzenleyicinizde açabilirsiniz. **Geri al**, Pi Lab'in değiştirdiği her pini eski haline getirir.

Klavyeyle **Tab** pinlere gider, **ok tuşları** birini seçer.

## Güvende kalın
Pinler **3,3 voltla** çalışır. GPIO pinine asla 5 volt bağlamayın ve LED'in önüne her zaman direnç koyun. Emin değilseniz kabloları oynatmadan önce Pi'yi kapatın.

## Arabirimler
<!-- pages: interfaces -->
**I²C**, **SPI**, **seri** ve **1-Wire** açılıp kapatılır: Pi'nin sensörlerle ve diğer parçalarla konuşma yolları. Bazen değişikliğin işlemesi için yeniden başlatmanız gerekir. Sağda neyin bağlı olduğunu görürsünüz: sensörler, kamera, HAT (ek kart) veya PCIe aygıtı.

## Başlangıç projeleri
<!-- pages: projects -->
Yanıp sönen LED'den sıcaklık sensörüne, başlamak için küçük projeler. Her biri neye ihtiyacınız olduğunu ve nasıl bağlanacağını söyler. **Pin haritasında göster** kullanılacak pinleri işaretler; kodu doğrudan düzenleyicinizde açabilirsiniz.

![Başlangıç projeleri](images/projects.png)
