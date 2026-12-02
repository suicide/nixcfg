{...}: {
  internal.modules = {
    home.colima = {pkgs, ...}: {
      home.packages = with pkgs; [
        docker
        docker-compose
        kubectl
      ];

      services.colima = {
        enable = true;
        profiles.default = {
          isActive = true;
          isService = false;
          setDockerHost = true;
          mutableSettings = true;
          settings = {
            vmType = "vz";
            mountType = "virtiofs";
            rosetta = true;
          };
        };
      };
    };
  };
}
