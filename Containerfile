# ROK OS image. Based on ublue-os/image-template (Apache-2.0).
# Build args:
#   BASE_IMAGE  ghcr.io/ublue-os/bazzite:stable (AMD/Intel) or ghcr.io/ublue-os/bazzite-nvidia:stable
#   IMAGE_NAME  rok-os or rok-os-nvidia (written into image-info.json so updates come from our image)
#   IMAGE_VENDOR  GitHub owner of the repo (ghcr.io/<vendor>/<name>)

ARG BASE_IMAGE=ghcr.io/ublue-os/bazzite:stable

# Build scripts and the overlay are only mounted during the build, never copied as-is.
FROM scratch AS ctx
COPY build_files /build_files
COPY system_files /system_files
COPY rok /rok
COPY cosign.pub /cosign.pub

FROM ${BASE_IMAGE}

ARG IMAGE_NAME=rok-os
ARG IMAGE_VENDOR=rok-os
ARG IMAGE_TAG=latest

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    IMAGE_NAME="${IMAGE_NAME}" IMAGE_VENDOR="${IMAGE_VENDOR}" IMAGE_TAG="${IMAGE_TAG}" \
    /ctx/build_files/build.sh

RUN bootc container lint
