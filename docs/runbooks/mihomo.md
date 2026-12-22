# RabbitHole и Mihomo

## Выдача подписки

При синхронизации скрипт ищет шаблон `Default` типа `MIHOMO`. Для другого имени
укажите UUID этого шаблона в переменной GitHub Actions `REMNAWAVE_MIHOMO_TEMPLATE_UUID`.
Шаблоны `Default` других типов остаются отдельными. Скрипт пропускает Mihomo,
если нет шаблона, указанного UUID и правила `MIHOMO`.

На первом запуске скрипт добавляет правило `MIHOMO` из [response_rules.json](../../response_rules.json)
перед первым правилом без условий. Оно распознаёт RabbitHole, Rabbit и Mihomo
без учёта регистра. Платформа подставляет доступные узлы в `proxies` и в список
выбора `PROXY`. Группа `Auto` проверяет задержку на этих же узлах.
Виртуальные хосты `XRAY_COMPACT_ONLY` и `XRAY_EXPANDED_ONLY` исключены.

Синхронизация проверяет контрольную сумму шаблона в артефакте сборки,
передаёт YAML в поле `encodedTemplateYaml` и перечитывает его из панели.
При ошибке откатываются также остальные шаблоны и настройки подписки.
При конфликте условий существующего правила, дубликате или неверном UUID
скрипт останавливается до записи. Для повторной синхронизации запустите
**Update Routing Configs** с параметром `force_sync` на ветке `main`.

## Политика и проверка

[XRAY_JSON/DEFAULT.JSON](../../XRAY_JSON/DEFAULT.JSON) задаёт правила, DNS и статические
адреса. [MIHOMO/base.yaml](../../MIHOMO/base.yaml) задаёт TUN, сниффинг и группы.
CI перезаписывает оба итоговых YAML. В ручной копии `default.yaml` требуется
URL подписки с узлами Mihomo. В RabbitHole достаточно обновить подписку и
оставить режим маршрутизации по умолчанию.

- Реклама, телеметрия Windows и торрент-домены блокируются. YouTube, GitHub,
  Telegram, Google Play и отдельные домены Twitch идут через `PROXY`.
  Затем проверяются прямые домены и IP. По умолчанию используется `PROXY`.
- Домены из первого DNS-правила Xray получают реальные адреса через Яндекс DoH.
  Это важно для Battle.net. Для остальных используется fake-IP и Google DoH
  через выбранный прокси. У Spotify прямой маршрут и общий DNS.
- Для проверки в RabbitHole обновите подписку и откройте журнал подключений.
  Проверьте `gql.twitch.tv` через прокси, `twitch.tv` напрямую и блокировку
  `ad.mail.ru`. При первом запуске нужен доступ к `raw.githubusercontent.com`
  для загрузки списков.

## Локальная сборка

Нужны Python 3.10+, PyYAML, Git, jq, curl и Mihomo. Следующие команды создают
временный каталог с тем же набором файлов, который проверяет CI.

```bash
set -euo pipefail
out="$(mktemp -d)"
latest_tag() {
  git ls-remote --tags "https://github.com/losogudok/freemanvpn-$1.git" \
    | awk -F/ '$NF ~ /^[0-9]{12}$/ {print $NF}' | sort -r | sed -n '1p'
}
export FREEMAN_GEOIP_TAG="$(latest_tag geoip)"
export FREEMAN_GEOSITE_TAG="$(latest_tag geosite)"
sha="$(git ls-remote https://github.com/losogudok/freemanvpn-geosite.git refs/heads/master | cut -f1)"
bash scripts/render-xray-json.sh XRAY_JSON/DEFAULT.JSON "$out/default.json"
python3 scripts/render-mihomo.py "$out/mihomo" --geosite-sha "$sha" --geoip-tag "$FREEMAN_GEOIP_TAG"
python3 scripts/check-mihomo.py "$out/mihomo" --expanded "$out/default.json"
```

GeoIP берётся из того же тега, что и CIDR для развёрнутого Xray. В Geosite
тег создаётся до сборки, поэтому для готовых `.list` нужен коммит `master`
после публикации. Формат `classical` сохраняет регулярные выражения и ключевые
слова. Проверка декодирует IP-файлы `.mrs` и сравнивает домены и сети каждой
группы с развёрнутым Xray. Расхождение останавливает публикацию.
