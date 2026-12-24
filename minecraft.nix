{ 
  config, 
  lib, 
  pkgs, 
  home-manager, 
  nix-minecraft, 
  ... 
}: {
  imports = [ nix-minecraft.nixosModules.minecraft-servers ];
  nixpkgs.overlays = [ nix-minecraft.overlay ];
  
  # Minecraft server settings
  services.minecraft-servers = {
    enable = false;
    eula = true;
    openFirewall = true;
    servers.random-gay-orgy-2 = {
      enable = true;
      autoStart = true;

      package = pkgs.fabricServers.fabric-1_21_1.override {
        loaderVersion = "0.19.2";
      }; # Specific fabric loader version

      serverProperties = {
        motd = "Мой сервер на NixOS и Raspberry Pi!";
        online-mode = false;
        max-players = 10;
        view-distance = 5;
        simulation-distance = 5;
        difficulty = 3;                 # 1 - мирный, 2 - легкий, 3 - нормальный, 4 - сложный
        gamemode = 0;                   # 0 - выживание, 1 - творческий, 2 - приключение, 3 - наблюдение
      };
      jvmOpts = "-Xms1024M -Xmx4096M"; # Выделяем от 1 до 2 ГБ ОЗУ

      operators = {
        andrewkoro105 = {
          uuid = "61baa246-0400-3b9d-8dc5-6c32730b0dbb";
          level = 3;
          bypassesPlayerLimit = true;
        };
      };
      whitelist = {
        andrewkoro105 = "61baa246-0400-3b9d-8dc5-6c32730b0dbb";
	hedgeberrry = "2f517698-ad38-30c1-a0e2-6337933b25d0";
        kirillcrokodile = "d51a3e56-f8ea-3ef5-9bea-469cc7d1a515";
      };
      symlinks = {
        world = "/srv/worlds/world";
        mods = pkgs.linkFarmFromDrvs "mods" (
          builtins.attrValues {
            Fabric-API = pkgs.fetchurl {
              url = "https://cdn.modrinth.com/data/P7dR8mSH/versions/IpaMcBLh/fabric-api-0.116.11%2B1.21.1.jar";
              sha512 = "sha512-dWuMCG9MkR0BLy63DKeSrvBDlQOzG8UgJrgoMIcKlNRy3jDWGmoKmYjAK4Ri2cR6prqmzYTaHq8A7bdySbPEEw==";
            };
            Architectury-API = pkgs.fetchurl {
              url = "https://cdn.modrinth.com/data/lhGA9TYQ/versions/Wto0RchG/architectury-13.0.8-fabric.jar";
              sha512 = "sha512-eiSgSBcyxVBLBzR9ZKKEPBDCnnSAGK+OX1hE5eovRRdDOIYjECXYI/kOsLAnHR+phJwn57DIFHbHN1P3nxkwKg==";
            };
            Random-Crafts = pkgs.fetchurl {
              url = "https://cdn.modrinth.com/data/d4RW7cgE/versions/h4brEFij/random_crafts-1.2.0-fabric-1.21.1.jar";
              sha512 = "sha512-OlJ0HMzJ1IxtAMxF74l8sLl6z0L5mt2jjgLKRqaiFch6zYf+fFWBIaP9IqwRr84zPAjPjTEmKdZXhaevPqRYzg==";
            };
          }
        );
      };
    };
  };
}
