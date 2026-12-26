# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * White-box tests of osiris.j: jennifer test src/osiris_test.j
 *
 * ANALYSIS is laid out as OSIRIS 2.16's analysis writes a report
 * (`STRLCAnalysisSM.cpp`, `CoreBioComponentSM.cpp`, `GeneticsSM.cpp`,
 * `ChannelDataSM.cpp`, `DataSignalSM.cpp` in OSIRIS's sources, which
 * indent with tabs, here two spaces), with
 * invented values and the lab and standard settings cut short: a ladder,
 * a sample with a pull-up artifact, a stutter peak and an off-ladder
 * allele, a negative control, folder notices. EDITED has what the review
 * window adds when it saves an `.oer`: an XML declaration, a replaced and
 * a disabled call, notes, a call's own notices, old messages.
 */
use binary;
use testing;

def const ANALYSIS as string init '<OsirisAnalysisReport>
  <Version>2.16 for Linux</Version>
  <FullVersion>OSIRIS 2.16 for Linux</FullVersion>
  <MsgBookBuildTime>1700000000</MsgBookBuildTime>
  <Heading>
    <FileName>/data/run1/run1.oar</FileName>
    <CreationTime>1764000000</CreationTime>
    <CommandLine>
      <argv>/opt/osiris/TestAnalysisDirectoryLC</argv>
    </CommandLine>
    <LabSettings><Info><Name>Test Lab</Name></Info></LabSettings>
    <StandardSettings><Name>Standard</Name></StandardSettings>
    <RuntimeSettings>
      <inputDirectory>/data/run1</inputDirectory>
      <outputDirectory>/data/run1</outputDirectory>
      <kit>TestKit</kit>
      <ls>ILS500</ls>
      <minRFUsample>150</minRFUsample>
      <minRFUILS>150</minRFUILS>
      <minRFUladder>150</minRFUladder>
      <minRFUinterlocus>150</minRFUinterlocus>
      <minRFUladderInterlocus>150</minRFUladderInterlocus>
      <minRFUsampleDetection>150</minRFUsampleDetection>
      <DataAnalyzed>true</DataAnalyzed>
    </RuntimeSettings>
    <MarkerSet>TestKit</MarkerSet>
    <ILSchannelNr>4</ILSchannelNr>
    <Channel>
      <ChannelNr>1</ChannelNr>
      <LocusName>D3S1358</LocusName>
      <LocusName>vWA</LocusName>
    </Channel>
    <Channel>
      <ChannelNr>2</ChannelNr>
      <LocusName>AMEL</LocusName>
      <LocusName>TH01</LocusName>
    </Channel>
    <Channel>
      <ChannelNr>3</ChannelNr>
      <LocusName>FGA</LocusName>
    </Channel>
  </Heading>
  <Table>
    <Sample>
      <Name>A01_Ladder</Name>
      <SampleName>Ladder</SampleName>
      <Comment></Comment>
      <RunStart>2026-11-20 09:12:44</RunStart>
      <Type>Ladder</Type>
      <Info>
        <MaxLinearPullup>0</MaxLinearPullup>
      </Info>
      <ChannelAlerts>
      </ChannelAlerts>
      <Locus>
        <LocusName>D3S1358</LocusName>
        <Allele>
          <Id>11</Id>
          <Name>12</Name>
          <BPS>111.02</BPS>
          <RFU>2210</RFU>
          <PullupHeightCorrection>0</PullupHeightCorrection>
          <PullupCorrectedHeight>2210</PullupCorrectedHeight>
          <meanbps>111.02</meanbps>
          <PeakArea>18011.5</PeakArea>
          <Width>0.41</Width>
          <Time>2011.4</Time>
          <Fit>0.998</Fit>
          <OffLadder>false</OffLadder>
        </Allele>
      </Locus>
    </Sample>
    <Sample>
      <Name>B01_S1</Name>
      <SampleName>S1</SampleName>
      <Comment>casework-free test</Comment>
      <RunStart>2026-11-20 09:12:44</RunStart>
      <Type>Sample</Type>
      <Info>
        <MaxLinearPullup>0.02</MaxLinearPullup>
      </Info>
      <SampleAlerts>
        <MessageNumber>1</MessageNumber>
      </SampleAlerts>
      <ILSAlerts>
        <MessageNumber>2</MessageNumber>
      </ILSAlerts>
      <ChannelAlerts>
        <Channel>
          <ChannelNr>1</ChannelNr>
          <Artifact>
            <Id>207</Id>
            <Level>1</Level>
            <RFU>184</RFU>
            <PullupHeightCorrection>0</PullupHeightCorrection>
            <PullupCorrectedHeight>184</PullupCorrectedHeight>
            <meanbps>118.9</meanbps>
            <PeakArea>1302.25</PeakArea>
            <Width>0.39</Width>
            <Time>2101.25</Time>
            <Fit>0.97</Fit>
            <Label>Partial Pullup from Primary Channel 2&#10;' +
    'Signal is Possible Off-Ladder Allele</Label>
            <MessageNumber>4</MessageNumber>
            <MessageNumber>5</MessageNumber>
            <Allele>
              <Name>OL</Name>
              <OffLadder>true</OffLadder>
              <BPS>118.88</BPS>
              <Locus>D3S1358</Locus>
              <Location>0</Location>
            </Allele>
          </Artifact>
          <Artifact>
            <Id>212</Id>
            <Level>20</Level>
            <RFU>96</RFU>
            <meanbps>114.1</meanbps>
            <Time>2055</Time>
            <Label>Stutter with displacement(s):  -1</Label>
            <MessageNumber>6</MessageNumber>
            <Allele>
              <Name>14</Name>
              <OffLadder>false</OffLadder>
              <BPS>114.09</BPS>
              <Locus>D3S1358</Locus>
              <Location>0</Location>
            </Allele>
          </Artifact>
        </Channel>
        <Channel>
          <ChannelNr>2</ChannelNr>
          <MessageNumber>3</MessageNumber>
        </Channel>
      </ChannelAlerts>
      <Locus>
        <LocusName>D3S1358</LocusName>
        <LocusAlerts>
          <MessageNumber>7</MessageNumber>
        </LocusAlerts>
        <Allele>
          <Id>213</Id>
          <Name>15</Name>
          <BPS>118.31</BPS>
          <RFU>1523</RFU>
          <PullupHeightCorrection>0</PullupHeightCorrection>
          <PullupCorrectedHeight>1523</PullupCorrectedHeight>
          <meanbps>118.3</meanbps>
          <PeakArea>12011</PeakArea>
          <Width>0.4</Width>
          <Time>2098.5</Time>
          <Fit>0.996</Fit>
          <OffLadder>false</OffLadder>
        </Allele>
        <Allele>
          <Id>207</Id>
          <Name>OL</Name>
          <BPS>118.88</BPS>
          <RFU>184</RFU>
          <meanbps>118.9</meanbps>
          <PeakArea>1302.25</PeakArea>
          <Time>2101.25</Time>
          <Fit>0.97</Fit>
          <OffLadder>true</OffLadder>
        </Allele>
      </Locus>
      <Locus>
        <LocusName>vWA</LocusName>
        <Allele>
          <Id>230</Id>
          <Name>17</Name>
          <BPS>170.21</BPS>
          <RFU>988</RFU>
          <meanbps>170.2</meanbps>
          <PeakArea>7766</PeakArea>
          <Time>2741.75</Time>
          <Fit>0.99</Fit>
          <OffLadder>false</OffLadder>
          <Count>2</Count>
        </Allele>
      </Locus>
      <Locus>
        <LocusName>TH01</LocusName>
        <Allele>
          <Id>301</Id>
          <Name>9.3</Name>
          <BPS>186.05</BPS>
          <RFU>2967</RFU>
          <meanbps>186.05</meanbps>
          <PeakArea>23415</PeakArea>
          <Time>2930</Time>
          <Fit>0.999</Fit>
          <OffLadder>accepted</OffLadder>
        </Allele>
        <Allele>
          <Id>302</Id>
          <Name>6</Name>
          <BPS>174.3</BPS>
          <RFU>1001</RFU>
          <meanbps>174.32</meanbps>
          <PeakArea>8100</PeakArea>
          <Time>2790</Time>
          <Fit>0.99</Fit>
          <OffLadder>false</OffLadder>
        </Allele>
      </Locus>
      <Locus>
        <LocusName>AMEL</LocusName>
      </Locus>
    </Sample>
    <Sample>
      <Name>C01_Neg</Name>
      <SampleName>Neg</SampleName>
      <Comment></Comment>
      <RunStart>2026-11-20 09:12:44</RunStart>
      <Type>-Control</Type>
      <ChannelAlerts>
      </ChannelAlerts>
    </Sample>
  </Table>
  <DirectoryAlerts>
    <MessageNumber>8</MessageNumber>
  </DirectoryAlerts>
  <Messages>
    <Message>
      <MessageNumber>1</MessageNumber>
      <Text>AT LEAST ONE LOCUS MAY BE UNDER-AMPED</Text>
      <MsgName>smAtLeastOneLocusMayBeUnderAmped</MsgName>
    </Message>
    <Message>
      <MessageNumber>2</MessageNumber>
      <Text>ILS peaks fit size curve poorly</Text>
      <Hidden>false</Hidden>
      <Critical>false</Critical>
      <Enabled>true</Enabled>
      <DisplayExportInfo>false</DisplayExportInfo>
      <MsgName>smILSFitPoor</MsgName>
    </Message>
    <Message>
      <MessageNumber>3</MessageNumber>
      <Text>CHANNEL HAS RAISED BASELINE</Text>
      <MsgName>smChannelHasRaisedBaseline</MsgName>
    </Message>
    <Message>
      <MessageNumber>4</MessageNumber>
      <Text>Partial Pullup from Primary Channel 2</Text>
      <MsgName>smPullUp</MsgName>
    </Message>
    <Message>
      <MessageNumber>5</MessageNumber>
      <Text>Signal is Possible Off-Ladder Allele</Text>
      <MsgName>smAlleleOL</MsgName>
    </Message>
    <Message>
      <MessageNumber>6</MessageNumber>
      <Text>Stutter with displacement(s):  -1</Text>
      <Hidden>true</Hidden>
      <Enabled>false</Enabled>
      <MsgName>smStutter</MsgName>
    </Message>
    <Message>
      <MessageNumber>7</MessageNumber>
      <Text>HETEROZYGOUS IMBALANCE DETECTED**Peak Ratio = 12%</Text>
      <MsgName>smHeterozygousImbalance</MsgName>
    </Message>
    <Message>
      <MessageNumber>8</MessageNumber>
      <Text>No Positive Control Found</Text>
      <MsgName>smNoPosCtrlFound</MsgName>
    </Message>
  </Messages>
</OsirisAnalysisReport>
';

def const EDITED as string init '<?xml version="1.0" encoding="UTF-8"?>
<OsirisAnalysisReport>
  <Version>2.16 for Windows</Version>
  <Heading>
    <FileName>C:\run1\run1.oar</FileName>
    <NewFileName>C:\run1\run1.oer</NewFileName>
    <CreationTime>1764000000</CreationTime>
    <MarkerSet>TestKit</MarkerSet>
    <ILSchannelNr>4</ILSchannelNr>
    <Channel><ChannelNr>1</ChannelNr><ChannelName>6-FAM</ChannelName>' +
    '<LocusName>D3S1358</LocusName></Channel>
    <Channel><ChannelNr>2</ChannelNr><LocusName>AMEL</LocusName></Channel>
    <Channel><ChannelNr>3</ChannelNr></Channel>
  </Heading>
  <Table>
    <Sample>
      <Name>B01_S1</Name>
      <Type>Sample</Type>
      <Locus>
        <LocusName>D3S1358</LocusName>
        <Allele>
          <Id>213</Id><Name>15</Name><BPS>118.31</BPS><RFU>1523.4</RFU>
          <OffLadder>false</OffLadder><MessageNumber>9</MessageNumber><Update>1764100000</Update>
        </Allele>
        <Allele>
          <Id>207</Id><Name>OL</Name><BPS>118.88</BPS><RFU>184</RFU>
          <OffLadder>true</OffLadder><Disabled>true</Disabled>
        </Allele>
        <OldAllele>
          <Id>213</Id><Name>16</Name><BPS>118.31</BPS><RFU>1523</RFU>' +
    '<MessageNumber>3</MessageNumber>
        </OldAllele>
        <Notes><Text>call edited after review</Text><Update>1764100000</Update></Notes>
      </Locus>
      <SampleNotes><Text>re-run advised</Text></SampleNotes>
    </Sample>
  </Table>
  <Messages>
    <Message><MessageNumber>9</MessageNumber><Text>Allele edited by user</Text></Message>
    <OldMessage><MessageNumber>3</MessageNumber><Text>old</Text></OldMessage>
  </Messages>
</OsirisAnalysisReport>
';

/**
 * A report's bytes.
 *
 * @param s {string} the XML
 * @return {bytes} its UTF-8
 */
func oar(s as string) {
    return encoding.encode("utf-8", $s);
}

/**
 * ANALYSIS with one piece of text replaced.
 *
 * @param old {string} the text to replace, once
 * @param new {string} what replaces it
 * @return {bytes} the changed report
 */
func changed(old as string, new as string) {
    testing.assertEqual(strings.count(ANALYSIS, $old), 1);
    return oar(strings.replace(ANALYSIS, $old, $new));
}

func testHeading() {
    def r as Report init read(oar(ANALYSIS));
    testing.assertEqual(
        [$r.version, $r.fullVersion, $r.fileName, $r.kit, $r.ils],
        ["2.16 for Linux", "OSIRIS 2.16 for Linux", "/data/run1/run1.oar", "TestKit", "ILS500"]);
    testing.assertEqual([$r.creationTime, $r.ilsChannel], [1764000000, 4]);
    testing.assertEqual(
        $r.dyes,
        [
            Dye{number: 1, dye: "", loci: ["D3S1358", "vWA"]},
            Dye{number: 2, dye: "", loci: ["AMEL", "TH01"]},
            Dye{number: 3, dye: "", loci: ["FGA"]}
        ]);
    testing.assertEqual($r.notices, [8]);
    testing.assertEqual(len($r.samples), 3);
}

func testSamplesAndCalls() {
    def r as Report init read(oar(ANALYSIS));
    testing.assertEqual([$r.samples[0].type, $r.samples[2].type], ["Ladder", "-Control"]);
    def s as Sample init $r.samples[1];
    testing.assertEqual(
        [
            $s.name,
            $s.sampleName,
            $s.type,
            $s.runStart,
            $s.positiveControl,
            $s.notes
        ],
        ["B01_S1", "S1", "Sample", "2026-11-20 09:12:44", "", ""]);
    testing.assertEqual([$s.notices, $s.ilsNotices], [[1], [2]]);
    testing.assertEqual(len($s.loci), 4);
    def d3 as Locus init $s.loci[0];
    testing.assertEqual([$d3.name, $d3.notes], ["D3S1358", ""]);
    testing.assertEqual([$d3.notices, $d3.edited], [[7], []]);
    testing.assertEqual(
        $d3.alleles[0],
        Allele{
            id: 213,
            name: "15",
            sizeBp: 118.31,
            meanBp: 118.3,
            height: 1523,
            area: 12011.0,
            time: 2098.5,
            fit: 0.996,
            offLadder: "false",
            count: 1,
            disabled: false,
            interLocus: "",
            notices: []
        });
    testing.assertEqual([$d3.alleles[1].name, $d3.alleles[1].offLadder], ["OL", "true"]);
    testing.assertEqual($s.loci[1].alleles[0].count, 2);
    testing.assertEqual($s.loci[2].alleles[0].offLadder, "accepted");
    testing.assertEqual($s.loci[3].alleles, []);
    testing.assertEqual($r.samples[2].loci, []);
}

func testArtifacts() {
    def s as Sample init read(oar(ANALYSIS)).samples[1];
    testing.assertEqual(len($s.channels), 2);
    testing.assertEqual($s.channels[1].number, 2);
    testing.assertEqual([$s.channels[1].notices], [[3]]);
    testing.assertEqual($s.channels[1].artifacts, []);
    def a as Artifact init $s.channels[0].artifacts[0];
    testing.assertEqual([$a.id, $a.level, $a.height], [207, 1, 184]);
    testing.assertEqual([$a.meanBp, $a.area, $a.time, $a.fit], [118.9, 1302.25, 2101.25, 0.97]);
    testing.assertEqual(
        $a.label,
        "Partial Pullup from Primary Channel 2\nSignal is Possible Off-Ladder Allele");
    testing.assertEqual($a.notices, [4, 5]);
    testing.assertEqual($a.disabled, false);
    testing.assertEqual(
        $a.calls,
        [
            ArtifactCall{
                name: "OL",
                offLadder: "true",
                sizeBp: 118.88,
                locus: "D3S1358",
                location: 0
            }
        ]);
    # the off-ladder call and this artifact are one peak
    testing.assertEqual($s.loci[0].alleles[1].id, $a.id);
    def st as Artifact init $s.channels[0].artifacts[1];
    testing.assertEqual($st.level, 20);
    testing.assertEqual([$st.area, $st.fit], [-1.0, -1.0]);
    testing.assertEqual($st.calls[0].name, "14");
}

func testMessages() {
    def r as Report init read(oar(ANALYSIS));
    testing.assertEqual(len($r.messages), 8);
    testing.assertEqual(
        $r.messages[2],
        Message{
            number: 2,
            text: "ILS peaks fit size curve poorly",
            name: "smILSFitPoor",
            hidden: false,
            enabled: true,
            critical: false
        });
    testing.assertEqual(
        [$r.messages[6].hidden, $r.messages[6].enabled, $r.messages[6].critical],
        [true, false, true]);
    testing.assertEqual(
        texts($r, $r.samples[1].channels[0].artifacts[0].notices),
        ["Partial Pullup from Primary Channel 2", "Signal is Possible Off-Ladder Allele"]);
    testing.assertEqual(texts($r, []), []);
    testing.assertThrowsArgs("texts", [$r, [99]], "genotf");
}

func testTypings() {
    def ty as list of genotf.Typing init typings(read(oar(ANALYSIS)));
    # the ladder is left out, the OL call too, the accepted one kept
    testing.assertEqual(
        $ty,
        [
            genotf.Typing{
                sample: "S1",
                file: "B01_S1",
                loci: {"D3S1358": ["15"], "vWA": ["17"], "TH01": ["9.3", "6"]}
            },
            genotf.Typing{sample: "Neg", file: "C01_Neg", loci: {}}
        ]);
}

func testAnEditedReport() {
    def r as Report init read(oar(EDITED));
    testing.assertEqual([$r.version, $r.fullVersion, $r.ils], ["2.16 for Windows", "", ""]);
    testing.assertEqual($r.notices, []);
    testing.assertEqual($r.fileName, 'C:\run1\run1.oar');
    testing.assertEqual($r.dyes[0], Dye{number: 1, dye: "6-FAM", loci: ["D3S1358"]});
    testing.assertEqual($r.dyes[2].loci, []);
    def s as Sample init $r.samples[0];
    testing.assertEqual([$s.sampleName, $s.notes], ["", "re-run advised"]);
    testing.assertEqual($s.channels, []);
    def l as Locus init $s.loci[0];
    testing.assertEqual($l.notes, "call edited after review");
    testing.assertEqual($l.alleles[0].height, 1523);
    testing.assertEqual($l.alleles[0].notices, [9]);
    testing.assertEqual($l.alleles[0].meanBp, -1.0);
    testing.assertEqual($l.alleles[0].offLadder, "false");
    testing.assertEqual($l.alleles[1].disabled, true);
    # a replaced call may name an old message
    testing.assertEqual([$l.edited[0].name, $l.edited[0].offLadder], ["16", ""]);
    testing.assertEqual($l.edited[0].notices, [3]);
    testing.assertEqual(texts($r, [9]), ["Allele edited by user"]);
    testing.assertEqual(maps.has($r.messages, 3), false);
    # the disabled call is left out; a sample with no name keeps its file's
    testing.assertEqual(
        typings($r),
        [genotf.Typing{sample: "B01_S1", file: "B01_S1", loci: {"D3S1358": ["15"]}}]);
}

func testIsReport() {
    testing.assertEqual(isReport(oar(ANALYSIS)), true);
    testing.assertEqual(isReport(oar(EDITED)), true);
    testing.assertEqual(isReport(oar("<OsirisAnalysisReportX/>")), false);
    testing.assertEqual(isReport(oar("<html></html>")), false);
    testing.assertEqual(isReport(binary.make(0)), false);
    testing.assertEqual(isReport(encoding.fromText("hex", "3cfffe")), false);
    # a two-byte character on bytes 1023 and 1024
    def head as string init "<OsirisAnalysisReport><Heading><FileName>";
    def text as string init $head + strings.replicate("a", 1023 - len($head)) + "ä.oar";
    testing.assertEqual(isReport(oar($text)), true);
}

func testWhatIsNoReport() {
    testing.assertThrowsArgs("read", [binary.make(0)], "genotf");
    testing.assertThrowsArgs("read", [oar("<OsirisAnalysisReport>")], "genotf");
    testing.assertThrowsArgs("read", [oar("<Report></Report>")], "genotf");
    testing.assertThrowsArgs("read", [encoding.fromText("hex", "3cff3e")], "genotf");
    # schema breaks: a missing heading, a number, a boolean, an off-ladder
    # state, a notice without its message, a message twice
    testing.assertThrowsArgs("read", [changed("<MarkerSet>TestKit</MarkerSet>", "")], "genotf");
    testing.assertThrowsArgs("read", [changed("<RFU>1523</RFU>", "<RFU>1,523</RFU>")], "genotf");
    testing.assertThrowsArgs("read", [changed("<Count>2</Count>", "<Count>two</Count>")], "genotf");
    testing.assertThrowsArgs(
        "read",
        [changed("<Hidden>true</Hidden>", "<Hidden>yes</Hidden>")],
        "genotf");
    testing.assertThrowsArgs(
        "read",
        [changed("<OffLadder>accepted</OffLadder>", "<OffLadder>maybe</OffLadder>")],
        "genotf");
    testing.assertThrowsArgs(
        "read",
        [
            changed(
                "<MessageNumber>8</MessageNumber>\n  </DirectoryAlerts>",
                "<MessageNumber>80</MessageNumber>")
        ],
        "genotf");
    testing.assertThrowsArgs(
        "read",
        [
            changed(
                "<MessageNumber>7</MessageNumber>\n      <Text>",
                "<MessageNumber>6</MessageNumber><Text>")
        ],
        "genotf");
    testing.assertThrowsArgs("read", [changed("<RFU>2967</RFU>", "<RFU>1e400</RFU>")], "genotf");
}

func testOpen() {
    def dir as string init fs.makeTempDir("", "genotf-test-");
    defer fs.removeAll($dir);
    fs.writeBytes($dir + "/run.oar", oar(ANALYSIS));
    testing.assertEqual(len(open($dir + "/run.oar").samples), 3);
}

func testACorruptByteThrowsOnlyGenotf() {
    # any byte of the edited report set to another: it reads, or the error
    # is the module's kind, never a runtime error
    def d as bytes init oar(EDITED);
    for (def i in 0..len($d)) {
        for (def v in [0, 48, 60, 255]) {
            def c as bytes init $d;
            $c[$i] = $v;
            try {
                read($c);
                typings(read($c));
            } catch (e) {
                testing.assertEqual($e.kind, "genotf");
            }
        }
    }
}
