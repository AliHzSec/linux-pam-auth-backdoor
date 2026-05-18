#!/bin/bash
set -e

usage() {
    echo "Usage: ./build.sh <pam-version> <ubuntu-version> <password>"
    echo "Example: ./build.sh 1.5.3 20.04 MySecretPass123"
    echo ""
    echo "Available PAM versions:"
    ls patches/
    exit 1
}

[ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ] && usage

PAM_VERSION=$1
UBUNTU_VERSION=$2
PASSWORD=$3

PATCH_DIR="patches/${PAM_VERSION}"
if [ ! -d "$PATCH_DIR" ]; then
    echo "Error: no patches found for PAM version ${PAM_VERSION}"
    exit 1
fi

TAG="pam-build:${PAM_VERSION}-ubuntu${UBUNTU_VERSION}"
TEMP_PATCH_DIR=".tmp_patches/${PAM_VERSION}"
mkdir -p "$TEMP_PATCH_DIR" output

# Copy patches and replace _PASSWORD_ with actual password
for p in "$PATCH_DIR"/*.patch; do
    [ -f "$p" ] || continue
    sed "s/_PASSWORD_/${PASSWORD}/g" "$p" > "${TEMP_PATCH_DIR}/$(basename $p)"
done

echo "=== Building PAM $PAM_VERSION on Ubuntu $UBUNTU_VERSION ==="

docker build \
    --build-arg PAM_VERSION=$PAM_VERSION \
    --build-arg UBUNTU_VERSION=$UBUNTU_VERSION \
    -t $TAG \
    -f Dockerfile \
    .

rm -rf ".tmp_patches"

echo "=== Extracting pam_unix.so ==="
docker run --rm \
    -v $(pwd)/output:/output \
    $TAG bash -c "
        if [ -f build/modules/pam_unix/pam_unix.so ]; then
            cp build/modules/pam_unix/pam_unix.so /output/pam_unix-${PAM_VERSION}.so
        else
            cp modules/pam_unix/.libs/pam_unix.so /output/pam_unix-${PAM_VERSION}.so
        fi
    "

echo "=== Done: output/pam_unix-${PAM_VERSION}.so ==="