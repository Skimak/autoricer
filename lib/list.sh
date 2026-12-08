declare -gA ALIASES DEPS CATEGORIES
declare -ga CATEGORY_ORDER=()
CATEGORY=""
current_label=""

category() {
	CATEGORY="$1"
	CATEGORY_ORDER+=("$1")
}

label() {
	current_label="$1"
	if [ -n "$CATEGORY" ]; then
		CATEGORIES[$CATEGORY]+=" $1"
	fi

	ALIASES[$1]="$1"
}

aliases() {
	ALIASES[$current_label]="$*"
}

deps() {
	DEPS[$current_label]="$*"
}
