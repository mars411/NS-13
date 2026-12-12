<p align="center"><img src=".github/ns13-banner-v3.png" alt="NS-13: Sub-Surface System // Baystation" width="100%"></p>

## NS-13: Nanotrasen Submarine

A deep-sea survival simulator built on a fork of Baystation 12. The planet **Aqua-Prime** is an ancient ocean with almost no land left (only a few rocky atolls), and on the seabed NanoTrasen mines hydrothermal nodules rich in uranium, thorium and caesium. Subs of the **NS** class are stamped out on a conveyor because the earlier ones keep getting lost: the name NS-13 says it all. Fragile space electronics die in the deep, so the subs run on a pressurized water reactor, a steam turbine, lead batteries and mechanical relays. The Skrell turned the program down, and the rule on board is "nobody is coming".

More: [reactor and turbine](code/game/machinery/submarine/README.md) (in Russian). The design document (GDD) and the lore are kept by the project author.

---

# Baystation
[Website/Wiki](https://baystation.xyz) &nbsp; &nbsp; [Discord](https://baystation.xyz/discord) &nbsp; &nbsp; [DMDoc](https://dmdoc.baystation.xyz) &nbsp; &nbsp; [Code (here!)](https://baystation.xyz/github)

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3.0-orange.svg)](https://opensource.org/licenses/AGPL-3.0)
[![Last Commit](https://img.shields.io/github/last-commit/Baystation12/Baystation12)](https://img.shields.io/github/last-commit/Baystation12/Baystation12/dev)
![Discord](https://img.shields.io/discord/104289531796131840?label=discord&color=5865f2&link=https%3A%2F%2Fbaystation.xyz%2Fdiscord)
\
[![CI Status](https://github.com/baystation12/baystation12/workflows/Run%20Tests/badge.svg)](https://github.com/Baystation12/Baystation12/actions/workflows/test.yml)
[![CodeQL](https://github.com/baystation12/baystation12/workflows/CodeQL/badge.svg)](https://github.com/Baystation12/Baystation12/actions/workflows/codeql-analysis.yml)
[![CodeFactor](https://www.codefactor.io/repository/github/baystation12/baystation12/badge)](https://www.codefactor.io/repository/github/baystation12/baystation12)

---

### LICENSE

Source code authored since `1420675200 +0000` (that is, the UTC start of `2015 January 8th`) is made available under **AGPL 3** terms as stated in [/LICENSE](/LICENSE).

Source code authored *before* the above is available under **GPL 3** terms as stated in [/docs/gpl-3.0.txt](/docs/gpl-3.0.txt).

For our purposes, the difference between these two licenses is that the AGPL requires you to make your source code available if you are hosting a game that uses Baystation source code in **any** way. The GPL instead allows you to (usually) remain closed source.

Unless otherwise indicated, non-code sources (images, sound, etc.) are available under **CC-3-BY-SA** terms as stated in [/docs/cc3-by-sa.txt](/docs/cc3-by-sa.txt).

---

### CONTRIBUTING & SECURITY

**Do not post peanut gallery comments in pull requests and issues.**
\
If your comment does not relate to reproducing an issue, code quality, or architecture, this probably applies.

See the **Code of Conduct** ([/docs/CODE_OF_CONDUCT.md](/docs/CODE_OF_CONDUCT.md)) for our expectations on interacting with or providing feedback to other contributors and users.

See the **Security Policy** ([/docs/SECURITY.md](/docs/SECURITY.md)) for how to tell us about vulnerabilities and other security problems.

**AI disclosure.**
\
<a href="https://www.aihonestybadge.com"><img src="docs/ai-assisted-badge.png" alt="AI Assisted" width="226"></a>
\
This is **NS-13**, a fork of Baystation12. The Baystation12 code and assets it is built on were written by people before this fork. The NS-13 additions (the submarine reactor, the turbine, the pressure hatch, the reactor test map and their documentation) are written by an AI coding assistant (Claude, by Anthropic) while the project author directs the design, makes the decisions and tests every change in the game. Honesty label: [AI Assisted](https://www.aihonestybadge.com) (the badge above).
\
Upstream Baystation12 states that generative AI is not welcome in its repository, so do not send NS-13 code there.

---

### DOWNLOADING & INSTALLING

For regular use, see the **Installation Guide** ([/docs/installation.md](/docs/installation.md)) for instructions on obtaining, installing, updating, and running this project.

Some people come here with the aim of starting a closed source Space Station 13 project. That will be challenging - the code you can use for that is antiquated. Please read the License section if you skipped it. If that doesn't deter you, the [last-gpl-commit](https://github.com/Baystation12/Baystation12/releases/tag/last-gpl-commit) tag is where to begin. You will need [BYOND 507](https://www.byond.com/download/build/507/).
