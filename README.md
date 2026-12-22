<div align="center">

<table width="100%">
<tr>
<td align="center"><a href="https://github.com/losogudok/freemanvpn-geoip">FreemanVPN GeoIP</a></td>
<td align="center"><a href="https://github.com/losogudok/freemanvpn-geosite">FreemanVPN Geosite</a></td>
<td align="center"><a href="https://github.com/losogudok/freemanvpn-routing"><b>🚀 FreemanVPN Routing</b></a></td>
</tr>
<tr>
<td align="center"><img src="https://img.shields.io/github/downloads/losogudok/freemanvpn-geoip/total.svg" alt="Downloads"> <img src="https://data.jsdelivr.com/v1/package/gh/losogudok/freemanvpn-geoip/badge" alt="jsDelivr"></td>
<td align="center"><img src="https://img.shields.io/github/downloads/losogudok/freemanvpn-geosite/total.svg" alt="Downloads"> <img src="https://data.jsdelivr.com/v1/package/gh/losogudok/freemanvpn-geosite/badge" alt="jsDelivr"></td>
<td align="center"><img src="https://img.shields.io/github/stars/losogudok/freemanvpn-routing.svg" alt="Stars"> <img src="https://img.shields.io/badge/Happ-blue.svg" alt="Happ"> <img src="https://img.shields.io/badge/Incy-darkgreen.svg" alt="Incy"> <img src="https://img.shields.io/badge/v2RayTun-orange.svg" alt="v2RayTun"> <img src="https://img.shields.io/badge/Mihomo-grey.svg" alt="Mihomo"></td>
</tr>
</table>

# 🚀 FreemanVPN Routing

**Готовые конфигурации маршрутизации для [Happ](https://happ.su), [INCY](https://incy.cc), [v2RayTun](https://github.com/2dust/v2rayAndroid), [sing-box](https://sing-box.sagernet.org) и [Mihomo](https://github.com/MetaCubeX/mihomo) (Clash Meta, Clash Mi и др.)**

> Быстрый и универсальный роутинг: без дыр и утечки вашего сервера, "хирургическая" фильтрация, все нужное — разблокировано, а ненужное — заблокировано

**Таргет:** 🇷🇺 Россия + 🇧🇾 Беларусь

</div>

---

Политики для Happ, INCY и v2RayTun поддерживаются из общего источника `XRAY_JSON/`. Нативные профили Happ/INCY и compact JSON генерируются автоматически; порядок объединения шаблонов, правил ответов и Host описан в [плане устранения дубликатов](docs/runbooks/shared-client-routing.md).

## 📱 Установка для Happ

<table width="100%">
<thead><tr><th align="left">Способ</th><th align="left">Ссылка</th><th align="left">Описание</th></tr></thead>
<tbody>
<!-- <tr><td>⚡ Быстрая установка</td><td><a href="https://routing.help">routing.help</a></td><td>Редирект на DEFAULT-диплинк, открыть на устройстве</td></tr> -->
<tr><td colspan="3"><b>DEFAULT</b> — полный профиль: RU/BY direct, YouTube/Telegram/GitHub через прокси, реклама блокируется</td></tr>
<tr><td>🔗 DEFAULT.DEEPLINK</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/HAPP/DEFAULT.DEEPLINK">Просмотр</a></td><td>Диплинк-ссылка в текстовом формате</td></tr>
<tr><td>📊 DEFAULT.JSON</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/HAPP/DEFAULT.JSON">Просмотр</a></td><td>JSON-конфиг роутинга</td></tr>
<tr><td colspan="3"><b>WHITELIST</b> — direct только для сервисов и IP из белых списков РФ; всё остальное через прокси</td></tr>
<tr><td>🔗 WHITELIST.DEEPLINK</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/HAPP/WHITELIST.DEEPLINK">Просмотр</a></td><td>Диплинк-ссылка в текстовом формате</td></tr>
<tr><td>📊 WHITELIST.JSON</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/HAPP/WHITELIST.JSON">Просмотр</a></td><td>JSON-конфиг роутинга</td></tr>
<tr><td colspan="3"><b>JSONSUB</b> — минимальный профиль: только DNS + кастомные geoip/geosite, без встроенных правил</td></tr>
<tr><td>🔗 JSONSUB.DEEPLINK</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/HAPP/JSONSUB.DEEPLINK">Просмотр</a></td><td>Диплинк-ссылка в текстовом формате</td></tr>
<tr><td>📊 JSONSUB.JSON</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/HAPP/JSONSUB.JSON">Просмотр</a></td><td>JSON-конфиг роутинга</td></tr>
</tbody>
</table>

## 📱 Установка для INCY

<table width="100%">
<thead><tr><th align="left">Способ</th><th align="left">Ссылка</th><th align="left">Описание</th></tr></thead>
<tbody>
<!-- <tr><td>⚡ Быстрая установка</td><td><a href="https://incy.routing.help">incy.routing.help</a></td><td>Редирект на DEFAULT-диплинк, открыть на устройстве</td></tr> -->
<tr><td colspan="3"><b>DEFAULT</b> — полный профиль: RU/BY direct, YouTube/Telegram/GitHub через прокси, реклама блокируется</td></tr>
<tr><td>🔗 DEFAULT.DEEPLINK</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/INCY/DEFAULT.DEEPLINK">Просмотр</a></td><td>Диплинк-ссылка в текстовом формате</td></tr>
<tr><td>📊 DEFAULT.JSON</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/INCY/DEFAULT.JSON">Просмотр</a></td><td>JSON-конфиг роутинга</td></tr>
<tr><td colspan="3"><b>WHITELIST</b> — direct только для сервисов и IP из белых списков РФ; всё остальное через прокси</td></tr>
<tr><td>🔗 WHITELIST.DEEPLINK</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/INCY/WHITELIST.DEEPLINK">Просмотр</a></td><td>Диплинк-ссылка в текстовом формате</td></tr>
<tr><td>📊 WHITELIST.JSON</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/INCY/WHITELIST.JSON">Просмотр</a></td><td>JSON-конфиг роутинга</td></tr>
<tr><td colspan="3"><b>JSONSUB</b> — минимальный профиль: только DNS + кастомные geoip/geosite, без встроенных правил</td></tr>
<tr><td>🔗 JSONSUB.DEEPLINK</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/INCY/JSONSUB.DEEPLINK">Просмотр</a></td><td>Диплинк-ссылка в текстовом формате</td></tr>
<tr><td>📊 JSONSUB.JSON</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/INCY/JSONSUB.JSON">Просмотр</a></td><td>JSON-конфиг роутинга</td></tr>
</tbody>
</table>

Для INCY используется `XRAY_BASE64`: список отдельных серверов плюс заголовок `routing` из [`INCY/DEFAULT.DEEPLINK`](INCY/DEFAULT.DEEPLINK). Правило `INCY` в [`response_rules.json`](response_rules.json) исключает только хосты с новым тегом `INCY_EXCLUDE`; добавьте этот тег только виртуальному хосту, сохранив его для остальных клиентов. `excludeHostsByTags` поддерживается в Remnawave 3.4.5. Общее правило Happ выдаёт compact Xray JSON всем подпискам с User-Agent Happ, включая Auto и российский IP. Пользователь выбирает отдельный сервер; кастомный балансировщик INCY не получает. Настройка панели и проверка — в [инструкции](docs/runbooks/incy-server-links.md).


## 📱 Установка для v2RayTun

Виртуальный хост с автоматическим выбором сервера: [генерация YouTube Auto-шаблона из DEFAULT](docs/runbooks/xray-json-least-load.md).

**🇷🇺 Российский IP для пользователей за рубежом:** отдельный Host с российскими
направлениями через RU-сервер и остальным трафиком напрямую.
[Готовый шаблон для Remnawave](https://github.com/losogudok/freemanvpn-routing/releases/download/russian-ip/RUSSIAN_IP.JSON)
собирается и проверяется в CI из FreemanVPN GeoIP/Geosite.
[Инструкция установки и описание состава списков](docs/runbooks/russian-ip.md).

<table width="100%">
<thead><tr><th align="left">Способ</th><th align="left">Ссылка</th><th align="left">Описание</th></tr></thead>
<tbody>
<tr><td colspan="3"><b>DEFAULT</b> — полный профиль (получается автоматически из подписки): RU/BY direct, YouTube/Telegram/GitHub через прокси, реклама блокируется</td></tr>
<tr><td>🔄 По подписке</td><td>—</td><td>Обновите подписку в v2RayTun — приложение получит полную Xray JSON-конфигурацию (DNS + роутинг) автоматически</td></tr>
<tr><td>📊 DEFAULT.JSON</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/XRAY_JSON/DEFAULT.JSON">Просмотр</a></td><td>Исходный шаблон; перед публикацией в Remnawave geo-категории разворачиваются в обычные домены и CIDR</td></tr>
<tr><td colspan="3"><b>WHITELIST</b> — direct только для сервисов и IP из белых списков РФ; всё остальное через прокси. Только ручной импорт</td></tr>
<tr><td>📊 WHITELIST.JSON</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/XRAY_JSON/WHITELIST.JSON">Просмотр</a></td><td>Импорт конфига в v2RayTun</td></tr>
<tr><td colspan="3"><b>JSONSUB</b> — как DEFAULT, плюс Microsoft direct. Только ручной импорт</td></tr>
<tr><td>📊 JSONSUB.JSON</td><td><a href="https://raw.githubusercontent.com/losogudok/freemanvpn-routing/refs/heads/main/XRAY_JSON/JSONSUB.JSON">Просмотр</a></td><td>Импорт конфига в v2RayTun</td></tr>
</tbody>
</table>

> [!IMPORTANT]
> ### ⚙️ Geo-файлы при ручном импорте
> Стандартные шаблоны Remnawave содержат развёрнутые правила FreemanVPN. Компактные шаблоны v2RayTun загружают geo-файлы через заголовки подписки. Для ручного импорта файлов из `XRAY_JSON/` укажите кастомные geo-файлы в настройках v2RayTun (Настройки → Geoip Url / Geosite Url):
> - **Geoip Url:** `https://github.com/losogudok/freemanvpn-geoip/releases/latest/download/geoip.dat`
> - **Geosite Url:** `https://github.com/losogudok/freemanvpn-geosite/releases/latest/download/geosite.dat`
>
> Без этого правила `geoip:`/`geosite:` в файлах для ручного импорта работать не будут.
>
> Для v2RayTun Android 5.26.83+ доступен [компактный вариант подписки](docs/runbooks/v2raytun-compact-json.md): geo-файлы скачиваются через заголовки `geoipurl` / `geositeurl`, а JSON содержит короткие ссылки на категории. GitHub Actions автоматически собирает и публикует этот вариант при наличии шаблонов `V2RayTun Compact` и `V2RayTun Auto Compact`; Auto-хосту нужны отдельное назначение и тег из инструкции.

> [!NOTE]
> **DNS** — конфиг уже содержит DoH Google (8.8.8.8) и Яндекс (77.88.8.8) с раздельным резолвингом и статикой для `lkfl2.nalog.ru` / `lknpd.nalog.ru` — адреса DNS и статические записи общие с профилями Happ и INCY; фильтры выбора DNS зависят от формата клиента. При ручном импорте WHITELIST/JSONSUB v2RayTun добавит ваш активный сервер в конфиг сам.

## 📱 Установка для sing-box

Роутинг выдаётся автоматически по подписке через шаблон Remnawave **Default Singbox**. Ручной импорт конфигурации не поддерживается.

<table width="100%">
<thead><tr><th align="left">Профиль</th><th align="left">Описание</th></tr></thead>
<tbody>
<tr><td><b>DEFAULT</b></td><td>RU/BY direct, YouTube/Telegram/GitHub через прокси, реклама блокируется</td></tr>
<tr><td><b>Auto</b></td><td>По умолчанию выбран <code>Auto</code> (urltest); можно выбрать конкретный сервер</td></tr>
<tr><td><b>DNS</b></td><td>DoH Яндекс (direct) и Google (proxy), fake-IP, статика <code>nalog.ru</code></td></tr>
<tr><td><b>IPv6</b></td><td>IPv4-only: AAAA-запросы подавляются, IPv6-трафик блокируется</td></tr>
</tbody>
</table>

> [!NOTE]
> Клиенты: SFA, SFI, SFM, SFT и Karing. Требуется sing-box 1.13+. Списки `.srs` берутся из freemanvpn-geoip/geosite и закреплены по коммиту релиза; обновление выполняет GitHub Actions. Настройка панели и проверка — в [инструкции](docs/runbooks/singbox.md).

## 🐇 RabbitHole и Mihomo

В RabbitHole добавьте обычную ссылку подписки FreemanVPN и оставьте режим маршрутизации по умолчанию. После синхронизации панели Remnawave выдаёт готовый YAML. В группе `PROXY` можно оставить `Auto` или выбрать сервер вручную.

- [template_remnawave.yaml](MIHOMO/template_remnawave.yaml) — шаблон для панели. Remnawave добавляет доступные серверы при выдаче подписки.
- [default.yaml](MIHOMO/default.yaml) — для ручного импорта. Замените URL в `proxy-providers.subscription.url` ссылкой на подписку в формате Mihomo.

Порядок правил и DNS берутся из [Xray DEFAULT](XRAY_JSON/DEFAULT.JSON). [Сборка, настройка панели и проверка](docs/runbooks/mihomo.md).

---

## ✨ Преимущества

<details open>
<summary><b>🌎 Кастомный GeoIP — <a href="https://github.com/losogudok/freemanvpn-geoip">GitHub</a></b></summary>

Максимально уменьшенный geoip.dat — выпилено все, кроме кастомного списка `geoip:direct`, где:
- ➕ Русские/белорусские CIDR-диапазоны из трёх независимых геобаз: GeoLite2 (MaxMind), IPinfo, DB-IP
- ➕ Кастомный список IP-диапазонов "казенных" VK Company, Yandex, CDNVideo (включая их зарубежные активы)
- ➕ CIDR Apple Push-уведомлений (решение проблем с доставкой уведомлений на iOS устройствах)
- ➖ DIFF-исключение списков: [Re:filter](https://github.com/1andrevich/Re-filter-lists) + [Antifilter.Network](https://antifilter.network) (для разблокировки РКН-списков)
- ➖ DIFF-исключение Community-списков: [Re:filter](https://github.com/1andrevich/Re-filter-lists) + [Antifilter.Network](https://antifilter.network) + [Antifilter.Download](https://antifilter.download) (для проблемных/не работающих, НЕ заблокированных сервисов — 4pda, CloudFlare, аниме и др.)
- ➖ DIFF-исключение [зарубежных CDN-сервисов](https://github.com/PentiumB/CDN-RuleSet) + кастомный список Hetzner и ZeroCDN (а именно их CIDR стран нашего таргета)
- ➖ DIFF-исключение `0.0.0.0/8` из private списка (предотвращение утечки DNS на некоторых устройствах)

</details>

<details open>
<summary><b>🌐 Кастомный Geosite — <a href="https://github.com/losogudok/freemanvpn-geosite">GitHub</a></b></summary>

- **Обновленные списки сервисов** — максимально оптимизированы под этот роутинг + дедупликация
- **Минималистичный подход** — то, чего нет в конфиге роутинга, выпилено с корнем
- **Облегченные списки** — разгружают ядро от фильтрации мусора и include-редиректов

</details>

---

## 🗺 Что роутится в DEFAULT-версии

### 🔴 BLOCK (блокировка)

<table width="100%">
<thead><tr><th align="left">Что</th><th align="left">Зачем</th></tr></thead>
<tbody>
<tr><td>🚫 <b>Домены слежки Windows</b></td><td>Отключаем телеметрию и слежку за пользователями</td></tr>
<tr><td>🚫 <b>BitTorrent DHT</b></td><td>Известные публичные DHT-серверы, для экономии трафика вашего сервера и успокоения хостера</td></tr>
<tr><td>🚫 <b>Реклама VK Company</b></td><td>Отключаем рекламу в ВК Видео и ВК Музыке</td></tr>
</tbody>
</table>

### 🟢 DIRECT (напрямую)

<table width="100%">
<thead><tr><th align="left">Что</th><th align="left">Зачем</th></tr></thead>
<tbody>
<tr><td>✅ <b>Русские/белорусские</b> домены и CIDR</td><td>За исключением РКН-списков + РФ активов зарубежных CDN-сервисов</td></tr>
<tr><td>✅ <b>"Казенные" сервисы РФ и CDN</b></td><td>VK, OK, Mail.Ru, Яндекс, CDNVideo (включая зарубежные активы)</td></tr>
<tr><td>✅ <b>Обновления и пуши</b></td><td>Apple, Microsoft — корректная работа устройства + экономия трафика</td></tr>
<tr><td>✅ <b>Все банки РФ</b></td><td>Вытащены с сайта ЦБ РФ + собрано саморезолвингом, включая зарубежные домены</td></tr>
<tr><td>✅ <b>Игровые платформы</b></td><td>Steam, Epic Games, Riot Games, Escape from Tarkov — экономия трафика + проблемы через прокси</td></tr>
<tr><td>✅ <b>Faceit</b></td><td>Фикс для РФ игроков, увеличиваем количество доступных локаций серверов</td></tr>
<tr><td>✅ <b>Twitch</b></td><td>Экономия трафика сервера</td></tr>
<tr><td>✅ <b>Pinterest</b></td><td>Блокировка рекламы на сервисе</td></tr>
</tbody>
</table>

### 🔵 PROXY (через VPN)

<table width="100%">
<thead><tr><th align="left">Что</th><th align="left">Зачем</th></tr></thead>
<tbody>
<tr><td>🌐 <b>Google Play/Android</b></td><td>Борьба с ТСПУ и банами РКН</td></tr>
<tr><td>🌐 <b>YouTube</b></td><td>Борьба с ТСПУ и банами РКН</td></tr>
<tr><td>🌐 <b>Telegram</b></td><td>Борьба с ТСПУ и банами РКН</td></tr>
<tr><td>🌐 <b>GitHub</b></td><td>Борьба с ТСПУ и банами РКН</td></tr>
<tr><td>🌐 <b>Twitch-ads</b></td><td>Возвращаем полное качество (Source) стримов с блокировкой рекламы</td></tr>
<tr><td>🌐 <b>Весь остальной интернет</b></td><td>Все, чего нет в других списках, включая все зарубежные CDN</td></tr>
</tbody>
</table>

---

## 🇷🇺 DNS

<table width="100%">
<thead><tr><th align="center">Назначение</th><th align="left">Сервер</th><th align="left">Зачем</th></tr></thead>
<tbody>
<tr><td align="center">🏠 Domestic (direct)</td><td><a href="https://dns.yandex.ru/">Яндекс DNS</a> <code>77.88.8.8</code></td><td>Для работы ВЕЗДЕ в РФ — без вариантов в реалиях БС, шатдаунов и ТСПУ. Низкий пинг в РФ</td></tr>
<tr><td align="center">🌍 Remote (proxy)</td><td><a href="https://developers.google.com/speed/public-dns/">Google Public DNS</a> <code>8.8.8.8</code></td><td>Резолвинг-DNS для проксируемого трафика</td></tr>
</tbody>
</table>

---

## 🔌 Интеграция с панелями (ADDON_AUTOROUTING)

> [!NOTE]
> Готовые модули для автоматической инъекции роутинга в пользовательские подписки.
> Модули `subscription.py` монтируются в контейнер панели и автоматически подставляют актуальные geoip.dat/geosite.dat в подписки пользователей.

<table width="100%">
<thead><tr><th align="left">Панель</th><th align="left">Описание</th></tr></thead>
<tbody>
<tr><td><a href="https://github.com/losogudok/3x-ui">🚀 3x-ui</a></td><td>Кастомный форк с встроенным FreemanVPN-роутингом, UI-выбором профиля и автообновлением geo-файлов</td></tr>
<tr><td><a href="ADDON_AUTOROUTING/Marzban/">Marzban</a></td><td><code>subscription.py</code> — один файл для JSON и Non-JSON подписок, тип роутинга через env var</td></tr>
<tr><td><a href="ADDON_AUTOROUTING/Marzneshin/">Marzneshin</a></td><td><code>subscription.py</code> — один файл для JSON и Non-JSON подписок, тип роутинга через env var</td></tr>
<tr><td><a href="ADDON_AUTOROUTING/Remnawave/">Remnawave</a></td><td>GitHub Actions обновляет HAPP/INCY Response Rules, шаблоны XRAY_JSON, sing-box и Mihomo через API</td></tr>
</tbody>
</table>

---

## 🔄 Автообновление

> [!IMPORTANT]
> Конфиги автоматически обновляются при выходе новых релизов [freemanvpn-geoip](https://github.com/losogudok/freemanvpn-geoip) и [freemanvpn-geosite](https://github.com/losogudok/freemanvpn-geosite)

GitHub Actions:
- Проверяет теги апстрим-репозиториев
- Обновляет URL и таймстемпы в JSON-конфигах
- Закрепляет `.srs`-ссылки sing-box за коммитами релизов freemanvpn-geoip/geosite
- Генерирует base64-диплинки для Happ и INCY
- Разворачивает FreemanVPN geo-категории в домены/CIDR и синхронизирует самодостаточный XRAY_JSON шаблон v2RayTun с Remnawave
- Синхронизирует DEFAULT-роутинг HAPP, INCY, XRAY_JSON, sing-box и Mihomo с Remnawave как одну транзакцию
- Проверяет sing-box конфигурацию и паритет с XRAY_JSON
- Собирает оба YAML для Mihomo, проверяет их ядром и сравнивает содержимое списков с развёрнутым Xray DEFAULT
- Общий workflow **Update Routing Configs** собирает и проверяет Russian IP, публикует [релиз](https://github.com/losogudok/freemanvpn-routing/releases/tag/russian-ip) и обновляет шаблон по `REMNAWAVE_RU_IP_TEMPLATE_UUID` в общей транзакции Remnawave
- Коммитит изменения автоматически

## 🔗 Связанные проекты

- [freemanvpn-geoip](https://github.com/losogudok/freemanvpn-geoip) — IP-диапазоны (geoip.dat)
- [freemanvpn-geosite](https://github.com/losogudok/freemanvpn-geosite) — доменные списки (geosite.dat)

---
