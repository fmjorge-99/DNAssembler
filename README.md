# DNAssembler

An independent long-read assembly pipeline that reassembles your DNA from the
raw reads and, more importantly, tells you whether the result can be trusted.

Three workflows:

- **Plasmid assembly** — reconstruct one plasmid or amplicon from a preparation,
  identify everything else in the tube, and establish whether the molecule could
  be assembled unambiguously at all.
- **Genomic assembly** — assemble a prokaryotic genome, separate the chromosome
  from its native plasmids, and close each replicon only where reads cross the
  closure point.
- **Metagenomics** — survey a mixed community: who is present and in what
  proportion, what functions are encoded, which genomes can be recovered, and
  where a particular enzyme sits.

It exists because commercial reports answer *"do the reads agree with this
sequence?"* when the question you actually have is *"is this sequence my
construct?"*. Those come apart badly on imperfect preps: on the bundled example,
a delivered 13,373 bp assembly with a mean per-base quality of Q39.5 turns out to
be a chimera of two molecules, 57 % of it inverted repeat, carrying three copies
of the ColE1 origin.

**[User manual (PDF)](files/docs/DNAssembler_Manual.pdf)** · also supplied as Word.

---

## Requirements

| | |
|---|---|
| **Operating system** | Windows 10/11 with WSL 2, macOS 12+ (Intel or Apple Silicon), or Linux |
| **Python** | 3.9 or newer, on the host. The launcher finds it and installs the Python packages itself |
| **Disk** | ~5 GB for the toolchain and databases, plus room for results |
| **Memory** | 8 GB is enough for plasmids; 16 GB or more for genomes and metagenomes |
| **Network** | Only for the one-time install. Nothing is uploaded during a run unless you tick *Search NCBI nt* |
| **Privileges** | None. Everything is installed under your home directory and no `sudo` is asked for |

Nothing needs to be installed by hand. The first launch does it: Python packages
(`streamlit plotly matplotlib pandas numpy biopython`), then, after asking,
the bioinformatics toolchain into `~/miniforge3` — minimap2, samtools, Flye,
racon, miniasm, seqkit, BLAST+, pLannotate and dnaapler. Budget 10–20 minutes
and about 3 GB for that step. Remove everything later with `rm -rf ~/miniforge3`.

Two optional extras, each a single script:

```bash
bash files/setup/setup_metagenomics.sh   # prodigal, metabat2, mmseqs2
bash files/setup/setup_ec_numbers.sh     # search by EC number (~8 MB)
bash files/setup/setup_assemblers.sh     # Autocycler, Trycycler, Raven, Canu
```

---

## Install and run

**Windows** — double-click **`DNAssembler.bat`**
**macOS** — double-click **`DNAssembler.command`** (read *macOS: first launch*
below before you do)

Those two launchers and this file are all there is at the top level. Everything
the tool is made of sits in **`files/`**, and your own data and results in
**`User/`**:

```
DNAssembler.bat        Windows launcher — double-click
DNAssembler.command    macOS launcher — double-click
README.md              this file
LICENSE                Apache 2.0
files/                 the application, its pipeline, docs and setup scripts
User/                  your annotation libraries, and where results are written
```

On first run the launcher finds Python, installs the Python packages, offers to
install the bioinformatics toolchain, then opens the interface in your browser.
After that it just opens the interface.

### macOS: first launch

A USB stick formatted exFAT or FAT32 stores no Unix permissions, so the bit that
marks `DNAssembler.command` as a program is lost in transit. Finder then opens a
Terminal window that closes again with nothing useful in it.

The launcher repairs that itself. Copy the folder onto the Mac, then start it
once from Terminal instead of Finder:

1. Open Terminal (Command+Space, type `Terminal`, return).
2. Type `bash ` — with the trailing space.
3. Drag `DNAssembler.command` from Finder into the Terminal window; the path
   fills itself in.
4. Press return.

It restores its own executable bit, clears the Gatekeeper quarantine flag on the
folder, and carries on with the normal first-run setup. From then on
double-clicking `DNAssembler.command` in Finder works.

Copy the folder to the Mac's own disk before doing this. Run from the USB stick
it still works, but the repair cannot be saved there, so you would repeat it
every time.

Starting it with `bash` is also the way to diagnose anything later: run that way
it prints the reason it stopped, which Finder hides.

> **Apple Silicon.** Flye and racon have no native arm64 builds in bioconda, so
> the setup script creates an `osx-64` environment that runs under Rosetta 2 and
> offers to install Rosetta if it is missing. Everything else is unchanged.

<details>
<summary>Manual install</summary>

```bash
# Windows
wsl -e bash files/setup/setup_wsl.sh
# macOS / Linux
bash files/setup/setup_macos.sh

pip install streamlit plotly matplotlib pandas numpy biopython
python files/run_pipeline.py --check-tools User/Example_Data/reads.fastq.gz
```

Installs miniforge, minimap2, samtools, flye, racon, miniasm, seqkit, BLAST and
pLannotate. No sudo required.
</details>

### Platforms

| | tools run | launcher |
|---|---|---|
| Windows 10/11 | inside WSL | `DNAssembler.bat` |
| macOS 12+ (Intel / Apple Silicon) | natively (arm64 via Rosetta 2) | `DNAssembler.command` |
| Linux | natively | `bash files/setup/setup_macos.sh`, then `cd files && streamlit run app.py` |

The backend is chosen automatically; override with `--backend native|wsl`.

---

## Use

### GUI

```bash
cd files
streamlit run app.py
```

Two questions first: what kind of assembly you need, and what sequencing data
you have. The answers collapse into a summary strip and the workspace for that
workflow opens underneath it.

A genome read set is usually larger than a browser will upload, so the read file
can also be given as a path to where it already sits on the machine.

**Plasmid workspace.** Raw data, reference template, expected size range,
expected copy number, strategy, assembler, clonal-purity threshold and
annotation. **⚙ Display advanced settings** opens the full parameter set when you
need it; the defaults apply when it is closed.

Results come in three parts. **What was found** — the verdict, one row per
molecule in the prep, and an option to list every annotated feature. **Plasmid
maps** — the map PlasmidArchitect drew, plus pLannotate's interactive one.
Then **Show the full analysis** opens read QC, assembly diagnostics, coverage
and variants, structure, the reference comparison, annotation, the report and
every output file.

**Genome workspace.** What you expect to find (genome size, chromosomes,
plasmids), the assembler, and the finishing steps: confirm every circle against
the reads, rotate to *dnaA* / *repA*, and order open contigs along a reference.
Results open on **Replicons** — the call for each, the evidence behind it, and
whether its circularity was confirmed. Then the reference comparison, read QC,
coverage and variants, the report and the files.

**Metagenomics workspace.** Assembly settings, what to recover, and an optional
**focused analysis**. Results are tabbed: who is there, what they do, genome
bins, pangenome and ordination, the focused analysis, the report and the files.

### Command line

```bash
python files/run_pipeline.py User/Example_Data/reads.fastq.gz \
    -o User/Assemblies/mysample --sample mysample -t 10
```

With the expected construct:

```bash
python files/run_pipeline.py reads.fastq.gz -o User/Assemblies/mine --sample mine \
    --reference my_construct.gbk --rotate reference \
    --reference-anchored-consensus
```

A bacterial genome:

```bash
python files/run_pipeline.py isolate.fastq.gz -o User/Assemblies/isolate --sample isolate \
    --workflow genome --genome-size 5000000 --chromosomes 1
```

With a reference to order any contigs that did not close — ordering only; every
join still has to be crossed by reads:

```bash
python files/run_pipeline.py isolate.fastq.gz -o User/Assemblies/isolate --sample isolate \
    --workflow genome --reference-accession NC_000913.3 --min-spanning-reads 5
```

A community, looking for hydrogenases while it is at it:

```bash
python files/run_pipeline.py community.fastq.gz -o User/Assemblies/soil --sample soil     --workflow metagenome --focus-family Hydrogenase --focus-ec 1.12
```

To see what the commercial pipeline did and why:

```bash
python files/run_pipeline.py User/Example_Data/reads.fastq.gz \
    -o results/replicate --replicate-eurofins
```

`--replicate-eurofins` turns off the chimera filter, the contaminant purge and
downsampling, and switches Flye to `--meta` — reproducing their 13.4 kb result.

---

## What it does

### Plasmid workflow

```
raw ONT reads
  ├─ length / quality filter
  ├─ k-mer depth filter          reference-free host-gDNA removal
  ├─ host genome purge           optional, if you supply the host FASTA
  ├─ chimera screen              inverted-duplication reads
  ├─ size estimate               read self-tandem period, or length histogram
  ├─ downsample                  length x quality weighted
  ├─ assembly                    full-length consensus, or de novo
  │                              (Flye / Raven / miniasm /
  │                               Autocycler / Trycycler)
  ├─ bootstrap replicates        is the answer stable?
  ├─ circular-aware polish       racon (+ medaka), trim the join, rotate
  ├─ validation                  repeats, junctions, depth, copy number, variants
  ├─ molecule inventory          per-molecule annotation + BLAST + read assignment
  ├─ reference comparison        identity, blocks, difference table
  └─ HTML report                 plots, interactive maps, tables — one file
```

### Genome workflow

```
raw long reads
  ├─ length / quality filter
  ├─ downsample                  longest first, ~100x is enough
  ├─ assembly                    Flye / Raven / miniasm / Canu /
  │                              Autocycler / Trycycler
  ├─ circular-aware polish       racon (+ medaka)
  ├─ circularity verified        reads must cross the closure point
  ├─ reference scaffolding       optional; order from the reference,
  │                              every join confirmed by reads
  ├─ dnaA / repA search          dnaapler; classifies and rotates
  ├─ replicon classification     length x depth x topology x start gene
  ├─ structural comparison       inversions, deletions, insertions — listed
  ├─ validation                  read recruitment, depth, variants
  └─ HTML report                 replicon table with the evidence per call
```

**No base ever comes from the reference.** A reference may propose an order and
an orientation for contigs; the join itself is made only where reads span it.
Where they do not, the contigs stay separate and the report says so. A deletion,
an inversion or a point mutation present in the sequenced organism therefore
survives, because nothing is copied in from the template to smooth it over.

Likewise, an assembler's claim that a contig is circular is a statement about
its overlap graph, which a repeat at both ends can fake. The sequence is rotated
so the join sits mid-molecule, the reads are mapped back, and the circle is
reported as confirmed only when reads cross it with real anchoring on each side.
An unconfirmed circle is labelled unconfirmed rather than presented as a
finished genome.

### Metagenomics workflow

```
raw long reads
  ├─ length / quality filter    no depth cap: it removes the rare members first
  ├─ assembly                   Flye --meta, which drops the even-coverage
  │                             assumption a single-genome assembler makes
  ├─ gene calling               Prodigal in metagenomic mode
  ├─ protein search             one DIAMOND pass against Swiss-Prot; taxonomy
  │                             and function both come out of it, so the two
  │                             cannot disagree
  ├─ binning                    MetaBAT2 on depth x tetranucleotide composition
  ├─ bin assessment             size, N50, depth spread, gene density
  ├─ pangenome                  MMseqs2 clusters -> core / accessory / unique
  ├─ ordination                 PCoA on Bray-Curtis between bins
  ├─ focused analysis           optional: every gene in a chosen enzyme class
  │                             or protein family, clustered into variants
  └─ HTML report                one self-contained file
```

The protein database is the one pLannotate already installs, so the metagenomic
workflow adds three small programs and no large download:

```bash
bash files/setup/setup_metagenomics.sh
```

Searching by enzyme number rather than by name needs one more small table:

```bash
bash files/setup/setup_ec_numbers.sh
```

### Assemblers

Selectable from the main panel; the de novo path uses whichever you pick.

| Assembler | What it is | When to use it |
|---|---|---|
| **Flye** | repeat-graph, the default | routine runs; fast |
| **Autocycler** | reconciles several assemblies into a consensus graph | when the answer matters; the strongest defence against an artefact one assembler invents |
| **Trycycler** | clusters contigs from independent assemblies, then reconciles | same idea, but it *refuses* to force a consensus when assemblies disagree — a refusal is itself a result |
| **Raven** / **miniasm+Racon** | single assemblers | fast second opinions, and the inputs Autocycler/Trycycler reconcile |

**Canu** and **Plassembler** are hidden from the plasmid interface. Both are
genome-scale tools: Canu's correction and overlap defaults need hand-tuning
below a few kb, and Plassembler assembles a chromosome and calls whatever is
left a plasmid — a purified plasmid or amplicon prep has no chromosome to
subtract, so it finds nothing. Canu is offered in the genome workspace, where it
belongs; both can still be requested by name with `--assembler canu|plassembler`.

The **plasmid workflow** is tuned for molecules below ~100 kb. Above that its
depth, circularity and repeat assumptions stop holding; the run still completes
but says so in the verdict. For anything chromosome-scale, choose **Genomic
Assembly** on the welcome screen instead.

Consensus assemblers subsample the reads (8 subsets by default) and rotate
through the assemblers listed under *Assembly* in the advanced panel. If the
chosen assembler fails, the run falls back to Flye and says so in the verdict —
for a consensus assembler that fallback means the assemblies disagreed, which is
worth knowing.

Install the optional ones with `bash files/setup/setup_assemblers.sh`.

### Expected copy number

The reference-free contaminant filter works by assuming plasmid k-mers are far
more abundant than host chromosomal ones. That is true for a pUC miniprep and
progressively false as copy number drops, so the setting governs how hard the
filters may push:

| Setting | k-mer filter | Effect |
|---|---|---|
| **High** — pUC / ColE1 | cutoff 0.15 | aggressive; removed 468 of 785 reads on the bundled example, all of them *E. coli* |
| **Medium** — p15A / pBR322 | cutoff 0.07 | loosened so it cannot reach the plasmid |
| **Low** — RSF1010 / pSC101 / BAC | cutoff 0.02 | only extreme low-depth outliers; supply a host genome if you can |
| **Unknown / whole-genome extraction** | **off** | plasmid and chromosome come out at similar depth, so depth cannot separate them and the filter would discard the target as often as the contaminant |

It also scales the coverage target and the minimum depth for variant calls. Any
value you set yourself in the advanced panel wins over the profile.

### Annotation from your own parts

Two curated sources refine the database annotation, both matched by alignment
against every molecule:

* **Annotation library** (`--annotation-library`) — a FASTA or GenBank of the
  parts the lab reuses. A header may declare the type: `>Ptrc | PROMOTER`.
* **Reference plasmid maps** (`--reference-map`) — annotated GenBank of
  constructs already validated; every feature becomes a candidate.

A curated hit replaces an overlapping database feature when it is at least as
well supported, so your names appear in the final annotation instead of a
database's nearest neighbour. Use `--no-curated-override` to add them alongside
instead.

Every feature is written to the GenBank with an explicit `/part_type`, drawn
from the same vocabulary PlasmidArchitect renders: `CDS`, `PROMOTER`,
`TERMINATOR`, `RBS`, `INSULATOR`, `5'UTR`, `HOMOLOGY`, `ORI`, `ABR`, `MISC`.
A file produced here therefore opens in PlasmidArchitect already typed rather
than re-guessed from feature names.

### Plasmid maps

Every molecule gets three views: pLannotate's interactive map, a standalone copy
of PlasmidArchitect with the construct already loaded, and a still image of the
map **PlasmidArchitect itself drew**.

That last one is not an imitation. The molecule's annotated GenBank is loaded
into `PlasmidArchitect_v13.html` exactly as a person would load it, the app lays
the map out, and the SVG it produces is taken and rasterised — written as
`sample.molecule.plasmid_architect.svg` and `.png`, vector and transparent.

It needs a Chromium-family browser already on the machine (Chrome, Edge,
Chromium or Brave); every recent Windows and macOS install has one. Nothing is
installed and nothing leaves the computer: the browser runs windowless against a
local file and the app carries its own copy of d3. Point `DNASSEMBLER_BROWSER`
at a binary to override the search. Where no browser is found the report says so
and omits the figure rather than substituting a lookalike.

### The molecule inventory

A plasmid prep is rarely one molecule, and reporting a single sequence for a
mixture is the most dangerous thing a pipeline can do — the output looks
completely normal. Every contig is therefore profiled on its own:

* **pLannotate** annotation, per molecule, with its own GenBank and plasmid map
* **BLAST** against your expected construct, the host genome, and any FASTA
  libraries you supply (`--blast-db`, repeatable) — optionally NCBI `nt`
* reads assigned to whichever molecule they fit best → share of the library
* internal repeat structure, and how the molecule relates to the others
* a plain-language call: *expected construct*, *independent plasmid*, *host
  genomic DNA*, *chimeric artefact*, *sub-sequence of contig X*, …

Written to `<sample>.molecules.csv` and shown as the first GUI tab.

### The checks that matter

| Check | Question it answers |
|---|---|
| Inverted-repeat fraction | Did chimeric reads get assembled into the contig? |
| Bootstrap stability | Is this length a property of the data, or of this run? |
| Read recruitment | What fraction of the reads does this sequence explain? |
| Single-copy element count | Does it have three origins? |
| Junction support | Is each repeat boundary crossed by real reads? |
| Soft-clip clustering | Where are the candidate mis-assembly breakpoints? |
| Depth uniformity | Does this look like one circular molecule? |

The run ends with **PASS / WARN / FAIL** and the reasons, not a quality score.

### Outputs

```
<sample>.analysis_report.html               the report
<sample>.annotated.gbk                      every molecule, annotated, with part types
<sample>.sequences.fasta                    every molecule, sequence only
<sample>.<molecule>.map.svg / .png          plasmid map, vector and transparent PNG
Assembly_Files/                             tables, per-molecule GenBank, annotation,
                                            config, per-contig FASTA
Assembly_Files/assembler/                   alignments, assembly graphs, intermediates
```

Four files at the top level are what a colleague needs; the rest is kept for
whoever has to check the work. Which categories are written is selectable in the
**Output** row, and *Delete temporary files* drops the assembler working
directory entirely.

---

## Parameters worth knowing

Defaults are tuned for a high-copy plasmid from an *E. coli* miniprep.

| Parameter | Default | Why it matters |
|---|---|---|
| `--min-length` / `--min-quality` | 700 bp / Q10 | matches the commercial filter |
| `kmer_depth_filter` | on | removes host gDNA without needing the host genome; removed 468/785 reads on the example, 456 of which map to *E. coli* |
| `filter_chimeras` | on | the highest-leverage filter in the pipeline |
| `filter_tandem_chimeras` | **off** | a read longer than a circular plasmid legitimately repeats itself; those are your best reads |
| size estimation | automatic | uses the read self-tandem period when reads wrap the circle — the only estimator that works when the plasmid is *smaller* than the reads |
| `--expected-size` / `--reference` | none | the strongest prior available; supply it if you have it |
| `--blast-db` | none | repeatable; your own backbones and validated plasmids |
| `--min-full-length-reads` | 20 | below this, de novo assembly of fragments — where artefacts come from |
| `--assembler` | `flye` | `autocycler` for the most trustworthy answer |
| `--copy-number` | `high` | `low` for RSF1010/pSC101/BAC, `genomic_prep` for DNA from a whole-genome kit — see below |
| `--size-range` | none | rejects a size estimate that falls outside it, so a fragmentation mode or an internal repeat cannot be mistaken for the construct |
| `flye_meta` | **off** | non-deterministic with >1 thread on plasmid-scale data |
| `assembly_replicates` | 3 | the stability check |
| `circular_aware_polish` | on | without it racon eats ~170 bp per round off the origin |
| `--reference-bait` | off | powerful, but hides anything not in your reference |

---

## Layout

```
DNAssembler.bat / DNAssembler.command   the launchers
README.md  LICENSE
User/            your data: Annotation_Libraries/, Assemblies/, Example_Data/
files/
  app.py         Streamlit GUI, and the plasmid workspace
  run_pipeline.py  CLI
  PlasmidArchitect_v13.html
  docs/          the user manual
  setup/         environment setup and the annotation-library builder
  pipeline/
    runner.py      execution backend (native / WSL) and path translation
    config.py      every parameter, one dataclass
    seqio.py       FASTQ/FASTA/GenBank/PAF I/O
    stages.py      QC, filters, chimera screen, assembly, polishing, rotation
    validate.py    repeats, junctions, pileup, variants, and every verdict
    annotate.py    pLannotate wrapper and reference feature transfer
    assemblers.py  pluggable assemblers: Flye, Raven, miniasm, Canu,
                   Autocycler, Trycycler, Plassembler
    molecules.py   per-molecule inventory: BLAST, annotation, read assignment
    parts.py       genetic part vocabulary shared with PlasmidArchitect
    annotation_library.py  curated annotation from your parts and maps
    genome.py           replicon classification, verified circularity,
                        read-checked scaffolding
    genome_pipeline.py  the genomic workflow, start to finish
    metagenome.py       taxonomy, function, binning, pangenome, ordination
    meta_pipeline.py    the metagenomic workflow, start to finish
    meta_report.py      the metagenomic report
    protein_families.py the family catalogue and the focused search
    genbank.py     annotated GenBank per molecule, QC in the COMMENT block
    report.py      self-contained HTML report (Plotly inlined)
    render.py      static replicon maps and the PlasmidArchitect page
    pa_render.py   drives a headless browser for PlasmidArchitect's own drawing
    outputs.py     final results-folder layout
    core.py        orchestrator
  ui/
    common.py      styling, file pickers, the background-run machinery
    flow.py        welcome and input screens, the configuration summary
    genome.py      the genomic workspace and its results
    metagenome.py  the metagenomic workspace and its results
```

---

## Limitations

* Cannot recover structure absent from every read. If the prep has no full-length
  molecules, repeats longer than the read N50 stay ambiguous — the pipeline says
  so rather than guessing.
* The de novo path is Flye-only. Consensus across several assemblers
  (Autocycler/Trycycler) is the real fix, and both are already selectable.
* Variant calling is a pileup fraction, not a calibrated caller. It cannot tell a
  genuine 30 % sub-population from a systematic homopolymer error.
* Medaka is supported but off by default (heavy dependency).
* The genome workflow targets prokaryotes. Eukaryotic genomes need scaffolding
  and haplotype handling it does not attempt.
* Chromosomes are not gene-annotated. pLannotate searches plasmid and vector
  databases and has nothing useful to say about a megabase replicon; use Bakta or
  Prokka for that. Your own curated parts are still matched against every
  replicon whatever its size.
* Metagenomic taxonomy is protein-based, not a genome classifier. Names come
  from the nearest Swiss-Prot relative, so they describe similarity rather than
  identity — read the mean-identity column beside them. For species-level calls
  use Kraken2 or GTDB-Tk.
* Metagenomic bin completeness is estimated from size and gene density, not from
  marker genes. It separates a bin worth following up from a fragment; run
  CheckM2 on anything destined for publication.
* Short-read metagenomes are not assembled. That needs metaSPAdes or MEGAHIT,
  which this tool does not wrap.
