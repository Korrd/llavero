<p align="center">
  <img src="assets/logo.svg" width="120" alt="skeletonkey logo">
</p>

<h1 align="center">skeletonkey</h1>

<p align="center">Recover <b>your own</b> forgotten credential passwords — GPU or CPU, without the usual footguns.</p>

---

`skeletonkey` is a small, containerized harness around
[John the Ripper](https://github.com/openwall/john) (jumbo). It runs on CPU or
an NVIDIA GPU, and it adds a **correctness self-test gate** so a buggy GPU kernel
can never silently hand you a wrong answer.

It's built for the everyday case: you own a `.p12`/`.pfx`, a KeePass database, an
encrypted private key, or a disk image, and you've forgotten the password but
remember roughly what it might be.

> **Use it only on credentials you own or are explicitly authorized to recover.**
> It wraps a standard open-source security tool; treat it with the same
> responsibility.

## Why this exists

Three things make ad-hoc John-on-a-GPU runs annoying, and `skeletonkey` bakes in the
fixes:

1. **The Docker GPU/OpenCL gotcha.** `docker run --gpus all` exposes the card to
   `nvidia-smi` but **not** the OpenCL driver, so John reports *"No OpenCL devices
   found"*. You actually need the legacy runtime with full capabilities:
   `--runtime=nvidia -e NVIDIA_VISIBLE_DEVICES=all -e NVIDIA_DRIVER_CAPABILITIES=all`.
   `skeletonkey` always uses that for GPU runs.
2. **The correctness gate.** Some `*-opencl` kernels pass on one vendor's OpenCL
   and **fail their self-test on another**. A failing self-test means wrong
   results — missed hits or false positives. `skeletonkey run` self-tests the chosen
   format on the chosen device first and **refuses to crack if it fails**.
3. **Secret hygiene.** Hashes carry key material, and pot files and logs carry
   the recovered password. The `.gitignore` keeps all of it out of git, and
   nothing is printed unless you ask for it with `show`.

## Get it

**Use the published image (no build):**

```sh
git clone https://github.com/korrd/skeletonkey && cd skeletonkey
export SKELETONKEY_IMAGE=ghcr.io/korrd/skeletonkey:latest
./skeletonkey pull
```

**Or build it yourself:**

```sh
./skeletonkey build        # clones + compiles John; a few minutes the first time
```

Either way you drive it with the `./skeletonkey` script.

## Use it

```sh
# Work in one directory; the hash and wordlist live here and it's mounted in.
mkdir -p work && cp ~/mycert.p12 work/

# 1. Turn the protected file into a John hash.
./skeletonkey hash --tool pfx2john --in work/mycert.p12 --out work/hash.txt

# 2. Put a wordlist alongside it (rockyou is a common starting point).
cp /path/to/rockyou.txt work/

# 3. Run a staged attack. --device auto picks the GPU when OpenCL is available.
./skeletonkey run \
    --work work \
    --hash hash.txt \
    --format pfx-opencl \
    --wordlist rockyou.txt \
    --rules Wordlist --rules Jumbo \
    --max-length 19

# 4. Prove the recovered password actually OPENS the file (never prints it).
./skeletonkey verify --work work --in mycert.p12 --hash hash.txt --format pfx-opencl

# 5. If you want to see it, reveal it (the only command that prints the password).
./skeletonkey show --work work --hash hash.txt --format pfx-opencl
```

`run` tries each wordlist plain first, then with each `--rules` set in the order
you list them, and stops the instant the hash cracks. Put the cheap, likely
rules first so a run you cut short still did the useful work.

## Commands

| Command | What it does |
|---|---|
| `build` | Build the image locally (`skeletonkey:local`). |
| `pull` | Pull a prebuilt image (set `SKELETONKEY_IMAGE`). |
| `formats` | List every hash format John supports. |
| `selftest <format> [--cpu\|--gpu]` | Run only the correctness self-test. |
| `hash --tool T --in F [--out O]` | Extract a hash with a John `*2john` tool (e.g. `pfx2john`, `keepass2john`). |
| `run ...` | The staged attack, behind the self-test gate. |
| `verify --in F --hash H --format FMT` | Prove the recovered password actually opens the original PKCS#12 file (feeds it to `openssl` on stdin; never prints it). |
| `show ...` | Print the recovered password from the pot file. |

## Good practice

- **Pick the right format.** `./skeletonkey formats`, then pass the exact name. For
  GPU, choose the `*-opencl` variant and let the self-test confirm it's correct
  on your hardware before committing hours to it.
- **Mind a shared GPU.** A GPU run takes the card; if it also serves another
  workload, expect contention.
- **A cracked MAC isn't a usable credential — `verify` it.** John confirms the
  password against the file's MAC, which is not proof it decrypts the key bags.
  `verify` opens the file for real. Note the footgun it handles: on **OpenSSL 3+**,
  the classic PKCS#12 algorithms (used by FNMT and many others) fail unless you
  pass **`-legacy`**; `verify` tries modern PBES2 first, then `-legacy`.
- **Keep secrets local.** Never commit the contents of your work directory.
- **Stay in scope.** Only your own data, or data you're authorized to recover.

## Images

Published to `ghcr.io/korrd/skeletonkey` by GitHub Actions (`.github/workflows/image.yml`)
on every push to `main` and on version tags. Set the GHCR package visibility to
public so anyone can `pull` it.

## License

Released under the GNU General Public License v2.0 — see [LICENSE](LICENSE).
John the Ripper, which the image builds in, is GPLv2 too, so a published image
carries the same terms.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). `main` is protected; changes land through
pull requests.
