#!/bin/bash
set -e

make() {
    FILE="cloud-init.yaml"

    if [ $1 ]; then
	TMPFILE=$(mktemp)
	sed "s/hostname:.*/hostname: $1/g" $FILE > $TMPFILE
    fi

    sudo virt-install \
	--name ${1:-debian} \
	--memory 1024 \
	--vcpus 1 \
	--disk=size=10,backing_store=/var/lib/libvirt/images/debian-13-generic-amd64.qcow2 \
	--cloud-init user-data=${TMPFILE:-$FILE},disable=on \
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

    *)
        echo "invalid inputs"
        ;;
esac


# Links
#
# To get VM name resolution to work on Fedora
# https://www.reddit.com/r/Fedora/comments/194x1ah/how_to_enable_dns_resolution_for_your_libvirt/
#
# Referens libvirt with debian cloud image
# https://mop.koeln/blog/creating-a-local-debian-vm-using-cloud-init-and-libvirt/
