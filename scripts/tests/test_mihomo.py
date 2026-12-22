"""Verify the RabbitHole policy, template injection and subscription matching."""
import copy
import importlib.util
import ipaddress
import json
from pathlib import Path
import re
import unittest

import yaml


REPO = Path(__file__).resolve().parents[2]


def load_script(name):
    spec = importlib.util.spec_from_file_location(name, REPO / "scripts" / (name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


renderer = load_script("render-mihomo")
checker = load_script("check-mihomo")
PINS = {"geoip": "202612221001", "geosite": "a" * 40}


class MihomoTest(unittest.TestCase):
    def setUp(self):
        self.xray = json.loads((REPO / "XRAY_JSON/DEFAULT.JSON").read_text())
        self.panel = renderer.render(self.xray, PINS, manual=False)
        self.manual = renderer.render(self.xray, PINS, manual=True)

    def test_exact_rule_order_and_provider_namespaces(self):
        actions = {"block": "REJECT", "proxy": "PROXY", "direct": "DIRECT"}
        expected = []
        for rule in self.xray["routing"]["rules"][:-1]:
            for ref in rule.get("domain", rule.get("ip")):
                expected.append(f"RULE-SET,{ref.replace(':', '-')},{actions[rule['outboundTag']]}")
        for config in (self.panel, self.manual):
            self.assertEqual(config["rules"], expected + ["MATCH,PROXY"])
            providers = config["rule-providers"]
            self.assertEqual(set(providers), {rule.split(",")[1] for rule in expected})
            for name, provider in providers.items():
                kind, category = name.split("-", 1)
                behavior, fmt, ext = (("classical", "text", "list") if kind == "geosite"
                                      else ("ipcidr", "mrs", "mrs"))
                self.assertEqual((provider["behavior"], provider["format"]), (behavior, fmt))
                self.assertEqual(provider["url"], f"https://raw.githubusercontent.com/losogudok/"
                                 f"freemanvpn-{kind}/{PINS[kind]}/release/mihomo/{category}.{ext}")

    def test_independent_dns_policy_and_real_blizzard_addresses(self):
        domestic, remote = self.xray["dns"]["servers"]
        policy = {"rule-set:" + ref.replace(":", "-"): domestic["address"] for ref in domestic["domains"]}
        for config in (self.panel, self.manual):
            self.assertEqual(config["hosts"], self.xray["dns"]["hosts"])
            dns = config["dns"]
            self.assertEqual(dns["nameserver-policy"], policy)
            self.assertEqual(dns["nameserver"], [remote + "#PROXY"])
            self.assertNotIn("direct-nameserver", dns)
            self.assertIn("rule-set:geosite-blizzard", dns["fake-ip-filter"])
            self.assertNotIn("rule-set:geosite-spotify", policy)
            self.assertEqual(dns["fake-ip-filter"], [*config["hosts"], *policy])
            self.assertEqual(ipaddress.ip_network(dns["fake-ip-range"], strict=False),
                             ipaddress.ip_network(self.xray["fakeDns"]["ipPool"]))
            self.assertEqual(set(config["sniffer"]["sniff"]), {"HTTP", "TLS", "QUIC"})

    def test_subscription_injection_is_separate_from_manual_provider(self):
        self.assertNotIn("proxy-providers", self.panel)
        self.assertEqual(self.panel["proxies"], [])
        selector, auto = self.panel["proxy-groups"]
        self.assertEqual(selector["proxies"], [auto["name"]])
        self.assertTrue(auto["include-all"])
        self.assertFalse(auto["remnawave"]["include-proxies"])
        self.assertIn("subscription", self.manual["proxy-providers"])
        for group in self.manual["proxy-groups"]:
            self.assertEqual(group["use"], ["subscription"])
            self.assertNotIn("remnawave", group)
        for file in ("default.yaml", "template_remnawave.yaml"):
            config = yaml.safe_load((REPO / "MIHOMO" / file).read_text())
            self.assertEqual(config["mode"], "rule")

    def test_policy_changes_propagate_and_extra_constraints_are_rejected(self):
        rule = self.xray["routing"]["rules"][0]
        rule["domain"].append("geosite:future")
        self.xray["dns"]["hosts"]["example.test"] = "192.0.2.1"
        result = renderer.render(self.xray, PINS, manual=False)
        self.assertIn("RULE-SET,geosite-future,REJECT", result["rules"])
        self.assertIn("example.test", result["dns"]["fake-ip-filter"])
        rule["port"] = "443"
        with self.assertRaises(ValueError):
            renderer.render(self.xray, PINS, manual=False)

    def test_checker_detects_misrouted_or_stale_provider(self):
        # Give each provider one distinct entry to exercise the offline comparison.
        lists = {name: [name.replace("-", ":", 1)] for name in self.panel["rule-providers"]}
        checker.compare_rules(self.panel, lists, self.xray)
        wrong = copy.deepcopy(self.panel)
        wrong["rules"][0] = wrong["rules"][0].replace(",REJECT", ",DIRECT")
        with self.assertRaises(ValueError):
            checker.compare_rules(wrong, lists, self.xray)
        lists["geosite-blizzard"].append("domain:stale.invalid")
        with self.assertRaises(ValueError):
            checker.compare_rules(self.panel, lists, self.xray)

    def test_mihomo_user_agents_before_fallback(self):
        rules = json.loads((REPO / "response_rules.json").read_text())["rules"]
        rule, = [r for r in rules if r["name"] == "MIHOMO"]
        self.assertLess(rules.index(rule), next(i for i, r in enumerate(rules) if not r["conditions"]))
        self.assertTrue(rule["enabled"])
        self.assertEqual(rule["responseType"], "MIHOMO")
        condition, = rule["conditions"]
        self.assertEqual(condition["headerName"], "user-agent")
        self.assertEqual(condition["operator"], "REGEX")
        self.assertFalse(condition["caseSensitive"])
        pattern = re.compile(condition["value"], re.I)
        for ua in ("RabbitHole/1.5.0", "Rabbit Hole/2", "rabbit/1.0", "mihomo", "Mihomo/1.19"):
            self.assertRegex(ua, pattern)
        for ua in ("Mozilla/5.0", "Happ/1", "RabbitMQ", "sing-box", "clash"):
            self.assertNotRegex(ua, pattern)
