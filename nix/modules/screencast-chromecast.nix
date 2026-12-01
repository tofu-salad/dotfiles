{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.screenCastChromecast;

  hlsServer = pkgs.writeText "hls-server.py" ''
    import functools
    import sys
    from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

    root, port = sys.argv[1], int(sys.argv[2])

    class Handler(SimpleHTTPRequestHandler):
        extensions_map = {
            **SimpleHTTPRequestHandler.extensions_map,
            ".m3u8": "application/vnd.apple.mpegurl",
            ".ts": "video/mp2t",
        }

        def log_message(self, *args):
            pass

    handler = functools.partial(Handler, directory=root)
    with ThreadingHTTPServer(("0.0.0.0", port), handler) as httpd:
        httpd.serve_forever()
  '';

  screencast = pkgs.writeShellApplication {
    name = "screencast-chromecast";
    runtimeInputs = with pkgs; [
      catt
      coreutils
      ffmpeg
      gawk
      iproute2
      pulseaudio
      python3
      wf-recorder
    ];
    text = ''
      serve_only=false
      no_audio=false

      while [[ $# -gt 0 ]]; do
        case "$1" in
          --help|-h)
            echo "Usage: screencast-chromecast [--serve] [--no-audio] [device-name-or-ip]"
            echo "       screencast-chromecast --list"
            exit 0
            ;;
          --list)
            catt scan
            exit 0
            ;;
          --serve)
            serve_only=true
            shift
            ;;
          --no-audio)
            no_audio=true
            shift
            ;;
          --)
            shift
            break
            ;;
          *)
            break
            ;;
        esac
      done

      if [[ "''${CAST_NO_AUDIO:-0}" == "1" || "''${CAST_NO_AUDIO:-0}" == "true" ]]; then
        no_audio=true
      fi

      device="''${1:-''${CAST_DEVICE:-}}"
      port="''${CAST_PORT:-${toString cfg.port}}"
      segment="''${CAST_SEGMENT_TIME:-1}"

      if [[ "$serve_only" == "false" && -z "$device" ]]; then
        mapfile -t found < <(catt scan | awk -F' - ' 'NF >= 2 { print $1 "|" $2 }')
        if [[ ''${#found[@]} -eq 0 ]]; then
          echo "No Chromecast found. Pass a name or IP as the first argument." >&2
          exit 1
        fi
        if [[ ''${#found[@]} -eq 1 ]]; then
          device="''${found[0]%%|*}"
        else
          echo "Multiple Chromecasts found:"
          for i in "''${!found[@]}"; do
            printf '  %d) %s (%s)\n' "$((i + 1))" "''${found[$i]#*|}" "''${found[$i]%%|*}"
          done
          if [[ ! -t 0 ]]; then
            echo "Pass one as an argument: screencast-chromecast <name-or-ip>" >&2
            exit 1
          fi
          read -rp "Choose [1-''${#found[@]}]: " choice
          if [[ ! "$choice" =~ ^[0-9]+$ ]] || (( choice < 1 || choice > ''${#found[@]} )); then
            echo "Invalid choice." >&2
            exit 1
          fi
          device="''${found[$((choice - 1))]%%|*}"
        fi
      fi

      audio_args=()
      if [[ "$no_audio" == "true" ]]; then
        echo "Audio disabled; streaming with a silent audio track." >&2
      else
        sink="$(pactl get-default-sink 2>/dev/null || true)"
        sources="$(pactl list short sources 2>/dev/null | awk '{ print $2 }')"
        monitor=""
        if [[ -n "$sink" ]]; then
          monitor="$(awk -v want="''${sink}.monitor" '$0 == want { print; exit }' <<< "$sources")"
        fi
        if [[ -z "$monitor" ]]; then
          monitor="$(awk '/\.monitor$/ { print; exit }' <<< "$sources")"
        fi
        if [[ -n "''${monitor:-}" ]]; then
          audio_args=(-a "$monitor" -C aac)
        else
          echo "No monitor source; streaming with a silent audio track." >&2
        fi
      fi

      ip="''${CAST_ADVERTISE_IP:-}"
      if [[ -z "$ip" ]]; then
        ip="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{ print $7; exit }')"
      fi
      if [[ -z "$ip" ]]; then
        ip="$(ip -4 -o addr show scope global | awk '{ print $4; exit }' | cut -d/ -f1)"
      fi
      if [[ -z "$ip" ]]; then
        echo "Could not determine the local IP address." >&2
        exit 1
      fi

      dir="$(mktemp -d "''${XDG_RUNTIME_DIR:-/tmp}/chromecast.XXXXXX")"
      fifo="$dir/stream.ts"

      cleanup() {
        status=$?
        trap - EXIT INT TERM
        if [[ -n "''${rec_pid:-}" ]]; then kill "$rec_pid" 2>/dev/null || true; fi
        if [[ -n "''${ffmpeg_pid:-}" ]]; then kill "$ffmpeg_pid" 2>/dev/null || true; fi
        if [[ -n "''${http_pid:-}" ]]; then kill "$http_pid" 2>/dev/null || true; fi
        wait 2>/dev/null || true
        rm -rf "$dir"
        exit "$status"
      }
      trap cleanup EXIT INT TERM

      mkfifo "$fifo"

      wf-recorder \
        -D -r 30 \
        "''${audio_args[@]}" \
        -c libx264 \
        -p preset=veryfast -p tune=zerolatency \
        -p g=30 -p keyint_min=30 -p sc_threshold=0 \
        -x yuv420p \
        -m mpegts -f "$fifo" &
      rec_pid=$!

      ffmpeg_args=(-hide_banner -loglevel warning -y -i "$fifo")
      if [[ ''${#audio_args[@]} -eq 0 ]]; then
        ffmpeg_args+=(-f lavfi -i anullsrc=channel_layout=stereo:sample_rate=48000 -map 0:v -map 1:a -c:v copy -c:a aac -shortest)
      else
        ffmpeg_args+=(-c copy)
      fi
      ffmpeg_args+=(
        -f hls -hls_time "$segment" -hls_list_size 5
        -hls_flags delete_segments+omit_endlist+independent_segments
        -hls_segment_filename "$dir/seg%05d.ts" "$dir/stream.m3u8"
      )
      ffmpeg "''${ffmpeg_args[@]}" &
      ffmpeg_pid=$!

      sleep 1
      if ! kill -0 "$rec_pid" 2>/dev/null; then
        echo "wf-recorder exited early; retry with --no-audio." >&2
        exit 1
      fi
      if ! kill -0 "$ffmpeg_pid" 2>/dev/null; then
        echo "ffmpeg exited early; retry with --no-audio." >&2
        exit 1
      fi

      python3 ${hlsServer} "$dir" "$port" &
      http_pid=$!

      for _ in {1..100}; do
        if [[ -s "$dir/stream.m3u8" ]]; then
          break
        fi
        sleep 0.1
      done
      if [[ ! -s "$dir/stream.m3u8" ]]; then
        echo "Timed out waiting for the HLS stream." >&2
        exit 1
      fi

      url="http://$ip:$port/stream.m3u8"
      if [[ "$serve_only" == "true" ]]; then
        printf 'Serving at %s\n' "$url"
        printf 'Press Ctrl+C to stop.\n'
        wait "$rec_pid"
        exit 0
      fi

      printf 'Casting to %s: %s\n' "$device" "$url"
      catt -d "$device" cast "$url"
      printf 'Press Ctrl+C to stop.\n'

      wait "$rec_pid"
    '';
  };
in
{
  options.screenCastChromecast = {
    enable = lib.mkEnableOption "Chromecast screen sharing over HLS";
    port = lib.mkOption {
      type = lib.types.port;
      default = 8765;
      description = "TCP port for the local HLS server.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ screencast ];
    networking.firewall.allowedTCPPorts = [ cfg.port ];
  };
}
