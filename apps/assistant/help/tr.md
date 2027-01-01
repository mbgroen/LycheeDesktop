# Pit Crew yardımı

## Bir şey sormak
<!-- pages: chat -->
Sorunuzu alta yazıp Enter'a basın; Shift+Enter yeni bir satır başlatır. Yanıt yazılırken görünür, **Durdur** onu keser. Solda konuşmalarınız vardır. **Yeni konuşma** (Ctrl+N) boş bir konuşma başlatır; çöp kutusu birini siler, ama klasörünüzdeki dosyalar kalır.

## Dosya ve resim ekleme
<!-- pages: chat -->
Ataşa tıklayın, dosyaları konuşmanın üzerine sürükleyin ya da kopyalanmış bir resmi yapıştırın. Onları sorunuzun üstünde görürsünüz ve çarpıyla geri çıkarırsınız. Pit Crew yalnızca o dosyaların bir kopyasını alır, bulundukları klasörü değil, ve onları değiştiremez. Eklediğiniz şeyler modelin sağlayıcısına gider. Konuşmayı silerseniz kopyalar da silinir.

## İzin vermek
<!-- pages: chat -->
Pit Crew klasörünüzde dosya oluşturabilir, değiştirebilir ve orada komut çalıştırabilir. Önce sorar ve tam olarak ne yapmak istediğini gösterir.

- **İzin ver**: yalnızca bu kez.
- **Bu konuşmada buna her zaman izin ver**: **Yeniden sor** düğmesine tıklayana kadar burada bunu bir daha sormaz.
- **Reddet**: yapılmaz.

Emin değilseniz reddedin ve Pit Crew'a bunun ne işe yaradığını sorun.

## Bir konuşmanın seçenekleri
<!-- pages: options -->
**Seçenekler** ile bu konuşma için neyin geçerli olduğunu seçersiniz. Yeni bir konuşma yine standart seçimlerle başlar.

- **Model**: bu konuşmanın modeli. Her model resimlere bakamaz.
- **İnternet**: **Kapalı**: konuşmada hiçbir şey interneti kullanamaz. **Yalnızca uzantılar**: standart seçim; Pit Crew'un kendisinin interneti yoktur. **Açık**: komutlar da kullanabilir ve Pit Crew'un okuyabildiklerini gönderebilir. Bu yüzden ne istediğine iyi bakın.
- **Düşünme**: daha uzunu zor sorularda yardımcı olur, ama daha çok zaman alır ve daha pahalı olabilir.
- **Uzantılar**: hangilerinin katıldığı.

Bir değişiklikten sonra Pit Crew, her zaman izin verilmiş şeyler için yeniden izin ister.

## Anahtar almak
<!-- pages: setup -->
Bir sağlayıcı seçip **Anahtar oluştur…** düğmesine tıklayın. Web sitesinde bir hesap ve bir anahtar oluşturursunuz. Anahtarı kopyalayın, Pit Crew'a yapıştırın ve **Kontrol et ve kaydet** düğmesine tıklayın. Anahtarı asla başkasına vermeyin.

- **OpenRouter** ücretsizdir: bir hesap yeter. Günde yaklaşık 50 sorunuz olur ve bir iş birkaçını harcayabilir. Sağlayıcı bu sayıyı değiştirebilir.
- **Anthropic** ve **OpenAI** kullandığınız kadarı için para alır. Kendi uygulamalarının aboneliği burada geçmez.

Ücretsiz bir model bazen yoğun veya yavaş olur; o zaman başkasını seçin. Bazıları yalnızca OpenRouter'ın web sitesindeki gizlilik ayarlarında sorularınızın onları geliştirmek için kullanılmasına izin verirseniz çalışır.

## Neleri görebilir
<!-- pages: setup -->
Pit Crew yalnızca seçtiğiniz klasördeki ve bir soruya eklediğiniz dosyaları görür, diğer dosyalarınızı görmez. Bir konuşma için açmadığınız sürece kendisinin interneti yoktur. Okudukları sağlayıcıya gönderilir. Bu yüzden parolaları ve başkalarının özel bilgilerini o klasörün dışında tutun ve kaybetmek istemediğiniz dosyaların bir kopyasını saklayın.

## Uzantı ekleme
<!-- pages: extensions -->
Bir uzantı, Pit Crew'a yapabileceği yeni bir şey kazandırır. **Uzantı ekle** düğmesine tıklayın ve web sitesinin diğer asistanlar için verdiğini yapıştırın: bir komut, bir web adresi veya bir ayar parçası. Gerekiyorsa anahtarını girin, neler yapabileceğini seçin ve **Kontrol et ve ekle** düğmesine tıklayın. Pit Crew onu bir kez başlatır ve neler yapabildiğini gösterir. Bu başarısız olursa hiçbir şey saklanmaz.

Anahtar düğmesi onu açar ve kapatır. Değiştirmek veya kaldırmak için bir uzantıya tıklayın. Bazıları önce bir program ister: `npx` ile başlayan bir komut için `npm` paketini yükleyin.

## Uzantı dosyası ekleme
<!-- pages: extensions -->
Bazı uzantılar `.mcpb` ile biten bir dosyadır. Dosyalar'da ona çift tıklayın veya **Uzantı ekle** ve ardından **Dosya seç…** düğmesine tıklayın. Onu kimin yaptığını söylediğini ve neler yapabildiğini görürsünüz; bunu kimse denetlememiştir. Ayarlarını doldurun ve **Kontrol et ve ekle** düğmesine tıklayın. Aynı uzantının daha yeni bir dosyası eskisinin yerine geçer ve ayarlarınızı korur.

Bundan sonra listede ayrı bir uzantıdır. Ayarlarını daha sonra değiştirmek ya da onu kaldırmak için yanındaki **Ayarlar** düğmesine tıklayın. Dosyanın kendisine artık gerek yoktur.

Node gerekiyorsa Pit Crew onu tek tıklamayla yükler. Bazı dosyalar yalnızca Mac veya Windows içindir; o zaman Pit Crew bunu söyler. Bir ayar SSH anahtarı gibi gizli bir dosya isterse nerede olduğunu yazın, örneğin `~/.ssh/id_ed25519`: o zaman uzantı yalnızca o dosyayı okuyabilir.

## Bir uzantı neler yapabilir
<!-- pages: extensions -->
Uzantı başka birinin programıdır, bu yüzden yalıtılmıştır. Yalnızca seçtiğiniz klasörleri görür ve ağı yalnızca izin verirseniz kullanır. Anahtarları anahtarlıktadır. Pit Crew bir uzantıyı kullanmadan önce sorar; **Bu konuşmada buna her zaman izin ver** o zaman uzantının yapabildiği tek bir şey için geçerlidir, hepsi için değil.

Web adresi olan bir uzantı başka birinin bilgisayarında çalışır ve Pit Crew'un sordukları oraya gider. Bu yüzden yalnızca güvendiğiniz bir uzantıyı ekleyin.

## Terminalde
<!-- pages: terminal -->
Pit Crew bir terminalde de çalışır, başka bir bilgisayardan da SSH ile: `pitcrew` yazın. Konuşmalar, model ve uzantılar penceredekiyle aynıdır. `pitcrew -c` son konuşmanıza devam eder, `pitcrew "sorunuz"` hemen bir şey sorar. Kullanabileceğiniz tuşlar altta yazar. Pi'nin kendisinde **Ctrl+V** veya sağ tıklama ile yapıştırırsınız; SSH üzerinden ise kendi terminal programınızın tuşlarıyla. **F6** ile konuşmanın seçeneklerini seçer, **Ctrl+O** ile bir dosya eklersiniz.

Pit Crew izin istediğinde izin vermek için **1**, bu konuşmada her zaman izin vermek için **2**, reddetmek için **3** tuşuna basın. SSH ile anahtarlık kilitli olabilir: o zaman parolasını yazın, bu genellikle oturum açtığınız paroladır. Uzantılar pencerede eklenir.
