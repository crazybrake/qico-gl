FROM debian:bookworm-slim AS builder

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        autoconf \
        automake \
        bison \
        build-essential \
        debhelper \
        fakeroot \
        flex \
        gawk \
        libncurses-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build/qico
COPY . .

RUN autoreconf --install --force \
    && fakeroot make -j"$(nproc)" -f debian/rules binary \
    && mkdir /packages \
    && cp ../qico-common_*_all.deb /packages/qico-common.deb \
    && cp ../qico-qcc_*_"$(dpkg --print-architecture)".deb /packages/qico-qcc.deb

FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive \
    QICO_USER=ftn \
    QICO_GROUP=ftn \
    QICO_BIN=/usr/sbin/qico \
    QICO_RUN_DIR=/run/qico \
    QICO_SPOOL_DIR=/var/spool/ftn \
    QICO_LOG_DIR=/var/log/qico \
    QICO_PASSWORD_SOURCE=/run/secrets/f87-passwd \
    QICO_PASSWORD_FALLBACK=/etc/qico/qico.passwd \
    QICO_BINKP_ADDRESS=0 \
    QICO_BINKP_PORT=24554 \
    QICO_BINKP_CONNECTIONS=40

COPY --from=builder /packages/qico-common.deb /tmp/qico-common.deb
COPY --from=builder /packages/qico-qcc.deb /tmp/qico-qcc.deb

RUN printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d \
    && chmod 0755 /usr/sbin/policy-rc.d \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        /tmp/qico-common.deb \
        /tmp/qico-qcc.deb \
        ipsvd \
        runit \
    && rm -f /tmp/qico-common.deb /tmp/qico-qcc.deb /usr/sbin/policy-rc.d \
    && rm -rf /var/lib/apt/lists/*

COPY docker/qico.conf /etc/qico/qico.conf
COPY docker/qico.passwd /etc/qico/qico.passwd
COPY docker/entrypoint.sh /usr/local/sbin/qico-container-entrypoint
COPY docker/services/ /etc/service/

RUN chmod 0755 \
        /usr/local/sbin/qico-container-entrypoint \
        /etc/service/binkp/run \
        /etc/service/qico-daemon/run \
        /etc/service/qico-log/run

VOLUME ["/var/spool/ftn", "/var/log/qico"]
EXPOSE 24554/tcp 60178/tcp

ENTRYPOINT ["/usr/local/sbin/qico-container-entrypoint"]
CMD ["/usr/bin/runsvdir", "-P", "/etc/service"]

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD sv check /etc/service/binkp /etc/service/qico-daemon >/dev/null || exit 1
