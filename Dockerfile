# syntax=docker/dockerfile:1

# The fetch stage only downloads and unpacks files, so it runs once on the
# build machine's platform and its output is shared by every target platform.
FROM --platform=$BUILDPLATFORM debian:trixie-slim AS fetch
RUN apt-get update \
	&& apt-get install -y --no-install-recommends ca-certificates curl jq libarchive-tools unar \
	&& rm -rf /var/lib/apt/lists/*
COPY docker/prepare.sh /usr/local/bin/prepare.sh
ARG AIO_URL
ARG AIO_SHA256
RUN test -n "$AIO_URL" && test -n "$AIO_SHA256" \
	&& sh /usr/local/bin/prepare.sh "$AIO_URL" "$AIO_SHA256" /out

FROM eclipse-temurin:21-jre
RUN apt-get update \
	&& apt-get install -y --no-install-recommends jq \
	&& rm -rf /var/lib/apt/lists/* \
	&& groupadd --system --gid 10001 grasscutter \
	&& useradd --system --uid 10001 --gid 10001 --home-dir /app grasscutter \
	&& install -d -o 10001 -g 10001 /app
WORKDIR /app
COPY --from=fetch --chown=10001:10001 /out/ /app/
COPY --chmod=0755 docker/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY --chmod=0755 docker/gc-cmd.sh /usr/local/bin/gc-cmd
USER 10001
# 443/tcp: HTTP dispatch. 22102/udp: game server (KCP).
EXPOSE 443/tcp 22102/udp
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
