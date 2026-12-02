# Private MQTT deployment (proposal, not deployed)

Use a dedicated maintained Mosquitto instance on an authorized cloud host, preferably reachable only via private VPN. Do not expose port 1883. Install the example configuration as the sole listener configuration after reviewing the host defaults. Keep real password files, ACL identities, host details and private keys outside Git, readable only by the service and authorized administrators. Provision distinct accounts using interactive mosquitto_passwd and substitute the example identities in the private ACL. Use valid server certificates matching the hostname. Revoke accounts and disconnect existing sessions (restart if necessary); password reload alone does not revoke active connections.

Gateway C requires VG_MQTT_HOST, VG_MQTT_USERNAME, VG_MQTT_PASSWORD and VG_MQTT_CA_FILE; inject from a protected service environment, not command history or committed scripts. Never disable hostname verification. Do not ship shared credentials in Flutter packages. Public demo must use synthetic data without operational command access.

Acceptance gates (pending): reject anonymous and wrong credentials, wrong CA and hostname; verify viewer cannot publish commands, operator cannot publish telemetry, gateway cannot publish commands, authorized telemetry and commands round-trip, invalid and retained replay commands rejected, reconnection and revocation verified. Test Flutter, Windows launcher, Proteus serial and audio before merging. Keep SimulIDE independent. Rotate operational credentials after testing. No cloud host or deployment is claimed by this template.

Reference: https://mosquitto.org/man/mosquitto-conf-5.html (configuration and ACL semantics). Project attribution and license remain unchanged.
