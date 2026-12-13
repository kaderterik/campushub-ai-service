# AWS deployment ve test kaydi

Tarih: 13 Aralik 2026. Kurulum ve olcumleri uygulayanlar: Dilara ve Kader.
Test edilen kaynak commit: `aeecbc147aa333833a9282fbe797d339f8a997c0`.
Bu kayit, terminal ciktilari ve indirilen sonuc dosyalarina dayanir.

## Ortam ve isletim

- AWS EC2, eu-north-1, m7i-flex.large, 2 vCPU / 8 GiB RAM.
- Ubuntu 24.04 amd64, 30 GiB gp3 disk; Docker Compose ile gercek model.
- Base URL: https://campushub-ai-service.duckdns.org
- Nginx, yerel `127.0.0.1:8005` servisine proxy yapar. TLS Certbot ile kuruldu.
- HTTPS siniflandirma HTTP 200 ve TECHNOLOGY + CAREER yaniti verdi.
- Certbot `renew --dry-run` basarili. Yenileme gorevi kuruldu.
- EC2 reboot sonrasi konteyner elle baslatilmadan healthy oldu.
- Model onbellegi `campushub-hf` volume'unda; volume silinmemeli.
- DuckDNS updater root'a ozel token dosyasi kullanir; token repoya eklenmez.
  systemd timer enabled/active; acilistan 30 saniye sonra ve yaklasik her
  5 dakikada gunceller. Manuel guncelleme ve gercek IP degisimiyle
  Stop/Start senaryosu basarili; DNS yayilimi gecikebilir.
- SSH 22 kaynak IPv4 /32 ile sinirli. 80 ve 443 internetten acik.
  8005 silinmis kural duzenleme ekrani goruldu. Yeni IP'ye Windows CMD'den
  dogrudan 8005 istegi connection reset ile basarisiz oldu. Bu sonuc tek
  basina AWS kuralinin kaydedildiginin kaniti degildir; kayitli inbound
  kurallarinda yalnizca 22/80/443 kaldigi son konsol kontrolunde gorulmeli.
- Durdurmak icin EC2 Stop kullanilir; Terminate silme islemidir.
  Stop sirasinda servis erisilemez, disk korunur ve disk maliyeti surer.

## Olcumler

| Kontrol | Sonuc |
|---|---|
| Sicak model, 10 metin x 3, 30 sirali HTTPS istegi | 30/30 basarili |
| Ortalama / maksimum / p95 | 1,151 / 1,375 / 1,360 saniye |
| Iki eszamanli istek, 5 grup | 10/10 HTTP 200 |
| Eszamanli ortalama / maksimum / p95 | 2,099 / 2,184 / 2,184 saniye |
| 5 saniyeyi asan | Her iki hiz testinde 0 |
| Kaynak testi | 20 sirali istek, 20/20 HTTP 200 |
| Orneklenen en yuksek konteyner RAM / CPU | 947,1 MiB / %100,83 |
| Bos durum RAM / CPU | 873,9 MiB / %0,17 |
| Canli gecersiz girdi | 6/6 HTTP 400, VALIDATION_ERROR |
| Ayri konteyner API ve health testleri | 31 passed, 1 deprecation warning |

Sureler sunucudan kendi genel HTTPS adresine yapilan istekleri kapsar;
saf model inference suresi veya Grup 3 ag gecikmesi degildir. p95 nearest-rank
ile hesaplandi; 10 istekte maksimuma esittir. CPU'da %100 yaklasik bir
mantiksal CPU'ya karsilik gelir. RAM/CPU degerleri orneklenmis degerlerdir;
mutlak tepe veya uzun sureli yuk kapasitesi kaniti degildir. Bes saniye
bu testlerde asilmadi; soguk baslangic, uzun metin, daha fazla eszamanlilik
ve Grup 3 agi icin garanti vermez. CPU burst/kredi davranisi olculmedi.

31 test fake backend ve kontrollu hata taklitleriyle ayri, agsiz konteynerde
calisti. Gercek modelin 500/503 hatasi canli ortamda tetiklenmedi. Nginx'in
upstream kapaliyken uretebilecegi 502/504, uygulamanin JSON 500/503 yanitindan
farklidir; istemci bunlari ve baglanti hatalarini da ele almalidir.

## Bilinen model sinirlari

Model degistirilmedi. Incelenen 10 benzersiz ornekte Python atolyesi ve
voleybol turnuvasina fazladan CAREER eklendi. Resim sergisinde ART yerine
OTHER dondu. Yapay zekayla dijital resim atolyesinde ART atlandi, CAREER
eklendi. Bunlar sistematik dogruluk olcumu degil, hata incelemesidir.
Diger alti ornegin konu etiketleri makul goruldu. OTHER fallback skoru
cok dusuk olabilir; confidence kalibre dogruluk yuzdesi degildir.

## Maliyet ve kalan isler

Faturalama ekraninda ucretsiz plan, 100 USD kalan kredi, 0 USD odenecek tutar
ve 13 Haziran 2027 plan bitisi goruldu. Kullanim gec yansiyabilir; bu ekran
sifir kaynak maliyeti veya kesin kalan kullanim suresi kaniti degildir.

- Grup 3 ile baslik/aciklama, tum predictions ve skorlarin kullanimi onayi.
- Gercek Event Service ile tek/cok etiket kaydi, timeout ve kesinti testi.
- Ortak repo erisimi, api-contracts PR ve sozlesme kabul kaydi (T20).
- Kayitli AWS inbound kurallarinda yalnizca 22/80/443 kaldiginin goruntusu.
- Yeni token kullanimi gerekiyorsa root token dosyasini guncelleme;
  hicbir gizli anahtar, e-posta veya odeme bilgisi kanit dosyalarina eklenmez.
- Nihai rapor ve demo, tamamlanan canli entegrasyon kanitlariyla guncellenecek.

## Kanit dosyalari

### Stop/Start sonrasi son kontrol

13 Aralik 2026, kullanicinin paylastigi terminal ciktilari:

- Ayni EC2 instance durdurulup tekrar acildi; genel IP
  `51.20.81.38` yerine `13.49.245.128` oldu.
- 19:10:25 UTC systemd kaydi: `DuckDNS update successful: 13.49.245.128`.
- `getent ahostsv4` yeni IP'yi dondurdu; kullanici HTTPS health'in
  tekrar acildigini bildirdi.
- `docker compose ps`: elle baslatmadan `Up 3 minutes (healthy)`.
- `systemctl is-active nginx`: `active`.
- Windows CMD'den `curl` ile yeni IP'nin 8005 portuna istek:
  `curl: (56) Recv failure: Connection was reset`.

Sonuclar kullanicinin canli terminal paylasimindan aktarilmistir; ham
benchmark JSON'larinin parcasi degildir. DNS timer'inin gecmis kaydi ve
yeni DNS cevabi birlikte IP guncellemesini dogrular.

[Ham sonuc dosyalari](results/aws-2026-12-13/). Kaynak testinde zaman
ornekleri, hiz testlerinde yanitlar ve test edilen commit bu klasordedir.
Ayni validation testinin tekrarlanan kaydi yerine son calistirma tutuldu.
