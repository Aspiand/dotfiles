{
  config,
  pkgs,
  pkgs-unstable,
  ...
}:

{
  services = {
    "9router" = {
      enable = true;
    };

    caddy.enable = true;

    couchdb = {
      enable = true;
      bindAddress = "127.0.0.1";
      extraConfigFiles = [ config.sops.secrets.couchdb.path ];
      extraConfig = {
        httpd = {
          WWW-Authenticate = ''Basic realm="couchdb"'';
          enable_cors = true;
        };
        chttpd = {
          require_valid_user = true;
          enable_cors = true;
          max_http_request_size = "4294967296";
        };
        chttpd_auth.require_valid_user = true;
        couchdb.max_document_size = "50000000";
        cors = {
          credentials = true;
          origins = "app://obsidian.md,capacitor://localhost,http://localhost";
        };
      };
    };

    logrotate = {
      enable = true;
      settings."${config.services.couchdb.logFile}" = {
        rotate = 4;
        size = "100M";
        compress = true;
        postrotate = "systemctl kill -s HUP couchdb.service";
      };
    };

    cloudflared = {
      enable = true;
      tunnels."50687d84-87ea-4d7c-a635-548cb7dec14c" = {
        credentialsFile = config.sops.secrets.cloudflared.path;
        ingress = {
          "gallery.aspian.my.id" = "http://127.0.0.1:2283";
          "couchdb.aspian.my.id" = "http://127.0.0.1:5984";
          "vault.aspian.my.id" = "http://127.0.0.1:8222";
          "n8n.aspian.my.id" = "http://127.0.0.1:5678";
          "minecraft.aspian.my.id" = "tcp://127.0.0.1:25565";
          "minecraft-be.aspian.my.id" = "udp://127.0.0.1:19132";
        };
        default = "http_status:404";
      };
    };

    tailscale = {
      enable = true;
      openFirewall = true;
      useRoutingFeatures = "server";
      extraUpFlags = [ "--advertise-exit-node" ];
    };

    pipewire = {
      enable = true;
      pulse.enable = true;
      wireplumber.enable = true;
    };

    copyparty = {
      enable = true;
      package = pkgs-unstable.copyparty;
      settings = {
        i = "0.0.0.0";
        p = 3923;
        usernames = true;
        e2dsa = true;
        e2ts = true;
        grid = true;
      };
      accounts.as.passwordFile = config.sops.secrets."copyparty/as".path;
      volumes = {
        "/corn" = {
          path = "/mnt/copyparty/pandora";
          access = {
            "rwmd." = "as";
          };
        };
        "/shared" = {
          path = "/mnt/adata_su650_500/data/shared";
          access = {
            "rwmd." = "as";
          };
        };
      };
    };

    # tailscale exit node: GRO forwarding offload avoids checksum bottleneck
    networkd-dispatcher = {
      enable = true;
      rules."50-tailscale-optimizations" = {
        onState = [ "routable" ];
        script = ''
          ${pkgs.ethtool}/bin/ethtool -K enp0s31f6 rx-udp-gro-forwarding on rx-gro-list off
        '';
      };
    };

    postgresql = {
      enable = true;
      package = pkgs.postgresql_17;
      initdbArgs = [ "--data-checksums" ];
      settings = {
        wal_level = "replica";
        wal_compression = "on";
      };
    };

    prometheus.exporters.postgres = {
      enable = true;
      runAsLocalSuperUser = true;
      openFirewall = false;
    };

    immich = {
      enable = true;
      package = pkgs-unstable.immich;
      host = "0.0.0.0";
      port = 2283;
      openFirewall = true;
      accelerationDevices = null; # all devices for HW transcoding
      redis.enable = true;
      database.enable = true;
      machine-learning.enable = true;
      mediaLocation = "/mnt/adata_su650_500/data/immich";
      environment = {
        IMMICH_LOG_LEVEL = "log";
        IMMICH_TELEMETRY_INCLUDE = "all";
      };
    };

    redis.servers.immich.logLevel = "warning";

    vaultwarden = {
      enable = false;
      dbBackend = "postgresql";
      configurePostgres = true;
      domain = "vault.aspian.my.id";
      config = {
        ROCKET_ADDRESS = "127.0.0.1";
        ROCKET_PORT = 8222;
        ENABLE_WEBSOCKET = true;
        # SIGNUPS_ALLOWED = true; # first registration = admin; disable after invite
        ROCKET_LOG = "critical";
      };
    };

    swapspace = {
      enable = true;
      settings = {
        min_swapsize = "100m";
        max_swapsize = "1g";
      };
    };

    rustic = {
      enable = true;
      prometheus = {
        enable = true;
        address = "http://127.0.0.1:9091";
      };
      settings = {
        backup."exclude-if-present" = [ ".nobackup" ];
        forget."keep-daily" = 14;
        forget."keep-weekly" = 8;
        forget."keep-monthly" = 24;
      };
      backups.services = {
        enable = true;
        timerConfig = {
          OnCalendar = "*:00:00";
          Persistent = true;
        };
        environmentFile = config.sops.secrets."rustic/services".path;
        settings = {
          init = {
            set-compression = 3;
            set-datapack-size = "32 MiB";
            set-treepack-size = "4 MiB";
          };
          global.check-index = true;
          backup.skip-if-unchanged = true;
          backup."exclude-if-present" = [ ".nobackup" ];
          backup.snapshots = [
            {
              label = "services";
              sources = [
                "/var/lib/9router"
                "/var/lib/hermes"
                "/var/lib/tsdproxy"
                "/var/lib/victoriametrics"
                "/var/lib/victorialogs"
                "/var/lib/minecraft"
              ];
            }
          ];
        };
      };
      backups.media = {
        enable = true;
        environmentFile = config.sops.secrets."rustic/media".path;
        timerConfig = {
          OnCalendar = "*:30:00";
          Persistent = true;
        };
        settings = {
          init = {
            set-compression = 0;
            set-datapack-size = "128 MiB";
            set-treepack-size = "4 MiB";
          };
          backup = {
            skip-if-unchanged = true;
            globs = [
              "!encoded-video"
              "!thumbs"
              # "!backups"
            ];
            snapshots = [
              {
                label = "media";
                sources = [ "/mnt/adata_su650_500/data/immich" ];
              }
            ];
          };
        };
      };

      backups.services-gdrive = {
        enable = true;
        timerConfig = {
          OnCalendar = "*:20:00";
          Persistent = true;
        };
        environmentFile = config.sops.secrets."rustic/services-gdrive".path;
        settings = config.services.rustic.backups.services.settings;
      };

      backups.media-gdrive = {
        enable = true;
        timerConfig = {
          OnCalendar = "*:50:30";
          Persistent = true;
        };
        environmentFile = config.sops.secrets."rustic/media-gdrive".path;
        settings = config.services.rustic.backups.media.settings;
      };
    };
  };
}
