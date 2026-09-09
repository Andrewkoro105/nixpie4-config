{ config, lib, pkgs, home-manager, ... }:

{

  imports = [
    home-manager.nixosModules.home-manager
  ];

  nixpkgs.config.allowUnfree = true;

  users.mutableUsers = false;

  boot.loader.grub.enable = false;
  boot.loader.generic-extlinux-compatible.enable = true;

  networking.hostName = "nixpie4";

  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Moscow";

  users.groups.nixconfiers = {};

  services.openssh = {
    enable = true;
    ports = [ 22 ];
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 22 53 ];
    allowedUDPPorts = [ 53 ];
  };
  networking.nftables.enable = true;
  virtualisation.docker.enable = true;
  virtualisation.docker.autoPrune.enable = true;  

  programs.zsh = {
    enable = true;
    shellInit = ''
      TERM=xterm
    '';
  };

  programs.git = {
    enable = true;
    config = {
      safe.directory = [
        "/etc/nixos"
      ];
    };
  };
 
  home-manager = {
    useUserPackages = true;
    useGlobalPkgs = true;
  };

  environment.systemPackages = with pkgs; [
    vim
    tree
    wget
    btop
    bat
    hostapd
    dnsmasq
    iw
    lsof
    btrfs-progs
  ];
 
  system.stateVersion = "26.05";
}
