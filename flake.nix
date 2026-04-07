{
  description = "openwolf - Token-conscious AI brain for Claude Code projects";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        packages.default = pkgs.stdenv.mkDerivation (finalAttrs: {
          pname = "openwolf";
          version = "1.0.4";
          src = ./.;

          pnpmDeps = pkgs.fetchPnpmDeps {
            inherit (finalAttrs) pname version src;
            pnpm = pkgs.pnpm_10;
            fetcherVersion = 3;
            hash = "sha256-pQ783vGlFbXA8YkeRgGZZnOc30YDt7UQJzf4AFRbRl8=";
          };

          nativeBuildInputs = with pkgs; [
            nodejs
            pnpm_10
            pnpmConfigHook
            makeWrapper
          ];

          buildPhase = ''
            runHook preBuild
            export PATH="$PWD/node_modules/.bin:$PATH"
            tsc
            tsc -p tsconfig.hooks.json
            (cd src/dashboard/app && vite build --outDir ../../../dist/dashboard)
            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall
            mkdir -p $out/lib/openwolf
            cp -r dist $out/lib/openwolf/
            cp -r node_modules $out/lib/openwolf/
            cp -r src/templates $out/lib/openwolf/ 2>/dev/null || true
            cp package.json $out/lib/openwolf/

            mkdir -p $out/bin
            makeWrapper ${pkgs.nodejs}/bin/node $out/bin/openwolf \
              --add-flags "$out/lib/openwolf/dist/bin/openwolf.js" \
              --set NODE_PATH "$out/lib/openwolf/node_modules"
            runHook postInstall
          '';

          meta = with pkgs.lib; {
            description = "Token-conscious AI brain for Claude Code projects";
            license = licenses.agpl3Only;
            mainProgram = "openwolf";
          };
        });

        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            nodejs
            nodePackages.pnpm
          ];
        };
      }
    );
}
