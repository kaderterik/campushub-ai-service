# Grup 5 | Bağımlılık güvenliği | 19 Aralık 2026

Son çalışma imajlarında Trivy 0 kritik ve 0 yüksek bulgu bildirdi. İki mimaride de 79 otomatik test geçti. Önceki sonuçlar karşılaştırma için korundu. AWS üzerinde işlem yapılmadı.

## Son kontrol • 19 yüksek CVE

İki mimaride de 19 CVE'nin tamamı çalışma imajından çıkarıldı. Önceki tarama 60 yüksek paket kaydı içeriyordu. Aynı CVE birden çok pakette görülüyordu. Eski ve yeni taramalar mimari ve kimlik bazında eşleştirildi. [38 karşılaştırma satırı ve her CVE için kaynak](security-2026-12-19/runtime/changes.csv).

| Yerel imaj etiketi (campushub-ai-service) | İmaj kimliği (kısa) | pytest | Trivy kritik / yüksek | pip-audit |
|---|---|---|---|---|
| security-20261219-min-arm64 | 73d2e289b4e9 | 79 geçti, 5,18 sn | 0 / 0 | 0 / 49 paket |
| security-20261219-min-amd64 | 2ad552f453ad | 79 geçti, 6,50 sn | 0 / 0 | 0 / 49 paket |

TestClient uyarısı iki test çalışmasında da mevcut. Derleme sırasında pip check başarılı. CPython 3.11.18, torch 2.14.1+cpu ve CUDA desteğinin kapalı olduğu iki mimaride de doğrulandı. Önceki imajdan pip çıkarılınca kalan [49 dağıtım ve sürümleri](security-2026-12-19/runtime/installed.txt) birebir eşleşiyor. importlib.metadata ile çıkarılan liste pip-audit 2.10.1 ile tarandı. PyPI için yalnız torch sürümündeki +cpu eki kaldırıldı. Atlanan paket yok. [ARM64](security-2026-12-19/runtime/arm64-pip-audit.json) ve [AMD64](security-2026-12-19/runtime/amd64-pip-audit.json) sonuçları.

Trivy 0.77.0, 19 Aralık 2026 07.05 UTC veritabanı, docker save arşivleri ve --scanners vuln --list-all-pkgs kullanıldı. İki imajda da 17 Debian paketi ve gömülü bileşenler dahil 61 Python paket kaydı görüldü. İstisna listesi veya --ignore-unfixed kullanılmadı. [HIGH,CRITICAL kontrolü](security-2026-12-19/runtime/gate.log) iki kez 0 koduyla tamamlandı. Her imajda [30 orta, 12 düşük, 3 derecelendirilmemiş Debian kaydı](security-2026-12-19/runtime/findings.csv) kaldı. Bunlar paket bazında sayıldı. Python katmanında bulgu yok. Sonuçlar bu tarihte taranan çalışma imajları için geçerlidir. Derleme ortamını, ana makineyi veya canlı AWS sistemini kapsamaz.

### Bulguların kaynağı ve giderilmesi

| Önceki bileşen | CVE | Yeni imajda uygulanan önlem |
|---|---|---|
| SQLite | CVE-2026-119373, CVE-2026-119374, CVE-2026-119379, CVE-2026-119586, CVE-2026-154739, CVE-2026-154740 | Servis SQLite kullanmıyor. FTS5, değişiklik kümesi ve kurtarma işlevlerini içeren kütüphane ve Python bağlayıcısı taşınmadı. |
| util-linux | CVE-2026-76642, CVE-2026-78408, CVE-2026-78409, CVE-2026-78410 | Bağlama ve ad alanı araçları ile libuuid taşınmadı. Python uuid modülünün yerleşik alternatifi sınandı. |
| curl | CVE-2026-12064, CVE-2026-8458 | Sağlık denetimi urllib ile yapılıyor. curl ve libcurl kaldırıldı. |
| Kerberos | CVE-2026-137717 | Kerberos bileşenleri kullanılmıyor ve taşınmadı. |
| ncurses | CVE-2025-69720 | Terminal arayüzü ve readline eklentileri taşınmadı. |
| systemd, ACL | CVE-2026-16742, CVE-2026-54369 | Sistem hizmetleri ve ACL araçlarına gerek yok. İlgili paketler imajda yok. |
| dpkg, Perl | CVE-2026-91094, CVE-2026-9538 | Paket yöneticisi ve Perl arşiv araçları çalışma ortamına alınmadı. |
| pip içindeki setuptools 70.3.0 | [CVE-2025-47273](https://github.com/advisories/GHSA-5rjg-fvgr-3xxf) | pip ve ensurepip çalışma imajında yok. Kurulu setuptools 84.2.1 korundu. |

Önceki Trivy eşleşmeleri uygulamanın her açıktan etkilenebildiğini göstermiyor. Örneğin SQLite komut satırı işlevleri API'den çağrılmıyor. Yama bilgisi bulunmayan gereksiz paketler dağıtımdan çıkarıldı. Debian paket kayıtları korundu.

### İşletim etkisi

Python 3.11 slim Trixie üzerinde derleme yapılıyor. Çalışma aşaması [Google Distroless cc-debian13](https://github.com/GoogleContainerTools/distroless) çoklu mimari imajının Dockerfile'da sabitlenen özetini kullanıyor. Güncel güvenlik düzeltmeleri için bu özet düzenli yenilenip iki mimari yeniden taranmalı. Uygulama 1000:1000 ile /home/appuser altında çalışıyor. Yazma izni ve CPU kurulumu doğrulandı. Kabuk, pip, curl ve tar içeren eski bakım komutları için README güncellendi. Bu imaj genel amaçlı Python ortamı değildir. SQLite, curses, readline, crypt ve dbm eklentisi gerektiren yeni özellikler eklenirse çalışma bağımlılıkları yeniden incelenmeli. ARM64 üzerinde ayrıca ağ kapalı ve PORT=18055 iken fake backend ile Docker sağlık denetimi geçti.

Ek kütüphane kontrolünde iki mimaride de 69 CPython eklentisinden 68'i yüklendi. Önceki ARM64 imajında da bulunan _tkinter eklentisi libtk8.6.so olmadığı için yüklenemiyor. Servis grafik arayüzü kullanmıyor. README'deki isteğe bağlı BusyBox arşiv ve geri yükleme adımları çalıştırılmadı.

### Gerçek modelin yeniden doğrulanması

Docker Desktop üzerinde her mimari için ayrı Uvicorn süreci, gerçek CPU modeli, sabit revision, salt okunur yerel önbellek, HF_HUB_OFFLINE=1 ve OMP_NUM_THREADS=4 kullanıldı. Yerel campushub-hf volume'una işlem yapılmadı. İki konteyner de healthy oldu. GET /health 200 ve ai-service UP 1.0.0 döndürdü. GET /openapi.json hem kayıtlı YAML ile hem ilk sürümle eşleşti. POST /ai/classify boş metin için 400, 84 geçerli girdi için 84 kez 200 döndürdü.

| Sonuç | ARM64 | AMD64 (emülasyon) |
|---|---:|---:|
| Önceki Docker imajıyla aynı kategori, sıra ve skor | 84/84 | 84/84 |
| Micro F1 / macro F1 | 0,6632 / 0,6776 | 0,6632 / 0,6776 |
| Tam / kısmi / isabetsiz | 47 / 14 / 23 | 47 / 14 / 23 |
| Çoklu sonuç / tek OTHER | 10 / 23 | 10 / 23 |
| Ortalama / medyan HTTP süresi (sn) | 0,818 / 0,759 | 3,035 / 2,993 |

[Son istek sonuçları](security-2026-12-19/runtime/docker-api.csv) aynı mimarideki [önceki sonuçlarla](security-2026-12-19/docker-api.csv) karşılaştırıldı. Emülasyon süreleri EC2 performans tahmini değildir. İlk Transformers 4.x çalışmasına göre 11. örnekteki sıra farkı sürüyor. Bu Docker değişikliği yeni bir fark oluşturmadı. Model, karar kuralları ve API kodu değiştirilmedi. Test konteynerleri kaldırıldı.

## Sürüm kararı

| Paket | Önce | Sonra | Gerekçe |
|---|---|---|---|
| certifi | 2026.7.22 | 2026.10.18 | [CVE-2026-144304](https://github.com/advisories/GHSA-6q48-6c7w-9gw2), kritik, emSign güven kökleri. İlk yamalı sürüm. |
| transformers | 4.57.6 | 5.10.2 | [Son 4.x](https://pypi.org/pypi/transformers/4.57.6/json) etkileniyor. 5.10 serisi aşağıdaki aralıkların dışında. |
| huggingface_hub | 0.36.2 | 1.33.0 | [5.10.2 paket metadatası](https://pypi.org/pypi/transformers/5.10.2/json) Hub >=1.5.0 ve <2.0 istiyor. |
| opentelemetry-api | 1.45.1 | 1.45.2 | Ön taramada ek [CVE-2026-126360](https://github.com/advisories/GHSA-mf5v-w3w3-f6cg) bulundu. İlk yamalı sürüm. |

GitHub Advisory Database önem derecelerine göre Grup 6'nın sayısıyla eşleşen dört yüksek Transformers bulgusu aşağıda. Orijinal tarayıcı çıktısı paylaşılmadığı için eşleştirme sürüm ve dereceye dayanıyor.

| Yüksek bulgu | İlk yama veya etki sınırı |
|---|---|
| [CVE-2026-4372](https://github.com/advisories/GHSA-29pf-2h5f-8g72) | 5.3.0 |
| [CVE-2026-5241](https://github.com/advisories/GHSA-fgcw-684q-jj6r) | 5.5.0 |
| [CVE-2026-9856](https://github.com/advisories/GHSA-xrqw-3rrv-vx5w) | 5.10.0 |
| [CVE-2026-80047](https://github.com/advisories/GHSA-x9r9-c232-4q39) | 4.49.0–5.8.1 dahil. İlk yama belirtilmemiş. |

Ek olarak [CVE-2026-1839](https://github.com/advisories/GHSA-69w3-r845-3855) için GitHub ilk yamayı 5.0.0rc3 olarak veriyor. [CVE-2025-14929](https://osv.dev/vulnerability/PYSEC-2025-217) için OSV son etkilenen sürümü 5.0.0-rc0 olarak gösteriyor. Paket eşleşmesi bu API üzerinden sömürülebilirliği kanıtlamaz.

## Yerel doğrulama

macOS arm64, CPython 3.11.18, iki temiz uv ortamı. tokenizers 0.22.2 (izin verilen 0.22.0–0.23.0), torch 2.14.1, safetensors 0.8.0 ve sentencepiece 0.2.2 korundu. Yeni ortamda uv pip check başarılı. pip-audit 2.10.1 ile PyPI verisi kullanıldı. Tam kurulu paket listeleri uv pip freeze ile alındı ve --no-deps --disable-pip ile tarandı.

| Kontrol | Önce | Sonra |
|---|---|---|
| Bilinen açıklar | 46 pakette 8 benzersiz kayıt, alias tekrarlarıyla 12 satır | 48 pakette 0 |
| python -m pytest -q | 79 geçti, 6,57 sn | 79 geçti, 5,70 sn |
| GET /health | 200, ai-service UP 1.0.0 | aynı |
| POST /ai/classify | 84 × 200, boş metin 400 | aynı |
| GET /openapi.json | 200, kayıtlı YAML ile eşit | aynı |

Her iki testte Starlette TestClient için httpx kullanımdan kaldırma uyarısı var. Yeni gerçek süreç ayrıca torch.jit.script uyarısı ve kapanışta bir semaphore temizleme uyarısı verdi. Şemalar sıralanmış JSON olarak da birebir aynı. Testler localhost üzerinde iki Uvicorn sürecinde, CLASSIFIER_BACKEND=real, HF_HUB_OFFLINE=1, OMP_NUM_THREADS=4 ve device=-1 ile yürütüldü.

## Dondurulmuş final karşılaştırması

MoritzLaurer/mDeBERTa-v3-base-mnli-xnli, revision `8adb042d524ecd5c26d3e3ba0e3fbcf7e2d0864c`. Kategori açıklamaları, hipotez, multi_label=True, beş konulu kategori için >=0.70 ve hiçbiri geçmezse tek OTHER kuralı korundu. Eğitim veya ayar yapılmadı. final_test_84.json SHA-256 değeri evaluate_final_84.py içindeki sabitle doğrulandı. Her metin iki API'ye ayrı ayrı gönderildi. Dönen kategori kümeleri üzerinden aynı betiğin metrics işleviyle ölçüm yapıldı. Eski sonuç dosyaları kullanılmadı ve değiştirilmedi.

| Ölçüt | Önce | Sonra |
|---|---:|---:|
| Micro precision / recall | 0,6495 / 0,6774 | 0,6495 / 0,6774 |
| Micro F1 | 0,6632 | 0,6632 |
| Macro F1 | 0,6776 | 0,6776 |
| Tam eşleşme | 47/84 (%55,95) | 47/84 (%55,95) |
| Kısmi / isabetsiz | 14 / 23 | 14 / 23 |
| Ortalama HTTP süresi | 1,130 sn | 1,061 sn |

Süre ölçümleri kısmen eşzamanlı süreçlerden geldiği için hızlanma çıkarımı yapılamaz. 84/84 kategori kümesi aynı, 79/84 yanıt tüm skorlarla aynı. Birden başlayan 10–14. satırlarda skorlar değişti. Bu beş girdinin spor hipoteziyle token karşılaştırmasında bir token 303 yerine 3 oldu. 11. satırda CAREER 0,89848 → 0,75365 ve TECHNOLOGY 0,89657 → 0,85705 oldu. İlk sıradaki kategori değişti. Grup 3 yalnızca ilk tahmini kullanıyorsa bu fark önemlidir. [Satır bazında ölçümler](security-2026-12-19.csv).

## Önceki Docker ölçümleri (yerel ara sürüm 03b1a02)

### Docker Desktop üzerinde doğrulama

Önceki oturumda Docker soketine ulaşılamadı. Docker Desktop açıldıktan sonra aynı kaynakla iki platformda yerel derleme ve tarama yapıldı. EC2'ye bağlanılmadı. AMD64 çalışması Apple Silicon üzerinde emülasyon kullanıyor.

| Platform | Son yerel imaj | İmaj kimliği (kısa) | pytest |
|---|---|---|---|
| linux/arm64 | campushub-ai-service:security-20261219-patched | 026a69f9920e | 79 geçti, 6,69 sn |
| linux/amd64 | campushub-ai-service:security-20261219-patched-amd64 | ec8030077979 | 79 geçti, 8,83 sn |

Her iki imajda Python 3.11.18, torch 2.14.1+cpu ve torch.version.cuda=None doğrulandı. pip check geçti. Test klasörleri ve pytest.ini salt okunur bağlandı. İki test çalışmasında da aynı TestClient uyarısı görüldü.

### Kurulu paketler ve imaj güvenliği

İlk derlemede pip 24.0 ve setuptools 79.0.1 için pip-audit iki pakette 15 satır döndürdü (tekrarlı kimlikler dahil). Trivy Python katmanında iki yüksek bulgu gösterdi (jaraco.context ve wheel). Bu nedenle yalnızca Dockerfile içinde pip 26.3.1 ve setuptools 84.2.1 sabitlendi, derlemeye pip check eklendi. Aşağıdaki sonuçlar yeniden oluşturulan son imajlara aittir.

- İki mimaride [kurulu 50 paketin listesi](security-2026-12-19/installed.txt) birebir aynı. pip-audit 2.10.1 --strict ile atlanan paket veya bilinen açık yok. PyPI sorgusunda yalnızca torch sürümünün +cpu eki kaldırıldı. [ARM64 çıktısı](security-2026-12-19/arm64-pip-audit.json) ve [AMD64 çıktısı](security-2026-12-19/amd64-pip-audit.json).
- Trivy 0.77.0, 19 Aralık 2026 07.05 UTC veritabanı ile docker save arşivlerini taradı. Her imajda aynı dağılım görüldü. [Paket ve kimlik bazında tam liste](security-2026-12-19/docker-trivy.csv).
- Debian 13.8 katmanında 0 kritik, 59 yüksek (18 benzersiz CVE), 139 orta, 165 düşük ve 11 derecesi bilinmeyen kayıt var. Yüksek bulguların hiçbirinde Trivy düzeltilmiş Debian paket sürümü vermedi. Örnek paketler libsqlite3-0, util-linux ve curl.
- Python taramasında 0 kritik, 1 yüksek, 1 orta, 1 düşük kayıt var. pip 26.3.1 içindeki _vendor/bom.cdx.json bileşen listesi setuptools 70.3.0 bildiriyor. Trivy bu kayıt için CVE-2025-47273 (yüksek), CVE-2026-59890 (orta) ve GHSA-xmj3-9gf7-h52w (düşük) döndürdü. Doğrudan kurulu setuptools 84.2.1. Bileşen kaydının uygulamada sömürülebilirliği doğrulanmadı. Tarama sonucundan çıkarılmadı.

Grup 6'nın bildirdiği paketlerde açık görünmüyor. Buna rağmen her imaj için 60 yüksek kayıt (19 benzersiz CVE) bulunduğu için bu eski imajlar geçiş kriterini karşılamadı. Yeni imajların sonuçları raporun başında yer alıyor.

### Gerçek model ve HTTP

İlk imajlardaki kısmi API denemeleri durduruldu. Karşılaştırmada yalnızca son imajlar kullanıldı. Yerel Docker'da campushub-hf yoktu. Sabit revision içeren yerel model dizini salt okunur bağlandı. CLASSIFIER_BACKEND=real, HF_HUB_OFFLINE=1 ve OMP_NUM_THREADS=4 kullanıldı. Portlar yalnızca 127.0.0.1 üzerinde açıldı.

Her iki konteyner healthy oldu. GET /health 200 ve ai-service UP 1.0.0 döndürdü. GET /openapi.json 200 verdi, şema önceki sürümle ve kayıtlı YAML ile eşleşti. Boş metin 400, geçerli 84 sınıflandırma isteğinin tamamı 200 döndü.

| Ölçüm | ARM64 | AMD64 (emülasyon) |
|---|---:|---:|
| Micro / macro F1 | 0,6632 / 0,6776 | 0,6632 / 0,6776 |
| Tam / kısmi / isabetsiz | 47 / 14 / 23 | 47 / 14 / 23 |
| Çoklu tahmin / tek OTHER | 10 / 23 | 10 / 23 |
| Ortalama / medyan HTTP süresi (sn) | 0,966 / 0,810 | 3,312 / 3,159 |

[84 satırın tahminleri ve süreleri](security-2026-12-19/docker-api.csv) iki mimaride de güncelleme öncesiyle aynı kategori kümelerini verdi. Yalnızca 11. satırda sıra değişti. Güncel yerel Python çalışmasıyla sıra dahil tüm kategoriler eşleşti. Skorlar platforma göre farklılaşabiliyor. Emülasyon ve eşzamanlı yük nedeniyle süreler EC2 performans tahmini olarak kullanılmamalı. Test konteynerleri kaldırıldı.

## Güncel EC2 hazırlığı (yalnızca onay sonrasında)

EC2'de mevcut Compose projesinin dizininde, aynı ortam değişkenleriyle, onaylı dosyalar hazırken Bash kullanın. Mevcut Compose dosyası campushub-ai-service:latest kullanıyor. Python venv desteği ve Trivy kurulu olmalı. Disk ve RAM yetersizse ikinci model sürecini başlatmayın. Önceki imajı ve volume'u saklayın.

```bash
set -euo pipefail
df -h /
free -h
docker compose config -q
test "$(docker compose ps -q ai-service)" = "$(docker inspect -f '{{.Id}}' campushub-ai)"
docker volume inspect campushub-hf >/dev/null
docker inspect -f '{{range .Mounts}}{{println .Name .Destination}}{{end}}' campushub-ai | grep -Fx 'campushub-hf /home/appuser'
old=campushub-ai-service:rollback-$(date -u +%Y%m%d%H%M%S)
docker tag "$(docker inspect -f '{{.Image}}' campushub-ai)" "$old"
echo "Geri dönüş etiketini kaydedin $old"
new=campushub-ai-service:security-20261219-min-amd64
tmp=$(mktemp -d)
curl -fsS http://127.0.0.1:8005/openapi.json > "$tmp/old.json"
docker build --pull --platform linux/amd64 -t "$new" .
docker run --rm "$new" python -c 'import torch; assert torch.version.cuda is None; print(torch.__version__)'
docker run --rm "$new" python -c 'from importlib.metadata import distributions; print("\n".join(sorted(d.name+"=="+d.version for d in distributions())))' > "$tmp/installed.txt"
sed 's/+cpu$//' "$tmp/installed.txt" > "$tmp/audit.txt"
python3 -m venv "$tmp/tools"
"$tmp/tools/bin/pip" install pip-audit==2.10.1
"$tmp/tools/bin/pip-audit" --strict --disable-pip --no-deps -r "$tmp/audit.txt"
trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 1 "$new"
```

Tarama bulgusu veya hata varsa durun. Adayı mevcut servisten ayrı, sadece yerel portta sınayın.

```bash
probe_ai() {
  curl -fsS --max-time 15 "$1/health" | python3 -c 'import json,sys; assert json.load(sys.stdin)["status"]=="UP"' &&
  curl -fsS --max-time 30 "$1/ai/classify" -H 'Content-Type: application/json' \
    -d '{"text":"Yazılım mühendisliği stajı ve teknoloji kariyer günü"}' |
    python3 -c 'import json,sys; p=json.load(sys.stdin)["predictions"]; assert p; print(p)' &&
  curl -fsS --max-time 15 "$1/openapi.json" | python3 -c 'import json,sys; assert json.load(sys.stdin)==json.load(open(sys.argv[1]))' "$tmp/old.json"
}
cid=$(docker run -d -p 127.0.0.1:18005:8005 -e CLASSIFIER_BACKEND=real \
  -e HF_HUB_OFFLINE=1 -v campushub-hf:/home/appuser:ro "$new")
trap 'docker rm -f "$cid" >/dev/null' EXIT
for i in {1..90}; do
  if [ "$(docker inspect -f '{{.State.Health.Status}}' "$cid")" = healthy ]; then break; fi
  sleep 5
done
probe_ai http://127.0.0.1:18005
docker rm -f "$cid"
trap - EXIT
```

### Geçiş ve geri dönüş

Aynı Bash oturumunda bakım aralığında uygulayın. Tek konteyner yeniden oluşturulurken kısa kesinti olabilir. Kontrol başarısızsa önceki imaja dönülür. Önceki sürüm açıkları geri getireceği için geçici kullanın.

```bash
activate_ai() {
  docker tag "$1" campushub-ai-service:latest &&
  CLASSIFIER_BACKEND=real docker compose up -d --no-build --pull never \
    --force-recreate --wait --wait-timeout 450 ai-service &&
  test "$(docker inspect -f '{{.Image}}' campushub-ai)" = "$(docker image inspect -f '{{.Id}}' "$1")" &&
  probe_ai http://127.0.0.1:8005 &&
  probe_ai https://campushub-ai-service.duckdns.org
}
if ! activate_ai "$new"; then
  docker compose logs --tail 80 ai-service || true
  activate_ai "$old"
  echo 'Geçiş başarısız oldu, eski imaja dönüldü.'
fi
# Daha sonra aynı oturumda elle geri dönmek için aşağıdaki komutu kullanın.
# activate_ai "$old"
```

Başka bir oturumda geri dönüş için old değişkenine kaydedilen etiketi atayın, tmp dizinini ve old.json dosyasını koruyup aynı yolu tanımlayın ve iki fonksiyonu tekrar yükleyin. Nginx, Certbot ve DuckDNS ayarlarını değiştirmeyin. Volume silmeyin.
