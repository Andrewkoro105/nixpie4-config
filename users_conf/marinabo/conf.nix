{ config, lib, pkgs, home-manager, ... }:

{
  users.users.marinabo = {
    isNormalUser = true;
    hashedPasswordFile = "/etc/nixos/users_conf/marinabo/passhash";
    home = "/mnt/nas/"; # Укажите здесь ваш путь для SFTP
    #createHome = true; 
    group = "nas_users";
    extraGroups = [ "nixconfiers" ];
    homeMode = "777";

    openssh.authorizedKeys.keyFiles = [
      ./ssh_keys/pub/login/phon.pub
    ];

    packages = with pkgs; [
    ];
  };

  services.openssh = {
    #settings.Subsystem.sftp = null;
    extraConfig = ''
      # Стандартная SFTP подсистема для всех
      # Subsystem sftp internal-sftp

      # Для marinabo — с umask 002
      Match User marinabo
        ForceCommand internal-sftp -u 002
    ''; 
  };

environment.interactiveShellInit = ''
  if [ "$USER" = "marinabo" ]; then
    umask 002
  fi
'';
}
