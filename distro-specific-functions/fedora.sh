#!/bin/bash

distro_update() {
	dnf -y upgrade --refresh
}

distro_install() {
	dnf -y install $@
}

distro_description() {
	dnf info -q $1 2>/dev/null | grep -m 1 -E "^Summary" | cut -d ':' -f 2- | sed 's/^ *//'
}
