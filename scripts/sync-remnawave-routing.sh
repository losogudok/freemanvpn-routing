#!/usr/bin/env bash

set -euo pipefail

if (( $# > 1 )); then
  echo "Usage: $0 [RENDERED_DIR]" >&2
  exit 2
fi

: "${REMNAWAVE_API_BASE_URL:?Set the REMNAWAVE_API_BASE_URL repository variable}"
: "${REMNAWAVE_TOKEN:?Set the REMNAWAVE_TOKEN repository secret}"
: "${HAPP_DEFAULT:?Missing HAPP_DEFAULT}"
: "${INCY_DEFAULT:?Missing INCY_DEFAULT}"
: "${RUNNER_TEMP:?Missing RUNNER_TEMP}"

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="$(cd -- "$script_dir/.." && pwd)"
settings_json="$repo_dir/XRAY_JSON/LEASTLOAD.settings.json"
work_dir="$(mktemp -d "$RUNNER_TEMP/remnawave-sync.XXXXXX")"
trap 'rm -rf -- "$work_dir"' EXIT

# CI supplies the validated bundle; local callers can render it on demand.
rendered_dir=""
if (( $# == 1 )); then
  rendered_dir="$(cd -- "$1" && pwd)"
  (cd -- "$rendered_dir" && sha256sum --check SHA256SUMS) > /dev/null
  cp -- "$rendered_dir/default.json" "$work_dir/default.json"
  cp -- "$rendered_dir/leastload.json" "$work_dir/leastload.json"
else
  "$script_dir/render-xray-json.sh" "$repo_dir/XRAY_JSON/DEFAULT.JSON" "$work_dir/default.json"
  "$script_dir/render-xray-least-load.sh" --rendered "$work_dir/default.json" "$work_dir/leastload.json"
fi

TEMPLATES_URL="${REMNAWAVE_API_BASE_URL%/}/subscription-templates"
SETTINGS_URL="${REMNAWAVE_API_BASE_URL%/}/subscription-settings"
AUTH_HEADER="Authorization: Bearer ${REMNAWAVE_TOKEN}"

get_json() {
  curl -fsS -H "Accept: application/json" -H "$AUTH_HEADER" "$1"
}

TEMPLATES_LIST="$(get_json "$TEMPLATES_URL")"

# Happ compact delivery uses these three UUIDs. A legacy private rule keeps
# its scope; without it, the general HAPP rule serves every Happ subscription.
happ_enabled=false
happ_uuids=("${REMNAWAVE_HAPP_TEMPLATE_UUID:-}" "${REMNAWAVE_HAPP_AUTO_TEMPLATE_UUID:-}" "${REMNAWAVE_HAPP_RU_TEMPLATE_UUID:-}")
printf 'null\n' > "$work_dir/happ-target.json"
if [[ -n "${happ_uuids[0]}${happ_uuids[1]}${happ_uuids[2]}" ]]; then
  happ_enabled=true
  [[ -n "$rendered_dir" ]] || { echo "Happ requires a validated bundle argument" >&2; exit 1; }
  for uuid in "${happ_uuids[@]}"; do
    jq -e --arg uuid "$uuid" '
      [(.response // .).templates[] | select(.uuid == $uuid and .templateType == "XRAY_JSON")]
      | length == 1
    ' <<< "$TEMPLATES_LIST" > /dev/null || { echo "Set all three distinct Happ XRAY_JSON UUIDs" >&2; exit 1; }
  done
  for file in default.json leastload.json russian-ip.json routing.deeplink; do
    awk -v name="happ/$file" '$2 == name { found++ } END { exit(found != 1) }' "$rendered_dir/SHA256SUMS" || {
      echo "Missing checksum coverage for happ/$file" >&2; exit 1;
    }
  done
  # Copy all sources before any writes; never modify the validated artifact.
  mkdir -p "$work_dir/happ"
  cp -- "$rendered_dir"/happ/*.json "$work_dir/happ/"
  happ_routing="$(tr -d '\n\r' < "$rendered_dir/happ/routing.deeplink")"
  [[ "$happ_routing" == happ://routing/onadd/* ]] || { echo "Invalid Happ routing link" >&2; exit 1; }
  jq -n --arg name "$(jq -r --arg uuid "${happ_uuids[0]}" '(.response // .).templates[] | select(.uuid == $uuid) | .name' <<< "$TEMPLATES_LIST")" \
    --arg routing "$happ_routing" '{name: $name, routing: $routing}' > "$work_dir/happ-target.json"
fi

# Compact templates may be empty on first sync. Resolve names/UUIDs before
# legacy discovery so the two Auto variants do not become ambiguous matches.
jq \
  --arg default_pin "${REMNAWAVE_V2RAYTUN_TEMPLATE_UUID:-}" \
  --arg auto_pin "${REMNAWAVE_V2RAYTUN_AUTO_TEMPLATE_UUID:-}" '
  (.response // .).templates as $templates
  | def resolve($name; $pin):
      [$templates[] | select(.templateType == "XRAY_JSON")
        | select(if $pin != "" then .uuid == $pin else .name == $name end)]
      | if length == 1 then .[0]
        else error("expected exactly one XRAY_JSON template for " + $name + "; found " + (length | tostring)
          + ". Available templates: " + ([$templates[] | "\(.name) [\(.templateType)] (\(.uuid))"] | join(", "))) end;
    if $default_pin != "" or $auto_pin != ""
      or any($templates[]; .name == "V2RayTun Compact" or .name == "V2RayTun Auto Compact") then
      {default: resolve("V2RayTun Compact"; $default_pin),
       auto: resolve("V2RayTun Auto Compact"; $auto_pin)}
      | if .default.uuid == .auto.uuid then error("compact template UUIDs must be different") else . end
    else null end
' <<< "$TEMPLATES_LIST" > "$work_dir/compact-targets.json"
compact_enabled="$(jq '. != null' "$work_dir/compact-targets.json")"

# Russian IP uses an explicit UUID and participates in the same transaction.
ru_uuid="${REMNAWAVE_RU_IP_TEMPLATE_UUID:-}"
ru_enabled=false
if [[ -n "$ru_uuid" ]]; then
  ru_enabled=true
  [[ "$ru_uuid" =~ ^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$ ]] || {
    echo "REMNAWAVE_RU_IP_TEMPLATE_UUID must be a UUID" >&2
    exit 1
  }
  jq -e --arg uuid "$ru_uuid" '
    [(.response // .).templates[] | select(.uuid == $uuid and .templateType == "XRAY_JSON")]
    | length == 1
  ' <<< "$TEMPLATES_LIST" > /dev/null || {
    echo "REMNAWAVE_RU_IP_TEMPLATE_UUID must identify one XRAY_JSON template" >&2
    exit 1
  }
  get_json "$TEMPLATES_URL/$ru_uuid" > "$work_dir/current-russian-ip.json"
  jq -e --arg uuid "$ru_uuid" '
    (.response // .)
    | .uuid == $uuid and .templateType == "XRAY_JSON" and (.templateJson | type == "object")
  ' "$work_dir/current-russian-ip.json" > /dev/null
  if [[ -n "$rendered_dir" ]]; then
    cp -- "$rendered_dir/russian-ip/RUSSIAN_IP.JSON" "$work_dir/russian-ip.json"
  else
    "$script_dir/render-xray-json.sh" "$repo_dir/XRAY_JSON/RUSSIAN_IP.JSON" "$work_dir/russian-ip.json"
  fi
  jq -e 'type == "object" and .remnawave.addVirtualHostAsOutbound == true' \
    "$work_dir/russian-ip.json" > /dev/null
  if jq -e '.. | strings | select(test("^(geosite|geoip):"))' "$work_dir/russian-ip.json" > /dev/null; then
    echo "Russian IP synchronization requires expanded geodata" >&2
    exit 1
  fi
fi

# The sing-box template is optional during rollout: only manage it when both
# the committed source and the panel template named Default Singbox exist.
singbox_source="$repo_dir/SINGBOX/DEFAULT.JSON"
printf 'null\n' > "$work_dir/singbox-template.json"
if [[ -f "$singbox_source" ]]; then
  jq -e 'type == "object" and (.outbounds | type == "array")' "$singbox_source" > /dev/null
  jq --arg pin "${REMNAWAVE_SINGBOX_TEMPLATE_UUID:-}" '
    (.response // .).templates as $templates
    | def resolve($name; $pin):
        [$templates[] | select(.templateType == "SINGBOX")
          | select(if $pin != "" then .uuid == $pin else .name == $name end)]
        | if length == 1 then .[0]
          else error("expected exactly one SINGBOX template for " + $name + "; found " + (length | tostring)
            + ". Available templates: " + ([$templates[] | "\(.name) [\(.templateType)] (\(.uuid))"] | join(", "))) end;
    if $pin != "" or any($templates[]; .name == "Default Singbox") then
      resolve("Default Singbox"; $pin)
    else null end
  ' <<< "$TEMPLATES_LIST" > "$work_dir/singbox-target.json"
  singbox_enabled="$(jq '. != null' "$work_dir/singbox-target.json")"
  if [[ "$singbox_enabled" == "true" ]]; then
    jq -n \
      --arg name "$(jq -r '.name' "$work_dir/singbox-target.json")" \
      --arg uuid "$(jq -r '.uuid' "$work_dir/singbox-target.json")" \
      '{name: $name, uuid: $uuid}' > "$work_dir/singbox-template.json"
  fi
else
  singbox_enabled=false
  if [[ -n "${REMNAWAVE_SINGBOX_TEMPLATE_UUID:-}" ]]; then
    echo "REMNAWAVE_SINGBOX_TEMPLATE_UUID is set but $singbox_source is missing" >&2
    exit 1
  fi
fi

TEMPLATE_UUID="$(
  jq -re --arg pinned "${REMNAWAVE_DEFAULT_TEMPLATE_UUID:-}" --arg ru "$ru_uuid" \
    --argjson happ "$(printf '%s\n' "${happ_uuids[@]}" | jq -R . | jq -s .)" \
    --slurpfile compact "$work_dir/compact-targets.json" '
    (.response // .).templates
    | if type != "array" then error("unexpected subscription templates response") else . end
    | [.[] | select(.templateType == "XRAY_JSON" and .uuid != $ru)
        | select(.uuid != $compact[0].default.uuid and .uuid != $compact[0].auto.uuid)
      | select(.uuid as $uuid | $happ | index($uuid) | not)] as $templates
    | [$templates[] | select(.name == "Default Xray JSON")] as $named
    | [$templates[] | select(.uuid == $pinned)] as $byUuid
    | if $pinned != "" then
        if ($byUuid | length) == 1 then $byUuid[0].uuid
        else error("REMNAWAVE_DEFAULT_TEMPLATE_UUID does not identify one XRAY_JSON template") end
      elif ($named | length) == 1 then $named[0].uuid
      elif ($named | length) == 0 and ($templates | length) == 1 then $templates[0].uuid
      else error("cannot uniquely identify default template; set REMNAWAVE_DEFAULT_TEMPLATE_UUID. XRAY_JSON templates: "
        + ([$templates[] | "\(.name) (\(.uuid))"] | join(", "))) end
  ' <<< "$TEMPLATES_LIST"
)"

if [[ "$TEMPLATE_UUID" == "${REMNAWAVE_LEASTLOAD_TEMPLATE_UUID:-}" ]]; then
  echo "Default and virtual template UUIDs must be different" >&2
  exit 1
fi

# List responses omit content. Inspect each JSON template to find the pool,
# rejecting absent/ambiguous matches before any PATCH. An optional UUID pins it.
jq -er --arg default "$TEMPLATE_UUID" --arg pinned "${REMNAWAVE_LEASTLOAD_TEMPLATE_UUID:-}" --arg ru "$ru_uuid" \
  --argjson happ "$(printf '%s\n' "${happ_uuids[@]}" | jq -R . | jq -s .)" \
    --slurpfile compact "$work_dir/compact-targets.json" '
  (.response // .).templates
  | [.[] | select(.templateType == "XRAY_JSON" and .uuid != $default and .uuid != $ru)
      | select(.uuid != $compact[0].default.uuid and .uuid != $compact[0].auto.uuid)
      | select(.uuid as $uuid | $happ | index($uuid) | not)
      | select($pinned == "" or .uuid == $pinned) | .uuid]
  | .[]
' <<< "$TEMPLATES_LIST" > "$work_dir/candidate-uuids.txt" || {
  echo "No virtual XRAY_JSON template found; check its assignment/optional UUID" >&2
  exit 1
}

pool_uuids=()
while IFS= read -r uuid; do
  get_json "$TEMPLATES_URL/$uuid" > "$work_dir/candidate.json"
  if jq -e --slurpfile pool "$settings_json" '
    (.response // .).templateJson as $template
    | ($pool[0].routing.balancers[0].tag) as $tag
    | [$pool[0].remnawave.injectHosts[].tagPrefix] as $prefixes
    | any($template.routing.balancers[]?; .tag == $tag)
      and ([$template.remnawave.injectHosts[]?.tagPrefix] == $prefixes)
  ' "$work_dir/candidate.json" > /dev/null; then
    pool_uuids+=("$uuid")
    cp -- "$work_dir/candidate.json" "$work_dir/current-pool.json"
  fi
done < "$work_dir/candidate-uuids.txt"
if (( ${#pool_uuids[@]} != 1 )); then
  echo "Expected exactly one virtual template matching the balancer and host prefixes; found ${#pool_uuids[@]}" >&2
  exit 1
fi

get_json "$TEMPLATES_URL/$TEMPLATE_UUID" > "$work_dir/current-default.json"
CURRENT_SETTINGS="$(get_json "$SETTINGS_URL")"

template_uuids=("$TEMPLATE_UUID" "${pool_uuids[0]}")
rendered_templates=("$work_dir/default.json" "$work_dir/leastload.json")
current_responses=("$work_dir/current-default.json" "$work_dir/current-pool.json")
printf 'null\n' > "$work_dir/v2raytun-rule.json"
if [[ "$compact_enabled" == "true" ]]; then
  compact_default_uuid="$(jq -r '.default.uuid' "$work_dir/compact-targets.json")"
  compact_auto_uuid="$(jq -r '.auto.uuid' "$work_dir/compact-targets.json")"
  compact_default_name="$(jq -r '.default.name' "$work_dir/compact-targets.json")"
  python3 "$script_dir/render-v2raytun.py" "$work_dir/v2raytun" \
    --template-name "$compact_default_name" --happ-routing "$HAPP_DEFAULT"
  cp -- "$work_dir/v2raytun/response-rule.json" "$work_dir/v2raytun-rule.json"
  get_json "$TEMPLATES_URL/$compact_default_uuid" > "$work_dir/current-compact-default.json"
  get_json "$TEMPLATES_URL/$compact_auto_uuid" > "$work_dir/current-compact-auto.json"
  template_uuids+=("$compact_default_uuid" "$compact_auto_uuid")
  rendered_templates+=("$work_dir/v2raytun/default.json" "$work_dir/v2raytun/leastload.json")
  current_responses+=("$work_dir/current-compact-default.json" "$work_dir/current-compact-auto.json")
fi
if [[ "$singbox_enabled" == "true" ]]; then
  singbox_uuid="$(jq -r '.uuid' "$work_dir/singbox-target.json")"
  get_json "$TEMPLATES_URL/$singbox_uuid" > "$work_dir/current-singbox.json"
  template_uuids+=("$singbox_uuid")
  rendered_templates+=("$singbox_source")
  current_responses+=("$work_dir/current-singbox.json")
fi
if [[ -n "$ru_uuid" ]]; then
  template_uuids+=("$ru_uuid")
  rendered_templates+=("$work_dir/russian-ip.json")
  current_responses+=("$work_dir/current-russian-ip.json")
fi
if [[ "$happ_enabled" == "true" ]]; then
  happ_files=(default.json leastload.json russian-ip.json)
  for i in "${!happ_uuids[@]}"; do
    # Client-specific headers can select the same policy templates. Register
    # shared DEFAULT/Auto once so writes and rollback remain one transaction.
    shared_source=""
    if [[ "$compact_enabled" == "true" ]]; then
      if (( i == 0 )) && [[ "${happ_uuids[$i]}" == "$compact_default_uuid" ]]; then
        shared_source="$work_dir/v2raytun/default.json"
      elif (( i == 1 )) && [[ "${happ_uuids[$i]}" == "$compact_auto_uuid" ]]; then
        shared_source="$work_dir/v2raytun/leastload.json"
      fi
    fi
    if [[ -n "$shared_source" ]]; then
      jq -en --slurpfile shared "$shared_source" --slurpfile happ "$work_dir/happ/${happ_files[$i]}" \
        '$shared[0] == $happ[0]' > /dev/null || {
        echo "Shared compact UUID has conflicting Happ/v2RayTun policies" >&2; exit 1;
      }
      continue
    fi
    get_json "$TEMPLATES_URL/${happ_uuids[$i]}" > "$work_dir/current-happ-$i.json"
    template_uuids+=("${happ_uuids[$i]}")
    rendered_templates+=("$work_dir/happ/${happ_files[$i]}")
    current_responses+=("$work_dir/current-happ-$i.json")
  done
fi
# Remnawave stores Mihomo YAML as base64, separately from JSON templates.
# "Default" is shared by several formats, so always scope discovery by type.
mihomo_uuid="$(jq -er --arg pin "${REMNAWAVE_MIHOMO_TEMPLATE_UUID:-}" '
  [(.response // .).templates[] | select(.templateType == "MIHOMO")
    | select(if $pin == "" then .name == "Default" else .uuid == $pin end)]
  | if length == 1 then .[0].uuid
    elif length == 0 and $pin == "" then ""
    else error("Expected one MIHOMO template for Default or the configured UUID") end
' <<< "$TEMPLATES_LIST")"
printf 'null\n' > "$work_dir/mihomo-rule.json"
if [[ -n "$mihomo_uuid" ]]; then
  mihomo_source="$repo_dir/MIHOMO/template_remnawave.yaml"
  if [[ -n "$rendered_dir" ]]; then
    awk '$2 == "mihomo/template_remnawave.yaml" { found++ } END { exit(found != 1) }' "$rendered_dir/SHA256SUMS" || {
      echo "Missing checksum coverage for Mihomo template" >&2; exit 1;
    }
    mihomo_source="$rendered_dir/mihomo/template_remnawave.yaml"
  fi
  [[ -s "$mihomo_source" ]] || { echo "Missing Mihomo template" >&2; exit 1; }
  get_json "$TEMPLATES_URL/$mihomo_uuid" > "$work_dir/current-mihomo.json"
  mihomo_name="$(jq -er --arg uuid "$mihomo_uuid" '
    (.response // .) | select(.uuid == $uuid and .templateType == "MIHOMO")
    | .name | select(type == "string" and length > 0)
  ' "$work_dir/current-mihomo.json")"
  jq -e --arg name "$mihomo_name" '
    [.rules[] | select(.name == "MIHOMO" and .responseType == "MIHOMO")]
    | if length == 1 then .[0] else error("Expected one local MIHOMO response rule") end
    | .responseModifications.subscriptionTemplate = $name
  ' "$repo_dir/response_rules.json" > "$work_dir/mihomo-rule.json"
  template_uuids+=("$mihomo_uuid")
  rendered_templates+=("$mihomo_source")
  current_responses+=("$work_dir/current-mihomo.json")
fi
if (( $(printf '%s\n' "${template_uuids[@]}" | sort -u | wc -l) != ${#template_uuids[@]} )); then
  echo "All managed template UUIDs must be different" >&2
  exit 1
fi

for i in "${!template_uuids[@]}"; do
  if [[ "${template_uuids[$i]}" == "$mihomo_uuid" ]]; then
    jq -cn --arg uuid "$mihomo_uuid" --rawfile yaml "${rendered_templates[$i]}" \
      '{uuid: $uuid, encodedTemplateYaml: ($yaml | @base64)}' > "$work_dir/patch-$i.json"
    jq -ce '(.response // .)
      | select(.encodedTemplateYaml | type == "string" and length > 0)
      | {uuid, encodedTemplateYaml}' "${current_responses[$i]}" > "$work_dir/rollback-$i.json"
    continue
  fi
  # Preserve existing listener ports in both Auto variants. Empty compact
  # templates inherit DEFAULT's ports on their first sync.
  if [[ "${template_uuids[$i]}" == "${pool_uuids[0]}" \
    || "${template_uuids[$i]}" == "${compact_auto_uuid:-}" \
    || "${template_uuids[$i]}" == "${happ_uuids[1]}" ]]; then
    jq -e --slurpfile current "${current_responses[$i]}" '
      (.inbounds // []) |= map(
        . as $inbound
        | [($current[0].response // $current[0]).templateJson.inbounds[]?
            | select(.tag == $inbound.tag and .protocol == $inbound.protocol)] as $matches
        | if ($matches | length) == 1 then .port = $matches[0].port
          elif ($matches | length) == 0 then .
          else error("ambiguous virtual-template inbound tags") end
      )
    ' "${rendered_templates[$i]}" > "$work_dir/ports-$i.json"
    mv -- "$work_dir/ports-$i.json" "${rendered_templates[$i]}"
  fi
  jq -ce '
    (.response // .).templateJson
    | if type == "object" then . else error("unexpected template content") end
  ' "${current_responses[$i]}" > "$work_dir/current-$i.json"
  jq -cn --arg uuid "${template_uuids[$i]}" --slurpfile tpl "${rendered_templates[$i]}" \
    '{uuid: $uuid, templateJson: $tpl[0]}' > "$work_dir/patch-$i.json"
  jq -cn --arg uuid "${template_uuids[$i]}" --slurpfile tpl "$work_dir/current-$i.json" \
    '{uuid: $uuid, templateJson: $tpl[0]}' > "$work_dir/rollback-$i.json"
done

# Sharing both policy targets also shares the compact Auto/RU Host audience.
# Neutral tags separate geodata representations, rather than client brands.
shared_compact=false
if [[ "$happ_enabled" == "true" && "$compact_enabled" == "true" \
  && "${happ_uuids[0]}" == "$compact_default_uuid" \
  && "${happ_uuids[1]}" == "$compact_auto_uuid" ]]; then
  shared_compact=true
fi

SETTINGS_PATCH_PAYLOAD="$(
  jq -ce \
    --arg happ "$HAPP_DEFAULT" \
    --arg incy "$INCY_DEFAULT" \
    --argjson shared_compact "$shared_compact" \
    --slurpfile v2raytun "$work_dir/v2raytun-rule.json" \
    --slurpfile mihomo "$work_dir/mihomo-rule.json" \
    --slurpfile singbox "$work_dir/singbox-template.json" \
    --slurpfile happ_target "$work_dir/happ-target.json" \
    '
      # Preserve the current panel audience. Only these two exact
      # user-agent combinations are supported for the general compact rule.
      def general_happ_rule:
        .enabled == true
        and all(.conditions[]; .headerName == "user-agent" and .operator == "CONTAINS"
          and .caseSensitive == false)
        and ((.conditions | map(.value | ascii_downcase) | sort) as $clients
          | (.operator == "AND" and $clients == ["happ"])
            or (.operator == "OR" and $clients == ["happ", "onexray"]));
      (.response // .) as $settings
      | ($settings.responseRules.rules // []) as $rules
      | ([$rules | to_entries[] | select(.value.name == "SINGBOX") | .key] | .[0]) as $singbox_index
      | ([$rules | to_entries[] | select(.value.name == "THRONE" or .value.name == "XRAY_JSON_CLIENTS") | .key] | .[0]) as $throne_index
      | ([$rules | to_entries[] | select((.value.conditions // null) == []) | .key] | .[0]) as $fallback_index
      | ([$rules | to_entries[] | select(.value.name == "MIHOMO") | .key]) as $mihomo_indices
      | ([$rules | to_entries[] | select(.value.name == "HAPP_PRIVATE_RUSSIAN_IP") | .key]) as $private
      | ([$rules | to_entries[] | select(.value.name == "HAPP") | .key]) as $happ_indices
      | (if ($private | length) == 0 then "HAPP" else "HAPP_PRIVATE_RUSSIAN_IP" end) as $happ_rule_name
      | if $happ_target[0] != null and ($private | length) > 0 and (
          ($private | length) != 1 or $private[0] >= ([$rules | to_entries[] | select(.value.name == "HAPP") | .key][0])
          or $rules[$private[0]].enabled != true or $rules[$private[0]].operator != "AND"
          or (any($rules[$private[0]].conditions[]?; .headerName == "x-remnawave-injected-short-uuid"
              and .operator == "EQUALS" and (.value | length) > 0 and .caseSensitive == true) | not)
          or (any($rules[$private[0]].conditions[]?; .headerName == "user-agent"
              and .operator == "CONTAINS" and (.value | ascii_downcase) == "happ" and .caseSensitive == false) | not)
        ) then error("Happ requires an enabled personal AND rule before HAPP with exact short UUID and Happ user-agent conditions")
        elif $happ_target[0] != null and ($private | length) == 0 and (
          ($happ_indices | length) != 1
          or ($rules[$happ_indices[0]] | general_happ_rule | not)
          or ($fallback_index != null and $happ_indices[0] > $fallback_index)
        ) then error("Expected one enabled HAPP rule before fallback for Happ alone or Happ OR OneXray")
        elif $settings.responseRules == null then
          error("responseRules is null in subscription settings; create Response Rules in the panel first")
        elif ([$rules[] | select(.name == "HAPP")] | length) != 1 then
          error("expected exactly one HAPP response rule; found rule names: " + ([$rules[].name] | join(", ") | if . == "" then "<none>" else . end))
        elif ([$rules[] | select(.name == "INCY")] | length) != 1 then
          error("expected exactly one INCY response rule; found rule names: " + ([$rules[].name] | join(", ") | if . == "" then "<none>" else . end))
        elif $v2raytun[0] != null and ([$rules[] | select(.name == "V2RAYTUN")] | length) != 1 then
          error("expected exactly one V2RAYTUN response rule before enabling compact templates")
        elif $mihomo[0] == null and ($mihomo_indices | length) > 0 then
          error("MIHOMO response rule exists without a matching template")
        elif $mihomo[0] != null and (($mihomo_indices | length) > 1 or $fallback_index == null
          or ($mihomo_indices | length) == 1 and ($mihomo_indices[0] >= $fallback_index
            or $rules[$mihomo_indices[0]].conditions != $mihomo[0].conditions
            or $rules[$mihomo_indices[0]].enabled != true)) then
          error("Expected one enabled MIHOMO rule with RabbitHole conditions before fallback")
        elif $singbox[0] == null and ([$rules[] | select(.name == "SINGBOX")] | length) > 0 then
          error("SINGBOX response rule exists but the Default Singbox template is missing")
        elif $singbox[0] != null and ([$rules[] | select(.name == "SINGBOX")] | length) != 1 then
          error("expected exactly one SINGBOX response rule before enabling the sing-box template")
        elif $singbox[0] != null and $throne_index != null and $singbox_index < $throne_index then
          error("SINGBOX response rule must be placed after THRONE")
        elif $singbox[0] != null and $singbox_index != null and $fallback_index != null
          and $singbox_index > $fallback_index then
          error("SINGBOX response rule must be placed before the fallback response rule")
        elif ([
          $rules[]
          | select(.name == "HAPP")
          | .responseModifications.headers[]?
          | select(((.key // "") | ascii_downcase) == "routing")
        ] | length) != 1 then
          error("expected exactly one routing header in HAPP response rule; found headers: " + ([$rules[] | select(.name == "HAPP") | .responseModifications.headers[]? | .key] | join(", ") | if . == "" then "<none>" else . end))
        elif ([
          $rules[]
          | select(.name == "INCY")
          | .responseModifications.headers[]?
          | select(((.key // "") | ascii_downcase) == "routing")
        ] | length) != 1 then
          error("expected exactly one routing header in INCY response rule; found headers: " + ([$rules[] | select(.name == "INCY") | .responseModifications.headers[]? | .key] | join(", ") | if . == "" then "<none>" else . end))
        else
          {
            uuid: $settings.uuid,
            customResponseHeaders: (
              $settings.customResponseHeaders
              | if . == null then null
                else with_entries(select((.key | ascii_downcase) != "routing"))
                end
            ),
            responseRules: (
              $settings.responseRules
              | if $mihomo[0] != null and ($mihomo_indices | length) == 0 then
                  .rules = (.rules[:$fallback_index] + [$mihomo[0]] + .rules[$fallback_index:])
                else . end
              | .rules |= map(
                  if .name == $happ_rule_name and $happ_target[0] != null then
                    .responseType = "XRAY_JSON"
                    | .responseModifications.subscriptionTemplate = $happ_target[0].name
                    | .responseModifications.ignoreHostXrayJsonTemplate = false
                    | .responseModifications.applyHeadersToEnd = true
                    | .responseModifications.headers = (
                        [.responseModifications.headers[]? | select((.key | ascii_downcase) != "routing")]
                        + [{key: "routing", value: $happ_target[0].routing}])
                    | .responseModifications.excludeHostsByTags = (
                        ((.responseModifications.excludeHostsByTags // []) + ["HAPP_EXCLUDE", "V2RAYTUN_ONLY", "RUSSIAN_IP"])
                        | map(select(. != "HAPP_ONLY")) | unique)
                  elif .name == "HAPP" then
                    .responseModifications.headers |= map(
                      if ((.key // "") | ascii_downcase) == "routing"
                      then .value = $happ
                      else .
                      end
                    )
                  elif .name == "INCY" then
                    .responseModifications.headers |= map(
                      if ((.key // "") | ascii_downcase) == "routing"
                      then .value = $incy
                      else .
                      end
                    )
                  elif .name == "V2RAYTUN" and $v2raytun[0] != null then
                    .responseType = "XRAY_JSON"
                    | .responseModifications.subscriptionTemplate = $v2raytun[0].responseModifications.subscriptionTemplate
                    | .responseModifications.ignoreHostXrayJsonTemplate = false
                    | .responseModifications.applyHeadersToEnd = true
                    | .responseModifications.headers = (
                        [ .responseModifications.headers[]?
                          | select(((.key // "") | ascii_downcase) as $key
                            | $key != "routing" and $key != "geoipurl" and $key != "geositeurl") ]
                        + [$v2raytun[0].responseModifications.headers[]
                            | select(.key == "routing" or .key == "geoipurl" or .key == "geositeurl")]
                      )
                  elif .name == "MIHOMO" and $mihomo[0] != null then
                    .responseType = "MIHOMO"
                    | .responseModifications.subscriptionTemplate = $mihomo[0].responseModifications.subscriptionTemplate
                    | .responseModifications.excludeHostsByTags = (
                        ((.responseModifications.excludeHostsByTags // [])
                          + $mihomo[0].responseModifications.excludeHostsByTags) | unique)
                  elif .name == "SINGBOX" and $singbox[0] != null then
                    .responseType = "SINGBOX"
                    | .responseModifications = (
                        (.responseModifications // {})
                        | .subscriptionTemplate = $singbox[0].name
                      )
                  else
                    .
                  end
                  | if $happ_target[0] != null and .name != $happ_rule_name
                      and .responseType != "BROWSER" then
                      .responseModifications.excludeHostsByTags = (
                        ((.responseModifications.excludeHostsByTags // []) + ["HAPP_ONLY"]) | unique)
                    else . end
                  | if $v2raytun[0] != null
                      and (.responseType == "XRAY_JSON" or .responseType == "XRAY_BASE64"
                        or .responseType == "MIHOMO" or .responseType == "CLASH"
                        or .responseType == "STASH" or .responseType == "SINGBOX") then
                      .responseModifications.excludeHostsByTags = (
                        ((.responseModifications.excludeHostsByTags // [])
                         + [if .name == "V2RAYTUN" then "V2RAYTUN_EXCLUDE" else "V2RAYTUN_ONLY" end]) | unique
                      )
                    else . end
                  | if $shared_compact and .responseType != "BROWSER" then
                      . as $rule
                      | .responseModifications.excludeHostsByTags = (
                          (.responseModifications.excludeHostsByTags // [])
                          | map(select(. != "HAPP_ONLY" and . != "V2RAYTUN_ONLY"))
                          | if $rule.name == "V2RAYTUN" or $rule.name == $happ_rule_name then
                              map(select(. != "HAPP_EXCLUDE" and . != "V2RAYTUN_EXCLUDE" and . != "RUSSIAN_IP" and . != "XRAY_COMPACT_ONLY"))
                              + ["XRAY_EXPANDED_ONLY"]
                            else . + ["XRAY_COMPACT_ONLY"] end
                          | unique)
                    else . end
                )
            )
          }
        end
    ' <<< "$CURRENT_SETTINGS"
)"

SETTINGS_ROLLBACK_PAYLOAD="$(
  jq -ce '
    (.response // .) as $settings
    | {
        uuid: $settings.uuid,
        customResponseHeaders: ($settings.customResponseHeaders // null),
        responseRules: $settings.responseRules
      }
  ' <<< "$CURRENT_SETTINGS"
)"

CURRENT_SETTINGS_STATE="$(
  jq -ce '
    (.response // .)
    | {
        customResponseHeaders: (.customResponseHeaders // null),
        responseRules: .responseRules
      }
  ' <<< "$CURRENT_SETTINGS"
)"

attempted_templates=0
settings_updated=false

patch_template() {
  curl -fsS -X PATCH -H "Accept: application/json" -H "Content-Type: application/json" \
    -H "$AUTH_HEADER" --data-binary "@$1" "$TEMPLATES_URL"
}

verify_template() {
  jq -e --slurpfile expected "$1" '
    (.response // .) as $actual
    | $expected[0] | to_entries | all(.[]; $actual[.key] == .value)
  ' > /dev/null
}

rollback() {
  local original_status=$?
  local rollback_failed=false
  local rollback_response
  local i
  trap - ERR
  set +e

  if [[ "$settings_updated" == "true" ]]; then
    if rollback_response="$(
      curl -fsS -X PATCH -H "Accept: application/json" -H "Content-Type: application/json" \
        -H "$AUTH_HEADER" --data "$SETTINGS_ROLLBACK_PAYLOAD" "$SETTINGS_URL"
    )" && jq -e --argjson expected "$CURRENT_SETTINGS_STATE" '
      ((.response // .) | {
        customResponseHeaders: (.customResponseHeaders // null), responseRules: .responseRules
      }) == $expected
    ' <<< "$rollback_response" > /dev/null; then
      if ! rollback_response="$(get_json "$SETTINGS_URL")" || ! jq -e --argjson expected "$CURRENT_SETTINGS_STATE" '
        ((.response // .) | {customResponseHeaders: (.customResponseHeaders // null), responseRules: .responseRules}) == $expected
      ' <<< "$rollback_response" > /dev/null; then
        echo "Failed to verify rolled back Remnawave client routing headers" >&2
        rollback_failed=true
      fi
      echo "Rolled back Remnawave client routing headers" >&2
    else
      echo "Failed to roll back Remnawave client routing headers" >&2
      rollback_failed=true
    fi
  fi

  # Mark attempts before PATCH: the server can apply a write then lose its
  # response. Roll back in reverse order, including an uncertain write.
  for (( i=attempted_templates-1; i>=0; i-- )); do
    if rollback_response="$(patch_template "$work_dir/rollback-$i.json")" \
      && verify_template "$work_dir/rollback-$i.json" <<< "$rollback_response" \
      && get_json "$TEMPLATES_URL/${template_uuids[$i]}" > "$work_dir/rollback-readback-$i.json" \
      && verify_template "$work_dir/rollback-$i.json" < "$work_dir/rollback-readback-$i.json"; then
      echo "Rolled back Remnawave template ${template_uuids[$i]}" >&2
    else
      echo "Failed to roll back Remnawave template ${template_uuids[$i]}" >&2
      rollback_failed=true
    fi
  done
  if [[ "$rollback_failed" == "true" ]]; then
    echo "Remnawave rollback incomplete; manual reconciliation required" >&2
  fi
  if (( original_status == 0 )); then original_status=1; fi
  exit "$original_status"
}

trap rollback ERR
for i in "${!template_uuids[@]}"; do
  attempted_templates=$((i+1))
  TEMPLATE_PATCH_RESPONSE="$(patch_template "$work_dir/patch-$i.json")"
  verify_template "$work_dir/patch-$i.json" <<< "$TEMPLATE_PATCH_RESPONSE" || rollback
  get_json "$TEMPLATES_URL/${template_uuids[$i]}" > "$work_dir/readback-$i.json" || rollback
  verify_template "$work_dir/patch-$i.json" < "$work_dir/readback-$i.json" || rollback
done

settings_updated=true
SETTINGS_PATCH_RESPONSE="$(
  curl -fsS -X PATCH -H "Accept: application/json" -H "Content-Type: application/json" \
    -H "$AUTH_HEADER" --data "$SETTINGS_PATCH_PAYLOAD" "$SETTINGS_URL"
)"
jq -e --argjson expected "$SETTINGS_PATCH_PAYLOAD" '
  ((.response // .) | {
    customResponseHeaders: (.customResponseHeaders // null), responseRules: .responseRules
  }) == ($expected | {customResponseHeaders: (.customResponseHeaders // null), responseRules: .responseRules})
' <<< "$SETTINGS_PATCH_RESPONSE" > /dev/null

get_json "$SETTINGS_URL" > "$work_dir/settings-readback.json" || rollback
jq -e --argjson expected "$SETTINGS_PATCH_PAYLOAD" '
  ((.response // .) | {customResponseHeaders: (.customResponseHeaders // null), responseRules: .responseRules})
    == ($expected | {customResponseHeaders: (.customResponseHeaders // null), responseRules: .responseRules})
' "$work_dir/settings-readback.json" > /dev/null

trap - ERR
echo "Remnawave ${#template_uuids[@]} templates and client routing headers updated (v2rayTun compact: $compact_enabled, sing-box: $singbox_enabled, Russian IP: $ru_enabled, Happ compact: $happ_enabled)"
