{
  config,
  inputs,
  ...
}: {
  imports = [inputs.copyparty.nixosModules.default];

  services.copyparty = {
    enable = true;
    settings = {
      i = "127.0.0.1";
      p = 3923;
      no-reload = true;
      hist = "/var/cache/copyparty";
      # identity comes from oauth2-proxy via caddy forward_auth
      xff-src = "127.0.0.1/32,::1/128";
      rproxy = 1;
      idp-h-usr = "X-Auth-Request-Preferred-Username";
      # remember idp usernames across restarts so shares keep working
      idp-store = 2;
      # guest links (optionally writable) served at /share, bypassing oauth2-proxy
      shr = "/share";
    };
    volumes."/" = {
      path = "/var/lib/copyparty/data";
      # @acct = logged-in users only; anonymous requests (via /share) get nothing here
      access.rwmd = "@acct";
      flags = {
        e2d = true;
        scan = 600;
      };
    };
    # browse/download only; the copyparty user also lacks unix write permission there
    volumes."/hdd" = {
      path = "/mnt/big_hdd";
      access.r = "@acct";
    };
  };

  customConfig.caddy-oauth2 = {
    virtualHosts."copy.{$DOMAIN}" = config.services.copyparty.settings.p;
    # share pages plus the static assets they load
    publicPaths."copy.{$DOMAIN}" = ["/share/*" "/.cpr/*"];
  };
}
