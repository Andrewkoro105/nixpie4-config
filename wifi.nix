{ config, pkgs, lib, ... }:

{
  # 1. Включаем IP-форвардинг
  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;

  # 2. Статический IP для интерфейса точки доступа
  networking.interfaces."wlan0".ipv4.addresses = [
    { address = "192.168.12.1"; prefixLength = 24; }
  ];

  networking.dhcpcd.denyInterfaces = [ "wlan0" ];
  networking.networkmanager.unmanaged = [ "interface-name:wlan0" ];

  # 3. Настройка hostapd (новая форма)
  services.hostapd = {
    enable = true;
    radios = {
      # Имя интерфейса (wlan0)
      wlan0 = {
        # Диапазон: "2g" (2.4 ГГц) или "5g" (5 ГГц)
        band = "5g";
        # Канал (для 2.4 ГГц обычно 1, 6, 11)
        channel = 36;
        # Страна (для соблюдения регуляторных ограничений)
        countryCode = "RU"; # или ваша страна

        wifi4.capabilities = [
          # "HT40+"          # разрешить 40 МГц (опционально, если нужно)
          "SHORT-GI-20"   # короткий интервал для 20 МГц
          # "SHORT-GI-40" — удалён, так как не поддерживается драйвером
          # "DSSS_CCK-40"   # разрешить DSSS/CCK в 40 МГц
        ];
        networks = {
          # Произвольное имя сети (внутреннее)
           wlan0 = {
            ssid = "nixpie4";
            authentication = {
              #mode = "none";
              mode = "wpa2-sha1";
              wpaPassword = "3008642228";
            };

            #settings = {
            #  ht_capab = "[HT40-]";   # разрешаем 40 МГц без короткого защитного интервала
            #};

            settings = {
              # WPA2-PSK
              wpa = 2;
              #wpa_passphrase = "12345678";   # ваш пароль (8-63 символа)
              wpa_key_mgmt = "WPA-PSK";
              wpa_pairwise = "CCMP";
              rsn_pairwise = "CCMP";
              #auth_algs = 1;
              #ieee80211w = 0;
              # Отключаем проблемные HT-возможности
              #ht_capab = "[HT40-]";
            };
          };
        };
      };
    };
  };

  # 4. Настройка dnsmasq (новая форма)
  services.dnsmasq = {
    enable = true;
    # Отключаем разрешение локальных запросов (чтобы не перехватывать DNS входящие извне)
    resolveLocalQueries = false;
    settings = {
      # Слушаем только на wlan0
      interface = "wlan0";
      # Исключаем остальные интерфейсы
      except-interface = "end0";
      # DHCP диапазон
      dhcp-range = "192.168.12.100,192.168.12.200,12h";
      # Шлюз и DNS
      dhcp-option = [
        "option:router,192.168.12.1"
        "option:dns-server,8.8.8.8,1.1.1.1"
      ];
      # Фиксированные IP для устройств (по MAC)
      dhcp-host = [
        "36:e8:6d:cf:18:de,192.168.12.10"
        # добавьте сколько нужно
      ];
      # Не использовать системный файл /etc/resolv.conf
      no-resolv = true;
      # Принудительно слушать только на указанных интерфейсах
      bind-interfaces = true;
    };
  };

  # 5. Открываем порты DHCP и DNS в firewall
  networking.firewall.allowedUDPPorts = [ 53 67 ];

  # 6. Настройка NAT (без изменений)
  networking.nat = {
    enable = true;
    externalInterface = "end0";   # ваш интерфейс выхода в интернет
    internalInterfaces = [ "wlan0" ];
    # Проброс портов (пример – 8080 на внутренний 80)
    forwardPorts = [
      {
        proto = "tcp";
        sourcePort = 4747;
        destination = "192.168.12.10:4747";
      }

      {
        proto = "udp";
        sourcePort = 4747;
        destination = "192.168.12.10:4747";
      }
    ];
  };

  # Открываем пробрасываемый порт на самом Pi
  networking.firewall.allowedTCPPorts = [ 4747 ];

   systemd.services.hostapd = {
    preStart = ''
      ${pkgs.iproute2}/bin/ip addr add 192.168.12.1/24 dev wlan0 2>/dev/null || true
      ${pkgs.iproute2}/bin/ip link set wlan0 up
    '';
    # Убедимся, что hostapd запускается после того, как интерфейс поднят
    after = [ "network.target" "NetworkManager.service" ];
    wantedBy = [ "multi-user.target" ];
  };

  # 10. dnsmasq должен запускаться после hostapd (чтобы IP уже был)
  systemd.services.dnsmasq = {
    after = [ "hostapd.service" ];
    wants = [ "hostapd.service" ];
  }; 
}
