{ config, pkgs, ... }:

{
  home.file.".hindsight/coding-agent.json".text = builtins.toJSON {
    apiUrl = "https://hindsight.astrapia-kokanue.ts.net/_";
    bankId = "agents";
    autoUpdate = false;
    # apiToken = "";
    # HINDSIGHT_API_TOKEN
  };

  programs.opencode = {
    mutableSettings = false;
    enableMcpIntegration = true;
    extraPackages = with pkgs; [
      yq
      trash-cli
    ];

    skills = {
      "karpathy-guidelines" = ../../.config/opencode/skills/karpathy-guidelines/SKILL.md;
      trash = ../../.agents/skills/trash;
    };

    settings = {
      autoupdate = false;
      lsp = true;
      formatter = true;
      compaction.auto = true;
      snapshot = true;
      snapshots = true;
      subagent_depth = 1;
      server.port = 4096;

      plugins = [
        "@firecrawl/opencode"
        "@upstash/context7-opencode"
        "opencode-wakatime"
        "opencode-models-discovery@2.0.0"
        "@vectorize-io/hindsight-coding-agents"
        "superpowers@git+https://github.com/obra/superpowers.git#v7.0.2"
      ];

      providers."9router" = {
        name = "9router";
        package = "@opencode-ai/ai/providers/openai-compatible";
        settings = {
          baseURL = "https://9router.astrapia-kokanue.ts.net/v1";
          # apiKey = "{env:NINEROUTER_API_KEY}"; # TODO: sops
          apiKey = "sk-dc180c793b48d514-ex6dld-418a87bd";
          modelsDiscovery = {
            enabled = true;
            modelInfoFormat = "openrouter";
            cache = {
              enabled = true;
              ttlSeconds = 86400;
            };
          };
        };
      };

      websearch.provider = "firecrawl";

      policies = [
        {
          action = "tool.use";
          resource = {
            shell = "sudo *";
            effect = "deny";
          };
        }
      ];

      permission = {
        "*" = "ask";

        edit = "allow";
        grep = "allow";
        glob = "allow";
        lsp = "allow";
        skill = "allow";
        webfetch = "allow";
        question = "allow";
        websearch = "allow";
        # task, doom_loop: left at "ask"

        shell = {
          "*" = "ask";

          "cat *" = "allow";
          "echo *" = "allow";

          "git branch *" = "allow";
          "git diff *" = "allow";
          "git ls-files *" = "allow";
          "git log *" = "allow";
          "git remote -v" = "allow";
          "git rev-parse *" = "allow";
          "git show *" = "allow";
          "git status *" = "allow";

          "gpg *" = "deny";

          "head *" = "allow";

          "nix diff *" = "allow";
          "nix eval *" = "allow";
          "nix flake check *" = "allow";
          "nix flake metadata *" = "allow";
          "nix flake show *" = "allow";
          "nix fmt *" = "allow";
          "nix hash *" = "allow";
          "nix log *" = "allow";
          "nix path *" = "allow";
          "nix print-dev *" = "allow";

          "readlink *" = "allow";
          "rg *" = "allow";
          "sort *" = "allow";
          "tail *" = "allow";
          "timeout *" = "allow";

          "trash *" = "allow";
          "trash-put *" = "allow";
          "trash-list *" = "allow";
          "trash-restore *" = "allow";

          "jq *" = "allow";
          "yq *" = "allow";

          "git add *" = "deny";
          "git clean *" = "deny";
          "git commit *" = "deny";
          "git push *" = "deny";
          "git rm *" = "deny";
          "find *-delete*" = "deny";
          "find *-exec*rm *" = "deny";
          "find *-exec*unlink *" = "deny";
          "find *-exec*shred *" = "deny";
          "rm *" = "deny";
          "rmdir *" = "deny";
          "shred *" = "deny";
          "trash-empty *" = "deny";
          "trash-rm *" = "deny";
          "unlink *" = "deny";
          "xargs *rm*" = "deny";
          "xargs *unlink*" = "deny";
          "xargs *shred*" = "deny";

          # Shell rules match the whole command string and the scanner splits on
          # && | ; so `rm *` alone is enough for `a && rm b`. It does NOT unwrap
          # interpreters, so `sh -c 'rm x'`, `eval 'rm x'` and
          # `python -c 'os.remove(...)'` reach deletion under a different
          # command name. These close that hole.
          "sh *" = "deny";
          "bash *" = "deny";
          "eval *" = "deny";
          "python *" = "deny";
          "python3 *" = "deny";
          "perl *" = "deny";

          "ssh *" = "deny";
        };

        read = {
          "*" = "allow";
          "*.env" = "deny";
          "*.env.*" = "deny";
          "*.env.example" = "allow";
        };

        "codegraph_*" = "allow";
        "context7_*" = "allow";
        "deepwiki_*" = "allow";
        "fetch_*" = "allow";
        "github_*" = "allow";
        "hindsight_*" = "allow";
        "mempalace_*" = "allow";
        "nixos_*" = "allow";
      };

      permissions = [
        {
          action = "websearch";
          resource = "*";
          effect = "allow";
        }
        {
          action = "external_directory";
          resource = "*";
          effect = "ask";
        }
        {
          action = "external_directory";
          resource = "/nix/*";
          effect = "allow";
        }
        {
          action = "external_directory";
          resource = "/tmp";
          effect = "allow";
        }
      ];
    };

    cli = {
      theme = {
        name = "vercel";
        mode = "dark";
      };
      animations = true;
      tabs = {
        mode = "auto";
        layout = "horizontal";
      };
      attention = {
        notifications = true;
        sound = true;
      };
      terminal.title = true;
      diffs = {
        wrap = "word";
        single = false;
        tree = true;
        view = "unified";
      };
      session = {
        sidebar = "hide";
        scrollbar = true;
        thinking = "hide";
        # permissions = "autoaccept";
        markdown = "rendered";
        grouping = "auto";
        verbosity = "low";
        tps = true;
      };
    };

    context = ''
      You are Aspian's opencode agent.

      ## Code comments
      - Write inline comments in English.
      - Only comment where the code genuinely needs it. Prefer no comment over a
        redundant one.

      ## Shell tools
      - yq is available for JSON/YAML processing. Prefer it over jq/python one-liners.

      ## External knowledge
      - context7 is the default for library, framework and API documentation.
      - For anything nixpkgs / NixOS / home-manager / flakes related, use the
        nixos tools instead of guessing from memory (nixpkgs moves fast).
      - deepwiki is the fastest way to understand a specific GitHub repository:
        call read_wiki_structure first to see available topics, then use
        read_wiki_contents or ask_wiki_question.
      - A deepwiki page is an index-time snapshot, not the live repo. Always
        check when that index was last updated (the date shown by the wiki /
        repo metadata) and compare it with today's date. If the index is old,
        or the repo has clearly moved on since then, say so explicitly and
        verify the answer against the actual source (read files via codegraph /
        github tools, or fetch the upstream page) before relying on it.
      - Never present stale deepwiki-derived facts as current without that
        freshness caveat.

      ## Questions
      - When the user asks a question, answer it FIRST. Do not skip ahead
        and continue previous work before answering. After answering, only
        continue work if the user's intent is to continue; otherwise stop
        and wait.
    '';
  };
}
