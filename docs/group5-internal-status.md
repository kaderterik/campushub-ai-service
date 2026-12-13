# Grup 5 — 13 Aralık 2026 kapanış kaydı

## Tamamlanan grup içi çalışmalar

AWS ve HTTPS kurulumunu, canlı kontrolleri ve ölçümleri Dilara ve Kader
birlikte uyguladı. İlk görev dağılımındaki K1/K2/K3 sorumlulukları, bu
uygulama katkısı ile karıştırılmamalıdır.

- Gerçek mDeBERTa modeli Docker Compose ile AWS üzerinde çalıştırıldı.
- HTTPS üzerinden health, Swagger ve çoklu kategori yanıtı doğrulandı.
- Certbot sertifika yenileme denemesi başarılı oldu.
- Yeniden başlatmada ve Stop/Start sonrasında konteyner otomatik açıldı.
- DuckDNS zamanlayıcısı değişen genel IP'yi otomatik güncelledi.
- 30 sıralı isteğin tamamı başarılı: ortalama 1,151 sn, p95 1,360 sn.
- İki eşzamanlı istekli 10 deneme başarılı: maksimum 2,184 sn.
- Kaynak testinde örneklenen en yüksek RAM 947,1 MiB, CPU %100,83.
- Canlı API'de altı geçersiz girdi 400 döndürdü.
- Ayrı konteynerde 31 API/health testi geçti; 500/503 kontrollü taklitlerle sınandı.
- Ham ölçümler ve bilinen model hataları depoya eklendi.

## Grup içinde kapanacak idari kontroller

- AWS'de kaydedilmiş inbound kuralları görüntülenmeli: yalnızca 22, 80, 443.
  8005 denemesi bağlantı reseti verdi; bu tek başına kural kaydını ispatlamaz.
- PR #15'in güncel değişiklikleri incelenmeli ve uygun bulunursa birleştirilmeli.
- DuckDNS token'ı daha önce ekran görüntüsünde paylaşıldı. Yenilenmediyse
  hesap üzerinden yenilenmeli ve yalnızca sunucudaki root token dosyası
  güncellenmeli; token Git'e veya rapora yazılmamalı.

## Model kalitesi

Model bu çalışmada değiştirilmedi. Resim sergisinde ART kaçırıldı; Python
atölyesi ve voleybol turnuvasına fazladan CAREER eklendi. Dijital resim
atölyesinde ART yerine CAREER döndü. Bunlar bilinen sınırlılıklardır.
Confidence bir doğruluk yüzdesi olarak sunulmamalıdır.

## Sunumda kullanılabilecek kısa metin

“Gerçek modelimizi AWS üzerindeki Docker konteynerinde çalıştırdık. Nginx
ve sertifika ile HTTPS erişimi sağladık. Servisin tekrar açılmasını,
sertifika yenilemesini ve değişen IP'nin otomatik güncellenmesini test ettik.
30 sıralı istekte ortalama yanıt 1,151 saniye oldu. API hata kontrolleri
geçti; modelin bazı sanat ve kariyer tahminlerindeki hatalarını raporladık.
Diğer grubun gerçek servisiyle ortak entegrasyon doğrulaması bekliyor.”

Bu metin güncel sunum için kaynak notudur; mevcut PPTX/PDF dosyalarının
değiştirildiği anlamına gelmez.

## Başka ekiplere bağlı kalanlar

Grup 3 ile gerçek etkinlik kaydı, tüm predictions öğelerinin işlenmesi,
timeout ve kesinti davranışı; ortak repo erişimi ve OpenAPI sözleşme onayı.
Bunlar tamamlanmadan uçtan uca projenin bittiği söylenemez.

## Tekrar açma / kapama

EC2 Start sonrasında birkaç dakika bekleyip HTTPS /health kontrol edilir.
Sunucuya SSH gerekirse EC2'de görünen güncel IP kullanılır. SSH kaynağı
istemcinin genel IP'si değiştiğinde yeni IPv4 /32 ile güncellenir.
Stop dosyaları korur, fakat disk maliyeti devam eder. Terminate kullanılmaz.
Tarayıcı veya CMD'yi kapatmak AWS sunucusunu durdurmaz.

[Ayrıntılı test kaydı](aws-deployment-2026-12-13.md)
