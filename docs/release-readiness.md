# LabManager v1.0.0 • sürüm takip kaydı

21 Aralık 2026 UTC • dizzy • feature/security-review • başlangıç 46ccefd
**Karar: NO-GO.** İşaretler yalnız kanıtlanan kontrolleri gösterir. Geçmişte bildirilen 354 yürütüm, 51 skip, 941 satırlık restore ve gerçek e-posta akışı yeni test sayısına dahil değildir.

## 4.6.4.3 • Production yedek ve yapılandırma

- [x] Ubuntu 22.04.5, Docker ve nginx aktif. API loopback /health healthy. 5432, 8001, 9090, 9093, 3000 ve 80 loopback üzerinde. 3001, 8000 ve 9443 IPv4 ve IPv6 wildcard dinliyor. Firewall ve gerçek erişim kapsamı henüz bilinmiyor.
- [x] Üç timer planlı. Günlük backup 00:00, haftalık restore Pazar 01:00, sertifika kontrolü 02:00 UTC. Son üç service Result=success, ExecMainStatus=0, drop-in yok, reload gerekmiyor. Altı unit ve kurulu sertifika betiği kaynakla byte düzeyinde aynı.
- [x] Textfile metriklerinde son başarılar backup 21 Aralık, restore 20 Aralık. 31 yedek, son dump 13192 bayt, backup dizini 0700, .env 0600, dört sbin betiği 0750. Ev dizinindeki eski manuel dump 0600, saklama kapsamını incele.
- [ ] sudo -n parola istiyor. Her arşiv için sahip, mod, link, boş dosya ve tam SHA256SUMS doğrulaması, kurulu ayrıcalıklı betiklerle onaylı sürüm karşılaştırması bekliyor. Kaynaktaki restore değişikliği henüz kurulu kabul edilmemeli.
- [ ] Docker container, health, image ID, mount, network ve runtime ayarlarını adaylarla karşılaştır. PostgreSQL sürümünü, revision ve aktif oturumların TLS durumunu doğrula.
- [x] Disk %79, 21 GiB boş, RAM yaklaşık 13 GiB kullanılabilir. Paket sensörü anlık 48 °C. Hostta 12 timeout zombie aynı ebeveyne bağlı, 14 paket güncellemesi ve reboot işareti mevcut.
- [ ] Zombie kaynağı, disk artışı, sıcaklık trendi ve firewall kapsamını incele. Bakım penceresi ve onay olmadan güncelleme veya reboot yapma.

İlk kaynak yedeği özel geçici dizinde, git tarafından izlenen ve ignore dışı dosyaları kapsıyor. tar karşılaştırması geçti. Geri dönüşte yalnız ilgili dosyanın farkını seçerek geri al. Production değişmedi. Veritabanı kurtarma garantisi henüz verilmedi.

## 4.6.5 • Repository

- [x] 15 modified, 22 untracked (dosya bazında), staged yok. origin main başlangıç HEAD ile aynı. Uzak feature branch sorguda yok. git fsck --full --no-dangling ve git diff --check temiz. docker compose config -q geçti.
- [ ] Son diff, paket kilitleri, ignore kuralları, worktree ve tarihçe secret taraması, allowlist kontrolü.

## 4.6.6 ve B • PostgreSQL

- [ ] Roller, sahiplik, ACL, SCRAM, HBA, healthcheck, sır dağıtımı ve TLS yaşam döngüsünü doğrula.
- [ ] Yedek erişimi, şifreleme, yetkiler, restore izolasyonu, tutarlılık ve systemd kontrollerini kapat.
- [ ] TLS ve rollback prosedürünü adayda uygula. Migration güvenlik kararını ve bağımsız onayı kaydet.

## C–G • teslim kapıları

- [ ] Redis ACL, Prometheus, Grafana, nginx, systemd, test otomasyonu ve GitHub Actions incelemesini tamamla.
- [ ] Trivy filesystem ve image, Python ve npm taramalarını değerlendir. Açık kritik/yüksek bulguları kapat veya risk kararını kaydet.
- [ ] Backend, auth ve kullanıcı izolasyonu, PostgreSQL ve Redis entegrasyon testlerini doğrula.
- [ ] Frontend temiz kurulum, coverage, lint, build ve Playwright tarayıcı matrisini doğrula.
- [ ] Monitoring regresyonu, yedek kurtarma ve production smoke kontrollerini tamamla.
- [ ] README, mimari, yapılandırma, API, güvenlik, deployment, kurtarma, test, sorun giderme ve sürüm notlarını gözden geçir.
- [ ] Son tarama, mantıksal commit, feature push, PR ve yeşil Actions sonuçları.
- [ ] Onaylı main birleştirme, v1.0.0 etiketi ve release, onaylı deployment, sağlık ve geri dönüş doğrulaması.

## 21 Aralık • ara değerlendirme

| Aşama | Kanıt ve dosyalar | Açık iş ve karar |
|---|---|---|
| A ve 4.6.4.3 | Üç timer enabled/active. Dört /usr/local/sbin betiği root:root 0750, altı unit 0644, database dizini root:root 0700. Üç nginx dosyası kurulu kopyalarıyla eşleşti. deploy/scripts/audit-backups.py için 6 sentetik test geçti. | Arşivler ve ayrıcalıklı betiklerin içerikleri yetki bekliyor. Önce bu denetimi tamamla. |
| 4.6.5 | Başlangıç kaynak yedeği SHA-256 ile doğrulandı. Gitleaks 8.30.1 başlangıçtaki 30 commit ve aday dosya kümesinde temiz. Ignore edilen .env için tam dizinde 4 gerçek yerel eşleşme var. Allowlist kapalıyken adayda yalnız dependencies.patch satır 36 Go modül checksum eşleşmesi var. Üç patch hash değeri Dockerfile ile aynı. | Secret dosyalarını staging dışında tut. Patch bağlam işaretlerini korumak için .gitattributes yalnız ilgili diff dosyalarında whitespace ayarını değiştirir. |
| B ve 4.6.6 | app/database_tls.py, app/database.py, migrations/env.py ve Compose TLS ek dosyası hazır. Alembic tek head a71c92e4b605. Eksik CA ile online komut bağlantı öncesi engellendi. Compose temel, TLS ve Alertmanager config kontrolleri geçti. | Canlı revision okunmadı. TLS, restore ve rollback adayları [operasyon kılavuzunda](release-runbook.md). Sunucuda kurulmadı. |
| C | API Compose kısıtları, Redis ACL mount ve internal network, Grafana UID 472, Prometheus UID 65534, sertifika timer ve CI adımları kaynakta incelendi. Node Exporter CA, server ve client metrikleri geçerli. 12 zombie ortak ebeveyni Alertmanager. Compose init eklendi. | Kurulu Redis ACL ve Grafana yetkileri, imaj ve container eşleşmeleri, firewall, zombie giderimi yeniden kontrol edilmeli. GitHub Actions referansları commit SHA ile sabitlendi. |
| D | Trivy 0.77.0 ilk dosya taraması ve ayrıca üç lock dosyasının sürümleriyle oluşturulan gereksinim taraması 0 paket bulgusu. 2 HIGH DS-0002, 6 LOW yapılandırma bulgusu. npm audit ilk taramada 1 critical, Vite 8.3.7 sonrası 0. frontend/package*.json ve vite.config.js değişti. | PostgreSQL ve Redis Dockerfile açık USER tanımlamıyor. Entrypoint yetki düşürme davranışını ve volume/ACL erişimini imaj bazında test et. LOW healthcheck kontrollerini dış probe ile karşılaştır. Son imaj ve son dosya revizyonu taramaları bekliyor. |
| E | Python 3.12.16, hash doğrulamalı 47 paket uyumlu. Son pytest 250 geçti, 0 başarısız, 51 atlandı, 669 statement, 120 branch, %100. İlk sandbox çalıştırması takıldı, sonlandırıldı. Başarılı koşu ayrı SQLite kopyasında. Frontend Node 24.22.2 temiz kurulumda 212 geçti, 0 başarısız. 408 statement, 275 branch, 104 fonksiyon, 398 satır %100. Lint ve build geçti. | Playwright listesi 9 dosyada 65 test, yürütülmedi. PostgreSQL 35 ve Redis 16 entegrasyon testi, restore container ve inhibition testi bekliyor. |
| E monitoring | promtool 3.16.0 ile 23 kural, 143 senaryo, içlerinde 217 doğrulama geçti. amtool 0.35.1 yapılandırma ve 25 route testi geçti. Yerel ikililer kullanıldı. API, Nginx / ve /api/health, Prometheus ready, Alertmanager ready ve Grafana health HTTP 200. Üç Prometheus hedefi up. | Trivy geçici dosyaları sırasında disk %82 ve LowDiskSpace pending görüldü. Geçici önbellek temizlenince disk %79, aktif alarm sayısı 0. Kapasite marjı dar. |
| F ve G | README eski sayıları tarihsel olarak işaretliyor. release-runbook.md mimari, konfigürasyon, API, DR, TLS, dağıtım ve kurtarma kararlarını içeriyor. | Gerçek CI, onaylar ve kabul sonuçları gelmeden nihai release notlarını yayımlama. |

### Öncelikli güvenlik kararları

**Yüksek** — PG-SEC-01/02/03 ve 06 birlikte ele alınmalı. Önce local trust ve TCP kurallarını, rolleri ve gerçek istemcileri doğrula. Mevcut pg_dump socket ve --no-password kullanıyor. SCRAM için bağımsız backup rolü ve korumalı passfile ile test etmeden HBA değiştirme. PG-SEC-07 ve 13 için uygulama katmanında dump şifreleme yok, disk şifrelemesi belirsiz. Yedek anahtarı ayrımı, dış kopya ve secret rotasyonu açık. MIG-SEC-01/02 tarihsel kodda doğrulandı. MIG-SEC-03 için ortak bağlantı politikası opsiyonel, sunucu zorlaması gerekli.

**Orta** — PG-SEC-04/05 etkin cipher ve kimlik doğrulamalı probe gerektiriyor. PG-SEC-09/10/11 adayı non-root, SCRAM, tmpfs, yetki düşürme, checksum, revision ve token_version kontrolü ekliyor. CI sentetik restore koşusu bekleniyor. PG-SEC-12 mevcut systemd sınırlamaları Docker daemon yetkisini ortadan kaldırmıyor. İzole unit testinden sonra ek sandbox kısıtlarını değerlendir. PG-SEC-08 sahiplik ve izin kontrolü geçti, içerik karşılaştırması bekliyor.

**Geri dönüş** — Canlı servis, veritabanı, HBA, firewall ve sistem paketleri değiştirilmedi. Aday geri çekilecekse ilgili commitleri ters sırayla revert et. Başlangıçtaki kullanıcı dosyalarını çalışma kopyası yedeğiyle karşılaştır. Production geri dönüş tatbikatı yapılmadı.
