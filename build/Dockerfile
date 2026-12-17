ARG NIX_IMAGE=nixos/nix:2.24.9
FROM ${NIX_IMAGE} AS builder

ARG NIX_CORES=2
RUN mkdir -p /etc/nix \
    && printf 'experimental-features = nix-command flakes\nmax-jobs = 1\ncores = %s\n' "$NIX_CORES" \
       >> /etc/nix/nix.conf

WORKDIR /src
COPY flake.nix flake.lock* overlay.nix versions.env versions.nix ./
COPY pkgs pkgs
COPY templates templates
COPY nixos nixos
COPY build/configuration.nix build/

RUN nix build .#image --out-link /image --print-build-logs \
    && nix eval --raw .#thechat.version > /version \
    && mkdir -p /rootfs/nix/store /rootfs/opt /rootfs/etc /rootfs/usr /empty \
    && cp -a $(nix-store -qR /image) /rootfs/nix/store/ \
    && ln -s "$(readlink /image)" /rootfs/opt/thechat \
    && ln -s /opt/thechat/bin /rootfs/bin \
    && ln -s /opt/thechat/bin /rootfs/usr/bin \
    && for f in /image/etc/*; do ln -s "/opt/thechat/etc/${f##*/}" /rootfs/etc/; done \
    && rm /image \
    && nix-collect-garbage -d

FROM scratch AS version
COPY --from=builder /version /version

FROM scratch

COPY --from=builder /rootfs/ /
COPY --from=builder --chown=65534:65534 /empty/ /var/lib/thechat/
COPY --from=builder --chmod=1777 /empty/ /tmp/
COPY --chmod=755 build/entrypoint.sh /entrypoint.sh

ARG MATTERMOST_VERSION
ARG GIT_COMMIT
LABEL org.opencontainers.image.title="TheChat" \
      org.opencontainers.image.version="${MATTERMOST_VERSION}" \
      org.opencontainers.image.revision="${GIT_COMMIT}"

ENV PATH=/opt/thechat/bin \
    THECHAT_PACKAGE=/opt/thechat \
    THECHAT_DATA_DIR=/var/lib/thechat \
    SSL_CERT_FILE=/opt/thechat/etc/ssl/certs/ca-bundle.crt \
    ZONEINFO=/opt/thechat/share/zoneinfo \
    MM_FILESETTINGS_DIRECTORY=/var/lib/thechat/data/ \
    MM_PLUGINSETTINGS_DIRECTORY=/var/lib/thechat/plugins \
    MM_PLUGINSETTINGS_CLIENTDIRECTORY=/var/lib/thechat/data/.plugins/client \
    MM_LOGSETTINGS_FILELOCATION=/var/lib/thechat/logs

USER 65534:65534
WORKDIR /var/lib/thechat
VOLUME /var/lib/thechat
EXPOSE 8065
ENTRYPOINT ["/entrypoint.sh"]
