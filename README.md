This setup discovers active Plesk domains and monitors them in Zabbix using HTTP agent checks. Only active domains are returned by the discovery script, so suspended or disabled sites are excluded from monitoring.

The template creates:

HTTPS response code items,

HTTP response code items for visibility,

an HTTPS status trigger,

an HTTPS no-data/timeout trigger.

Files
Create these files on the Plesk server:

/etc/sudoers.d/zabbix_plesk_allow_db_command with content:
zabbix ALL=(root) NOPASSWD: /usr/sbin/plesk db *

/etc/zabbix/scripts/plesk_domains_discovery.sh

Also import the Zabbix template 'plesk_websitest_status_template.yaml' YAML into the Zabbix frontend.

Edit zabbix_agent conf and add/uncomment:
UserParameter=plesk.domains.discovery,/etc/zabbix/scripts/plesk_domains_discovery.sh

restart zabbix agent

Test as the zabbix user:
sudo -u zabbix /etc/zabbix/scripts/plesk_domains_discovery.sh

zabbix_agentd -t plesk.domains.discovery
You should get JSON output containing objects with:

{#HOSTNAME}

{#URLHTTPS}

{#URLHTTP}

NOTE
The script returns only active domains because it filters on Plesk status 0, which Plesk documents as active.

The template monitors:

HTTPS code for DOMAIN as the main availability signal

HTTP code for DOMAIN as informational only

HTTPS no data / timeout for DOMAIN as a connectivity/timeout signal

A 301 on plain HTTP is normal for sites that redirect to HTTPS, so the HTTP item is intentionally non-alerting. HTTP 301 means a permanent redirect to another URL.

Timeouts:
{$PLESK.DOMAINS.TIMEOUT} controls how long Zabbix waits for each HTTP request. If the site does not respond before the timeout, the raw HTTP agent item fails and the HTTPS no-data/timeout trigger can fire. Zabbix HTTP agent checks support a configurable timeout value.

Recommended starting values:

discovery interval: 1h

check interval: 5m

timeout: 10s

lost-resource lifetime: 7d

These values are a reasonable balance between noise and responsiveness for typical hosted websites.

Deleted, disabled, or suspended domains:
The script returns only active domains. Suspended or disabled domains are excluded because the SQL filters on active Plesk status values only. Plesk documents active as status 0.

If a domain is later removed from Plesk or no longer returned by the script, Zabbix treats it as a lost discovered resource. Removal timing depends on the LLD lifetime setting, which in this template is 7d.