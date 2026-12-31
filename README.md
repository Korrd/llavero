# llavero

Recover **your own** forgotten credential passwords — a small, containerized
harness around [John the Ripper](https://github.com/openwall/john) (jumbo) that
runs on CPU or an NVIDIA GPU, with a correctness self-test gate so a buggy GPU
kernel can never silently hand you a wrong answer.

Built for the everyday case: you have a `.p12`/`.pfx`, a KeePass database, an
encrypted private key, or a disk image you own, and you've forgotten the
password but remember roughly what it might be.

> **Use it only on credentials you own or are explicitly authorized to recover.**
> It is a wrapper around a standard open-source security tool; treat it with the
> same responsibility.

## Why this exists

Three things make ad-hoc John-on-a-GPU runs annoying, and `llavero` bakes in the
fixes we learned the hard way:

1. **The Docker GPU/OpenCL gotcha.** `docker run --gpus all` exposes the card to
   `nvidia-smi` (the *utility* capability) but **not** the OpenCL driver, so John
   reports *"No OpenCL devices found"*. You need the legacy runtime with full
   capabilities: `--runtime=nvidia -e NVIDIA_VISIBLE_DEVICES=all
   -e NVIDIA_DRIVER_CAPABILITIES=all`. `llavero` always uses that for GPU runs.
2. **The correctness gate.** Some `*-opencl` kernels pass on one vendor's OpenCL
   and **fail their self-test on another** (we saw `pfx-opencl` fail `cmp_all` on
   Apple's OpenCL but pass on NVIDIA/CUDA). A failing self-test means wrong
   results — missed hits or false positives. `llavero run` self-tests the format
   on the chosen device first and **refuses to crack if it fails**.
3. **Secret hygiene.** Hashes carry key material (and, for a `.p12`, often the
   owner's ID in a friendlyName); pot files and logs carry the recovered
   password. The repo's `.gitignore` keeps all of that out of git, and nothing
   is ever printed unless you ask for it with `show`.

## Requirements

- Docker.
- For GPU: an NVIDIA GPU with the driver and the NVIDIA Container Toolkit
  installed, and the `nvidia` runtime registered with Docker. CPU-only works
  with nothing extra.

## Quick start

```sh
# 1. Build the image (clones + compiles John; a few minutes the first time).
./llavero build

# 2. Turn your protected file into a John hash. Everything stays in one dir.
mkdir -p work
cp ~/mycert.p12 work/
./llavero hash --tool pfx2john --in work/mycert.p12 --out work/hash.txt

# 3. Fetch a wordlist into the same dir (rockyou is the usual starting point).
#    (left to you — wordlists are large and separately licensed)
cp /path/to/rockyou.txt work/

# 4. Run a staged attack. --device auto picks the GPU if OpenCL is available.
./llavero run \
    --work work \
    --hash hash.txt \
    --format pfx-opencl \
    --wordlist rockyou.txt \
    --rules Wordlist --rules Jumbo \
    --max-length 19

# 5. If it cracked, reveal the password (this is the only command that prints it).
./llavero show --work work --hash hash.txt --format pfx-opencl
```

`run` tries each wordlist plain first, then with each `--rules` set in the order
you give them, and stops the instant the hash cracks. List the cheap, likely
rules first so a run you stop early still did the productive work.

## Commands

| Command | What it does |
|---|---|
| `build` | Build the container image (`llavero:local` by default). |
| `formats` | List every hash format John supports (grep for yours). |
| `selftest <format> [--cpu\|--gpu]` | Run just the correctness self-test. |
| `hash --tool T --in F [--out O]` | Run a John `*2john` extractor (e.g. `pfx2john`, `keepass2john`). |
| `run ...` | The staged attack, with the self-test gate. |
| `show ...` | Print the recovered password from the pot file. |

Set `LLAVERO_IMAGE` to use a different image tag.

## Notes

- **One GPU, shared.** A GPU run uses whatever card the host exposes. If that
  card also serves another workload, expect contention — schedule accordingly.
- **Picking a format.** Use `llavero formats` and pass the exact name to
  `--format`. For GPU, choose the `*-opencl` variant and let the self-test
  confirm it's correct on your hardware before you commit hours to it.

## License

Not yet licensed — all rights reserved pending review. Note that John the Ripper
is GPLv2; this repo contains only wrapper scripts and a Dockerfile that *builds*
John at image time, but anything that redistributes John itself must honor
GPLv2. Decide the license before publishing.
