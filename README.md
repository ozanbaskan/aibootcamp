# EVREN Asistan · Linux 5.1 / Windows ve macOS 5.0

[Öğrenci rehberi ve indirmeler](https://ozanbaskan.github.io/aibootcamp/) · [27 sayfalık PDF](https://ozanbaskan.github.io/aibootcamp/EVREN-Rehber.pdf)

**ChatGPT masaüstü uygulaması zaten kuruluysa ve sol üst menüde Codex görünüyorsa ilk adımı atlayın.** [EVREN Asistan’ı indirin](https://ozanbaskan.github.io/aibootcamp/#indir) ve görsel rehber için aşağı kaydırın.

**Pardus ve Linux’ta Codex terminalde açılıyorsa ChatGPT masaüstü kurulumu atlanabilir.** [Linux 5.1-3 paketini indirin](docs/indir/EVREN-Asistan-5-Linux.deb?raw=true) ve [görsel terminal adımlarını izleyin](https://ozanbaskan.github.io/aibootcamp/#pardus). Eski DEB kurulumunun üzerine güncelleme yapabilirsiniz.

Diğer durumlarda önce [ChatGPT masaüstü uygulamasını indirin](https://chatgpt.com/download/) ve kurun. Uygulamayı açıp sol üst menüde Codex’i kontrol edin. Tarayıcıdan ChatGPT’ye giriş yapmak yeterli değildir.

EVREN Asistan, ChatGPT masaüstü uygulamasını ayrı bir ders profiliyle açar. Normal ChatGPT ayarlarına yazmaz. Geçiş yapmadan önce çalışmanızı kaydedin. Açık ChatGPT ve ona bağlı Codex işlemleri, onay verdiğinizde zorla kapatılır.

## Pardus ve Linux’ta terminalle çalışma

1. Grafik masaüstünde bir terminal açıp `codex --version` ile Codex CLI kurulumunu kontrol edin. Asistan Codex CLI’ı kendisi kurmaz.
2. Uygulamalar menüsünde EVREN Asistan’ı açın. Yalnızca CLI varsa **EVREN’i kur · Terminal** görünür. İkisi de kuruluysa **ChatGPT masaüstü** veya **Codex terminali** seçeneklerinden birini seçin. Terminal için aşağıdaki adımlarla devam edin.
3. Kendi projenize ait bir klasör seçin. Ev klasörü veya yazılamayan bir dizin seçtiyseniz **Yeni proje oluştur ve devam et** ya da **Başka klasör seç** düğmesini kullanın. Eski sürümde E131 görüyorsanız Linux 5.1-3 paketine güncelleyin. Anahtar sorulursa yalnızca asistanın anahtar alanına girin. Açık ChatGPT ve Codex oturumları terminal yolunda kapatılmaz.
4. Yeni terminalde `/status` ile model sağlayıcısının `evren` ve klasörün doğru olduğunu kontrol edin. Eski sohbetleri aynı proje klasöründe `/resume` ile açabilirsiniz.

![Masaüstü ve terminal seçenekleri](docs/img/linux-choice.png)
![Linux 5.1 terminal seçeneği](docs/img/linux-terminal.png)
![Codex terminalinde EVREN ve proje izinleri](docs/img/linux-status.png)

## Öğretmenler için

- Windows 10/11 için ZIP dosyasının tamamını ayıklayın. EVREN Asistan.exe dosyasını açın. PowerShell 5.1 ve .NET Framework kullanan başlatıcı kurulum sırasında konsol açmaz.
- Apple Silicon için macOS ZIP dosyasını ayıklayın. Uygulama GitHub Actions üzerinde oluşturuldu. Apple geliştirici sertifikası ve noter onayı yoktur. Intel Mac paketi bulunmuyor.
- Debian, Ubuntu ve Pardus için DEB paketini sistemin paket kurucusuyla yükleyin. Python 3.9+, Tk, libsecret-tools, xdg-utils ve bubblewrap gerekir. Anahtar kaydı için masaüstü anahtarlığı kullanılır. Asistan grafik oturumda çalışır. CLI için Xfce Terminal, GNOME Terminal, Konsole, x-terminal-emulator veya xterm gerekir. Terminal desteği Ubuntu 24.04 ve Debian 12 üzerinde Codex CLI 0.172.0 ile denendi. Pardus üzerinde ayrıca doğrulanmalıdır.
- Paketlerin doğrulanmış yayıncı imzası yoktur. [SHA-256 dosyası](docs/indir/SHA256.txt) ile indirilen kopyaları karşılaştırın. Okul güvenlik ilkelerini değiştirmeyin.
- Her öğrencinin ayrı sistem hesabı olmalıdır. Ortak hesapta anahtar kaydını kapatın. Kayıt Windows DPAPI, macOS Anahtar Zinciri veya Linux Secret Service üzerinden yapılır. Aynı kullanıcı hesabı anahtara ve sohbetlere erişebilir. Anahtarı sohbete, hata raporuna veya GitHub’a eklemeyin. Açığa çıkmış anahtarı EVREN panelinden iptal edin.
- Asistan yalnızca anahtar sahibi kabul ederse EVREN koşullarını onaylar. Proje modu workspace-write ve never kullanır. Bazı eylemler engellenir. Proje dışındaki okumalar tamamen engellenmeyebilir. EVREN’e gönderilen içeriklere dikkat edin. Tam erişim yerel kullanıcı yetkileriyle çalışır. Öğrencilere açmayın.
- Model sırası önce qwen3.8-flash-next, sonra deepseek-v4.1-flash ve glm-5.3 şeklindedir. Kullanılabilir modeller hesaba bağlıdır. Sonraki açılışlar profilin mevcut modelini tercih eder. Başlatıcı her açılışta ücretli model denemesi yapmaz.
- Önce Windows için Hızlı Yardım veya üç sistem için [RustDesk](https://rustdesk.com/docs/en/client/) gibi kurumun onayladığı bir istemciyi hazırlayın. Asistan bu istemcileri açar. Kendisi servis kurmaz, kendiliğinden bağlantı başlatmaz ve komut dinlemez. RustDesk ayrıca kurulduğunda kendi hizmetlerini yükleyebilir. Erişimi her bağlantı için elle onay ve görünür oturumla sınırlayın. Kalıcı parola veya gözetimsiz erişim kullanmayın. Oturum sonunda bağlantıyı kesin. Anahtar ekranı açıkken paylaşım yapmayın.
- Windows’ta [Hızlı Yardım](https://support.microsoft.com/en-gb/windows/apps/solve-pc-problems-remotely-using-quick-assist) ile eğitmen kod üretir, öğrenci kodu girer. Görüntüleme ve denetim için ayrı izinler vardır. RustDesk’te eğitmen cihaz kimliğiyle istekte bulunur, öğrenci onaylar. İşletim sisteminin ekran paylaşımı ve erişilebilirlik izinleri gerekebilir. Bu kontrol proje modundan bağımsızdır.

## Kaynaklar

Unix uygulaması evren.py, Linux paket üreticisi build-deb.sh, Windows kaynakları windows klasöründedir. macOS iş akışı uygulamayı paketler. test_evren.py kişisel veriler yerine geçici profilleri kullanır. test_help.py yalnızca izole test masaüstüne yöneliktir.

ChatGPT’nin izin menüsünü görünür yapmak için asistan yalnızca EVREN profilindeki masaüstü durumunu yedekleyerek günceller. Bu uygulamaya özgü ayarlar yeni sürümlerde değişebilir. İlk tanıtım ekranı bir kez çıkabilir. Ders öncesi model adını ve izin menüsünü kontrol edin.
