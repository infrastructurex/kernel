FROM alpine:3.23.4 AS source
ENV VERSION=7.3.11
RUN apk add wget xz alpine-sdk flex bison bc linux-headers diffutils elfutils-dev gmp-dev mpc1-dev mpfr-dev openssl-dev findutils perl zstd
ADD download.sh /build/
RUN sh -c /build/download.sh


FROM source AS generate
ARG ARCH0
ENV ARCH0=$ARCH0
ADD config /build/config
ADD generate-config.sh /build/
RUN sh -c /build/generate-config.sh && cp /build/linux/.config /build/kernel-$ARCH0.config


# The full config, for update-config.sh
FROM scratch AS config
ARG ARCH0
COPY --from=generate /build/kernel-$ARCH0.config .


FROM generate AS build
ARG TAG
ENV TAG=$TAG
ADD kernel-$ARCH0.config /build/committed.config
ADD kernel.license /build/LICENSE
ADD efi-cmdline.patch clocksource-watchdog.patch /build/
ADD build.sh /build
RUN sh -c /build/build.sh


FROM scratch AS export
COPY --from=build /kernel.tar.gz .
