{config, ...}: {
  imports = [
    ./copyparty.nix
  ];

  age.secrets = {
    oauth2ProxySecrets = {
      file = ../../secrets/oauth2-proxy.age;
      owner = "oauth2-proxy";
    };
    domain = {
      file = ../../secrets/beelink-private-domain.age;
      owner = "caddy";
    };
  };

  ### OVERRIDES ###
  nixpkgs.overlays = [];

  networking.firewall = {
    allowedTCPPorts = [
      80
      443
    ];
    allowedUDPPorts = [
      80
      443
      config.services.tailscale.port
    ];
    trustedInterfaces = ["tailscale0"];
  };

  customConfig = {
    ### CROWDSEC ###
    crowdsec.enable = true;
    crowdsec-sync-client = {
      enable = true;
      remoteHost = "arm-vps";
    };
  };

  services = {
    ### AUDIOBOOKSHELF ###
    audiobookshelf = {
      enable = true;
      host = "0.0.0.0";
    };

    ### JELLYFIN ###
    jellyfin.enable = true;
    seerr.enable = true;
    radarr.enable = true;
    sonarr.enable = true;
    prowlarr.enable = true;
  };

  users.groups."media".members = [
    "jonas"
    "sonarr"
    "radarr"
    "prowlarr"
    "jellyfin"
    "audiobookshelf"
  ];

  ### IMMICH ###
  system.activationScripts = {
    immich-create-media-dir = "mkdir -p ${config.services.immich.mediaLocation} && chown ${config.services.immich.user}:${config.services.immich.group} ${config.services.immich.mediaLocation}";
  };
  services = {
    immich = {
      enable = true;
      mediaLocation = "/mnt/big_hdd/photos";
      accelerationDevices = null;
      host = "0.0.0.0";
    };
  };

  ### REVERSE PROXY ###
  services.oauth2-proxy = {
    enable = true;
    provider = "oidc";
    reverseProxy = true;
    trustedProxyIP = ["127.0.0.1/32" "::1/128"];
    keyFile = config.age.secrets.oauth2ProxySecrets.path;
    httpAddress = "http://127.0.0.1:4180";
    setXauthrequest = true;
  };
  customConfig.caddy-oauth2 = {
    enable = true;
    realIpHeader = "{http.request.header.CF-Connecting-IP}";
  };

  services.caddy = {
    enable = true;
    virtualHosts = {
      "audio.{$DOMAIN}".extraConfig = "reverse_proxy http://127.0.0.1:${toString config.services.audiobookshelf.port}";
      "media.{$DOMAIN}".extraConfig = "reverse_proxy http://127.0.0.1:8096";
      "request.{$DOMAIN}".extraConfig = "reverse_proxy http://127.0.0.1:${toString config.services.seerr.port}";
      "photos.{$DOMAIN}".extraConfig = "reverse_proxy http://127.0.0.1:${toString config.services.immich.port}";
    };
    environmentFile = config.age.secrets.domain.path;
  };
}
