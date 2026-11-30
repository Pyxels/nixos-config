{
  config,
  lib,
  pkgs,
  ...
}: let
  domain = "pyxels.me";
  bitwardenDomain = "bitwarden.${domain}";
in {
  age.secrets = {
    pocket-id_secrets.file = ../../secrets/pocket-id.age;
    # client id/secret of the "up" pocket-id OIDC client + cookie secret
    oauth2-proxy = {
      file = ../../secrets/arm-vps-oauth2-proxy.age;
      owner = "oauth2-proxy";
    };
  };

  services = {
    syncthing.enable = true;
  };

  ### Vaultwarden ###
  services.vaultwarden = {
    enable = true;
    config = {
      DOMAIN = "https://${bitwardenDomain}";
      SIGNUPS_ALLOWED = false;
      ROCKET_PORT = 8000;
    };
    environmentFile = "/root/vaultwarden.env";
  };
  systemd = {
    timers."vaultwarden_backup" = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "03:00";
        Persistent = true;
        Unit = "vaultwarden_backup.service";
      };
    };
    services."vaultwarden_backup" = {
      script = ''
        ${lib.getExe pkgs.sqlite} /var/lib/bitwarden_rs/db.sqlite3 \
          ".backup '/var/lib/syncthing/vaultwarden_backups/db-$(date '+%Y-%m-%d').sqlite3'"
      '';
      serviceConfig = {
        Type = "oneshot";
        User = "root";
      };
    };
  };

  services.uptime-kuma = {
    enable = true;
    settings = {
      UPTIME_KUMA_HOST = "127.0.0.1";
      UPTIME_KUMA_PORT = "3001";
    };
  };

  ### OAUTH2-PROXY ###
  services.oauth2-proxy = {
    enable = true;
    provider = "oidc";
    oidcIssuerUrl = "https://id.${domain}";
    keyFile = config.age.secrets.oauth2-proxy.path;
    httpAddress = "http://127.0.0.1:4180";
    reverseProxy = true;
    trustedProxyIP = ["127.0.0.1/32" "::1/128"];
    # caddy forward_auth only asks for a decision, never proxies through
    upstream = ["static://202"];
    email.domains = ["*"];
    extraConfig = {
      code-challenge-method = "S256";
      skip-provider-button = true;
      whitelist-domain = ".${domain}";
    };
  };

  ### POCKET-ID ###
  services.pocket-id = {
    enable = true;
    settings = {
      APP_URL = "https://id.${domain}";
      TRUST_PROXY = true;
      PORT = 15649;
      UI_CONFIG_DISABLED = true;
      EMAILS_VERIFIED = true;
    };
    environmentFile = config.age.secrets.pocket-id_secrets.path;
  };

  ### REVERSE PROXY ###
  networking.firewall.allowedTCPPorts = [
    80
    443
  ];
  networking.firewall.allowedUDPPorts = [
    80
    443
  ];

  customConfig = {
    ### UPTIME KUMA ###
    caddy-oauth2 = {
      enable = true;
      virtualHosts."up.${domain}" = lib.toInt config.services.uptime-kuma.settings.UPTIME_KUMA_PORT;
    };

    ### CROWDSEC ###
    crowdsec.enable = true;
    crowdsec-sync-server = {
      enable = true;
      allowlist = "private";
      # public key of the matching private key stored in
      # secrets/crowdsec-sync-ssh-key.age on beelink
      clientPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIJN72p1oGDdCzFRS5tctv30or9rYpwqKihNqS9theTK crowdsec-sync@beelink";
    };
  };

  services.caddy = {
    enable = true;
    virtualHosts = {
      ${bitwardenDomain}.extraConfig = ''
        handle /admin* {
          redir https://${bitwardenDomain}/ 301
        }
        reverse_proxy 127.0.0.1:${toString config.services.vaultwarden.config.ROCKET_PORT}
      '';
      "id.${domain}".extraConfig = "reverse_proxy 127.0.0.1:${toString config.services.pocket-id.settings.PORT}";
    };
  };
}
