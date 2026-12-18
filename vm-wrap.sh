#!/bin/bash
set -e

make() {
    FILE="cloud-init.yaml"

    if [ $1 ]; then
	TMP_FILE=$(mktemp)
	trap 'rm -f "$TMP_FILE"' EXIT
	sed "s/hostname:.*/hostname: $1/g" $FILE > $TMP_FILE
    fi

    sudo virt-install \
	--name ${1:-debian} \
	--memory 1024 \
	--vcpus 1 \
	--disk=size=10,backing_store=/var/lib/libvirt/images/debian-13-generic-amd64.qcow2 \
	--cloud-init user-data=${TMP_FILE:-$FILE},disable=on \
	--network bridge=virbr0 \
	--osinfo=debian13 \
	--noautoconsole
}

delete() {
    VM_STATE=$(sudo virsh domstate $1)
    if [  $VM_STATE == "running" ]; then
        sudo virsh destroy $1
    fi

    sudo virsh undefine $1 --remove-all-storage
}

list() {
    if [ "$1" == "ip" ]; then
        sudo virsh net-dhcp-leases default
    else
        sudo virsh list --all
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
