#!/bin/bash
set -e

if ! id -nG "$USER" | grep -qw "libvirt"; then
    echo "WARNING: $USER is not in group 'libvirt'"
    echo "script may not work correctly"
fi
export LIBVIRT_DEFAULT_URI="qemu:///system"

make() {
    SCRIPT_PATH=$(readlink -f -- "${BASH_SOURCE[0]}")
    SCRIPT_DIR=$(dirname -- "$SCRIPT_PATH")
    FILE="$SCRIPT_DIR/cloud-init.yaml"
    TMP_FILE=$(mktemp)
    trap 'rm -f "$TMP_FILE"' EXIT
    cat $FILE > $TMP_FILE

    # Looking for files ending in '.pub' in the users '.ssh' folder
    # On first match, cat the content of the file and exit the search
    SSH_PUB_KEY=$(find ~/.ssh -iname *.pub -exec cat '{}' \; -quit)
    sed -i "s|<SSH_PUB_KEY>|$SSH_PUB_KEY|g" $TMP_FILE   # Using '|' instead because '/' can appear in the public key
    sed -i "s/<USER>/$USER/g" $TMP_FILE

    if [ $1 ]; then
        sed -i "s/hostname:.*/hostname: $1/g" $TMP_FILE
    fi

    virt-install \
	--name ${1:-debian} \
	--memory 1024 \
	--vcpus 1 \
	--disk=size=10,backing_store=/var/lib/libvirt/images/debian-13-generic-amd64.qcow2 \
	--cloud-init user-data=${TMP_FILE},disable=on \
	--network bridge=virbr0 \
	--osinfo=debian13 \
	--noautoconsole
}

delete() {
    VM_STATE=$(virsh domstate $1)
    if [ $VM_STATE == "running" ]; then
        virsh destroy $1
    fi

    virsh undefine $1 --remove-all-storage
}

list() {
    if [ "$1" == "ip" ]; then
        virsh net-dhcp-leases default
    else
        virsh list --all
    fi
}

update() {
    BASE_URL="https://cloud.debian.org/images/cloud/trixie/latest/"
    IMAGE="debian-13-generic-amd64.qcow2"
    IMAGE_DIR="/var/lib/libvirt/images/"

    LATEST_DATE=$(curl -s $BASE_URL | grep $IMAGE | grep -oP '<td class="indexcollastmod">\K.*(?=  </td>)')
    LOCAL_DATE=$(date -r "$IMAGE_DIR$IMAGE" "+%F %R")

    if [[ $LOCAL_DATE < $LATEST_DATE ]]; then
        echo "New update for $IMAGE found"
        echo "local image date:  $LOCAL_DATE"
        echo "latest image date: $LATEST_DATE"
        read -p "Do you want to download the new image? [y/N] " ans
        if [[ "$ans" =~ ^[Yy] ]]; then
            TMP_DIR=$(mktemp -d)"/"
            trap 'rm -rf "$TMP_DIR"' EXIT

            wget "${BASE_URL}SHA512SUMS" -P "$TMP_DIR"
            wget "${BASE_URL}${IMAGE}" -P "$TMP_DIR"

            if (cd "$TMP_DIR" && sha512sum --ignore-missing --status --check SHA512SUMS); then
                echo "File hash check: OK"
                sudo cp "$TMP_DIR$IMAGE" "$IMAGE_DIR"
            else
                echo "File hash mismatch"
            fi
        fi
    else
        echo "No update for $IMAGE found"
        echo "local image date:  $LOCAL_DATE"
        echo "latest image date: $LATEST_DATE"
    fi
}

case "$1" in
    make)
        make $2
        ;;

    del)
        delete $2
        ;;

    list)
        list $2
        ;;

    update)
        update $2
        ;;
    *)
        echo "invalid inputs"
        ;;
esac


# Links
#
# To get VM name resolution to work on Fedora
# https://www.reddit.com/r/Fedora/comments/194x1ah/how_to_enable_dns_resolution_for_your_libvirt/
#
# Reference libvirt with debian cloud image
# https://mop.koeln/blog/creating-a-local-debian-vm-using-cloud-init-and-libvirt/
