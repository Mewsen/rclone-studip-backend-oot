{
  description = "rclone with a Stud.IP backend";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        default = rclone-studip;

        rclone-studip = pkgs.buildGoModule {
          pname = "rclone-studip";
          version = self.shortRev or self.dirtyShortRev or "dev";

          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./go.mod
              ./go.sum
              ./rclone.go
              ./backend
              ./fs
              ./fstest
            ];
          };

          vendorHash = "sha256-xzzNQQUYmwXjuA+ChccsVaq9O+EsiZXPQ/7BMYeG6d0=";

          subPackages = [ "." ];
          env.CGO_ENABLED = 0;
          ldflags = [
            "-s"
            "-w"
          ];
          tags = [ "noselfupdate" ];

          doCheck = false;

          nativeBuildInputs = [ pkgs.makeWrapper ];

          postInstall = ''
            mv $out/bin/rclone-studip-backend-oot $out/bin/rclone-studip
          ''
          + lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
            wrapProgram $out/bin/rclone-studip \
              --suffix PATH : ${lib.makeBinPath [ pkgs.fuse3 ]}
          '';

          doInstallCheck = true;
          installCheckPhase = ''
            runHook preInstallCheck
            HOME=$TMPDIR $out/bin/rclone-studip help backends | grep -i studip
            runHook postInstallCheck
          '';

          meta = {
            description = "rclone with a Stud.IP backend";
            homepage = "https://github.com/Mewsen/rclone-studip-backend-oot";
            license = lib.licenses.mit;
            mainProgram = "rclone-studip";
            platforms = systems;
          };
        };
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            go
            gopls
            mage
            docker-client
          ];
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
