# KünefeCraft Launcher – iOS

SwiftUI + SceneKit ile oluşturulan bağımsız Minecraft Bedrock sunucu yardımcısı. iOS 16 ve üzeri hedeflenir. Minecraft oyunu pakete dahil değildir; oyuncunun kendi yasal Minecraft Bedrock uygulaması kurulu olmalıdır. Bu proje Mojang/Microsoft ile bağlantılı resmi bir uygulama değildir.

## Xcode ile IPA alma

1. ZIP'i Mac üzerinde aç ve `KunefeCraft.xcodeproj` dosyasına çift tıkla. Xcode 16 veya daha yeni bir sürüm önerilir.
2. KunefeCraft hedefini seç > Signing & Capabilities > Automatically manage signing > kendi Apple Developer Team hesabını seç. Bundle ID çakışıyorsa kendi benzersiz ID'ni yaz.
3. iPhone bağla ve Run ile cihazda test et. Minecraft yüklüyken Oyna düğmesini test et.
4. Hedef cihaz olarak Any iOS Device (arm64) seç, Product > Archive yap.
5. Organizer > Distribute App > hesabının desteklediği kayıtlı cihaz dağıtımı (Ad Hoc / Release Testing) veya uygun diğer dağıtım seçeneği > Export. Xcode uygun sertifika ve provisioning profiliyle IPA üretir. App Store/TestFlight için ilgili dağıtım yolunu seç. IPA'nın tüm iPhone'larda otomatik kurulacağı garanti edilmez.

Apple dokümanı: https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices

## Sunucu entegrasyonu

- Adres: oyna.kunefecraft.com.tr
- Port: 19132 (doğrulanmamış varsayılan Bedrock portu; uygulama ayarlarından değişir).
- Web sitesi: https://kunefecraft.com.tr/ (harici tarayıcıda açılır).
- Durum: https://api.mcsrvstat.us/bedrock/3/ üzerinden üçüncü taraf sorgusu; servis kesintileri ve önbellek mümkündür. Sunucu yanıtı alınamaması kesin olarak sunucu kapalı demek değildir.
- Oyna düğmesi `minecraft://connect?serverUrl=...&serverPort=...` ile kurulu Minecraft uygulamasına geçiş ister. Microsoft bu URI'lerin değişebileceğini belirtir; iOS üzerinde gerçek cihaz testi gerekir. Adres panoya da kopyalanır. Otomatik bağlantı olmazsa Minecraft > Oyna > Sunucular bölümünden adres ve port elle girilir.
- Java sunucusu ise mobil cihazdan giriş için Geyser veya başka uyumlu Bedrock köprüsü gerekir.
- Duyuru listesi, push bildirimleri, mağaza ve hesap entegrasyonu bu sürümde yoktur. Web sitesinin API'si ve sunucu türü doğrulanmamıştır.

## Yönetici paneli: API sözleşmesi

Admin ekranı, güvenli HTTPS API istemcisidir. Backend bu pakete dahil değildir ve varsayılan API adresi boştur; gerçek sunucuya bağlanmadan işlem yapmaz. Yönetici kendi yetkili API adresini girmelidir (ör. https://admin.example.com/api). Sadece kendi kontrol ettiğin güvenilir HTTPS API'ye yönetici parolanı gir. Minecraft/Microsoft hesabının parolasını girme.

Beklenen uç noktalar:

- `POST /api/login` JSON: `{ "username": "...", "password": "..." }` -> HTTP 200 `{ "token": "..." }` (kısa ömürlü erişim tokenı).
- `POST /api/actions` Authorization: `Bearer TOKEN`, JSON `{ "action": "kick", "value": "oyuncu" }` -> HTTP 200 `{ "message": "İşlem tamamlandı" }`.
- İzinli action değerleri: kick, ban, unban, announce, start, stop, restart, maintenance_on, maintenance_off. Oyuncu komutlarında value oyuncu adı; announce için mesaj; diğerlerinde boş string.
- API her istekte yetkiyi doğrulamalı; RBAC, rate-limit, parola hash, token süresi/iptali, girdi kontrolü ve denetim kayıtları uygulamalı. RCON/hosting API bilgilerini sadece backend'de sakla. Komutları allowlist ile eşleştir; kullanıcı girdisini shell komutuna ekleme. Sunucu durdurma/başlatma işlemleri için hosting sağlayıcısının resmi yönetim API'si gerekir.
- Uygulama tokenı yalnızca ekranın oturumu süresince bellekte tutar, yönlendirme takip etmez ve parolayı giriş isteğinden sonra temizler. Yerel çıkış tokenı backend'de iptal etmez; gerçek backend kısa ömür ve iptal mekanizması sağlamalıdır.

## Doğrulama

Linux ortamında Swift sözdizimi (`swiftc -frontend -parse`) ve Xcode proje plist biçimi kontrol edildi. Apple iOS SDK/Xcode mevcut olmadığından iOS type-check, gerçek cihaz testi, archive ve code-sign işlemleri yapılmadı. Bu ZIP kaynak projedir; IPA değildir.
