{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.customConfig.caddy-oauth2;

  identityHeaders = ["X-Auth-Request-User" "X-Auth-Request-Email" "X-Auth-Request-Preferred-Username"];

  mkPublicPaths = host: port: let
    paths = cfg.publicPaths.${host} or [];
  in
    optionalString (paths != []) ''
      @public path ${concatStringsSep " " paths}
      handle @public {
        reverse_proxy http://127.0.0.1:${toString port} {
          # no forward_auth here, so drop client-sent identity headers ourselves
          ${concatMapStringsSep "\n    " (h: "header_up -${h}") identityHeaders}
        }
      }

    '';

  mkOauth2Proxy = host: port: ''
    ${mkPublicPaths host port}
    handle /oauth2/* {
      reverse_proxy ${cfg.proxyAddress} {
        header_up X-Real-IP ${cfg.realIpHeader}
        header_up X-Forwarded-Uri {uri}
      }
    }

    handle {
      forward_auth ${cfg.proxyAddress} {
        uri /oauth2/auth

        header_up X-Real-IP ${cfg.realIpHeader}
        # identity for the upstream; caddy strips client-sent copies when absent from the auth response
        copy_headers ${concatStringsSep " " identityHeaders}

        @error status 401
        handle_response @error {
          redir * /oauth2/sign_in?rd={scheme}://{host}{uri}
        }
      }

      reverse_proxy http://127.0.0.1:${toString port}
    }
  '';
in {
  options.customConfig.caddy-oauth2 = {
    enable = mkEnableOption "caddy virtual hosts behind oauth2-proxy forward auth";
    virtualHosts = mkOption {
      type = types.attrsOf types.port;
      default = {};
      example = {"grafana.example.com" = 3000;};
      description = "Caddy virtual hosts to protect, mapped to the local port they proxy to.";
    };
    publicPaths = mkOption {
      type = types.attrsOf (types.listOf types.str);
      default = {};
      example = {"files.example.com" = ["/share/*"];};
      description = "Per virtual host, caddy path matchers served without authentication. The upstream must enforce its own access control.";
    };
    proxyAddress = mkOption {
      type = types.str;
      default = "127.0.0.1:4180";
      description = "Address caddy uses to reach oauth2-proxy.";
    };
    realIpHeader = mkOption {
      type = types.str;
      default = "{remote_host}";
      description = "Caddy placeholder forwarded as X-Real-IP, e.g. the CF-Connecting-IP header behind cloudflare.";
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = config.services.oauth2-proxy.enable;
        message = "customConfig.caddy-oauth2 requires services.oauth2-proxy.enable";
      }
    ];

    services.caddy = {
      enable = true;
      virtualHosts = mapAttrs (host: port: {extraConfig = mkOauth2Proxy host port;}) cfg.virtualHosts;
    };
  };
}
