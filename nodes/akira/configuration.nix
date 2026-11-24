{ config, lib, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [
      80    # HTTP (Homepage Dashboard via Nginx)
      445   # Samba
      139   # Samba NetBIOS
      8081  # qBittorrent WebUI
      8082  # Homepage Dashboard (direct)
      8083  # WebDAV
      8096  # Jellyfin
      7878  # Radarr
      8989  # Sonarr
      9696  # Prowlarr
    ];
    allowedUDPPorts = [
      137   # Samba NetBIOS
      138   # Samba NetBIOS
      5353  # mDNS (Avahi)
    ];
  };

  time.timeZone = "Asia/Yerevan";
  i18n.defaultLocale = "en_US.UTF-8";

  # Hardware acceleration (GPU passthrough for Jellyfin)
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
    ];
  };

  users.groups.media = {};

  users.users.gmglbn_0 = {
    extraGroups = [ "media" "video" "render" ];
  };

  security.sudo.wheelNeedsPassword = false;
  nix.settings.trusted-users = [ "root" "gmglbn_0" ];

  services.tailscale.enable = true;

  # Samba
  services.samba = {
    enable = true;
    openFirewall = true;
    settings = {
      global = {
        "workgroup" = "WORKGROUP";
        "server string" = "akira";
        "security" = "user";
        "map to guest" = "bad user";
        "hosts allow" = "192.168. 10. 127.0.0.1 100. fe80::/10 fc00::/7 ::1 fddb:baba:dada::/48";
        "server min protocol" = "SMB3_00";
        "client min protocol" = "SMB3_00";
        "log file" = "/var/log/samba/%m.log";
        "max log size" = "50";

        "socket options" = "TCP_NODELAY IPTOS_LOWDELAY SO_RCVBUF=131072 SO_SNDBUF=131072";
        "read raw" = "yes";
        "write raw" = "yes";
        "oplocks" = "yes";
        "max xmit" = "65535";
        "deadtime" = "15";
        "getwd cache" = "yes";
        "lpq cache time" = "30";
        "use sendfile" = "yes";
        "aio read size" = "16384";
        "aio write size" = "16384";
        "server signing" = "no";
        "strict locking" = "no";
        "strict sync" = "no";

        # Apple extensions for macOS Finder performance
        "vfs objects" = "catia fruit streams_xattr";
        "fruit:aapl" = "yes";
        "fruit:nfs_aces" = "no";
        "fruit:model" = "Macmini";
      };
      "media" = {
        "path" = "/media";
        "browseable" = "yes";
        "read only" = "no";
        "guest ok" = "no";
        "valid users" = "gmglbn_0";
        "force user" = "gmglbn_0";
        "force group" = "media";
        "create mask" = "0664";
        "directory mask" = "0775";
      };
    };
  };

  # Avahi mDNS
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    settings.publish = {
      disable-publishing = false;
      disable-user-service-publishing = false;
      publish-addresses = true;
    };
    extraServiceFiles = {
      smb = ''
        <?xml version="1.0" standalone='no'?>
        <!DOCTYPE service-group SYSTEM "avahi-service.dtd">
        <service-group>
          <name replace-wildcards="yes">%h</name>
          <service>
            <type>_smb._tcp</type>
            <port>445</port>
          </service>
          <service>
            <type>_device-info._tcp</type>
            <port>0</port>
            <txt-record>model=Macmini</txt-record>
          </service>
        </service-group>
      '';
    };
  };

  # WebDAV
  services.webdav = {
    enable = true;
    user = "gmglbn_0";
    group = "media";
    environmentFile = "/etc/nixos/secrets/webdav.env";
    settings = {
      address = "0.0.0.0";
      port = 8083;
      auth = true;
      tls = false;
      prefix = "/";
      directory = "/media";
      permissions = "CRUD";
      users = [
        {
          username = "gmglbn_0";
          password = "{env}WEBDAV_PASS_GMGLBN_0";
          permissions = "CRUD";
        }
      ];
    };
  };

  # qBittorrent
  systemd.services.qbittorrent-nox = {
    description = "qBittorrent CLI";
    documentation = [ "man:qbittorrent-nox(1)" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      User = "gmglbn_0";
      Group = "media";
      UMask = "0002";
      ExecStart = "${pkgs.qbittorrent-nox}/bin/qbittorrent-nox --webui-port=8081";
      Restart = "on-failure";
    };
  };

  # Jellyfin
  services.jellyfin = {
    enable = true;
    openFirewall = true;
    user = "jellyfin";
    group = "media";
  };
  users.users.jellyfin.extraGroups = [ "render" "video" ];

  # *arr stack
  services.radarr = {
    enable = true;
    openFirewall = true;
    user = "radarr";
    group = "media";
  };

  services.sonarr = {
    enable = true;
    openFirewall = true;
    user = "sonarr";
    group = "media";
  };

  services.prowlarr = {
    enable = true;
    openFirewall = true;
  };

  # Storage layout
  systemd.tmpfiles.rules = [
    "d /media           0775 gmglbn_0 media -"
    "d /media/downloads 0775 gmglbn_0 media -"
    "d /media/movies    0775 gmglbn_0 media -"
    "d /media/shows     0775 gmglbn_0 media -"
    "d /media/shared    0775 gmglbn_0 media -"
  ];

  # Reverse proxy
  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    recommendedGzipSettings = true;
    virtualHosts."default" = {
      default = true;
      locations."/" = {
        proxyPass = "http://127.0.0.1:8082";
        proxyWebsockets = true;
      };
    };
  };

  # Homepage dashboard
  services.homepage-dashboard = {
    enable = true;
    listenPort = 8082;
    allowedHosts = "*";
    customJS = ''
      // Dynamically adapt links to the host currently used to access the dashboard
      const updateLinks = () => {
        const host = window.location.hostname;
        if (!host) return;
        document.querySelectorAll('a[href]').forEach(a => {
          if (a.href.includes('akira.dvk')) {
            a.href = a.href.replace('akira.dvk', host);
          }
        });
      };
      document.addEventListener('DOMContentLoaded', updateLinks);
      const observer = new MutationObserver(updateLinks);
      observer.observe(document.documentElement, { childList: true, subtree: true });
    '';
    settings = {
      title = "Akira";
      theme = "dark";
      color = "slate";
      headerStyle = "clean";
      useEqualHeights = true;
    };
    widgets = [
      {
        resources = {
          cpu = true;
          memory = true;
          disk = "/media";
        };
      }
    ];
    services = [
      {
        "Media & Streaming" = [
          {
            "Jellyfin" = {
              icon = "jellyfin.png";
              href = "http://akira.dvk:8096";
              description = "Media streaming server";
            };
          }
          {
            "Immich" = {
              icon = "immich.png";
              href = "http://immich.dvk:2283";
              description = "Self-hosted photo and video backup";
            };
          }
        ];
      }
      {
        "Downloads & Automation" = [
          {
            "qBittorrent" = {
              icon = "qbittorrent.png";
              href = "http://akira.dvk:8081";
              description = "Torrent download client";
            };
          }
          {
            "Radarr" = {
              icon = "radarr.png";
              href = "http://akira.dvk:7878";
              description = "Movie collection manager";
            };
          }
          {
            "Sonarr" = {
              icon = "sonarr.png";
              href = "http://akira.dvk:8989";
              description = "TV series collection manager";
            };
          }
          {
            "Prowlarr" = {
              icon = "prowlarr.png";
              href = "http://akira.dvk:9696";
              description = "Torrent indexer & proxy manager";
            };
          }
        ];
      }
      {
        "Storage & Sharing" = [
          {
            "Samba (SMB)" = {
              icon = "samba.png";
              href = "smb://akira.dvk/media";
              description = "Network file share (/media)";
            };
          }
          {
            "WebDAV" = {
              icon = "webdav.png";
              href = "http://akira.dvk:8083";
              description = "Remote WebDAV file access";
            };
          }
        ];
      }
    ];
  };

  # QEMU Guest Agent (in case Proxmox uses agent)
  services.qemuGuest.enable = true;

  system.stateVersion = "25.11";
}
