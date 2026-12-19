
# CampusHub AI Service

FastAPI ile hazırlanmış, üniversite etkinlik açıklamalarını sınıflandıran AI mikroservisi.

Servis iki sınıflandırıcıyı destekler:
- **FakeClassifier:** API geliştirme ve testleri için sabit sonuç döndürür.
- **MDeBERTaClassifier:** Gerçek çok dilli zero-shot AI modeli ile sınıflandırma yapar.

Varsayılan sınıflandırıcı FakeClassifier'dır.

## AWS HTTPS servisi

13 Aralik 2026 tarihinde Dilara ve Kader tarafindan AWS EC2 uzerinde kuruldu.

| Erisim | Adres |
|---|---|
| Base URL | https://campushub-ai-service.duckdns.org |
| Health | https://campushub-ai-service.duckdns.org/health |
| Swagger | https://campushub-ai-service.duckdns.org/docs |
| OpenAPI | https://campushub-ai-service.duckdns.org/openapi.json |
| Siniflandirma | `POST /ai/classify` |

Canli ortam gercek modeli kullanir. HTTPS ve coklu kategori yaniti dogrulandi.
Grup 3, `AI_SERVICE_URL` degerini Base URL olarak ayarlamalidir; gercek
Event Service entegrasyonu ve ortak sozlesme onayi henuz tamamlanmamistir.

[AWS kurulum ve test kaydi](docs/aws-deployment-2026-12-13.md), performans
olcumlerinin kapsamini, modelin bilinen hatalarini ve kalan isleri aciklar.

Kredi tasarrufu icin servis test saatleri disinda EC2 Stop ile durdurulabilir;
kapaliyken bu adresler yanit vermez. Stop/Start sonrasi servis ve Nginx otomatik
acildi, DuckDNS yeni IP'ye otomatik guncellendi. Acilis ve DNS yayilimi zaman
alabilir. [Grup ici kapanis ve sunum notlari](docs/group5-internal-status.md).

## Kurulum — Windows (PowerShell)

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

## Kurulum — macOS/Linux

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

## Çalıştırma — Windows (PowerShell)

Varsayılan FakeClassifier ile:

```powershell
.\.venv\Scripts\python.exe -m uvicorn app.main:app --reload --port 8005
```

Gerçek AI modeli ile:

```powershell
$env:CLASSIFIER_BACKEND = "real"
.\.venv\Scripts\python.exe -m uvicorn app.main:app --port 8005
```

## Çalıştırma — macOS/Linux

Sanal ortam aktifken FakeClassifier ile:

```bash
python -m uvicorn app.main:app --reload --port 8005
```

Gerçek AI modeli ile:

```bash
CLASSIFIER_BACKEND=real python -m uvicorn app.main:app --port 8005
```

Swagger arayüzü: http://127.0.0.1:8005/docs

## Gerçek AI Modeli

Kullanılan model:

`MoritzLaurer/mDeBERTa-v3-base-mnli-xnli`

Model Hugging Face üzerinden yüklenir ve sabit model revision'ı kullanılır.

Özellikler:
- CPU üzerinde çalışır.
- Model, uygulama başlangıcında bir kez yüklenir.
- Tekrar `load()` çağrılması modeli yeniden yüklemez.
- Türkçe etkinlik açıklamalarını sınıflandırabilir.
- Multi-label sınıflandırma desteklenir.
- Karar eşiği 0.70'tir.

Model ilk kez çalıştırıldığında, önbellekte yoksa Hugging Face üzerinden indirilir. İlk indirme için internet bağlantısı gereklidir.

Gerçek modeli etkinleştirmek için `CLASSIFIER_BACKEND=real` ortam değişkeni kullanılmalıdır. Bu ayar yapılmazsa FakeClassifier çalışır.

### Sınıflandırma Kuralları

Desteklenen kategoriler:

- TECHNOLOGY
- SPORT
- ART
- CAREER
- SOCIAL
- OTHER

Beş konu kategorisinin her biri bağımsız olarak değerlendirilir.

0.70 veya üzerinde skor alan konu kategorileri sonuç listesine eklenir.

Hiçbir konu kategorisi 0.70 eşiğini geçmezse yalnızca OTHER döndürülür.

OTHER, diğer kategorilerle birlikte döndürülmez.

Model skorları 0 ile 1 arasındadır; toplamlarının 1 olması gerekmez. Bu skorlar kalibre edilmiş doğruluk olasılıkları olarak yorumlanmamalıdır.

## API

### POST /ai/classify

İstek:

```json
{
  "text": "Python atölyesi"
}
```

Yanıt örneği (HTTP 200):

```json
{
  "predictions": [
    {
      "category": "TECHNOLOGY",
      "confidence": 0.91
    },
    {
      "category": "CAREER",
      "confidence": 0.84
    }
  ]
}
```

Bu örnek, FakeClassifier'ın döndürdüğü sabit deneme sonucudur. Gerçek model tahmini değildir.

Her tahmin kendi `category` ve `confidence` alanlarını taşır.

Liste boş olamaz ve kategoriler tekrarlanamaz.

Tek kategorili yanıt da aynı liste yapısını kullanır (sözleşme örneği):

```json
{
  "predictions": [
    {
      "category": "OTHER",
      "confidence": 0.76
    }
  ]
}
```

Bu tek kategorili örnek, FakeClassifier'ın sabit çıktısı değildir.

Grup 3 sözleşmesi: [docs/ai-classify-contract.md](docs/ai-classify-contract.md).

Bu yanıt biçimi önceki tek `category/confidence` nesnesinden farklıdır. Grup 3 tüketicisinin de bu sözleşmeyi kullanması gerekir.

Geçersiz isteklerde HTTP 400 ve `error/message` alanları döner.

## Testler — Windows (PowerShell)

```powershell
.\.venv\Scripts\python.exe -m pytest -q
```

## Testler — macOS/Linux

Sanal ortam aktifken:

```bash
python -m pytest -q
```

Projedeki `pytest.ini` dosyası sayesinde normal test keşfi yalnızca `tests/` klasöründen yapılır.

Böylece `experiments/test_*.py` dosyaları standart API testleri sırasında otomatik çalıştırılmaz.

Gerçek modelin otomatik birim testlerinde model pipeline'ı taklit edilerek (mock) model indirmeden yükleme ve sınıflandırma kuralları kontrol edilebilir.

### Sistem testleri (T18)

`tests/system/` altındaki testler servisi gerçek bir uvicorn süreci olarak
(FakeClassifier ile) başlatır ve ona gerçek HTTP istekleri gönderir:

- `/health` ve `/ai/classify` yanıtlarının sözleşmeye uyumu (liste, kategori seti, 0–1 skor, OTHER tek başına)
- Geçersiz istekler ve bozuk JSON için 400, yanlış method için 405, bilinmeyen yol için 404
- 30 eşzamanlı istek, uzun ve Türkçe karakterli metin
- Başlangıç yaşam döngüsü: model yüklenirken bağlantı kurulamaz, yükleme bitince ilk yanıt 200 UP olur; yükleme başarısız olursa süreç kapanır
- Grup 3 istemci taklidi: AI servisine bağlanılamazsa `unavailable`, bağlanıp yanıt alınamazsa `timeout` sonucu

Normal `pytest` çalıştırmasına dahildir; ek bir ayar gerekmez.

### Grup 3 Event Service taklidi

`scripts/mock_event_service.py`, Event Service'in AI servisini nasıl çağıracağını gösterir.
Servis çalışırken:

```bash
python scripts/mock_event_service.py --url http://127.0.0.1:8005 --timeout 5
python scripts/mock_event_service.py --text "Bahar şenliği konseri"
```

AI servisi kapalıysa veya zaman aşımına uğrarsa betik çökmez; etkinliğin
kategorisiz kaydedileceğini bildirir. Gerçek timeout değeri ve bu davranış
Grup 3 ile kesinleştirilecektir (T19).

## Durum

- Gerçek AI modeli (mDeBERTa) FastAPI servisine entegre edilmiştir.
- FakeClassifier varsayılan olarak korunmuştur; `CLASSIFIER_BACKEND=real` ile gerçek model kullanılır.
- Gerçek model için CPU inference doğrulanmıştır.
- `/health` router'ı uygulamaya bağlanmıştır; hem FakeClassifier hem MDeBERTaClassifier `load()` / `is_ready()` arayüzünü uygular.

## Health & Model Lifecycle

GET /health, servisin trafik almaya hazır olup olmadığını modelin
durumuna göre bildirir (T06, T26).

| Durum | HTTP kodu | Yanıt |
|---|---|---|
| Model yüklendi | 200 | `{"service": "ai-service", "status": "UP", "version": "1.0.0"}` |
| Model hazır değil (`is_ready()` false) | 503 | `{"service": "ai-service", "status": "DOWN", "error": "MODEL_STARTING", "version": "1.0.0"}` |

### T26 tasarım kararı

- Model, ilk istekte (lazy) değil, uygulama başlarken FastAPI `lifespan`
  içinde bir kez ve **bloklayarak** yüklenir (`classifier.load()`).
  Yükleme bitene kadar uvicorn port üzerinden istek kabul etmez; yani
  model yüklenirken /health 503 dönmez, bağlantı hiç kurulamaz. Bu
  bilinçli bir tercihtir: üretim ortamında model hazır olmadan servise
  trafik gelmemelidir.
- Container başlangıcındaki bu yükleme süresi Docker tarafında
  `HEALTHCHECK --start-period=300s` ile tolere edilir (bkz. `Dockerfile`).
  Gerçek model önbellekte yoksa ilk açılışta Hugging Face'ten indirildiği
  için bu süre FakeClassifier'a göre çok daha uzundur. Bu süre içindeki
  başarısız kontroller container'ı `unhealthy` yapmaz; model yüklenip
  /health HTTP 200 döndüğünde container `healthy` durumuna geçer.
- Model yüklemesi startup sırasında hata fırlatırsa
  (`ModelUnavailableError`) uygulama ayağa kalkmaz ve container sonlanır;
  hata startup logunda görünür.
- Model hazır değilse (`is_ready()` false) /health HTTP 503 döner;
  sınıflandırıcının `ModelUnavailableError` fırlattığı istekler (ör.
  runtime inference hatası) HTTP 503 `MODEL_UNAVAILABLE` alır.
- **Docker HEALTHCHECK trafiği kendisi kesmez**; yalnızca container'ın
  sağlık durumunu (`starting` / `healthy` / `unhealthy`) bildirir. Container
  `unhealthy` olsa bile port açık kalır ve gelen istekler servise ulaşır.
  Trafiği bu duruma göre yönlendirmek, durumu okuyan katmanın işidir:
  Docker Compose `depends_on: condition: service_healthy` ile bağımlı
  servisi sağlıklı olana kadar başlatmaz; Kubernetes readiness probe veya
  bir load balancer sağlıksız örneğe istek göndermez. İstemci (Grup 3) de
  503 ve bağlantı hatalarını ayrıca ele almalıdır.
- Hazır olma durumu sınıflandırıcının `is_ready()` metodu ile okunur
  (`app/contracts.py` içindeki `Classifier` arayüzü: `load()`,
  `is_ready()`, `classify() -> list[ClassificationResult]`).

### Ortam değişkenleri

| Değişken | Varsayılan | Açıklama |
|---|---|---|
| `CLASSIFIER_BACKEND` | `fake` | `real` verilirse gerçek mDeBERTa modeli, aksi halde FakeClassifier kullanılır |
| `HOST`, `PORT` | `0.0.0.0`, `8005` | uvicorn'un dinlediği adres ve port (Docker imajında) |
| `APP_ENV` | `development` | Ortam adı (`development`, `production` vb.) |

> **Not:** Model kimliği (`MoritzLaurer/mDeBERTa-v3-base-mnli-xnli`) ve
> sabitlenmiş revision, değerlendirme sonuçlarıyla birebir uyum için
> `app/models/classifier.py` içinde sabit (`MODEL_ID`, `MODEL_REVISION`)
> olarak tanımlıdır; ortam değişkeninden okunmaz.
>
> `docker run --env-file` tırnak işaretlerini silmediği için
> `.env.example` değerleri tırnaksız yazılmalıdır.

## Docker

```bash
docker build -t campushub-ai-service .

# Varsayılan: FakeClassifier
docker run -d --name campushub-ai -p 8005:8005 --env-file .env.example campushub-ai-service

# Gerçek AI modeli (demo için bu kullanılmalı)
docker run -d --name campushub-ai -p 8005:8005 --env-file .env.example -e CLASSIFIER_BACKEND=real campushub-ai-service

docker inspect --format '{{.State.Health.Status}}' campushub-ai   # starting -> healthy
curl -i http://127.0.0.1:8005/health
```

Healthcheck: `curl -f http://localhost:${PORT:-8005}/health`, ayarlar
`--interval=10s --timeout=3s --start-period=300s --retries=3`.

Gerçek model ilk açılışta indirildiği için yavaş bağlantıda 300 sn'lik
start-period aşılabilir; bu durumda container bir süre `unhealthy` görünür ve
model yüklenip /health 200 döndüğünde kendiliğinden `healthy` olur. Bunu
önlemek için aşağıdaki kalıcı model önbelleğini kullanın.

### Docker Compose ve kalıcı model önbelleği

```bash
docker compose up -d --build
docker inspect --format '{{.State.Health.Status}}' campushub-ai
curl -i http://127.0.0.1:8005/health
docker compose down        # volume ve model silinmez
```

Volume daha önce `docker run` ile oluşturulduysa compose `volume "campushub-hf"
already exists but was not created by Docker Compose` uyarısı verir; bu uyarı
zararsızdır, mevcut volume ve içindeki model kullanılır.

Compose varsayılan olarak gerçek modeli (`CLASSIFIER_BACKEND=real`) açar ve
Hugging Face önbelleğini `campushub-hf` volume'unda tutar. Model yalnızca ilk
açılışta indirilir; sonraki açılışlar saniyeler sürer.

### Hangi komut hangi modu açar?

| Komut | Sınıflandırıcı | Ne zaman |
|---|---|---|
| `uvicorn app.main:app` (ortam değişkeni yok) | FakeClassifier | Geliştirme, hızlı deneme |
| `docker run ... --env-file .env.example` | FakeClassifier (`.env.example` içinde `CLASSIFIER_BACKEND=fake`) | Model indirmeden Docker denemesi |
| `docker run ... --env-file .env.example -e CLASSIFIER_BACKEND=real` | **Gerçek model** (`-e`, env-file'daki değeri ezer) | Docker ile gerçek model |
| `docker compose up -d --wait` | **Gerçek model** (compose varsayılanı `real`) | **Demo ve Grup 3 entegrasyonu** |
| `CLASSIFIER_BACKEND=fake docker compose up -d --wait` | FakeClassifier | Grup 3'ün model indirmeden geliştirme yapması |

Windows cmd'de compose için: `set CLASSIFIER_BACKEND=fake` ardından `docker compose up -d --wait`.

> **Dikkat:** Compose, proje klasöründe `.env` dosyası varsa onu otomatik
> okur. `.env.example`, `.env` adıyla kopyalandıysa içindeki
> `CLASSIFIER_BACKEND=fake` compose'u da fake moda alır. Demo öncesi
> `docker compose config` çıktısında `CLASSIFIER_BACKEND: real` görünmelidir.

Hangi modun açık olduğunu anlamak için `/ai/classify` yanıtına bakın:
FakeClassifier her metne sabit `TECHNOLOGY 0.91` ve `CAREER 0.84` döndürür,
gerçek model metne göre değişen küsuratlı skorlar döndürür.

**Demo için kullanılacak komut:** `docker compose up -d --wait` (gerçek model).

### Çevrimdışı çalıştırma (T17)

Model `campushub-hf` volume'una bir kez indirildikten sonra servis internet
olmadan açılabilir:

```bash
docker run -d --name campushub-ai-offline --network none \
  -e CLASSIFIER_BACKEND=real -e HF_HUB_OFFLINE=1 \
  -v campushub-hf:/home/appuser campushub-ai-service
docker exec campushub-ai-offline python -c "import urllib.request as u; print(u.urlopen('http://127.0.0.1:8005/health').read().decode())"
```

19 Aralık 2026 imajında kabuk, curl, tar ve pip yoktur. Sağlık kontrolü Python ile çalışır. Aşağıdaki isteğe bağlı kopyalama ve arşiv işlemleri ayrı bir BusyBox konteyneri kullanır. Dolu önbelleği korumak için kopyalama ve geri yükleme komutlarını yalnızca boş hedefte kullanın.

Model daha önce yerelde (venv ile) indirildiyse, tekrar indirmek yerine
Windows/macOS önbelleğinden volume'a kopyalanabilir:

```bash
docker run --rm --user root \
  -v ~/.cache/huggingface/hub:/src:ro -v campushub-hf:/home/appuser \
  busybox:1.37 sh -ec "test ! -e /home/appuser/.cache/huggingface && mkdir -p /home/appuser/.cache/huggingface && cp -a /src /home/appuser/.cache/huggingface/hub && chown -R 1000:1000 /home/appuser/.cache"
```

Windows cmd'de `~/.cache/...` yerine `%USERPROFILE%\.cache\huggingface\hub`
yazılır. `docker cp` ile Windows klasörüne kopyalama önerilmez: Hugging Face
önbelleğindeki symlink'ler Windows'ta oluşturulamaz ve model bulunamaz.

T17 doğrulaması (17 Kasım 2026): imajda yalnızca `torch 2.14.1+cpu` var
(`nvidia`/CUDA paketi yok); `--network none` ile container saniyeler içinde
`healthy` oldu ve `/ai/classify` gerçek model skorlarını döndürdü.

### Demo bilgisayarını internetsiz çalışmaya hazırlama

İnternetsiz çalışma, modelin ve Docker imajının **önceden** demo
bilgisayarında bulunmasına bağlıdır. Demodan önce, internet varken:

**Yol A: Demo bilgisayarında bir kez internetle çalıştırmak (en kolay)**

```bash
docker compose up -d --build --wait   # imajı build eder, modeli campushub-hf volume'una indirir
docker compose down                   # volume ve imaj kalır
```

**Yol B: Hazır imajı ve modeli başka bir bilgisayardan taşımak**

Hazırlanan bilgisayarda (proje klasöründe):

```bash
docker pull busybox:1.37
docker save -o campushub-ai-service.tar campushub-ai-service busybox:1.37
docker run --rm --user root -v campushub-hf:/home/appuser:ro -v "$PWD":/backup busybox:1.37 tar czf /backup/campushub-hf.tgz -C /home/appuser .cache/huggingface
```

`campushub-ai-service.tar` ve `campushub-hf.tgz` dosyalarını USB ile demo
bilgisayarının proje klasörüne kopyalayın, sonra orada:

```bash
docker load -i campushub-ai-service.tar
docker run --rm --user root -v campushub-hf:/home/appuser -v "$PWD":/backup:ro busybox:1.37 sh -ec "test ! -e /home/appuser/.cache/huggingface && tar xzf /backup/campushub-hf.tgz -C /home/appuser && chown -R 1000:1000 /home/appuser/.cache"
```

Windows cmd'de `"$PWD"` yerine `"%cd%"` yazılır. Bu iki dosya Git'e eklenmez.

**Demo günü (internet olmadan):**

```bash
# Windows cmd: set HF_HUB_OFFLINE=1
HF_HUB_OFFLINE=1 docker compose up -d --wait
docker compose ps                     # STATUS: healthy
python scripts/mock_event_service.py
```

- `--build` **kullanılmaz**: build, taban imajı ve paketleri internetten çekmeye çalışır.
- `HF_HUB_OFFLINE=1`, modelin Hugging Face'e hiç bağlanmadan yerel önbellekten yüklenmesini sağlar; ağ yavaş veya kısıtlıysa açılışın takılmasını önler.
- Kontrol listesi: `docker images` içinde `campushub-ai-service` var, `docker volume ls` içinde `campushub-hf` var, `docker compose ps` çıktısı `healthy`.

## Karar Günlüğü

| Tarih | Karar |
|---|---|
| 2026-10 | T26: Model `lifespan` içinde bloklayarak yüklenir; yükleme süresi Docker `start-period` ile tolere edilir. |
| 2026-11 | `transformers==4.57.6` sabit tutulur; 5.x model uyumluluğu doğrulanmadan alınmaz. |
| 2026-11 | Model kimliği ve revision (`8adb042d524ecd5c26d3e3ba0e3fbcf7e2d0864c`) `app/models/classifier.py` içinde sabittir; ortam değişkeninden okunmaz. |
| 2026-11 | Docker'da torch CPU sürümü kullanılır; model önbelleği `campushub-hf` volume'unda kalıcıdır. |
| 2026-11 | Demo komutu `docker compose up -d --wait` (gerçek model). `.env.example` geliştirme için `fake` kalır. İnternetsiz demoda `HF_HUB_OFFLINE=1` kullanılır. |

## Hata Yönetimi

Sınıflandırma işlemindeki doğrulama, model ve beklenmeyen sunucu hata yanıtları `error` ve `message` alanlarını içerir.

| HTTP kodu | error | Açıklama |
|---|---|---|
| 400 | VALIDATION_ERROR | Boş metin, eksik alan, yanlış tür veya bozuk JSON |
| 503 | MODEL_UNAVAILABLE | Sınıflandırıcı ModelUnavailableError ürettiğinde |
| 500 | INTERNAL_SERVER_ERROR | Beklenmeyen sunucu hatası |

Beklenmeyen hataların teknik ayrıntıları istemciye gönderilmez, sunucu loguna yazılır.

Modelin kullanılamadığı durumlar `app.exceptions.ModelUnavailableError` ile bildirilebilir.

## OpenAPI Sözleşmesi

API tanımı [docs/ai-classify.openapi.yaml](docs/ai-classify.openapi.yaml)
dosyasında sürümlenir.
Dosya tam servis şemasıdır; `/ai/classify` ve `/health` yollarını içerir.

Swagger arayüzü: http://127.0.0.1:8005/docs

Çalışan servisin OpenAPI JSON adresi:
http://127.0.0.1:8005/openapi.json

API şemaları değiştiğinde depo kökünden yeniden üretin:

```bash
python -m scripts.export_openapi
```

Windows'ta sanal ortam aktif değilse:

```powershell
.\.venv\Scripts\python.exe -m scripts.export_openapi
```

Bu komut uygulama başlangıcını çalıştırmaz ve model ağırlıklarını indirmez.
PyYAML bağımlılığı requirements.txt içinde sabitlenmiştir.

Grup 3 için istek, predictions listesi ve hata kuralları
[API sözleşmesinde](docs/ai-classify-contract.md) açıklanır.
Ortak `campushub-integration` deposuna taşıma, Grup 3 kabulü ve gerçek Event Service
testleri henüz tamamlandı sayılmaz. Erişim, ortak adres, gönderilecek metin,
timeout ve kesinti davranışı [entegrasyon takibinde](docs/group3-integration.md)
ayrı ayrı izlenir.
