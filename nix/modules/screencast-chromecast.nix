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
        protocol_version = "HTTP/1.1"

        extensions_map = {
            **SimpleHTTPRequestHandler.extensions_map,
            ".m3u8": "application/vnd.apple.mpegurl",
            ".ts": "video/mp2t",
        }

        def end_headers(self):
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Access-Control-Allow-Methods", "GET, HEAD, OPTIONS")
            self.send_header("Access-Control-Allow-Headers", "*")
            self.send_header("Cache-Control", "no-store")
            super().end_headers()

        def do_OPTIONS(self):
            self.send_response(204)
            self.end_headers()

        def log_message(self, *args):
            pass

        def handle(self):
            try:
                super().handle()
            except (BrokenPipeError, ConnectionResetError):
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
      gpu-screen-recorder
      iproute2
      pulseaudio
      python3
      wf-recorder
    ];
    text = ''
      serve_only=false
      no_audio=false
      capture=""
      debug=false
      mute_host=true
      cast_started=false
      host_sink=""
      host_mute_changed=false

      while [[ $# -gt 0 ]]; do
        case "$1" in
          --help|-h)
            echo "Usage: screencast-chromecast [--serve] [--no-audio] [--mute-host|--no-mute-host] [--debug] [--capture auto|wf-recorder|gpu-screen-recorder] [device-name-or-ip]"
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
          --mute-host)
            mute_host=true
            shift
            ;;
          --no-mute-host)
            mute_host=false
            shift
            ;;
          --debug)
            debug=true
            shift
            ;;
          --capture)
            if [[ $# -lt 2 ]]; then
              echo "Missing value for --capture." >&2
              exit 1
            fi
            capture="$2"
            shift 2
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
      if [[ "''${CAST_DEBUG:-0}" == "1" || "''${CAST_DEBUG:-0}" == "true" ]]; then
        debug=true
      fi
      if [[ "''${CAST_MUTE_HOST:-}" == "0" || "''${CAST_MUTE_HOST:-}" == "false" ]]; then
        mute_host=false
      elif [[ "''${CAST_MUTE_HOST:-}" == "1" || "''${CAST_MUTE_HOST:-}" == "true" ]]; then
        mute_host=true
      fi

      if [[ -z "$capture" ]]; then
        capture="''${CAST_CAPTURE:-auto}"
      fi
      if [[ "$capture" == "auto" ]]; then
        case "''${XDG_CURRENT_DESKTOP:-}''${XDG_SESSION_DESKTOP:-}" in
          *KDE*|*GNOME*) capture="gpu-screen-recorder" ;;
          *) capture="wf-recorder" ;;
        esac
      fi
      case "$capture" in
        wf-recorder|gpu-screen-recorder) ;;
        *)
          echo "Unknown capture backend '$capture' (use wf-recorder or gpu-screen-recorder)." >&2
          exit 1
          ;;
      esac

      device="''${1:-''${CAST_DEVICE:-}}"
      port="''${CAST_PORT:-${toString cfg.port}}"
      segment="''${CAST_SEGMENT_TIME:-2}"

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
      gsr_audio_args=()
      have_audio=false
      if [[ "$no_audio" == "true" ]]; then
        echo "Audio disabled; streaming with a silent audio track." >&2
      elif [[ "$capture" == "gpu-screen-recorder" ]]; then
        gsr_audio_args=(-a default_output -ac aac)
        have_audio=true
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
          have_audio=true
        else
          echo "No monitor source; streaming with a silent audio track." >&2
        fi
      fi

      if [[ "$mute_host" == "true" && "$have_audio" == "true" ]]; then
        host_sink="$(pactl get-default-sink 2>/dev/null || true)"
        if [[ -n "$host_sink" ]]; then
          host_was_muted="$(pactl get-sink-mute "$host_sink" 2>/dev/null | awk '{ print $2 }' || true)"
          if [[ "$host_was_muted" != "yes" ]]; then
            if pactl set-sink-mute "$host_sink" 1; then
              host_mute_changed=true
            fi
          fi
          echo "Host audio muted; audio goes to the Chromecast only." >&2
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

      gsr_source=()
      if [[ "$capture" == "gpu-screen-recorder" ]]; then
        if [[ -n "''${WAYLAND_DISPLAY:-}" || "''${XDG_SESSION_TYPE:-}" == "wayland" ]]; then
          gsr_source=(-w portal)
          echo "Select a screen in the portal dialog..." >&2
        else
          gsr_source=(-w screen)
        fi
      fi

      dir="$(mktemp -d "''${XDG_RUNTIME_DIR:-/tmp}/chromecast.XXXXXX")"
      fifo="$dir/stream.ts"

      cleanup() {
        status=$?
        trap - EXIT INT TERM
        if [[ "$cast_started" == "true" && -n "''${device:-}" ]]; then
          timeout 5 catt -d "$device" stop >/dev/null 2>&1 || true
        fi
        if [[ "$host_mute_changed" == "true" ]]; then
          pactl set-sink-mute "$host_sink" 0 >/dev/null 2>&1 || true
        fi
        if [[ -n "''${rec_pid:-}" ]]; then kill "$rec_pid" 2>/dev/null || true; fi
        if [[ -n "''${ffmpeg_pid:-}" ]]; then kill "$ffmpeg_pid" 2>/dev/null || true; fi
        if [[ -n "''${http_pid:-}" ]]; then kill "$http_pid" 2>/dev/null || true; fi
        wait 2>/dev/null || true
        if [[ "$debug" == "true" ]]; then
          echo "Debug: keeping stream files in $dir" >&2
        else
          rm -rf "$dir"
        fi
        exit "$status"
      }
      trap cleanup EXIT INT TERM

      mkfifo "$fifo"

      if [[ "$capture" == "gpu-screen-recorder" ]]; then
        gpu-screen-recorder \
          "''${gsr_source[@]}" \
          -f 30 \
          -k h264 \
          -c flv \
          -fm cfr \
          -keyint "$segment" \
          -v no \
          "''${gsr_audio_args[@]}" \
          > "$fifo" &
      else
        wf-recorder \
          -y \
          -D -r 30 \
          "''${audio_args[@]}" \
          -c libx264 \
          -p preset=veryfast -p tune=zerolatency \
          -p g=30 -p keyint_min=30 -p sc_threshold=0 \
          -x yuv420p \
          -m mpegts -f "$fifo" &
      fi
      rec_pid=$!

      ffmpeg_args=(-hide_banner -loglevel warning -y -i "$fifo")
      if [[ "$debug" == "true" ]]; then
        ffmpeg_args=(-hide_banner -loglevel info -y -i "$fifo")
      fi
      if [[ "$have_audio" == "false" ]]; then
        ffmpeg_args+=(-f lavfi -i anullsrc=channel_layout=stereo:sample_rate=48000 -map 0:v -map 1:a -c:v copy -c:a aac -shortest)
      else
        ffmpeg_args+=(-c:v copy -c:a aac -b:a 160k -ar 48000)
      fi
      ffmpeg_args+=(
        -f hls -hls_time "$segment" -hls_list_size 30
        -hls_flags delete_segments+omit_endlist+independent_segments+temp_file
        -hls_segment_filename "$dir/seg%05d.ts" "$dir/stream.m3u8"
      )
      ffmpeg "''${ffmpeg_args[@]}" &
      ffmpeg_pid=$!

      sleep 1
      if ! kill -0 "$rec_pid" 2>/dev/null; then
        echo "$capture exited early; retry with --no-audio." >&2
        exit 1
      fi
      if ! kill -0 "$ffmpeg_pid" 2>/dev/null; then
        echo "ffmpeg exited early; retry with --no-audio." >&2
        exit 1
      fi

      python3 ${hlsServer} "$dir" "$port" &
      http_pid=$!

      # Wait for a few segments so the receiver has something to buffer before
      # it starts fetching the live playlist.
      segments=0
      for _ in {1..1200}; do
        if [[ -s "$dir/stream.m3u8" ]]; then
          segments="$(grep -c '^#EXTINF' "$dir/stream.m3u8" || true)"
          if (( segments >= 5 )); then
            break
          fi
        fi
        sleep 0.1
      done
      if (( segments < 5 )); then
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
      cast_started=true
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
