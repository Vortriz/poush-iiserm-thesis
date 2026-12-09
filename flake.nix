{
    description = "Flake for the IISERM Thesis Template";

    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs?ref=nixpkgs-unstable";
        pre-commit-hooks = {
            url = "github:cachix/git-hooks.nix";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-compat.follows = "";
            };
        };
    };

    outputs =
        {
            self,
            nixpkgs,
            pre-commit-hooks,
            ...
        }:
        let
            forAllSystems =
                function:
                nixpkgs.lib.genAttrs nixpkgs.lib.systems.flakeExposed (
                    system: function system nixpkgs.legacyPackages.${system}
                );
        in
        {
            formatter = forAllSystems (
                _system: pkgs:
                pkgs.treefmt.withConfig {
                    runtimeInputs = with pkgs; [
                        nixfmt
                        typstyle
                    ];
                    settings.formatter = {
                        nixfmt = {
                            command = "nixfmt";
                            includes = [ "*.nix" ];
                            options = [ "--indent=4" ];
                        };
                        typstyle = {
                            command = "typstyle";
                            includes = [ "*.typ" ];
                            options = [
                                "--inplace"
                                "--indent-width"
                                "4"
                            ];
                        };
                    };
                }
            );

            checks = forAllSystems (
                system: _pkgs: {
                    pre-commit-check = pre-commit-hooks.lib.${system}.run {
                        src = ./.;
                        hooks = {
                            flake-checker = {
                                enable = true;
                                after = [ "treefmt-nix" ];
                            };
                            treefmt = {
                                enable = true;
                                package = self.formatter.${system};
                            };
                        };
                    };
                }
            );

            devShells = forAllSystems (
                system: pkgs: {
                    default = pkgs.mkShell {
                        inherit (self.checks.${system}.pre-commit-check) shellHook;

                        buildInputs = self.checks.${system}.pre-commit-check.enabledPackages;

                        packages = with pkgs; [
                            typst
                            utpm
                            tytanic
                        ];

                        TYPST_IGNORE_SYSTEM_FONTS = "true";
                        # Also set "tinymist.systemFonts": false
                    };
                }
            );
        };
}
