#!/usr/bin/env bash
set -euo pipefail

PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

PLESK="sudo /usr/sbin/plesk"

TMP_FILE="$(mktemp)"
trap 'rm -f "$TMP_FILE"' EXIT

{
  $PLESK db -Ne "
select
  case
    when coalesce(p.val, 'none') = 'www' then concat('www.', d.name)
    else d.name
  end
from domains d
left join dom_param p
  on p.dom_id = d.id
 and p.param = 'seoRedirect'
where d.name is not null
  and d.name <> ''
  and d.status = 0
  and d.webspace_status = 0

union

select a.name
from domain_aliases a
join domains d on a.dom_id = d.id
where a.name is not null
  and a.name <> ''
  and a.status = 0
  and d.status = 0
  and d.webspace_status = 0
  and coalesce(a.seoRedirect, 'none') = 'none'
"
} \
| sed 's/\r//g' \
| sed '/^[[:space:]]*$/d' \
| awk '{print tolower($0)}' \
| sort -u > "$TMP_FILE"

printf '['
FIRST=1

while IFS= read -r HOST; do
  [ -z "$HOST" ] && continue
  ESCAPED_HOST=$(printf '%s' "$HOST" | sed 's/\\/\\\\/g; s/"/\\"/g')
  [ "$FIRST" -eq 0 ] && printf ','
  FIRST=0
  printf '{"{#HOSTNAME}":"%s","{#URLHTTPS}":"https://%s/","{#URLHTTP}":"http://%s/"}' \
    "$ESCAPED_HOST" "$ESCAPED_HOST" "$ESCAPED_HOST"
done < "$TMP_FILE"

printf ']'