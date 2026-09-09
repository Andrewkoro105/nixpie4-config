{ config, pkgs, filestash-nix, ... }:
let 
  addres = "marinabo-nas.duckdns.org";
  port = 3438;
  in_port = 8334;
  dir = "/mnt/test_nas";
in
{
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
