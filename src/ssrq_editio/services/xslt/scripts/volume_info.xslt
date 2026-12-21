<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:volume="urn:ssrq:volume" xmlns:hand="http://ssrq-sds-fds.ch/xsl/tei2pub/functions/hand"
                xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:tei="http://www.tei-c.org/ns/1.0"
                exclude-result-prefixes="#all" expand-text="yes" version="3.0">

    <xsl:import href="./convert/src/ssrq_convert/tei2pub/xsl/functions/core-utils.xsl"/>
    <xsl:import href="./convert/src/ssrq_convert/tei2pub/xsl/functions/date.xsl"/>
    <xsl:import href="./convert/src/ssrq_convert/tei2pub/xsl/functions/hand.xsl"/>
    <xsl:import href="./convert/src/ssrq_convert/tei2pub/xsl/functions/text-utils.xsl"/>
    <xsl:import href="./convert/src/ssrq_convert/tei2pub/xsl/functions/time.xsl"/>

    <xsl:import href="./convert/src/ssrq_convert/tei2pub/xsl/html.xsl"/>

    <xsl:param name="excluded-collaborateur-roles" as="xs:string+" select="(
            'Qualitätskontrolle', 'Erstellung Faksimile', 'Retrodigitalisierung',
            'Contrôle de qualité', 'Création de fac-similé', 'Rétronumérisation'
        )"/>

    <xsl:output method="json" encoding="utf-8"/>

    <xsl:function name="volume:person" as="item()">
        <xsl:param name="person" as="element()"/>
        <xsl:sequence select="if ($person/tei:surname) then map {
            'forename': normalize-space(string-join($person/tei:forename, ' ')),
            'namelink': normalize-space($person/tei:nameLink)[. ne ''],
            'surname': normalize-space(string-join($person/tei:surname, ' '))
        } else normalize-space($person)"/>
    </xsl:function>

    <xsl:template match="/">
        <xsl:variable name="editors" as="item()+" select="
            .//tei:teiHeader//tei:editor/(tei:persName | self::*[not(tei:persName)])
            ! volume:person(.)"/>
        <!-- Only people with at least one substantive responsibility are contributors.
             Editors are excluded across all documents by the Python aggregation. -->
        <xsl:variable name="collaborateurs" as="item()*" select="
            .//tei:teiHeader/tei:fileDesc/tei:titleStmt/tei:respStmt[
                tei:resp[normalize-space(.) ne ''
                    and not(normalize-space(.) = $excluded-collaborateur-roles)]
            ]/tei:persName[normalize-space(.) ne ''] ! volume:person(.)"/>
        <xsl:map>
            <xsl:map-entry key="'title'">
                <xsl:variable name="result" as="element(h3)" >
                    <xsl:apply-templates select=".//tei:titleStmt/tei:title"/>
                </xsl:variable>
                <xsl:sequence select="$result => serialize() => normalize-space()"/>
            </xsl:map-entry>
            <xsl:map-entry key="'editors'" select="array{$editors}"/>
            <xsl:map-entry key="'collaborateurs'" select="array{$collaborateurs}"/>
        </xsl:map>
    </xsl:template>

    <xsl:template match="tei:title">
        <h3>
            <xsl:apply-templates mode="html">
                <!-- Parameter need to be applied as default, but they will never be used in this context -->
                <xsl:with-param name="lang" as="xs:string" select="'de'" tunnel="yes"/>
                <xsl:with-param name="translations" as="map(xs:string, map(*))" select="map{}" tunnel="yes"/>
            </xsl:apply-templates>
        </h3>
    </xsl:template>

</xsl:stylesheet>
