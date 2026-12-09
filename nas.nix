{ config, pkgs, filestash-nix, ... }:
let 
  addres = "marinabo.duckdns.org";
  port = 3438;
  in_port = 8334;
  dir = "/mnt/nas";
in
{
  users.groups.nas_users = {
    members = [ "nobody" ];
  };

  fileSystems."/mnt/nas/raid" = {
    device = "/dev/disk/by-uuid/0748066c-e8b7-4872-b145-56de027edfee";
    fsType = "btrfs";
    options = [ "defaults" "nofail" ]; # nofail — чтобы система загрузилась, если массив недоступен
  };

  fileSystems."/mnt/nas/1" = {
    device = "/dev/disk/by-uuid/99150e4a-1178-483d-bc5a-1cfa081f135b";
    fsType = "btrfs";
    options = [ "defaults" "nofail" ]; # nofail — чтобы система загрузилась, если массив недоступен
  };

  # Включаем сам сервер Samba
  services.samba = {
    enable = true;
    openFirewall = true; # Открываем нужные порты в фаерволе

    settings = {
      global = {
        "workgroup" = "WORKGROUP";
        "server string" = "nixos-share";
        "netbios name" = "nixos-share";
        "security" = "user";
        # Разрешаем подключения только из локальной сети (замените 192.168.0. на свою подсеть)
        "hosts allow" = "192.168.8. 127.0.0.1 localhost";
        "hosts deny" = "0.0.0.0/0";
        "guest account" = "nobody";
        "map to guest" = "bad user"; # Гости без пароля будут отображаться как "nobody"
      };

      # Определяем нашу общую папку "nas"
      "nas" = {
        "path" = "${dir}";
        "browseable" = "yes";
        "read only" = "no";
        "guest ok" = "yes";        # Разрешаем гостевой доступ (без пароля)
        #"create mask" = "0644";
        #"directory mask" = "0755";
        "force user" = "nobody";   # Все операции выполняются от имени nobody
        "force group" = "nas_users";  # Жёстко заставляем создавать файлы и папки с полными правами
        "force create mode" = "0664";
        "force directory mode" = "0775";
  
        # Убираем стандартные маски, чтобы они не конфликтовали
        "create mask" = "0664";
        "directory mask" = "0775";
      };
    };
  };

  # Служба, которая делает папку видимой в "Сетевом окружении" Windows
  services.samba-wsdd = {
    enable = true;
    openFirewall = true;
  };

  # Опционально: Avahi для обнаружения в Linux-сетях (mDNS)
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    publish = {
      enable = true;
      userServices = true;
    };
  };
   
  virtualisation.oci-containers = {
    backend = "docker";
    containers.filestash = {
      image = "machines/filestash:latest";
      autoStart = true;
      ports = [ "${toString in_port}:${toString in_port}" ];
      volumes = [
        "${dir}:/nas"
        "filestash_state:/app/data/state:rw"
      ];
      environment = {
        APPLICATION_URL = "${addres}";
        BUFFER_SIZE = "104857600";
        READ_TIMEOUT = "3600";
        WRITE_TIMEOUT = "3600";
        ZIP_TIMEOUT = "3600";
        COMPRESSION_ENABLED = "false";
        ADMIN_PASSWORD = "$2b$05$RKSD5kwy3CahnRd.QMvWYOmESlZ7w/PctZiXg20jmSHx3isLKVokG";
      };
    };
  };

  # 3. Открываем порт в фаерволе
  networking.firewall.allowedTCPPorts = [ 80 443 ];

  services.nginx = {
    enable = true;
    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;

    virtualHosts."${addres}" = {
      enableACME = true; # Автоматический SSL-сертификат
      forceSSL = true;   # Перенаправление с HTTP на HTTPS
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString in_port}"; # Ваш внутренний сервис
        proxyWebsockets = true; # Поддержка веб-сокетов
        extraConfig = ''
          client_max_body_size 10G;
  
          # Таймауты – даём бэкенду время на генерацию (для ZIP-архивов до 30 минут)
          proxy_read_timeout 1800s;
          proxy_connect_timeout 1800s;
          proxy_send_timeout 1800s;
  
          # Включаем буферизацию ответа от бэкенда
          proxy_buffering on;
          # Размер буфера для заголовков
          proxy_buffer_size 128k;
          # Количество и размер буферов для тела ответа
          proxy_buffers 8 256k;
          # Когда заполнены буферы, они отправляются клиенту
          proxy_busy_buffers_size 256k;
          # Максимальный размер временного файла (0 – только память, но для больших файлов нужен диск)
          #proxy_max_temp_file_size 10G;
  
          # Отключаем сжатие для проксированных больших файлов
          gzip off;
  
          # Поддержка keepalive
          #proxy_http_version 1.1;
          #proxy_set_header Connection "";
        '';
      };
    };
  };

  # Полностью убираем изоляцию сети у Nginx внутри NixOS
  systemd.services.nginx.serviceConfig = {
    PrivateNetwork = false;
    RestrictAddressFamilies = [ "AF_INET" "AF_INET6" "AF_UNIX" ];
  };

  # Обязательно для работы Let's Encrypt
  security.acme = {
    acceptTerms = true;
    defaults.email = "andrewkoro105@gmail.com";
  };
}
