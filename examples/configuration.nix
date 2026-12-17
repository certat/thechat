{ config, pkgs, ... }:
{
  imports = [ ../nixos/module.nix ];

  services.mattermost = {
    enable = true;
    package = pkgs.thechat;

    siteUrl = "https://chat.example.com";
    siteName = "TheChat";

    # Declarative config; System Console edits to managed settings revert on deploy.
    mutableConfig = false;

    database.peerAuth = true;

    # Replaces any plugins installed from the Marketplace.
    plugins = [
      (pkgs.callPackage (import ../versions.nix).boardsPlugin { })
    ];

    settings = {
      # Separate from the patched seat cap; upstream default is 50.
      TeamSettings.MaxUsersPerTeam = 10000;

      ServiceSettings.EnableLocalMode = true;

      EmailSettings = {
        SendEmailNotifications = true;
        SMTPServer = "smtp.example.com";
        SMTPPort = "587";
        ConnectionSecurity = "STARTTLS";
        FeedbackName = "TheChat";
        FeedbackEmail = "chat@example.com";
        ReplyToAddress = "chat@example.com";
      };
    };
  };

  services.postgresql.enable = true;

  networking.firewall.allowedTCPPorts = [
    80
    443
  ];
}
