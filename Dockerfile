FROM gcr.io/distroless/cc-debian13:nonroot@sha256:147226966a55b5d45e282d5c504872f2b0abcc2ef2a3a7eba44f8e175f872bdd AS runtime
FROM python:3.11-slim-trixie AS build
WORKDIR /build
COPY requirements.txt .
RUN python -m pip install --no-cache-dir --upgrade pip==26.3.1 setuptools==84.2.1 \
    && python -m pip install --no-cache-dir --extra-index-url https://download.pytorch.org/whl/cpu -r requirements.txt \
    && python -m pip check \
    && python -c "import torch; assert torch.version.cuda is None"

# Yalnızca çıkarımda gerekli Python bileşenleri ve paylaşımlı kütüphaneler.
# Debian sürüm kayıtlarını ve lisanslarını da taşı.
COPY --from=runtime /etc/passwd /rootfs/etc/passwd
COPY --from=runtime /etc/group /rootfs/etc/group
RUN set -eu; \
    echo 'appuser:x:1000:1000:appuser:/home/appuser:/sbin/nologin' >> /rootfs/etc/passwd; \
    echo 'appuser:x:1000:' >> /rootfs/etc/group; \
    install -d -o 1000 -g 1000 /rootfs/home/appuser; \
    mkdir -p /rootfs/var/lib/dpkg/status.d; \
    for pkg in libffi8 libbz2-1.0 liblzma5; do \
        dpkg-query -s "$pkg" > "/rootfs/var/lib/dpkg/status.d/$pkg"; \
        dpkg-query -L "$pkg" | grep -E '/lib[^/]*\.so\.|/copyright$' | xargs cp -a --parents -t /rootfs; \
    done; \
    python -m pip uninstall -y pip; \
    cd /usr/local/lib/python3.11; \
    rm -rf ensurepip; \
    rm -f lib-dynload/_curses*.so lib-dynload/readline*.so lib-dynload/_sqlite3*.so \
          lib-dynload/_uuid*.so lib-dynload/_crypt*.so lib-dynload/_dbm*.so lib-dynload/_gdbm*.so

FROM runtime
COPY --from=build /rootfs/ /
COPY --from=build /usr/local/lib/ /usr/local/lib/
COPY --from=build /usr/local/bin/python3.11 /usr/local/bin/python
ENV PATH=/usr/local/bin:/usr/bin:/bin \
    HOME=/home/appuser PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 \
    HOST=0.0.0.0 PORT=8005 APP_ENV=development
WORKDIR /app
COPY app ./app
USER 1000:1000
EXPOSE 8005
HEALTHCHECK --interval=10s --timeout=3s --start-period=300s --retries=3 \
    CMD ["python", "-c", "import os,urllib.request; urllib.request.urlopen('http://127.0.0.1:'+os.environ['PORT']+'/health',timeout=2).close()"]
CMD ["python", "-c", "import os,uvicorn; uvicorn.run('app.main:app',host=os.environ['HOST'],port=int(os.environ['PORT']))"]
