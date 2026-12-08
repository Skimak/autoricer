#!/bin/bash

if [ "$EUID" -ne 0 ]; then
	echo "Please run as root."
	exit 1
fi

source /etc/os-release
source ./distro-specific-functions/*$ID*.sh
source ./lib/list.sh
source ./packagelist.sh

declare -gA RESOLVED DESC DONE

resolve() {
	local name desc
	for name in ${ALIASES[$1]:-$1}; do
		if desc=$(distro_description "$name"); then
			RESOLVED[$1]=$name
			DESC[$1]=$desc
			return
		fi
	done
}

install() {
	local package
	for package in "$@"; do
		echo "Installing '$package'"
		if declare -f install_$package > /dev/null; then
			install_$package
		else
			distro_install "${RESOLVED[$package]:-$package}" 2> /dev/null
		fi
	done
}

configure() {
	if declare -f configure_$1 > /dev/null; then
		echo "Configuring '$1'"
		configure_$1
	fi
}

setup() {
	local package
	for package in "$@"; do
		[ -n "${DONE[$package]}" ] && continue
		DONE[$package]=1

		setup ${DEPS[$package]}

		echo "Setting up '$package'"
		resolve "$package"
		install "$package"
		configure "$package"
	done
}

rice() {
	# Install Dependencies
	install whiptail

	# Menu Sizing (cells)
	yesno_height=8
	yesno_width=78
	progress_height=6
	progress_width=78
	checklist_height=20
	checklist_width=100
	checklist_rows=15

	# Install Packages
	selected_packages=()
	for group in "${CATEGORY_ORDER[@]}"; do
		if whiptail \
			--title "Install Packages" \
			--yesno "Would you like to install $group packages?" $yesno_height $yesno_width
		then
			options=()
			packages=(${CATEGORIES[$group]})

			exec {progress}> >(whiptail --title "Install $group Packages" \
				--gauge "Resolving $group packages..." $progress_height $progress_width 0)
			progress_pid=$!

			resolved=0
			for package in "${packages[@]}"; do
				resolve "$package"
				options+=("$package" "${DESC[$package]:-No description available}" "ON")
				echo $(( ++resolved * 100 / ${#packages[@]} )) >&$progress
			done

			exec {progress}>&-
			wait $progress_pid

			selected_packages+=( $(whiptail --title "Install $group Packages" --checklist \
				"Select which packages you would like to install" \
				$checklist_height $checklist_width $checklist_rows \
				"${options[@]}" 3>&1 1>&2 2>&3 | tr -d '"') )
		fi
	done

	setup "${selected_packages[@]}"
}

distro_update
source ./customsetup.sh

if [ "$1" = "install" ]; then
	setup "${@:2}"
else
	rice
fi
