FROM archlinux:latest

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

# Git refuses a workspace that another user owns.
RUN git config --system --add safe.directory '*'
