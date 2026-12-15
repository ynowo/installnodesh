#!/usr/bin/env bash
# Какую страну видит Google у этого сервера и работают ли Gemini / ChatGPT / Claude.
# Запуск: bash <(curl -fsSL https://raw.githubusercontent.com/ynowo/installnodesh/main/check_google_region.sh)
set -u

UA='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
# Страны, где Gemini официально недоступен (ISO3). Список может меняться у Google.
GEMINI_BLOCKED=" RUS BLR CHN HKG MAC IRN PRK CUB SYR "

if [[ -t 1 ]]; then G=$'\e[32m'; R=$'\e[31m'; Y=$'\e[33m'; B=$'\e[1m'; D=$'\e[2m'; N=$'\e[0m'; else G= R= Y= B= D= N=; fi

command -v curl >/dev/null 2>&1 || { echo "нужен curl"; exit 1; }

check_family() {
  local fam="$1" ip country page code_oa code_an
  ip="$(curl -"$fam" -s -m 8 https://api64.ipify.org 2>/dev/null || true)"
  if [[ "$fam" == 6 && "$ip" != *:* ]] || [[ "$fam" == 4 && ! "$ip" =~ ^[0-9.]+$ ]]; then ip=""; fi
  if [[ -z "$ip" ]]; then
    printf '\n%sIPv%s%s: %sнет выхода в интернет по IPv%s%s\n' "$B" "$fam" "$N" "$D" "$fam" "$N"
    return
  fi
  printf '\n%sIPv%s%s  %s\n' "$B" "$fam" "$N" "$ip"

  local geo
  geo="$(curl -"$fam" -s -m 8 "https://ipinfo.io/$ip/json" 2>/dev/null | tr -d '\n' | sed -E 's/.*"country": *"([A-Z]+)".*"org": *"([^"]*)".*/\1 · \2/' )"
  [[ "$geo" == *'{'* || -z "$geo" ]] && geo="?"
  printf '  ipinfo:   %s\n' "$geo"

  page="$(curl -"$fam" -sL -m 15 -A "$UA" -H 'Accept-Language: en-US,en;q=0.9' https://gemini.google.com/app 2>/dev/null || true)"
  country="$(printf '%s' "$page" | grep -oE '2,1,200,"[A-Z]{3}"' | head -1 | grep -oE '[A-Z]{3}')"
  if [[ -z "$country" ]]; then
    printf '  Google:   %s?%s (страница Gemini не отдала регион)\n' "$Y" "$N"
  elif [[ "$GEMINI_BLOCKED" == *" $country "* ]]; then
    printf '  Google:   %s%s%s → Gemini %sне работает%s\n' "$R" "$country" "$N" "$R" "$N"
  else
    printf '  Google:   %s%s%s → Gemini %sработает%s\n' "$G" "$country" "$N" "$G" "$N"
  fi

  code_oa="$(curl -"$fam" -s -m 10 -o /dev/null -w '%{http_code}' https://api.openai.com/v1/models 2>/dev/null || true)"
  code_an="$(curl -"$fam" -s -m 10 -o /dev/null -w '%{http_code}' https://api.anthropic.com/v1/models 2>/dev/null || true)"
  printf '  ChatGPT:  %s\n' "$(verdict "$code_oa")"
  printf '  Claude:   %s\n' "$(verdict "$code_an")"
}

verdict() {
  case "$1" in
    401) printf '%sработает%s' "$G" "$N" ;;
    403) printf '%sрегион закрыт%s' "$R" "$N" ;;
    000|"") printf '%sнет ответа%s' "$Y" "$N" ;;
    *) printf '%s?%s (код %s)' "$Y" "$N" "$1" ;;
  esac
}

printf '%swill · проверка регионов Google и AI%s  %s(%s)%s\n' "$B" "$N" "$D" "$(hostname)" "$N"
check_family 4
check_family 6
printf '\n%sGoogle смотрит на свою геобазу, а не на ipinfo. Xray выходит по IPv6, если он есть и не задан domainStrategy "UseIPv4".%s\n' "$D" "$N"
