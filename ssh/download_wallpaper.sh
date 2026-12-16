#!/usr/bin/env bash

while getopts u:p: option; do
	case "${option}" in
	p) URL=${OPTARG} ;;
	u) USRNM=${OPTARG} ;;
	*) exit 1 ;;
	esac
done

curl -o "/home/${USRNM}/.config/wallpapers/wallpaper.png" "${URL}"
