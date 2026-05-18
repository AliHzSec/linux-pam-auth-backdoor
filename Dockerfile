ARG UBUNTU_VERSION=22.04
FROM ubuntu:${UBUNTU_VERSION}

ARG PAM_VERSION=1.5.3
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    autoconf automake autopoint bison build-essential \
    bzip2 curl flex gcc gettext \
    libaudit-dev libdb-dev libselinux1-dev \
    libtool make pkg-config wget xz-utils \
    && apt-get install -y \
        libcrypt-dev libxcrypt-source libcrack2-dev \
        libfl-dev docbook-xml docbook-xsl libxml2-utils \
        meson ninja-build python3 w3m xsltproc 2>/dev/null || true \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

RUN wget -q https://github.com/linux-pam/linux-pam/releases/download/v${PAM_VERSION}/Linux-PAM-${PAM_VERSION}.tar.xz \
    && tar xf Linux-PAM-${PAM_VERSION}.tar.xz \
    && cp -r Linux-PAM-${PAM_VERSION}/. . \
    && rm -rf Linux-PAM-${PAM_VERSION} Linux-PAM-${PAM_VERSION}.tar.xz

COPY .tmp_patches/${PAM_VERSION}/ /patches/
RUN for p in /patches/*.patch; do \
        [ -f "$p" ] && patch -p1 < "$p" && echo "Applied: $p"; \
    done; true

RUN if [ -f meson.build ] && [ ! -f configure.ac ]; then \
        meson setup build --prefix=/usr && ninja -C build; \
    else \
        [ ! -f configure ] && autoreconf -fi; \
        ./configure --prefix=/usr && make AUTOMAKE=true ACLOCAL=true; \
    fi