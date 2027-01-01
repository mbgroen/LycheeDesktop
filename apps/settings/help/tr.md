# Ayarlar yardımı

## Yolunuzu bulma
Ayarlar genel bakışla başlar: bu Pi, ilgi isteyenler (güncellemeler veya neredeyse dolu disk gibi) ve ağınızın, sesin ve görünümün şu anki ayarı. Değiştirmek için birine tıklayın.

![Ayarlar'ın genel bakışı](images/overview.png)

- *Ayarlarda ara* kutusuna **aradığınızı yazın**, örneğin "wifi" veya "parola". Enter ilk sonucu açar. Arama alanı her sayfada listenin üstündedir.
- Compass (**Super+Space**) da bu sayfaları bulur: sözcüğü oraya yazıp sayfayı hemen açın.
- Açmak için bir sayfaya tıklayın. Tüm gruplar solda kalır, açık olan sayfalarını gösterir.
- Listenin üstündeki **Genel bakış**, başladığınız yere döndürür.

Klavyeyle: ok tuşları sayfa seçer, Enter açar, **Alt+Sol** geri gider, **Ctrl+F** arar ve **F1** bu yardımı açar. **?** düğmesi bulunduğunuz sayfanın yardımını açar.

## Görünüm
<!-- pages: appearance -->
- **Açık veya koyu**: *Otomatik*, gün batımından gün doğumuna kadar koyudur. Yer, saat diliminizin şehridir; şehri olmayan saat dilimi 20.00'den 7.00'ye kadar koyudur.
- **Tema**: üst çubuğu, Dock'u, pencereleri ve uygulamaları renklendirir; uygun bir duvar kâğıdıyla.
- **Yazı boyutu** ve **Arka plan**: temanın manzarası veya Resimler klasöründen kendi resminiz.
- **Dock**: *Standart uygulamaları geri koy*, Dock'taki değişikliklerinizi geri alır. Uygulama eklemek veya çıkarmak için Dock'ta ona sağ tıklayın.
- **Çöp kutusu**: Dock'ta mı masaüstünde mi görüneceğini seçin. Dosyalar onu her zaman gösterir.

![Görünüm sayfası](images/appearance.png)

## Kendi temalarınız
**Renkleri değiştir…** (Görünüm sayfasında) şimdiki temanızdan kendi temanızı yapar:

1. **Tema rengi** ile başlayın: *Renk*, *Güç* ve *Açıklık* kaydırıcılarını kullanın veya `#B8304F` gibi bir renk kodu yazın. Diğer tüm renkler ona uyar.
2. Henüz olmadı mı? Başka bir noktaya tıklayıp o rengi de değiştirin. Artık diğerine uymaz. *Gündüz* ve *Gece* iki manzarayı da gösterir.
3. Bir ad yazıp **Temam olarak kaydet** seçin. Tema yerleşik olanların yanında görünür ve hemen kullanılır. Sonra değiştirmek için yine *Renkleri değiştir…* seçip aynı adı koruyun.

![Bir temanın renklerini değiştirme](images/theme-editor.png)

Renkler ne için:

- **Tema rengi**: düğmeler ve seçili olan. Üzerinde beyaz yazı okunabilmeli.
- **Koyu ton** ve **Açık ton**: renkli yazı ve arkasındaki sakin zemin.
- **Gökyüzü**, **Güneş** ve **Tepeler**: gündüz manzarası. Geceleri, koyu kipte, ayla birlikte kendi renkleri vardır.

Temanızın resmindeki çarpı onu kaldırır.

**Tema paylaşma**: *Temayı dosyaya kaydet*, birine verebileceğiniz bir tema dosyası yapar. **Tema ekle** böyle bir dosyayı ekler. İçinde yalnızca ad ve renkler olduğundan denemek güvenlidir.

## Ekranlar
<!-- pages: screens -->
Her ekranın **Çözünürlük**, **Yazı ve düğme boyutu** ve **Döndürme** ayarını seçin. İki ekranda, onları masanızda durdukları yere sürükleyin, **Ana ekran** seçin (üst çubuk ve Dock orada olur) veya projektör için olduğu gibi ikisi aynı şeyi göstersin diye **Ekranları yansıt**.

Taktığınız ekran hemen çalışır; diğerlerinin yanında ve uygun boyutta yazıyla (★). Değiştirdikleriniz **bu ekranlar için hatırlanır**: evde, işte ve projektörle farklı olabilir. Değişiklikten sonra görüntünün iyi olup olmadığı sorulur; yanıt vermezseniz 15 saniye sonra eski haline döner.

**Super+P** veya üzerinde ekran olan tuş; ekranlar yan yana, her ekranda aynısı, yalnızca diğer ekran ve yalnızca Pi'ninki arasında geçiş yapar. **Otomatik yerleştir** baştan başlar.

Raspberry Pi 4'te **Saniyede 60 kare 4K**, ilk HDMI girişindeki 4K ekranı daha akıcı yapar.

## Wi-Fi ve ağ
<!-- pages: network -->
**Yakındaki Wi-Fi ağları** altında bir ağ seçersiniz: tıklayıp parolasını yazın. Kilit, parola gerektiği anlamına gelir; *biliniyor* yazan ağın parolası Pi'de durur. Ekranın sağ üstündeki **hızlı panel** aynı ağları gösterir. Altında şunlar vardır:

- Pi'nin **adı** ve **Adres** bilgisi, telefonunuzla okutabileceğiniz bir kodla;
- Pi'nin bildiği Wi-Fi ağları: listede yakında olan ilki kullanılır; onları unutturabilir veya bir **Gizli ağ** ağına bağlanabilirsiniz;
- **Wi-Fi ülkesi**;
- **Wi-Fi güç tasarrufu**: Wi-Fi kopuyorsa bunu kapatın;
- sunucu olarak çalışan Pi için **Sabit adres**. Yanlış adreste Pi'ye yalnızca ekran ve klavyeyle ulaşabilirsiniz.
- doğrudan başka bir bilgisayara giden kablo için **kendi adresi** ve okulunuz veya şirketiniz istiyorsa **Vekil sunucu**.

## VPN
<!-- pages: vpn -->
VPN ile bu Pi internete bir VPN sağlayıcısının sunucusu üzerinden çıkar ya da iş veya ev ağınıza uzaktan ulaşır. Aynı anda biri bağlanabilir.

Sağlayıcınızın dosyasını (WireGuard, `.conf` veya OpenVPN, `.ovpn`) indirip **Dosya seç…** düğmesine tıklayın. Ayrı sertifikalarla mı geliyor? Hepsini aynı klasörde tutun. Ekledikten sonra **Bağlan** düğmesine tıklayın; üst çubuktaki kalkan açık olduğunu gösterir. WireGuard ile her şeyi **Elle…** de doldurabilirsiniz.

- Dosyadaki komutlar asla çalıştırılmaz; Ayarlar hangilerini atladığını söyler.
- Anahtarlarınız ve parolanız yalnızca sistemin okuyabileceği biçimde saklanır. Sonra dosyayı silebilirsiniz.
- Tüm trafik VPN'den geçerken, bağlıyken hiçbir şey dışından gitmez. Bağlantı koparsa trafiğiniz yine olağan yoldan gider.
- OpenVPN ile tüm trafiğin mi yoksa yalnızca VPN ağına ait olanın mı ondan geçeceğini seçersiniz.
- **Uzaktan erişim**'de açtıklarınıza VPN üzerinden de ulaşılır. Gerisini güvenlik duvarı durdurur.

## Çevrimiçi hesaplar
<!-- pages: accounts -->
Bir kez oturum açın, **Mail** ve **Takvim** hesabı kullansın. **Hesap ekle** altında türü seçin:

- **Google**: tarayıcınızda oturum açarsınız. Ayarlar parolanızı hiç görmez.
- **iCloud**: e-posta ve takvim birlikte, uygulamaya özel parolayla. account.apple.com adresinde, Oturum Açma ve Güvenlik altında oluşturun. Apple Hesabı parolanız çalışmaz.
- **Nextcloud**: takvimler, Nextcloud'unuzda Ayarlar → Güvenlik bölümünden alınan uygulama parolasıyla.
- **Diğer e-posta** ve **Diğer takvim**: IMAP veya CalDAV destekleyen her sağlayıcı. E-posta sunucuları kendiliğinden bulunur; bunun için yalnızca @ sonrasındaki bölüm Thunderbird listesine gider. Bulunamadı mı? **Sunucuları elle yaz…** kullanın.

Parola önce denenir, yalnızca güvenli bağlantı üzerinden. Dosyada değil, bu Pi'nin anahtarlığında tutulur. İkisi de olan hesapta **Mail'de kullan** ve **Takvim'de kullan** seçeneklerini seçebilirsiniz.

Parolanızı mı değiştirdiniz? **Yeni parola…** düğmesine tıklayın. Bir hesabı kaldırmak onu bu Pi'den çıkarır; e-postalarınız ve randevularınız sağlayıcıda kalır.

Microsoft (Outlook, Hotmail) yoktur: Microsoft, Mail'de olmayan bir oturum açma istiyor. O e-postayı tarayıcıda okuyun. Hesabın kişileri ve dosyaları kullanılmaz.

## Mail: okunmamış postalar ve ayarlar
**Henüz okunmamış** posta kalın harflidir ve önünde renkli bir çizgi vardır. Bir posta, açtığınız anda okunmuş sayılır. Sonraya bırakmak için ona sağ tıklayın ve **Okunmamış olarak imle** seçeneğini seçin.

Ayarlar Mail'in kendisindedir: üç çizgili düğmeye, ardından **Tercihler** öğesine tıklayın.

- **Sonraki iletiyi kendiliğinden seç** burada kapalıdır. Açıksa Mail en yeni postayı kendiliğinden açar ve o posta okunmuş sayılır.
- **Konuşma ön izlemesini göster** listede her postanın ilk sözcüklerini gösterir.
- **Kapatıldığında yeni postayı gözetle** pencere kapalıyken de yeni postayı bildirir. Mail o zaman çalışmayı sürdürür ve biraz bellek kullanır.
- Aynı menüdeki **Hesaplar** bölümünde imzanız ve ne kadar eski postanın indirileceği vardır.

**Bir postadaki resimler görünmüyor mu?** Bu bilerek böyledir: resimler yüklenince gönderen postayı okuduğunuzu öğrenir. Gönderene güveniyorsanız **Göster** düğmesine tıklayın.

## Dışarıdan erişim
<!-- pages: access -->
- **SSH** ve **VNC**: bu Pi'yi başka bir bilgisayardan, uçbirimle veya tüm masaüstüyle kullanın.
- **Klasörleri ağda paylaş**: bu Pi'nin bir klasörünü Mac veya PC'de açın. Önce bir **Paylaşım parolası** (giriş parolanızdan farklı), sonra **Klasör seç…** ve başkalarının yalnızca bakıp bakamayacağını veya dosyaları da değiştirebileceğini seçin.

Mac'te Pi, Finder'da *Ağ* altında görünür; Windows'ta Gezgin'in adres çubuğuna `\\` ve Pi'nin adını yazın.

**VNC artık bağlanmıyor mu, ya da VNC uygulamanız bunun başka bir Pi olduğunu mu söylüyor?** Uygulama, yeni bir kurulumdan veya yeni bir addan önceki Pi'yi hatırlıyor olabilir. Pi'yi oradaki listeden kaldırın ve **Ağ** sayfasındaki ada bağlanın. Hiçbir şey değiştirmediyseniz uyarıyı kabul etmeyin.

**VNC üzerinden kopyalama ve yapıştırma**, VNC uygulamanız panosunu paylaşıyorsa iki yönde de çalışır. Hiçbir şey gelmiyorsa o uygulamanın ayarlarında *pano* veya *clipboard* sözcüğünü arayın. Bazı eski uygulamalar yalnızca Batı Avrupa harflerini iletir, emoji iletmez.

![Uzaktan erişim sayfası](images/access.png)

## Güvenlik duvarı
<!-- pages: firewall -->
*Dışarıdan erişim* sayfasında.

**Güvenlik duvarı** diğer bilgisayarların buna bağlanmasını engeller. **Uzaktan erişim**'de açtıklarınız (SSH, VNC, paylaşılan klasörler) erişilebilir kalır; yazıcılar ve hoparlörler de. Kendi kurduğunuz sunucuya güvenlik duvarı açıkken ulaşılamaz. Kendi güvenlik duvarınızı mı kurdunuz? O zaman olduğu gibi kalır ve anahtar çalışmaz.

## Ses
<!-- pages: sound -->
Sesin nereden çıkacağını ve hangi mikrofonun kullanılacağını seçin; ses düzeyini, sol-sağ dengesini ve çalarken her uygulamanın ses düzeyini ayarlayın. **Uyarı sesi** bildirim gelince çalar.

![Ses sayfası](images/sound.png)

## Bluetooth
<!-- pages: bluetooth -->
**Aygıt eklemek** için onu eşleştirme kipine alın (kılavuzuna bakın) ve yanındaki **Eşleştir** düğmesine tıklayın. Kod isterse soru ekranın sağ üstünde görünür.

Zaten sahip olduğunuz aygıtı bağlayabilir, bağlantısını kesebilir, ona başka ad verebilir veya **Bu aygıtı unut** diyebilirsiniz. Unutulan aygıtı yeniden kullanmak için tekrar eşleştirin.

## Fare ve klavye
<!-- pages: input -->
İmlecin hızını ve ne kadar hızlı çift tıklamanız gerektiğini ayarlayın, doğal kaydırmayı (telefondaki gibi) seçin ve solak kullanım için düğmelerin yerini değiştirin. Klavye için: basılı tuşun ne zaman ve ne hızla yineleneceği. Klavye **düzeni** *Dil ve saat* altındadır.

**Dokunmatik yüzey** varsa kendi hızı ve kaydırması vardır: tıklamak için dokun (iki parmak: sağ tıklama), dokun ve sürükle, bastırınca nasıl sağ tıkladığınız, yazarken yok sayma ve fare takılıyken kapatma. İki parmakla kaydırın. Kıstırarak yakınlaştırma, tarayıcı gibi destekleyen uygulamalarda çalışır; üç veya dört parmakla pencere değiştirme yoktur.

Klavyedeki **parlaklık, ses ve ortam tuşları** kendiliğinden çalışır ve neyin değiştiğini kısaca gösterir. Ortam tuşları, Müzik veya tarayıcıdaki video gibi çalanı yönetir. Uçak kipi tuşu Wi-Fi ve Bluetooth'u kapatıp yeniden açar.

**Kopyalama ve yapıştırma** her yerde aynı çalışır: metni seçin ve kopyalamak için **Ctrl+C**, kesmek için **Ctrl+X**, yapıştırmak için **Ctrl+V** tuşlarına basın ya da menü için sağ tıklayın (klavyeyle: Menü tuşu veya Shift+F10). Terminalde bunlar **Ctrl+Shift+C** ve **Ctrl+Shift+V** tuşlarıdır. Kopyaladığınız şey, geldiği programı kapattığınızda da kalır; başka bir şey kopyalayana veya oturumu kapatana kadar. Bir parola kendi alanından kopyalanamaz ve bir parola yöneticisinin kopyaladığı şey saklanmaz.

## Klavye kısayolları
<!-- pages: shortcuts -->
*Fare ve klavye* sayfasında.

Bir kısayola tıklayıp yeni tuşlara basın. **Esc** iptal eder, **Backspace** kısayolu kapatır. Super, Ctrl veya Alt'ı başka bir tuşla birlikte kullanın. **Uygulama başlat** altında bir uygulamaya kendi kısayolunu verirsiniz.

İşe yarar birkaçı: **Super+Space** Compass'ı açar, **Super+D** masaüstünü gösterir, **Super+L** ekranı kilitler.

## Yazıcılar
<!-- pages: printers -->
Ağınızdaki veya USB'deki yazıcılar kendiliğinden bulunur. **Yazıcı ekle…**, sonra sizinkinin yanındaki **Ekle** düğmesine tıklayın. Burada ayrıca **Sınama sayfası** yazdırır, bir yazıcıyı **Varsayılan** yapar, mürekkebini görür ve yazdırma işlerini iptal edersiniz.

Listede yok mu? Yazıcının açık olduğunu ve USB ile ya da Pi ile aynı ağa bağlı olduğunu denetleyin.

## Varsayılan uygulamalar
<!-- pages: defaults -->
Web sayfalarını, e-postayı, müziği, videoyu, resimleri ve metni hangi uygulamanın açacağını seçin. **Tek dosya türü** altında bir dosya türü için başka uygulama seçebilirsiniz. RTF dosyaları, kuruluysa LibreOffice Writer'da, değilse **Metin düzenleyici** uygulamasında açılır.

Onun altında **Sürücü takınca** ne olacağını seçersiniz: bildirim, Dosyalar'da açma veya hiçbir şey. Sürücülerin kendisi **Sürücüler** uygulamasındadır: açma, çıkarma, yeniden adlandırma ve biçimlendirme.

## Bildirimler
<!-- pages: notifications -->
- **Rahatsız etme**: açılır pencere ve ses yok. Mesajlar sağ üstteki hızlı panelde bekler.
- **Kilit ekranında göster**: o zaman ekranı gören herkes uygulamayı ve başlığı okuyabilir.
- **Uygulamalar**: tek bir uygulamanın bildirimlerini kapatın. Uygulama ilk bildiriminden sonra burada görünür.
- **Dock'taki sayılar**: simge, siz uygulamayı veya hızlı paneli açana kadar uygulamanın kaç yeni bildirimi olduğunu gösterir. E-posta, okunmamış iletileri en son gördüğü hâliyle gösterir. *Rahatsız etme* açıkken ve burada kapatılan bir uygulamada sayı yoktur.

## Kişiler
<!-- pages: users -->
Kişi ekleyin, kaldırın, ad ve parola değiştirin ve kişileri ek haklar veren **Gruplar** içine koyun. Bir şeyi değiştirmek için yönetici önce kendi parolasıyla **Değişiklik için kilidi açın** düğmesine tıklar. *Yönetici* tüm Pi'yi değiştirebilir; *standart kullanıcı* onu kullanır ama ayarlarını değiştiremez.

## Giriş
<!-- pages: system -->
*Kişiler* sayfasında.

**Parola** değiştirin ve Pi'nin açılırken sorup sormayacağını seçin. *Yine de parola sor* Pi'yi kendiliğinden açar, ama kilit ekranıyla.

Başka biri Pi'yi bir süre kullanmak mı istiyor? Ekranı kilitleyip sağ altta **Kişi değiştir** seçin. Programlarınız açık kalır ve başkası onlara erişemez; müzik, başkası giriş yapana kadar çalar. Giriş ekranında, kaldığınız yerden sürdürmek için kendi adınızı seçin. Pi yeniden başlamadan veya kapanmadan önce kimin oturumunun hâlâ açık olduğunu söyler.

**VNC** ile mi izliyorsunuz? O zaman diğer kişi giriş yapınca bağlantı kesilir. Ekrandaki kişinin kullanıcı adı ve parolasıyla yeniden bağlanın.

## Güç ve kilit
<!-- pages: power -->
Ekranın ne kadar sonra kapanacağını, parolanızın ne zaman sorulacağını ve **Güç düğmesi** işlevini seçin. Düğmeyi birkaç saniye basılı tutmak Pi'yi her zaman kapatır. **Super+L** ekranı hemen kilitler.

VNC ile kullanılan monitörsüz bir Pi'nin kapatacak bir şeyi yoktur: ekranı açık kalır ve yine seçilen sürede kilitlenir.

**Kapattıktan sonra tamamen kapalı** ile Pi kapalıyken neredeyse hiç güç harcamaz. Hep güç isteyen bir ek kartla kullanmayın.

## Erişilebilirlik
<!-- pages: accessibility -->
Pi'de görmeyi, duymayı ve yazmayı kolaylaştırır.

- **Görme**: yüksek karşıtlık, daha büyük yazı, daha büyük imleç ve büyüteç: **Super** (Windows tuşu) tuşunu basılı tutup kaydırın. **Daha az hareket** animasyonları kapatır.
- **Dinleme**: Orca ekran okuyucusu, Tab ve ok tuşlarıyla ulaştıklarınızı sesli okur. İlk açışınızda kurulur.
- **Yazma**: ekran klavyesi; *yapışkan tuşlar* Shift, Ctrl veya Alt'a diğer tuşla birlikte değil, ondan önce basmanızı sağlar; *yavaş tuşlar* tuşu ancak biraz basılı tutunca sayar. **Dokunmatik ekranda her zaman** klavyeyi kendiliğinden getirir.

## Bu Pi hakkında
<!-- pages: about -->
Pi'nizin modeli, belleği ve sistemin ve Lychee Desktop'ın sürümleri. **Market'i aç**, sistem ve uygulama güncellemelerine götürür.

## Dil ve saat
<!-- pages: region -->
Menüler, tarihler ve sayılar için **Dil**, **Klavye**, **Saat dilimi** ve Wi-Fi ülkesini seçin. Tarih ve saat, saatin altındaki takvimden ayarlanır.

**Saat** 24 saat (14.30) veya 12 saattir (ÖS 2.30), **Haftanın ilk günü** Pazartesi, Cumartesi veya Pazar'dır. *Otomatik*, dilinizin yaptığını yapar. İkisi de hemen işler: üst çubukta, takvimde ve kilit ile giriş ekranında. GNOME Calendar 12 veya 24 saate de uyar, ama haftayı dilinizdeki gibi başlatır.

## Açılış ve hız
<!-- pages: boot -->
Pi açılırken olanlar için:

- masaüstüne veya metin ekranına, resimle veya yazıyla açılma;
- Pi'nin neden çöktüğünü bulmak için **Günlükleri yeniden başlatmadan sonra sakla**;
- **Şu an açıldığı yer**: Pi'nin şu anda çalıştığı sürücü;
- **Önce denenecek**: Pi'nin önce SD kartı mı, SSD'yi mi, USB sürücüyü mü deneyeceği;
- Pi'nin kendi açılış programı olan **Önyükleyici** güncellemesi;
- daha hızlı işlemci (yalnızca iyi soğutmayla) ve ses kartı, kızılötesi alıcı veya saat modülü gibi ek donanım.

Çoğu değişiklik yeniden başlatınca işler.

## Başarım
<!-- pages: performance -->
*Açılış ve hız* sayfasında.

Sıcaklığı görün, Pi 5'te USB aygıtlarına daha çok güç verin (yalnızca resmi 27 W veya 5 A güç kaynağıyla) ya da kutu fanını ayarlayın.

**Yeniden başlatınca değişiklikleri unut**, örneğin sınıfta, her yeniden başlatmada Pi'yi eski haline döndürür. Bunu açtıktan sonra kaydettiğiniz her şey, ev klasörünüzdeki belgeler ve fotoğraflar da, sonraki yeniden başlatmada kaybolur. USB sürücüdeki dosyalar kalır. Aynı sayfadan kapatın; o da yeniden başlatma ister.

## Gelişmiş
<!-- pages: advanced risky -->
Yalnızca az kişinin ihtiyaç duyduğu şeyler. Ne yaptığını bilmiyorsanız ayarı olduğu gibi bırakın.

İlk bölüm zararsızdır: seri kabloyla giriş, ağ bağdaştırıcılarının adları, ağdan açılış veya kurulum ve eski televizyon. **Ağdan açılış** yalnızca hiçbir sürücüde sistem yoksa bir şey yapar.

**Zarar verebilir** altında bir hata sistemi kaybettirebilir; bu yüzden her ayar neyin ters gidebileceğini söyler ve bir kez daha sorar. Önce yedek alın.

- **Önyükleyiciyi sıfırla**, açılış programındaki bir değişiklikten sonra Pi kötü açılıyorsa yardım eder.
- **Deneme sürümleri (beta)** bitmemiş güncellemeler verir. Eski sürümlere kolayca dönemezsiniz.
- **Parolasız yönetici** her programın tüm Pi'yi değiştirmesine izin verir. Açmak parolanızı ister; kapatmak istemez.
