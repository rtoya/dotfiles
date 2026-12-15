{ config, pkgs, lib, ... }:

let
  cfg = config.programs.krew;
in
{
  options.programs.krew = {
    enable = lib.mkEnableOption "krew kubectl plugin manager";

    plugins = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "flame" "neat" "tree" ];
      description = "List of krew plugins to install";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.krew ];

    # kubectl-krew symlink for kubectl plugin discovery
    home.file.".local/bin/kubectl-krew".source = "${pkgs.krew}/bin/krew";

    home.activation.installKrewPlugins = lib.mkIf (cfg.plugins != [ ]) (
      lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        # activation の PATH には kubectl / git が無いため、krew を直接呼び git を補う
        export PATH="${pkgs.krew}/bin:${pkgs.git}/bin:''${KREW_ROOT:-$HOME/.krew}/bin:$PATH"
        installed="$(krew list 2>/dev/null || true)"
        for plugin in ${lib.concatStringsSep " " cfg.plugins}; do
          if ! printf '%s\n' "$installed" | grep -qx "$plugin"; then
            $DRY_RUN_CMD krew install "$plugin" || echo "krew: failed to install $plugin" >&2
          fi
        done
      ''
    );
  };
}
