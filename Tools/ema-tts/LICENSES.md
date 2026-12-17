# Licenses: EMA Lightning TTS files

| What | Where | License | Commercial use |
|---|---|---|---|
| EMA Lightning weights (ema.pt, decoder.pt), by canberkkkkkk | https://huggingface.co/canberkkkkkk/ema-lightning | Apache-2.0 (model card: `license: apache-2.0`) | Yes. Training data is fully synthetic (voices designed with VoxCPM2, no real speaker). |
| ONNX conversion (`text.onnx`, `sound.onnx`, `decoder.onnx`, `meta.json`), by ozcancelik | https://huggingface.co/ozcancelik/ema-lightning-onnx | Apache-2.0 (model card: `license: apache-2.0`, LICENSE + NOTICE in repo) | Yes, keep the NOTICE below |
| `normalizer.wasm`: normalizer-tr by Erdem Tuna @ d0bc1bc6523faa4f6257642190bb723b7f4274a5, compiled to wasm by ozcancelik | https://github.com/erdemtuna/normalizer-tr | Apache-2.0. The binary also contains Rust crates under MIT / Apache-2.0 / Unlicense / Zlib (see third-party notices below) | Yes |
| `reference_infer.py` | this repo | Port of `web/tts.js` (Apache-2.0), itself a port of the ema-lightning Python package (Apache-2.0, https://github.com/canberk7/ema-lightning) | Yes |

To ship in the app: show the Apache-2.0 attribution (e.g. in an "Acknowledgements" screen or Settings.bundle) and
keep the NOTICE text.

## NOTICE (ozcancelik/ema-lightning-onnx)

```
ema-lightning-onnx
Licensed under the Apache License, Version 2.0 (see LICENSE).

This repository redistributes, in modified form, works by others:

- EMA Lightning model weights (ema.pt, decoder.pt) by canberkkkkkk, Apache-2.0.
  https://huggingface.co/canberkkkkkk/ema-lightning
  Modifications: converted to ONNX and split into text, sound and decoder graphs
  (*.onnx); fp16/sound.onnx is an fp16 conversion of the sound graph. The scripts
  that do this are in export/.

- normalizer-tr by Erdem Tuna, Apache-2.0, at commit d0bc1bc6523faa4f6257642190bb723b7f4274a5.
  https://github.com/erdemtuna/normalizer-tr
  Modifications: compiled to WebAssembly (normalizer.wasm) behind a small C ABI
  (alloc, dealloc, normalize, result_ptr, result_len) using the "fallback" ambiguity policy.
  The source of the wrapper is in normalizer-wasm/. The binary also contains its Rust
  dependencies and the Rust standard library; their notices are in
  licenses/normalizer-tr-THIRD_PARTY_NOTICES.md.

web/tts.js reimplements text handling, chunking and the frame timeline of the ema-lightning
Python package (Apache-2.0, https://github.com/canberk7/ema-lightning) in JavaScript.
```

## normalizer-tr third-party notices

### Third-party notices

The Apache-2.0 package license applies to owned code and independently authored
tables. It does not replace third-party rights. Dependencies are obtained by
Cargo, not vendored in the package; retain their licenses and notices when
redistributing them or a binary. Upstream manifests/archives are authoritative.
No GPL/LGPL normalizer source, eSpeak rules, num2words code, bulk dictionaries,
or remote model assets are included.

#### Runtime and optional dependencies

Fallback data and source rendering incorporate parts of Canberk Aslan's
Apache-2.0 contribution in PR #1, head
`0a5de68286cacc4f95c754f519899d15fc2c5e73`, under this repository's Apache-2.0
license. Source: https://github.com/erdemtuna/normalizer-tr/pull/1.

The separate local Python companion adds PyO3 0.29.3 (MIT OR Apache-2.0), its
same-version build/FFI/macro packages, heck 0.5.0 (MIT OR Apache-2.0),
target-lexicon 0.13.5 (Apache-2.0 WITH LLVM-exception), and portable-atomic 1.15.0
(Apache-2.0 OR MIT). These are not core normalizer dependencies. Maturin 1.15.0
is build tooling under MIT OR Apache-2.0. The wheel retains owned license and
third-party notices; upstream licenses for compiled Rust dependencies are
included separately under its license assets.

Release wheels also retain the Rust 1.99.0 standard-library MIT/Apache license
texts and the toolchain's `COPYRIGHT-library.html` notices under
`licenses/rust-std-1.99.0/`. Those upstream terms are separate from our owned
Apache-2.0 source. These binary redistribution assets are not core dependencies.

| Package | Locked version | Declared license |
|---|---|---|
| regex | 1.13.1 | MIT OR Apache-2.0 |
| regex-automata | 0.4.18 | MIT OR Apache-2.0 |
| regex-syntax | 0.8.11 | MIT OR Apache-2.0 |
| aho-corasick | 1.1.5 | Unlicense OR MIT |
| memchr | 2.8.3 | Unlicense OR MIT |
| unicode-normalization | 0.1.25 | MIT OR Apache-2.0 |
| tinyvec | 1.13.3 | Zlib OR Apache-2.0 OR MIT |
| unicode-segmentation | 1.13.3 | MIT OR Apache-2.0 |
| serde / serde_core / serde_derive (optional) | 1.0.229 | MIT OR Apache-2.0 |
| proc-macro2 (optional derive tooling) | 1.0.107 | MIT OR Apache-2.0 |
| quote (optional derive tooling) | 1.0.47 | MIT OR Apache-2.0 |
| syn (derive tooling) | 3.0.6 | MIT OR Apache-2.0 |
| unicode-ident (derive tooling) | 1.0.26 | (MIT OR Apache-2.0) AND Unicode-3.0 |

#### Development / target-specific lockfile dependencies

Reviewed from Cargo metadata on 2026-10-01. These are not normalizer runtime
services. MIT/Apache expressions in older upstream metadata use `/` as their
dual-license separator; the expressions below retain the upstream wording.

| Package | Locked version | Declared license |
|---|---|---|
| proptest | 1.11.0 | MIT OR Apache-2.0 |
| serde_json | 1.0.151 | MIT OR Apache-2.0 |
| autocfg | 1.5.1 | Apache-2.0 OR MIT |
| bit-set / bit-vec | 0.8.0 | Apache-2.0 OR MIT |
| bitflags | 2.13.2 | MIT OR Apache-2.0 |
| cfg-if | 1.0.5 | MIT OR Apache-2.0 |
| errno | 0.3.14 | MIT OR Apache-2.0 |
| fastrand | 2.5.0 | Apache-2.0 OR MIT |
| fnv | 1.0.7 | Apache-2.0 / MIT |
| getrandom | 0.3.4 / 0.4.3 | MIT OR Apache-2.0 |
| itoa | 1.0.18 | MIT OR Apache-2.0 |
| libc | 0.2.189 | MIT OR Apache-2.0 |
| linux-raw-sys | 0.12.1 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT |
| num-traits | 0.2.19 | MIT OR Apache-2.0 |
| once_cell | 1.21.4 | MIT OR Apache-2.0 |
| ppv-lite86 | 0.2.21 | MIT OR Apache-2.0 |
| quick-error | 1.2.3 | MIT/Apache-2.0 |
| r-efi | 5.3.0 / 6.0.0 | MIT OR Apache-2.0 OR LGPL-2.1-or-later |
| rand | 0.9.5 | MIT OR Apache-2.0 |
| rand_chacha | 0.9.0 | MIT OR Apache-2.0 |
| rand_core | 0.9.5 | MIT OR Apache-2.0 |
| rand_xorshift | 0.4.0 | MIT OR Apache-2.0 |
| rustix | 1.1.5 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT |
| rusty-fork | 0.3.1 | MIT/Apache-2.0 |
| syn | 2.0.119 | MIT OR Apache-2.0 |
| tempfile | 3.27.0 | MIT OR Apache-2.0 |
| unarray | 0.1.4 | MIT OR Apache-2.0 |
| wait-timeout | 0.2.1 | MIT/Apache-2.0 |
| wasip2 | 1.0.4+wasi-0.2.12 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT |
| windows-link | 0.2.1 | MIT OR Apache-2.0 |
| windows-sys | 0.61.2 | MIT OR Apache-2.0 |
| wit-bindgen | 0.57.1 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT |
| zerocopy / zerocopy-derive | 0.8.59 | BSD-2-Clause OR Apache-2.0 OR MIT |
| zmij | 1.0.23 | MIT |

The alternate permissive MIT/Apache terms are available for r-efi; its optional
LGPL alternative does not make our owned source LGPL. This table is an inventory,
not legal advice or permission to strip upstream attribution.

Locked graph advisory review: `cargo-audit` against RustSec snapshot
`3461c0d8f85d084552dd999c58d97c7123a9e0fd`, updated 2026-10-01, reported
zero known vulnerabilities and no informational warnings for 54 lockfile
packages. This is point-in-time evidence, not a guarantee of future safety.
The checker/cache are local development artifacts and are not packaged.

#### Unicode / CLDR reference notice

Turkish numeral behavior was cross-checked against CLDR release-48
`common/rbnf/tr.xml` (Copyright 1991-2025 Unicode, Inc.). No RBNF engine/rules file
is bundled. Retain this notice for the reference/derived linguistic data and
Unicode-licensed dependency data. Asset provenance is in
`src/data/provenance.md`.

UNICODE LICENSE V3

COPYRIGHT AND PERMISSION NOTICE

Copyright © 1991-2026 Unicode, Inc.

NOTICE TO USER: Carefully read the following legal agreement. BY
DOWNLOADING, INSTALLING, COPYING OR OTHERWISE USING DATA FILES, AND/OR
SOFTWARE, YOU UNEQUIVOCALLY ACCEPT, AND AGREE TO BE BOUND BY, ALL OF THE
TERMS AND CONDITIONS OF THIS AGREEMENT. IF YOU DO NOT AGREE, DO NOT
DOWNLOAD, INSTALL, COPY, DISTRIBUTE OR USE THE DATA FILES OR SOFTWARE.

Permission is hereby granted, free of charge, to any person obtaining a
copy of data files and any associated documentation (the "Data Files") or
software and any associated documentation (the "Software") to deal in the
Data Files or Software without restriction, including without limitation
the rights to use, copy, modify, merge, publish, distribute, and/or sell
copies of the Data Files or Software, and to permit persons to whom the
Data Files or Software are furnished to do so, provided that either (a)
this copyright and permission notice appear with all copies of the Data
Files or Software, or (b) this copyright and permission notice appear in
associated Documentation.

THE DATA FILES AND SOFTWARE ARE PROVIDED "AS IS", WITHOUT WARRANTY OF ANY
KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF
THIRD PARTY RIGHTS.

IN NO EVENT SHALL THE COPYRIGHT HOLDER OR HOLDERS INCLUDED IN THIS NOTICE
BE LIABLE FOR ANY CLAIM, OR ANY SPECIAL INDIRECT OR CONSEQUENTIAL DAMAGES,
OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS,
WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION,
ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THE DATA
FILES OR SOFTWARE.

Except as contained in this notice, the name of a copyright holder shall
not be used in advertising or otherwise to promote the sale, use or other
dealings in these Data Files or Software without prior written
authorization of the copyright holder.

## Apache License 2.0 (full text, from ozcancelik/ema-lightning-onnx/LICENSE)

```
                                 Apache License
                           Version 2.0, January 2004
                        http://www.apache.org/licenses/

   TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION

   1. Definitions.

      "License" shall mean the terms and conditions for use, reproduction,
      and distribution as defined by Sections 1 through 9 of this document.

      "Licensor" shall mean the copyright owner or entity authorized by
      the copyright owner that is granting the License.

      "Legal Entity" shall mean the union of the acting entity and all
      other entities that control, are controlled by, or are under common
      control with that entity. For the purposes of this definition,
      "control" means (i) the power, direct or indirect, to cause the
      direction or management of such entity, whether by contract or
      otherwise, or (ii) ownership of fifty percent (50%) or more of the
      outstanding shares, or (iii) beneficial ownership of such entity.

      "You" (or "Your") shall mean an individual or Legal Entity
      exercising permissions granted by this License.

      "Source" form shall mean the preferred form for making modifications,
      including but not limited to software source code, documentation
      source, and configuration files.

      "Object" form shall mean any form resulting from mechanical
      transformation or translation of a Source form, including but
      not limited to compiled object code, generated documentation,
      and conversions to other media types.

      "Work" shall mean the work of authorship, whether in Source or
      Object form, made available under the License, as indicated by a
      copyright notice that is included in or attached to the work
      (an example is provided in the Appendix below).

      "Derivative Works" shall mean any work, whether in Source or Object
      form, that is based on (or derived from) the Work and for which the
      editorial revisions, annotations, elaborations, or other modifications
      represent, as a whole, an original work of authorship. For the purposes
      of this License, Derivative Works shall not include works that remain
      separable from, or merely link (or bind by name) to the interfaces of,
      the Work and Derivative Works thereof.

      "Contribution" shall mean any work of authorship, including
      the original version of the Work and any modifications or additions
      to that Work or Derivative Works thereof, that is intentionally
      submitted to Licensor for inclusion in the Work by the copyright owner
      or by an individual or Legal Entity authorized to submit on behalf of
      the copyright owner. For the purposes of this definition, "submitted"
      means any form of electronic, verbal, or written communication sent
      to the Licensor or its representatives, including but not limited to
      communication on electronic mailing lists, source code control systems,
      and issue tracking systems that are managed by, or on behalf of, the
      Licensor for the purpose of discussing and improving the Work, but
      excluding communication that is conspicuously marked or otherwise
      designated in writing by the copyright owner as "Not a Contribution."

      "Contributor" shall mean Licensor and any individual or Legal Entity
      on behalf of whom a Contribution has been received by Licensor and
      subsequently incorporated within the Work.

   2. Grant of Copyright License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      copyright license to reproduce, prepare Derivative Works of,
      publicly display, publicly perform, sublicense, and distribute the
      Work and such Derivative Works in Source or Object form.

   3. Grant of Patent License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      (except as stated in this section) patent license to make, have made,
      use, offer to sell, sell, import, and otherwise transfer the Work,
      where such license applies only to those patent claims licensable
      by such Contributor that are necessarily infringed by their
      Contribution(s) alone or by combination of their Contribution(s)
      with the Work to which such Contribution(s) was submitted. If You
      institute patent litigation against any entity (including a
      cross-claim or counterclaim in a lawsuit) alleging that the Work
      or a Contribution incorporated within the Work constitutes direct
      or contributory patent infringement, then any patent licenses
      granted to You under this License for that Work shall terminate
      as of the date such litigation is filed.

   4. Redistribution. You may reproduce and distribute copies of the
      Work or Derivative Works thereof in any medium, with or without
      modifications, and in Source or Object form, provided that You
      meet the following conditions:

      (a) You must give any other recipients of the Work or
          Derivative Works a copy of this License; and

      (b) You must cause any modified files to carry prominent notices
          stating that You changed the files; and

      (c) You must retain, in the Source form of any Derivative Works
          that You distribute, all copyright, patent, trademark, and
          attribution notices from the Source form of the Work,
          excluding those notices that do not pertain to any part of
          the Derivative Works; and

      (d) If the Work includes a "NOTICE" text file as part of its
          distribution, then any Derivative Works that You distribute must
          include a readable copy of the attribution notices contained
          within such NOTICE file, excluding those notices that do not
          pertain to any part of the Derivative Works, in at least one
          of the following places: within a NOTICE text file distributed
          as part of the Derivative Works; within the Source form or
          documentation, if provided along with the Derivative Works; or,
          within a display generated by the Derivative Works, if and
          wherever such third-party notices normally appear. The contents
          of the NOTICE file are for informational purposes only and
          do not modify the License. You may add Your own attribution
          notices within Derivative Works that You distribute, alongside
          or as an addendum to the NOTICE text from the Work, provided
          that such additional attribution notices cannot be construed
          as modifying the License.

      You may add Your own copyright statement to Your modifications and
      may provide additional or different license terms and conditions
      for use, reproduction, or distribution of Your modifications, or
      for any such Derivative Works as a whole, provided Your use,
      reproduction, and distribution of the Work otherwise complies with
      the conditions stated in this License.

   5. Submission of Contributions. Unless You explicitly state otherwise,
      any Contribution intentionally submitted for inclusion in the Work
      by You to the Licensor shall be under the terms and conditions of
      this License, without any additional terms or conditions.
      Notwithstanding the above, nothing herein shall supersede or modify
      the terms of any separate license agreement you may have executed
      with Licensor regarding such Contributions.

   6. Trademarks. This License does not grant permission to use the trade
      names, trademarks, service marks, or product names of the Licensor,
      except as required for reasonable and customary use in describing the
      origin of the Work and reproducing the content of the NOTICE file.

   7. Disclaimer of Warranty. Unless required by applicable law or
      agreed to in writing, Licensor provides the Work (and each
      Contributor provides its Contributions) on an "AS IS" BASIS,
      WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or
      implied, including, without limitation, any warranties or conditions
      of TITLE, NON-INFRINGEMENT, MERCHANTABILITY, or FITNESS FOR A
      PARTICULAR PURPOSE. You are solely responsible for determining the
      appropriateness of using or redistributing the Work and assume any
      risks associated with Your exercise of permissions under this License.

   8. Limitation of Liability. In no event and under no legal theory,
      whether in tort (including negligence), contract, or otherwise,
      unless required by applicable law (such as deliberate and grossly
      negligent acts) or agreed to in writing, shall any Contributor be
      liable to You for damages, including any direct, indirect, special,
      incidental, or consequential damages of any character arising as a
      result of this License or out of the use or inability to use the
      Work (including but not limited to damages for loss of goodwill,
      work stoppage, computer failure or malfunction, or any and all
      other commercial damages or losses), even if such Contributor
      has been advised of the possibility of such damages.

   9. Accepting Warranty or Additional Liability. While redistributing
      the Work or Derivative Works thereof, You may choose to offer,
      and charge a fee for, acceptance of support, warranty, indemnity,
      or other liability obligations and/or rights consistent with this
      License. However, in accepting such obligations, You may act only
      on Your own behalf and on Your sole responsibility, not on behalf
      of any other Contributor, and only if You agree to indemnify,
      defend, and hold each Contributor harmless for any liability
      incurred by, or claims asserted against, such Contributor by reason
      of your accepting any such warranty or additional liability.

   END OF TERMS AND CONDITIONS

   APPENDIX: How to apply the Apache License to your work.

      To apply the Apache License to your work, attach the following
      boilerplate notice, with the fields enclosed by brackets "[]"
      replaced with your own identifying information. (Don't include
      the brackets!) The text should be enclosed in the appropriate
      comment syntax for the file format. We also recommend that a
      file or class name and description of purpose be included on the
      same "printed page" as the copyright notice for easier
      identification within third-party archives.

   Copyright [yyyy] [name of copyright owner]

   Licensed under the Apache License, Version 2.0 (the "License");
   you may not use this file except in compliance with the License.
   You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

   Unless required by applicable law or agreed to in writing, software
   distributed under the License is distributed on an "AS IS" BASIS,
   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
   See the License for the specific language governing permissions and
   limitations under the License.
```
