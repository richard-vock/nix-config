# ChatGPT-style chat front-end for the local Strata inference server.
#
# Strata's own web UI (http://127.0.0.1:8077) keeps its chats in the browser's
# IndexedDB, so they disappear when site data is cleared. Open WebUI keeps
# chats, search and accounts in a SQLite database under /var/lib/open-webui,
# which makes the history independent of the browser and easy to back up.
#
# Secrets (`OPENAI_API_KEYS`, `WEBUI_ADMIN_PASSWORD`) are read from
# /etc/open-webui/env by systemd as root, mode 0600, so they stay out of the
# Nix store:
#
#   OPENAI_API_KEYS=<api_key from ~/.local/state/strata/launch/ud-iq4_xs-256k.json>
#   WEBUI_ADMIN_PASSWORD=<initial admin password>
#
_:
let
  # This machine's Tailscale address. Binding to it rather than 0.0.0.0 means
  # the tailnet can connect while the LAN cannot, because nothing listens on
  # the LAN address and the kernel refuses those connections. If this address
  # ever changes, update it here and restart the unit.
  listenHost = "100.64.0.7";
  listenPort = 8078;
in
{
  services.open-webui = {
    enable = true;

    host = listenHost;
    port = listenPort;

    environmentFile = "/etc/open-webui/env";

    environment = {
      WEBUI_NAME = "Strata";

      # Use the address people actually reach this on for generated links
      # (opensearch.xml, notifications) instead of the module's localhost.
      WEBUI_URL = "http://${listenHost}:${toString listenPort}";

      # Strata serves an OpenAI-compatible API next to its own web UI.
      OPENAI_API_BASE_URLS = "http://127.0.0.1:8077/v1";
      ENABLE_OLLAMA_API = "False";

      # Single-user box: the initial admin below is the only account.
      ENABLE_SIGNUP = "False";
      WEBUI_ADMIN_EMAIL = "richard@localhost";

      # The pack's chat template leaves thinking on at xhigh unless a request
      # says otherwise, which is what turns answers into essays. Open WebUI
      # forwards this as the OpenAI `reasoning_effort` body parameter; it can
      # be overridden per model in Admin -> Models -> Advanced Parameters.
      DEFAULT_MODEL_PARAMS = builtins.toJSON {
        reasoning_effort = "medium";
      };

      # Replaces the module default, so keep telemetry disabled here.
      SCARF_NO_ANALYTICS = "True";
      DO_NOT_TRACK = "True";
      ANONYMIZED_TELEMETRY = "False";
    };

    # A no-op while networking.firewall is off. Should it be enabled later,
    # this keeps the tailnet reachable; the bind above still keeps the LAN out.
    openFirewall = true;
  };

  # The listen address only exists once tailscaled has configured tailscale0,
  # so order after it and retry should the bind lose that race.
  systemd.services.open-webui = {
    wants = [ "tailscaled.service" "network-online.target" ];
    after = [ "tailscaled.service" "network-online.target" ];
    serviceConfig.Restart = "on-failure";
    serviceConfig.RestartSec = "5s";
  };
}
