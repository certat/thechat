let
  lines = builtins.filter builtins.isString (builtins.split "\n" (builtins.readFile ./versions.env));
  pairs = builtins.filter (m: m != null) (map (builtins.match "([A-Z_]+)=(.*)") lines);
  v = builtins.listToAttrs (
    map (m: {
      name = builtins.elemAt m 0;
      value = builtins.elemAt m 1;
    }) pairs
  );
in
v
// {
  boardsPlugin =
    { fetchurl }:
    fetchurl {
      url = "https://github.com/mattermost/mattermost-plugin-boards/releases/download/v${v.BOARDS_VERSION}/mattermost-plugin-boards-v${v.BOARDS_VERSION}-linux-amd64.tar.gz";
      hash = v.BOARDS_HASH;
    };
}
