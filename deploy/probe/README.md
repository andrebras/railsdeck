# External HTTPS monitoring

Run this stack on a separate host, ideally in a different failure domain from the systems it monitors. Its Alertmanager configuration should point at a receiver that works during an outage of the main RailsDeck deployment.

1. Edit `targets.yml`, remove the empty list, and add at least one HTTPS URL for every monitored service. Include RailsDeck's externally reachable `/up` endpoint.
2. Provide an Alertmanager configuration with a working email, webhook, or paging receiver, and give Compose its path.
3. Start the stack and inspect Prometheus on the host's loopback port 19090.

```sh
PROBE_ALERTMANAGER_CONFIG=/path/to/alertmanager.yml docker compose up -d
```

The example checks for a successful HTTPS response and certificate expiry. To verify notification delivery, add a dedicated test URL that fails. Confirm the failure reaches the configured destination and that it clears when the response becomes healthy. An instance of this stack can see failures of the main deployment. To detect loss of the external host itself, configure a heartbeat receiver in another failure domain.
