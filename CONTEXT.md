# Routing Distribution

This context describes how routing policy is published through subscription responses and adopted by compatible VPN clients.

## Language

**Response Rule Set**:
The authoritative ordered policy stored by Remnawave that selects a subscription response and its headers for each client request.
_Avoid_: Routing configuration, client rules

**Client Routing Payload**:
A client-specific deeplink carried in a subscription response header and adopted when the client refreshes its subscription.
_Avoid_: Client update, routing URL

**Client Routing Template**:
A full client configuration served by Remnawave as a subscription response body, carrying DNS and routing policy for clients that cannot adopt a Client Routing Payload.
_Avoid_: Xray JSON config, stub template

**Sing-box Client Routing Template**:
The full sing-box configuration served by Remnawave through the `Default Singbox` subscription template, carrying DNS, fake-IP, route rules, and the subscription's injected proxy outbounds.
_Avoid_: Sing-box config file, manual sing-box JSON

**Sing-box Geo Rule Sets**:
The binary `.srs` files published by the FreemanVPN geo repositories and pinned by release commit in the Sing-box Client Routing Template.
_Avoid_: Geoip/geosite DAT files, remote lists

**Mihomo Client Routing Template**:
The YAML configuration served to RabbitHole and Mihomo by Remnawave. CI derives routing and DNS from Xray DEFAULT and checks the published FreemanVPN domain lists and IP sets against the expanded policy.

**Default Client Routing Profiles**:
The standard HAPP, INCY, v2RayTun, sing-box and Mihomo routing policies distributed to every matching subscription request.
_Avoid_: Selected profiles, INCY profile, HAPP profile

**Routing Change**:
A byte-for-byte change to any generated Default Client Routing Profile artifact.
_Avoid_: Repository change, configuration change

**Routing Synchronization**:
The coordinated replacement of every distributed routing artifact — the HAPP and INCY Client Routing Payloads, the Xray Client Routing Templates and the configured Sing-box and Mihomo Client Routing Templates — after a Routing Change. All configured targets are updated together or neither is changed.
_Avoid_: Client update, panel deployment
