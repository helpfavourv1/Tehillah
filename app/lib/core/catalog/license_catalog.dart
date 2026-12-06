import 'package:tehillah/core/models/license_notice.dart';

/// Notices for the scripture texts, the fonts and the icons, shown verbatim on
/// the Licenses screen. The scripture entries are the notice files that ship
/// beside each Bible pack (website/scripture/notices), copied by a script so
/// the wording is never retyped.
abstract final class LicenseCatalog {
  static const List<LicenseNotice> all = <LicenseNotice>[
    LicenseNotice(
      id: 'scripture.en',
      title: '''Berean Standard Bible (BSB)''',
      license: '''Public domain''',
      attribution: '''Berean Standard Bible (BSB)

Berean Standard Bible. The text is dedicated to the public domain.

Source: eBible.org, through the open-bibles collection (github.com/seven1m/open-bibles), file eng-bsb.usfx.xml.

Changes made by this app: spacing before punctuation removed. No wording changed.''',
      link: 'https://ebible.org/eng-bsb/',
    ),
    LicenseNotice(
      id: 'scripture.es',
      title: '''Reina-Valera 1909 (RV1909)''',
      license: '''Public domain''',
      attribution: '''Reina-Valera 1909 (RV1909)

Reina-Valera 1909. Public domain.

Source: eBible.org, through the open-bibles collection (github.com/seven1m/open-bibles), file spa-rv1909.usfx.xml.

Changes made by this app: none to the wording.''',
    ),
    LicenseNotice(
      id: 'scripture.fr',
      title: '''Louis Segond 1910 (LSG)''',
      license: '''Public domain''',
      attribution: '''Louis Segond 1910 (LSG)

Louis Segond. Public Domain. 1910. Updated 2011 by Moon Sun Kim, 2012 by E. Canales. Updated 2024 to p.sfm.

Source: github.com/BibleCorps/FRA-B-LSG1910-PD-UBS.

Changes made by this app: one verse number corrected in Psalm 119 where the source tagged it as verse 11 followed by the text of verse 115.''',
    ),
    LicenseNotice(
      id: 'scripture.de',
      title: '''Lutherbibel 1912''',
      license: '''Public domain''',
      attribution: '''Lutherbibel 1912

Lutherbibel 1912. The source file states: We believe that this Bible is found in the Public Domain.

Source: eBible.org, through the open-bibles collection (github.com/seven1m/open-bibles), file deu-luther1912.osis.xml.

Changes made by this app: spacing before punctuation removed. No wording changed.''',
    ),
    LicenseNotice(
      id: 'scripture.pt_BR',
      title: '''Bíblia Livre (BLIVRE)''',
      license: '''CC BY 4.0 Brasil''',
      attribution: '''Bíblia Livre (BLIVRE)

Bíblia Livre (BLIVRE), Copyright © 2018 Diego Santos, Mario Sérgio e Marco Teles, http://sites.google.com/site/biblialivre/. Licença Creative Commons Atribuição 4.0 Brasil (http://creativecommons.org/licenses/by/4.0/br/).

Source: eBible.org (porbr2018), through github.com/midvash/bible-data.

Changes made by this app: spacing before punctuation removed. No wording changed.''',
    ),
    LicenseNotice(
      id: 'scripture.ar',
      title: '''Smith and Van Dyck (SVD)''',
      license: '''Public domain''',
      attribution: '''Smith and Van Dyck (SVD)

Arabic Smith and Van Dyck Bible. Public domain.

Source: eBible.org (arb-vd), through github.com/midvash/bible-data.

Changes made by this app: none to the wording.''',
    ),
    LicenseNotice(
      id: 'scripture.hi',
      title: '''Indian Revised Version, Hindi (IRV)''',
      license: '''CC BY-SA 4.0''',
      attribution: '''Indian Revised Version, Hindi (IRV)

Indian Revised Version Hindi, © 2017–2019 Bridge Connectivity Solutions (BCS). Licensed under Creative Commons Attribution-ShareAlike 4.0 International (http://creativecommons.org/licenses/by-sa/4.0/).

Original work available at http://www.freebiblesindia.in

Source: github.com/FreeBiblesIndia/Hindi_Bible. This notice does not suggest that FreeBibles India endorses this app.

Changes made by this app: footnotes, headings and cross-reference notes removed; verses reformatted into this app's pack format. This adapted pack is shared under the same licence, CC BY-SA 4.0.''',
    ),
    LicenseNotice(
      id: 'scripture.ja',
      title: '''Kougo-yaku (Japanese Colloquial Bible)''',
      license: '''Public domain''',
      attribution: '''Kougo-yaku (Japanese Colloquial Bible)

Japanese Kougo (Colloquial) Bible, 1954/55. Listed as public domain by the open-bibles collection.

Source: github.com/seven1m/open-bibles, file jpn-kougo.osis.xml.

Changes made by this app: one stray brace character removed in 2 Samuel 19:32.''',
    ),
    LicenseNotice(
      id: 'scripture.ko',
      title: '''Korean Revised Version (KRV 1961)''',
      license: '''Public domain''',
      attribution: '''Korean Revised Version (KRV 1961)

Korean Revised Version © Korean Bible Society 1961. Public Domain: the Korean Bible Society records that economic copyright expired on December 31, 2011.

Source: github.com/seven1m/open-bibles, file kor-korean.osis.xml.

Changes made by this app: none to the wording.''',
    ),
    LicenseNotice(
      id: 'scripture.zh_Hans',
      title: '''Chinese Union Version, Simplified (CUV)''',
      license: '''Public domain''',
      attribution: '''Chinese Union Version, Simplified (CUV)

Chinese Union Version, Simplified. Public domain.

Source: eBible.org, through the open-bibles collection (github.com/seven1m/open-bibles), file chi-cuv-simp.usfx.xml.

Changes made by this app: none to the wording.''',
    ),
    LicenseNotice(
      id: 'scripture.he',
      title: '''Westminster Leningrad Codex and Modern Hebrew Bible''',
      license: '''Public domain (WLC and Delitzsch)''',
      attribution: '''Westminster Leningrad Codex and Modern Hebrew Bible

Old Testament: Westminster Leningrad Codex (WLC), through github.com/midvash/bible-data, with vowel points and without cantillation marks as supplied by that source.

New Testament: Modern Hebrew Bible (Delitzsch), public domain, from eBible.org through github.com/scrollmapper/bible_databases (HebModern.json).

Changes made by this app: spacing before the sof pasuq removed; merged-verse markers removed and the blank second verse of a merged pair left empty.''',
    ),
    LicenseNotice(
      id: 'font.inter',
      title: '''Inter''',
      license: '''SIL Open Font License 1.1''',
      attribution: '''Inter
Copyright 2020 The Inter Project Authors (https://github.com/rsms/inter)

This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
https://scripts.sil.org/OFL


-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
-----------------------------------------------------------

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded, 
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the corresponding
Copyright Holder. This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to promote, endorse or advertise any
Modified Version, except to acknowledge the contribution(s) of the
Copyright Holder(s) and the Author(s) or with their explicit written
permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM
OTHER DEALINGS IN THE FONT SOFTWARE.''',
      link: 'https://github.com/rsms/inter',
    ),
    LicenseNotice(
      id: 'font.sourcesans3',
      title: '''Source Sans 3''',
      license: '''SIL Open Font License 1.1''',
      attribution: '''Source Sans 3 (the bundled 'Tehillah Reading Sans' files are Latin subsets of Source Sans 3 with the family name changed, as the license requires for modified versions)

Copyright 2010-2020 Adobe (http://www.adobe.com/), with Reserved Font Name 'Source'. All Rights Reserved. Source is a trademark of Adobe in the United States and/or other countries.

This Font Software is licensed under the SIL Open Font License, Version 1.1.

This license is copied below, and is also available with a FAQ at: http://scripts.sil.org/OFL


-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
-----------------------------------------------------------

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded, 
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the corresponding
Copyright Holder. This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to promote, endorse or advertise any
Modified Version, except to acknowledge the contribution(s) of the
Copyright Holder(s) and the Author(s) or with their explicit written
permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM
OTHER DEALINGS IN THE FONT SOFTWARE.''',
      link: 'https://github.com/adobe-fonts/source-sans',
    ),
    LicenseNotice(
      id: 'icons.phosphor',
      title: '''Phosphor Icons''',
      license: '''MIT License''',
      attribution: '''MIT License

Copyright (c) 2020-2021 Phosphor Icons

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.''',
      link: 'https://phosphoricons.com',
    ),
    LicenseNotice(
      id: 'models.player',
      title: '''Goalkeeper Stylized - Rig and Animation''',
      license: '''CC BY 4.0''',
      attribution: '''"Goalkeeper Stylized - Rig and Animation" (https://skfb.ly/pxK86) by P-Vi.Art is licensed under Creative Commons Attribution (http://creativecommons.org/licenses/by/4.0/).

Changes made by this app: new animations applied, kit textures repainted, club and brand marks removed.''',
      link: 'https://skfb.ly/pxK86',
    ),
    LicenseNotice(
      id: 'models.stadium',
      title: '''Eden Arena''',
      license: '''CC BY 4.0''',
      attribution: '''"Eden Arena" (https://skfb.ly/6SnEU) by Karpulya is licensed under Creative Commons Attribution (http://creativecommons.org/licenses/by/4.0/).

Changes made by this app: the pitch was removed and the model was re-aligned and re-textured for the game.''',
      link: 'https://skfb.ly/6SnEU',
    ),
  ];
}
