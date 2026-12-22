# LabManager v1.0.0 • sürüm takip kaydı

Son güncelleme 22 Aralık 2026 UTC • dizzy • feature/security-review • başlangıç 46ccefd
**Karar: NO-GO.** İşaretler yalnız kanıtlanan kontrolleri gösterir. Geçmişte bildirilen 354 yürütüm, 51 skip, 941 satırlık restore ve gerçek e-posta akışı yeni test sayısına dahil değildir.

## 4.6.4.3 • Production yedek ve yapılandırma

- [x] Ubuntu 22.04.5, Docker ve nginx aktif. API loopback /health healthy. 5432, 8001, 9090, 9093, 3000 ve 80 loopback üzerinde. 3001, 8000 ve 9443 IPv4 ve IPv6 wildcard dinliyor. Firewall ve gerçek erişim kapsamı henüz bilinmiyor.
- [x] Üç timer planlı. Günlük backup 00:00, haftalık restore Pazar 01:00, sertifika kontrolü 02:00 UTC. Son üç service Result=success, ExecMainStatus=0, drop-in yok, reload gerekmiyor. Altı unit ve kurulu sertifika betiği kaynakla byte düzeyinde aynı.
- [x] Textfile metriklerinde son başarılar backup 21 Aralık, restore 20 Aralık. 31 yedek, son dump 13192 bayt, backup dizini 0700, .env 0600, dört sbin betiği 0750. Ev dizinindeki eski manuel dump 0600, saklama kapsamını incele.
- [x] Operatör, 22 Aralık'ta ikinci SSH terminalinde 32 arşivin denetimden geçtiğini bildirdi. En yeni dizin labmanager-20261222T000014Z. Dört kurulu betik 46ccefd ile aynı. Bu sonuç sahiplik, izinler, dosya türü, link sayısı, boş olmayan dosyalar ve dump SHA-256 karşılaştırmasını kapsar. Yeni restore adayı henüz kurulu değil.
- [ ] Dokuz çalışan container için uptime kanıtı alındı. İmaj ID, mount, network, UID, yetkiler ve kaynak sınırlarını ayrıca doğrula. PostgreSQL 17.12, tek revision a71c92e4b605 ve ssl off önceki salt okunur bağlantıda doğrulandı.
- [x] Disk %79, 21 GiB boş, RAM yaklaşık 13 GiB kullanılabilir. Paket sensörü anlık 48 °C. Hostta 12 timeout zombie aynı ebeveyne bağlı, 14 paket güncellemesi ve reboot işareti mevcut.
- [ ] Zombie kaynağı, disk artışı, sıcaklık trendi ve firewall kapsamını incele. Bakım penceresi ve onay olmadan güncelleme veya reboot yapma.

İlk kaynak yedeği özel geçici dizinde, git tarafından izlenen ve ignore dışı dosyaları kapsıyor. tar karşılaştırması geçti. Geri dönüşte yalnız ilgili dosyanın farkını seçerek geri al. Production değişmedi. Veritabanı kurtarma garantisi henüz verilmedi.

## 4.6.5 • Repository

- [x] 15 modified, 22 untracked (dosya bazında), staged yok. origin main başlangıç HEAD ile aynı. Uzak feature branch sorguda yok. git fsck --full --no-dangling ve git diff --check temiz. docker compose config -q geçti.
- [x] Son diff, paket kilitleri, ignore kuralları, worktree ve tarihçe secret taraması, allowlist kontrolü.

## 4.6.6 ve B • PostgreSQL

- [ ] Roller, sahiplik, ACL, SCRAM, HBA, healthcheck, sır dağıtımı ve TLS yaşam döngüsünü doğrula.
- [ ] Yedek erişimi, şifreleme, yetkiler, restore izolasyonu, tutarlılık ve systemd kontrollerini kapat.
- [ ] TLS ve rollback prosedürünü adayda uygula. Migration güvenlik kararını ve bağımsız onayı kaydet.

## C–G • teslim kapıları

- [ ] Redis ACL, Prometheus, Grafana, nginx, systemd, test otomasyonu ve GitHub Actions incelemesini tamamla.
- [ ] Trivy filesystem ve image, Python ve npm taramalarını değerlendir. Açık kritik/yüksek bulguları kapat veya risk kararını kaydet.
- [x] Backend, auth ve kullanıcı izolasyonu, PostgreSQL ve Redis entegrasyon testlerini doğrula.
- [x] Frontend temiz kurulum, coverage, lint, build ve Playwright tarayıcı matrisini doğrula.
- [ ] Monitoring regresyonu, yedek kurtarma ve production smoke kontrollerini tamamla.
- [ ] README, mimari, yapılandırma, API, güvenlik, deployment, kurtarma, test, sorun giderme ve sürüm notlarını gözden geçir.
- [ ] PR ve yeşil Actions sonuçları.
- [x] Mantıksal commitler ve feature push.
- [ ] Onaylı main birleştirme, v1.0.0 etiketi ve release, onaylı deployment, sağlık ve geri dönüş doğrulaması.

## 21 Aralık • ara değerlendirme

| Aşama | Kanıt ve dosyalar | Açık iş ve karar |
|---|---|---|
| A ve 4.6.4.3 | Üç timer enabled/active. Dört /usr/local/sbin betiği root:root 0750, altı unit 0644, database dizini root:root 0700. Üç nginx dosyası kurulu kopyalarıyla eşleşti. deploy/scripts/audit-backups.py için 6 sentetik test geçti. | Arşivler ve ayrıcalıklı betiklerin içerikleri yetki bekliyor. Önce bu denetimi tamamla. |
| 4.6.5 | Başlangıç kaynak yedeği SHA-256 ile doğrulandı. Gitleaks 8.30.1 başlangıçtaki 30 commit ve aday dosya kümesinde temiz. Ignore edilen .env için tam dizinde 4 gerçek yerel eşleşme var. Allowlist kapalıyken adayda yalnız dependencies.patch satır 36 Go modül checksum eşleşmesi var. Üç patch hash değeri Dockerfile ile aynı. | Secret dosyalarını staging dışında tut. Patch bağlam işaretlerini korumak için .gitattributes yalnız ilgili diff dosyalarında whitespace ayarını değiştirir. |
| B ve 4.6.6 | app/database_tls.py, app/database.py, migrations/env.py ve Compose TLS ek dosyası hazır. Alembic tek head a71c92e4b605. Eksik CA ile online komut bağlantı öncesi engellendi. Compose temel, TLS ve Alertmanager config kontrolleri geçti. | Canlı revision okunmadı. TLS, restore ve rollback adayları [operasyon kılavuzunda](release-runbook.md). Sunucuda kurulmadı. |
| C | API Compose kısıtları, Redis ACL mount ve internal network, Grafana UID 472, Prometheus UID 65534, sertifika timer ve CI adımları kaynakta incelendi. Node Exporter CA, server ve client metrikleri geçerli. 12 zombie ortak ebeveyni Alertmanager. Compose init eklendi. | Kurulu Redis ACL ve Grafana yetkileri, imaj ve container eşleşmeleri, firewall, zombie giderimi yeniden kontrol edilmeli. GitHub Actions referansları commit SHA ile sabitlendi. |
| D | Trivy 0.77.0 ilk dosya taraması ve ayrıca üç lock dosyasının sürümleriyle oluşturulan gereksinim taraması 0 paket bulgusu. 2 HIGH DS-0002, 6 LOW yapılandırma bulgusu. npm audit ilk taramada 1 critical, Vite 8.3.7 sonrası 0. frontend/package*.json ve vite.config.js değişti. | PostgreSQL ve Redis Dockerfile açık USER tanımlamıyor. Entrypoint yetki düşürme davranışını ve volume/ACL erişimini imaj bazında test et. LOW healthcheck kontrollerini dış probe ile karşılaştır. Son imaj ve son dosya revizyonu taramaları bekliyor. |
| E | Python 3.12.16, hash doğrulamalı 47 paket uyumlu. Son pytest 250 geçti, 0 başarısız, 51 atlandı, 669 statement, 120 branch, %100. İlk sandbox çalıştırması takıldı, sonlandırıldı. Başarılı koşu ayrı SQLite kopyasında. Frontend Node 24.22.2 temiz kurulumda 212 geçti, 0 başarısız. 408 statement, 275 branch, 104 fonksiyon, 398 satır %100. Lint ve build geçti. | İlk yerel Playwright listesi 9 dosyada 65 test, yerelde yürütülmedi. PostgreSQL 35 ve Redis 16 entegrasyon testi, restore container ve inhibition testi bekliyor. |
| E monitoring | promtool 3.16.0 ile 23 kural, 143 senaryo, içlerinde 217 doğrulama geçti. amtool 0.35.1 yapılandırma ve 25 route testi geçti. Yerel ikililer kullanıldı. API, Nginx / ve /api/health, Prometheus ready, Alertmanager ready ve Grafana health HTTP 200. Üç Prometheus hedefi up. | Trivy geçici dosyaları sırasında disk %82 ve LowDiskSpace pending görüldü. Geçici önbellek temizlenince disk %79, aktif alarm sayısı 0. Kapasite marjı dar. |
| F ve G | README eski sayıları tarihsel olarak işaretliyor. release-runbook.md mimari, konfigürasyon, API, DR, TLS, dağıtım ve kurtarma kararlarını içeriyor. | Gerçek CI, onaylar ve kabul sonuçları gelmeden nihai release notlarını yayımlama. |

### Öncelikli güvenlik kararları

**Yüksek** — PG-SEC-01/02/03 ve 06 birlikte ele alınmalı. Önce local trust ve TCP kurallarını, rolleri ve gerçek istemcileri doğrula. Mevcut pg_dump socket ve --no-password kullanıyor. SCRAM için bağımsız backup rolü ve korumalı passfile ile test etmeden HBA değiştirme. PG-SEC-07 ve 13 için uygulama katmanında dump şifreleme yok, disk şifrelemesi belirsiz. Yedek anahtarı ayrımı, dış kopya ve secret rotasyonu açık. MIG-SEC-01/02 tarihsel kodda doğrulandı. MIG-SEC-03 için ortak bağlantı politikası opsiyonel, sunucu zorlaması gerekli.

**Orta** — PG-SEC-04/05 etkin cipher ve kimlik doğrulamalı probe gerektiriyor. PG-SEC-09/10/11 adayı non-root, SCRAM, tmpfs, yetki düşürme, checksum, revision ve token_version kontrolü ekliyor. CI sentetik restore koşusu bekleniyor. PG-SEC-12 mevcut systemd sınırlamaları Docker daemon yetkisini ortadan kaldırmıyor. İzole unit testinden sonra ek sandbox kısıtlarını değerlendir. PG-SEC-08 sahiplik ve izin kontrolü geçti, içerik karşılaştırması bekliyor.

**Geri dönüş** — Canlı servis, veritabanı, HBA, firewall ve sistem paketleri değiştirilmedi. Aday geri çekilecekse ilgili commitleri ters sırayla revert et. Başlangıçtaki kullanıcı dosyalarını çalışma kopyası yedeğiyle karşılaştır. Production geri dönüş tatbikatı yapılmadı.


## GitHub doğrulama günlüğü

- 4f857d6 ile ilk yedi commit gönderildi. [CI 50865529249](https://github.com/ozdereomer/LabManager/actions/runs/50865529249) üzerinde backend, Redis, PostgreSQL, izole restore ve monitoring adımları geçti. Yerelde dış bildirimsiz bir test sunucusunda 10 inhibition testi de geçti. CI job durumları sayısal test raporu yerine kullanılamaz.
- 2fd0ec4 ile .github/workflows/candidate-images.yml eklendi. [İmaj taraması](https://github.com/ozdereomer/LabManager/actions/runs/50866384697) ve [CI](https://github.com/ozdereomer/LabManager/actions/runs/50866384504) bu commit üzerinde başladı. 38 committe Gitleaks temiz. Allowlist resmi Go checksum kaydıyla doğrulandı.
- 4.6.4.3 için güvenilir terminalde denetlenen dosyayı çalıştır. Arşiv sayısı, en yeni zaman damgası ve kurulu betik karşılaştırma sonucunu kaydet. Container ve imaj kimliklerini, UID, port, network ve health durumlarını sır içeren inspect alanlarını dışarı vermeden değerlendir. Sonraki adım 4.6.6 production yedek erişiminin ve canlı revision bilgisinin doğrulanması.


### Tarama değerlendirmesi • 2fd0ec4

İlk CI 4f857d6 üzerinde üç job da geçti. Playwright dört grubu GitHub runner üzerinde tamamladı. Yerel koşuda atlanan 51 entegrasyon testi için ayrı CI adımları başarılı. Koşuların sayıları toplanmadı.

| Aday | Sonuç ve işlem |
|---|---|
| API | HIGH örnekleri CVE-2026-78408/78409/78410, CVE-2026-76642, CVE-2026-54369 ve CVE-2026-91094. İlk bildirimlerde libblkid1, bsdutils, libacl1 ve dpkg için düzeltme yok. Temel sistem paketlerini körlemesine kaldırma. Yeni taban imaj ve Debian güncellemeleriyle tekrar tara. Non-root, salt okunur kök ve kapalı yetkiler riski azaltabilir. Kabul kararı verilmedi. |
| Grafana | 13.3.2 içinde gömülü Go stdlib, x/net, openfga, compress ve tempo HIGH bildirimleri var. Alpine güncellemesi gömülü bağımlılıkları değiştirmiyor. 13.4.0 digest adayı için yeniden tarama ve ayrı kopyada provisioning, dashboard ve veri geçişi testi gerekli. |
| PostgreSQL | Derleme başarısız. Log API 403. Sabit login.defs ve passwd sürümleri trixie-security indeksinde bulunmadı. 1:4.17.5-0+deb13u1 adayına güncellendi. Sonuç yeni build ile doğrulanmalı. |
| Redis | Aday imaj HIGH/CRITICAL taramasını geçti. Dockerfile kullanıcı bulgusu ve kurulu runtime ayrıca doğrulanmalı. |
| Prometheus | Derleme ve tarama sonucu bekleniyor. |

Kapsam yalnız CI tarafından oluşturulan imajlardır. Kurulu imaj kimlikleri ve diğer servisler ayrıca taranmalı. İş akışı tarama hatasında veya bir HIGH/CRITICAL eşleşmesinde başarısız olur. GitHub bildirimlerinde yalnız ilk örnekler yer alır. Tüm liste için ilgili job logunu incele.

### 24b03f4 • canlı durum ve yeni bulgular

- Production PostgreSQL salt okunur işlemde 17.12 ve tek satır a71c92e4b605 olarak doğrulandı. Loopback SCRAM zorunlu bağlantı geçti. ssl off ve password_encryption scram-sha-256. Bu gözlem yalnız denetim bağlantısındaki kimlik doğrulamayı kanıtlar.
- Uygulama rolü superuser, createdb, createrole, replication veya bypassrls değil. İki login rolünden biri ayrıcalıklı. Uygulama rolü veritabanının ve public şemasındaki beş tablonun sahibi, tabloların hiçbirinde RLS etkin değil. API izolasyonu veritabanı sahipliği riskini ortadan kaldırmaz. Yetki azaltma için bağımsız NOLOGIN sahip rolü, ayrı migration kimliği ve yalnız gereken DML/sequence yetkileriyle sentetik prova yap. Canlı GRANT veya sahiplik değişikliği yapılmadı.
- HBA kuralları, minimum TLS ve cipher ayarları uygulama rolüyle doğrulanamadı. PG-SEC-01/03/04 için yönetici kanıtı gerekli. Redis ACL dosyasındaki varsayılan kullanıcı kapalı. İki kayıt var, tüm komutları veya tüm anahtarları açan izin gözlenmedi. Çalışan süreçte ayrıca doğrula.
- [Aday taramasında](https://github.com/ozdereomer/LabManager/actions/runs/50867663308) PostgreSQL build düzeldi. Trivy HIGH/CRITICAL paket-sürüm-bulgu sayıları API 60, Grafana 13.4.0 için 14 ve PostgreSQL için 114. Bu sayılar benzersiz CVE sayısı değildir. [Uygulama CI](https://github.com/ozdereomer/LabManager/actions/runs/50867663449) ayrı değerlendirilir.
- PostgreSQL CVE-2026-6653 için [Debian kaydı](https://security-tracker.debian.org/tracker/CVE-2026-6653) trixie paketini etkilenmiş gösteriyor. Trivy düzeltme bildirmedi. PostgreSQL XML işlevlerinin gerçekten erişilebilir olduğu yolları değerlendir, güvenilmeyen XML işleme riskini sınırla. Yazılı risk kararı veya güvenli düzeltme olmadan kapatma.
- PostgreSQL CVE-2025-68121 için Go bağımlılığının kaynağını doğrula. Yeni aday yalnız postgres kullanıcısıyla çalışır ve root başlangıç yardımcısı gosu içermez. Önceden hazırlanmış, doğru UID ile yazılabilir bir dizin gerekir. Production volume üzerinde otomatik chown yapma. CI bu adayı ayrıca geçici veri dizininde sınar.
- API ve PostgreSQL glibc/OpenSSL güncellemesi ve non-root adayı için yeni tarama gerekli. Grafana 13.4.0 Go ve Tempo bulgularının tamamını kapatmadı. Üretici sürümünü takip et. API setuptools uyarısının imajdaki konumunu incele. Sadece taramayı geçirmek için sistem bileşenlerini silme veya bulguları gizleme.
- Ana hedef hâlâ NO-GO. Kullanıcının ayrı onayı olmadan production değişikliği, main merge, release veya deployment yapılmayacak.

### 22 Aralık • kesintiden kurtarma ve 6616157

Başlangıçta yerel ve uzak HEAD eşleşti, çalışma alanı temiz, yarım Git işlemi yok. Önceki kaynak yedeği ve yeni HEAD arşivi doğrulandı. API /health 200, üç timer aktif. 22 Aralık backup metriği başarılı, 32 arşiv bildiriyor. Disk %79 ve 12 zombie. Bu metrikler arşivlerin kontrol toplamı yerine kullanılamaz.

- [Uygulama CI](https://github.com/ozdereomer/LabManager/actions/runs/50868621513) üç başarılı job ile tamamlandı. Backend, frontend/E2E, monitoring ve izole restore adımları geçti. Kesintiden sonra bu koşular yeniden başlatılmadı.
- [Aday imaj workflow](https://github.com/ozdereomer/LabManager/actions/runs/50868621178) içinde non-root PostgreSQL entegrasyon ve SCRAM restore adımı geçti. Redis taraması temiz. HIGH/CRITICAL paket-sürüm-bulgu sayısı API 52, PostgreSQL 74, Grafana 14, Prometheus 6. PostgreSQL libxml2 kritik bulgusu açık. İlk bildirimlerde Go stdlib kritik bulgusu artık görünmüyor. Tüm bulguların kapatıldığı anlamına gelmez.
- Yeni adayda deploy/prometheus/dependencies.patch ve Dockerfile için Go 1.27.5 ve x/net 0.64.0 bağımlılıkları sabitlendi. CI aynı imajdaki promtool ile kuralları sınayacak. Kilitli pip wheel içinde setuptools 70.3.0 doğrulandı. API production katmanında pip kaldırılıyor, build ve test aşamaları korunuyor.
- Geri dönüş için son doğrulanmış referans 6616157. Gerektiğinde yeni commitleri ters sırayla revert et. Production servisi ya da DB değiştirilmedi. 4.6.4.3 kök yetkili denetim, canlı container envanteri ve PR erişimi bekleniyor.
### 22 Aralık • c697a0e

- Yerel ve uzak feature/security-review eşleşti. Gitleaks 42 commit ve yeni aday dosya kümesinde temiz. Git nesneleri, diff, workflow shell sözdizimi, üç Prometheus patch hash değeri ve upstream kaynak üzerinde git apply --check doğrulandı.
- 8d201b4 API production imajından pip kaldırıldı. c697a0e Prometheus Go bağımlılıklarını ve testlerini güncelledi. [Uygulama CI 51008542792](https://github.com/ozdereomer/LabManager/actions/runs/51008542792) ve [imaj kontrolü 51008542764](https://github.com/ozdereomer/LabManager/actions/runs/51008542764) bu SHA için geçerli. Aynı işlerin yeni yürütümünü başlatmadan bu kimlikleri kontrol et.
- Uygulama CI tamamlandı. Backend, frontend ve monitoring olmak üzere üç job başarılı, sıfır başarısız. Yerel pytest veya Vitest tekrar edilmedi. Jobs API test sayısı ve coverage döndürmediği için 250 ve 212 sayıları önceki yerel koşuya aittir.
- İmaj kontrolü iki başarılı, üç başarısız job ile sonuçlandı. Prometheus altı eşleşmeden sıfıra indi ve aday promtool kural testi geçti. Redis temiz. PostgreSQL entegrasyon ve SCRAM restore adımı geçti, imaj taraması başarısız. HIGH/CRITICAL paket, sürüm ve bulgu eşleşmeleri API 53, PostgreSQL 82 ve Grafana 14. Farklı tarama tarihleri doğrudan kod regresyonu kanıtı sayılmaz.
- API bildirimlerinde önceki setuptools görünmüyor. libsystemd0, libsqlite3-0, libc ve ncurses örneklerinde düzeltme yok. PostgreSQL libxml2 CVE-2026-6653 kritik ve açık. Grafana'nın güncel resmi digestinde gömülü Go stdlib, x/net ve Tempo bulguları devam ediyor. Tam rapor incelemesi, üretici düzeltmeleri veya onaylı alternatif imaj ve uyumluluk testi gerekli. Tarama istisnası eklenmedi.
- İzleme listesindeki 21 kabul grubundan 9'u tamamlandı. Eşit ağırlıklı tahmin yaklaşık %43. Üretim onayı verilmedi. Production değişikliği veya geri dönüş yapılmadı.
- Devam noktası 4.6.4.3. Güvenilir terminalde incelenmiş deploy/scripts/audit-backups.py ile 32 arşiv kaydını ve kurulu betiklerin başlangıç sürümünü doğrula. Canlı imaj ID ve health envanteri, HBA ve cipher politikası için yönetici kanıtı al. 4.6.6 ve TLS provasında production verisini değiştirme. Önceki CI işlerini yeni kod veya yeni bağımlılık verisi olmadan tekrarlama.
- GitHub API yazma erişimi bekleniyor. PR henüz açılmadı. Sonuç günlüğü bu commitin testlerinden sonra yerel olarak güncellendi. Yeni onaylı düzeltmeyle birlikte gönder. Geri dönüş gerekirse c697a0e ve 8d201b4 değişikliklerini bu sırayla revert et. Canlı sürüm etkilenmedi.


### 22 Aralık • 4.6.4.3 operatör kanıtı

İkinci SSH oturumundan aktarılan çıktı kullanıldı. Denetim ve docker ps tekrar çalıştırılmadı. Son yedek zaman damgası 22 Aralık 00:00:14 UTC. 32 arşiv ve son zaman damgası textfile metriğiyle uyumlu. PG-SEC-08 için kurulu izin ve içerik kontrolü kapandı. SHA-256 eşleşmesi tek başına bağımsız imza, şifreleme veya başarılı restore kanıtı vermez. 20 Aralık haftalık restore metriği en yeni arşivden önceye aittir.

| Container | Çalışma süresi | Docker health çıktısı |
|---|---|---|
| labmanager-api | 13 gün | Belirtilmedi |
| prometheus | 13 gün | Belirtilmedi |
| node-exporter | 13 gün | Belirtilmedi |
| grafana | 2 hafta | Belirtilmedi |
| labmanager-redis | 2 hafta | healthy |
| postgres-db | 2 hafta | healthy |
| labmanager-alertmanager | 2 hafta | healthy |
| uptime-kuma | 6 hafta | healthy |
| portainer | 6 hafta | Belirtilmedi |

Kontrol noktası c697a0e. Önceki bölümlerdeki arşiv ve script doğrulama bekleyişi bu kayıtla sona erdi. 4.6.5 kaynak kontrolleri korunuyor. 4.6.6 için güncel kimlik doğrulamalı yedek, TLS ve kurtarma denemeleri izole ortamda yürütülecek. Canlı HBA, volume ve şifreleme denetimleri ayrıca bekliyor. Tamamlanan 10/21 kabul grubu yaklaşık %48.

### 22 Aralık • 21e13c0 güvenlik regresyonu

- [Uygulama iş akışı](https://github.com/ozdereomer/LabManager/actions/runs/51012088807) 3 başarılı, 0 başarısız. [İmaj karşılaştırması](https://github.com/ozdereomer/LabManager/actions/runs/51012088614) 2 başarılı, 5 başarısız job. Debian PostgreSQL test adımı geçti, Trivy adımı başarısız. Redis ve Prometheus taramaları temiz. Debian API 53, PostgreSQL 82, Grafana 14 paket-sürüm-bulgu eşleşmesi. Sayılar CVE bazında tekilleştirilmiş toplam değildir.
- PostgreSQL 17 testinde ayrı LOGIN rolü, SELECT yetkisi, yerel socket SCRAM, 0600 passfile ve hatalı kimlik bilgileri denendi. Trust, eksik dosya, yanlış parola ve geniş izinli dosya ile backup reddi geçti. Yeni backup ve restore betiklerinin izole yolu, sentetik kullanıcının token_version=7 değeri ve geri yüklenen backup ACL kontrolü geçti. Veritabanı sahibi production rolünü değiştirmedik. Root kurulum ve retention yolu bu denemenin dışında.
- Geçici CA ve sunucu sertifikasıyla TLS 1.2, TLS 1.3, kanal bağlama, SQLAlchemy ve Alembic current geçti. Plaintext, yanlış hostname ve güvenilmeyen CA reddedildi. Bu test canlı HBA kurallarını değiştirmedi. Gerçek sertifika değişimi ve geri dönüş onayı açık.
- Alpine API ilk build başarısız. Resmi amd64 katmanında GID 999 ping grubuna ayrılmış. Alternatif imaj için UID/GID 10001 seçildi. PostgreSQL Alpine ilk entegrasyon adımı da başarısız, taramada 30 eşleşme vardı. Root geçiş yardımcısı gosu imajda doğrulandı ve yeni non-root adayından çıkarıldı. Her iki düzeltme için yeniden doğrulama gerekli. [Risk değerlendirmesi](image-security.md) düzeltmesiz kayıtları ve doğrulama adımlarını içerir.
- Sistemde yüklü betikler operatörün doğruladığı 46ccefd sürümünde. Ön koşullar sağlanmadan yeni betikleri kurma. Uygulama ve DB için Debian varsayılanı korundu. Alternatif imajlar üretim için onaylanmadı.

### 22 Aralık • c6a8698 incelemesi

- 47 commit taraması ve aday dosyaları Gitleaks ile temiz. Trivy 0.77.0 dosya taraması npm, requirements ve ayrı taranan 48 kilitli pakette eşleşme bulmadı. Yedi Dockerfile DS-0026 LOW ve Redis DS-0002 HIGH bulundu. DS-0026 kayıtları imaj HEALTHCHECK eksikliğine ait. Dış probe kapsaması servis bazında doğrulanmalı. Test imajları tek seferlik çalışıyor.
- [Uygulama CI](https://github.com/ozdereomer/LabManager/actions/runs/51015963582) ve [aday taraması](https://github.com/ozdereomer/LabManager/actions/runs/51015963464) ayrı kapılardır. Alpine API GID çakışması giderildi. PostgreSQL Alpine non-root adayında yedek çağrısı başarısız. İmaj başlığında DEFAULT_PGSOCKET_DIR /run/postgresql, önceki betik /var/run/postgresql yolunu zorluyordu. Yeni denemede PGHOST ve PGHOSTADDR temizlenerek libpq varsayılanı kullanılacak. SCRAM zorunluluğu korunuyor.
- Yeni audit-runtime.py sentetik testlerinde 4 başarılı, 0 başarısız. Operatörün sunduğu container uptime verisinden gerçek UID, imaj ve yetki sınırları çıkarılmadı.
- Redis adayında açık kullanıcı, salt okunur kök, capability sınırı ve PID sınırı eklendi. Compose doğrulandı. Backup ve restore için iki servis ve iki timer özel systemd unit dizininde, ExecStart ve ExecStopPost yolları çalışma kopyasına eşlenerek systemd-analyze verify kontrolünden geçti. Kurulu betikler root:root 0750 olduğundan doğrudan kullanıcı denetimi izin hatası verdi. Aday unitler kurulmadı veya başlatılmadı.
- Geri dönüş sınırı c6a8698. Çalışan servisler ve PostgreSQL verileri korunuyor. Deployment, schema migration, ana branch birleştirmesi veya reboot yapılmadı.

### 22 Aralık • 231608e SSH kontrol noktası

Ana branch 46ccefd. Son feature commitleri 0aa981c ve 231608e. GitHub SSH push, git fsck ve git diff --check başarılı. Gitleaks 49 committe temiz. Önceki c6a8698 uygulama CI sonucu başarılı. Production değişmedi. Adayı geri çekmek için 231608e ve 0aa981c bu sırayla revert edilebilir.

- [Uygulama CI](https://github.com/ozdereomer/LabManager/actions/runs/51017349943) ve [imaj karşılaştırması](https://github.com/ozdereomer/LabManager/actions/runs/51017349824) için önce bu çalışmalara bak. Aynı commit için tekrar workflow başlatma.
- Son dosya yapılandırma kontrolünde Redis DS-0002 kapandı. 7 DS-0026 LOW, 0 HIGH ve 0 CRITICAL kaldı. Bu sonuç Dockerfile yapılandırmasına aittir. İmaj taramaları ayrı tutuldu. Önceki taramadan beri Python ve npm paket kilitleri aynı.
- PG-SEC-08 tamamlandı. Yeni kontrol yalnız runtime görünümü ve yetkili HBA özetidir. 32 arşiv denetimi veya docker ps tekrar istenmemeli. Yönetici raporundaki unverified alanlarını doğrulanmış sayma.
- İlk Redis runtime denemesi UID/GID, ACL dosyası ve 0640 denetiminden sonra ilk PING aşamasında başarısız. Önceki koşu bu aşamadaki nedeni ayırmıyordu. Testte artık Compose ile uyumlu açık yazılabilir /data volume, stdin üzerinden test kimliği ve ayrı yaşam döngüsü / kimlik doğrulama hata denetimleri var. AOF geri dönüşünü yalnız başarılı CI adımıyla doğrula.
