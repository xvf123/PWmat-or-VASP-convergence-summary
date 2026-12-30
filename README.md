# PWmat / VASP convergence summary (`cc_check_energies6.sh`)

A small Bash utility that scans the immediate subdirectories of the current directory, recognises PWmat or VASP outputs, and prints the latest energy, Fermi level, electron count, elapsed time, step count, and energy change in one aligned table.

It is intended as a quick inspection helper for a directory of many calculations — not as a replacement for a full convergence check or a workflow manager.

## What it reports

The output has seven columns:

```text
#WORKDIR  ENERGY/GCE  FERMI  N_ELE  TIME  STEPS  CONVERGENCE(dE)
```

| Column | Meaning |
|---|---|
| `WORKDIR` | Matching subdirectory name, including its trailing `/` |
| `ENERGY/GCE` | VASP: last `energy(sigma->0)` from `OUTCAR`; PWmat: last `E_tot(eV)` from `REPORT` |
| `FERMI` | Fermi level: VASP last `E-fermi` in the tail of `OUTCAR`; PWmat first value in `OUT.FERMI`, otherwise last `Ef(eV)` in `REPORT` |
| `N_ELE` | VASP: `number of electron` from `OUTCAR` (for completed runs, the script reports the last value minus the first value); PWmat: `totNel_987` if `fort.22` exists, otherwise `NUM_ELECTRON` |
| `TIME` | VASP `Elapsed time` from `OUTCAR`; PWmat `computation time` from the end of `REPORT` |
| `STEPS` | VASP: step index on the last `F=` line in `OSZICAR`; PWmat: last `END` step in `RELAXSTEPS`, otherwise the last `iter` value in `REPORT` |
| `CONVERGENCE(dE)` | VASP: the `dE` field on the last `F=` line in `OSZICAR`; PWmat: the second number on the last `E_tot(eV)` line in `REPORT` |

`NaN` means that a required file or field could not be parsed. **`NaN` is not itself a convergence verdict.** The script prints the last reported values; it does not apply a force, stress, energy, or SCF threshold.

## Supported outputs and detection

A subdirectory is treated as a **VASP** calculation when both `INCAR` and `OUTCAR` exist:

```text
calc_vasp/
├── INCAR
├── OUTCAR
└── OSZICAR       # also read for STEPS and dE
```

A subdirectory is treated as a **PWmat** calculation when `REPORT` exists:

```text
calc_pwmat/
├── REPORT
├── OUT.FERMI     # optional
├── RELAXSTEPS    # optional
└── fort.22       # optional
```

- For PWmat, `OUT.FERMI` is preferred for the Fermi level; if it is absent, the last `Ef(eV)` line in `REPORT` is used.
- For PWmat, `RELAXSTEPS` is preferred for the step count; if it is absent, the last `iter` line in `REPORT` is used.
- For VASP, the script checks `INCAR` and `OUTCAR`; however, it also reads `OSZICAR` for `STEPS` and `CONVERGENCE(dE)`. Make sure all three files are present.
- If both a VASP-like directory and a `REPORT` exist, the VASP branch is used because it is checked first.
- Other files (for example `etot.input` or `INCAR` parameters) are not parsed for convergence settings.

## Requirements

Tested design assumes a **Linux / WSL / Git Bash** style environment:

```text
bash
awk (GNU awk recommended)
grep, sed, head, tail, tac
column
bc
date (GNU date with %N nanoseconds)
```

Some of these are not installed by default on macOS. For macOS, install GNU coreutils (which provides `gtac`; use an alias/link for `tac`) and `bc`. On Windows, use **WSL** (recommended) or a Bash distribution that includes `column` and `bc`. Native Windows PowerShell/CMD cannot run this script.

## Usage

Run from the **parent directory** that contains the calculation folders:

```bash
chmod +x cc_check_energies6.sh
./cc_check_energies6.sh
```

With no argument, every immediate subdirectory is scanned. Pass a substring to select matching directory names:

```bash
# scan every immediate subdirectory
./cc_check_energies6.sh

# scan only immediate subdirectories whose names contain "2027"
./cc_check_energies6.sh 2027

# scan only immediate subdirectories whose names contain "pwmat"
./cc_check_energies6.sh pwmat
```

The argument is a **substring filter on immediate subdirectory names**; the script uses `dirs=(*$AA*/)`, so it does not recurse into deeper directories. Run it where the calculation folders are visible as direct children:

```text
project/
├── run_A_vasp/
├── run_B_pwmat/
├── run_C_pwmat/
└── cc_check_energies6.sh
```

Then:

```bash
cd project
./cc_check_energies6.sh
```

The output is written to standard output and aligned with `column -t`; redirect it if you want to save it:

```bash
./cc_check_energies6.sh > summary.txt
```

## Example output

The exact values depend on the calculation. The format is:

```text
#WORKDIR  ENERGY/GCE  FERMI  N_ELE  TIME  STEPS  CONVERGENCE(dE)
run_A_vasp/    -123.456789  -4.5678  8.0000  123.45  12  -0.1E-05
run_B_pwmat/   -123.456789  -4.5678  8.0     56.78   20  -0.1E-05
run_C_pwmat/   NaN          NaN       NaN     NaN     NaN NaN
```

The header is emitted by the script. `NaN` in a row indicates that a recognised format was partial or a field was missing; inspect that directory's output files.

## Behaviour and limitations

- **Immediate subdirectories only.** No recursive search; deeply nested runs are not included.
- **No convergence verdict.** The column named `CONVERGENCE(dE)` is a parsed energy change from the last reported line. It does not check electronic self-consistency, ionic forces, stress, or whether the final geometry is relaxed.
- **Format-dependent parsing.** Changes to VASP or PWmat output formatting may cause fields to become `NaN`; verify on representative outputs before using on production runs.
- **VASP tail window.** The Fermi level and last energy are searched in the last 2,000 lines of `OUTCAR`; `OSZICAR` is read from the last four lines for some fields.
- **N_ELE convention.** For a finished VASP run (`Elapsed time` present), the script subtracts the first `number of electron` value in `OUTCAR` from the last value; for an unfinished/no-Elapsed-time run, it reports the last value directly. For PWmat, the choice between `totNel_987` and `NUM_ELECTRON` depends on the presence of `fort.22`.
- **No argument validation.** If no directory matches, the script prints `NOT FOUND '*<argument>*/'!!!` and exits with status 0 (success) by design. If a recognised directory is missing files, values become `NaN`; `tail`/`grep` diagnostics may also be printed.
- **Not a workflow tool.** It does not launch calculations, modify files, or check the job scheduler.
- The script has no command-line help; this README documents the interface.

## Quick troubleshooting

| Symptom | What to check |
|---|---|
| `NOT FOUND '*...*/'` | Run from the parent directory of the calculation folders; the name must contain the argument; the script only looks at direct children |
| Everything is `NaN` | Check the directory contains the expected `INCAR` + `OUTCAR` (VASP) or `REPORT` (PWmat), and the output files are complete |
| VASP `STEPS`/`dE` are `NaN` | Ensure `OSZICAR` exists and its last line contains an `F=` entry |
| `column: command not found` | Install `util-linux` (provides `column`) or run in WSL/Linux |
| `tac: command not found` | Install GNU coreutils; on macOS use `gtac`/alias |
| `bc: command not found` | Install `bc`; the final elapsed-time line uses it |

## Repository contents

```text
cc_check_energies6.sh   # the script
README.md               # this document
LICENSE                 # MIT License
.gitignore              # local logs/editor files
```

## License

MIT License. See [`LICENSE`](LICENSE).
