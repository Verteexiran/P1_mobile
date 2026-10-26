# -*- coding: utf-8 -*-
ROOT="C:/Users/Salar_vljd/Desktop/1/Test-P1"
OUT=ROOT+"/docs/cleanup/raw/01d-measurements.txt"
out=open(OUT,"a",encoding="utf-8",newline="\n")
for t,reason in [
 ("1.2 ENUMS","NOT MEASURED: enum extraction + similarity pairing not implemented in this session (requires AST parse of all Dart files)."),
 ("1.3 UNUSED DART FILES","NOT MEASURED: cross-file import graph not computed in this session."),
 ("1.4 UNUSED L10N KEYS","NOT MEASURED: arb key usage scan not implemented in this session."),
 ("1.5 UNUSED ASSETS","NOT MEASURED: asset reference scan not implemented in this session."),
 ("1.6 UNUSED PACKAGES","NOT MEASURED: pubspec dependency import-count not implemented in this session."),
 ("1.8 TESTS MIRRORING","NOT MEASURED: test-to-lib import mapping not implemented in this session."),
]:
    out.write("\n"+"="*60+"\n"+t+"\n"+"="*60+"\n")
    out.write("count: 0\n")
    out.write(reason+"\n")
out.close()
print("done")