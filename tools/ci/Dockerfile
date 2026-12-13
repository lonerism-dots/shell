FROM archlinux:latest

ARG REVISION=unknown
ARG DOCKERFILE_HASH=unknown

RUN pacman -Syu --noconfirm --needed \
        actionlint \
        base-devel \
        clang \
        fontconfig \
        git \
        pkgconf \
        qt6-base \
        qt6-declarative \
        qt6-shadertools \
        quickshell \
        rust \
        shellcheck \
    && rm -rf /var/cache/pacman/pkg/*

# git refuses a workspace that another user owns.
RUN git config --system --add safe.directory '*'

RUN printf 'revision=%s\nbuilt=%s\ndockerfile=%s\n' "$REVISION" "$(date -u +%F)" "$DOCKERFILE_HASH" \
        >/etc/lonerism-ci-env \
    && pacman -Q >/etc/lonerism-ci-packages
