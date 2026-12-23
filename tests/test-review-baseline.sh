#!/usr/bin/env bash
# Test review_baseline.py: baseline input validation, kind, stable IDs and the write CLI.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
MOD="$SCRIPT_DIR/references/review_baseline.py"
IDS="$SCRIPT_DIR/references/compute-ids.py"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
pass=0; fail=0
check() { local name="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then echo "  PASS  $name"; pass=$((pass+1)); else echo "  FAIL  $name: expected '$expected', got '$actual'"; fail=$((fail+1)); fi; }
# py <code>: run python with the module importable; the input JSON (if any) is in $RAW
py() { RAW="${RAW:-}" python3 -c "import sys,os; sys.path.insert(0, '$SCRIPT_DIR/references'); import review_baseline as b; raw=os.environ['RAW']
$1" 2>&1; }
valid() { # sha [extra json members, leading comma]
  printf '{"sha":"%s","sent_at":1700000000,"recommendation":"accept","apps":{"root":"accept"}%s}' "$1" "${2:-}"; }
FINDING='{"id":"i","app_id":"root","rule":"QUA-02","defect_key":"a:b","result":"FAIL","severity":"high","dismissed":false}'

echo "Test 1: stable_id matches compute-ids.py"
printf '[{"app_id":"root","rule":null,"defect_key":"README.md:x"},{"app_id":"root","rule":"QUA-02","defect_key":"form.yml:y"}]' > "$TMP/f.json"
python3 "$IDS" < "$TMP/f.json" > "$TMP/ids.json"
check "null rule" "$(python3 -c "import json;print(json.load(open('$TMP/ids.json'))[0]['id'])")" \
  "$(py "print(b.stable_id(dict(app_id='root', rule=None, defect_key='README.md:x')))")"
check "with rule" "$(python3 -c "import json;print(json.load(open('$TMP/ids.json'))[1]['id'])")" \
  "$(py "print(b.stable_id(dict(app_id='root', rule='QUA-02', defect_key='form.yml:y')))")"

echo "Test 2: validate basics"
RAW="" check "empty" "None|None" "$(RAW="" py "d,w=b.validate(raw,'abc1234'); print('%s|%s'%(d,w))")"
check "whitespace" "None|None" "$(RAW="  " py "d,w=b.validate(raw,'abc1234'); print('%s|%s'%(d,w))")"
check "no findings: not comparable" "False" "$(RAW="$(valid abc1234)" py "d,w=b.validate(raw,'abc1234'); print(d['comparable'])")"
check "empty findings: comparable" "True" "$(RAW="$(valid abc1234 ',"findings":[]')" py "d,w=b.validate(raw,'abc1234'); print(d['comparable'])")"
check "valid finding" "True" "$(RAW="$(valid abc1234 ",\"findings\":[$FINDING]")" py "d,w=b.validate(raw,'abc1234'); print(d['comparable'] and w is None)")"

echo "Test 3: same commit"
check "prefix match, case-insensitive" "True" "$(RAW="$(valid abc1234)" py "print(b.validate(raw,'ABC1234def0123456789abcdef0123456789abcd')[0]['same_commit'])")"
check "different commit" "False" "$(RAW="$(valid abc1234)" py "print(b.validate(raw,'abc1235def0123456789abcdef0123456789abcd')[0]['same_commit'])")"
# A repo in git's SHA-256 object format names commits with 64 hex characters.
SHA256=0a908f923d3be1e4b9d86159f8a0404d2047e5dc65a18927ce0a8d4da0b60dbe
check "SHA-256 commit id accepted" "True" "$(RAW="$(valid "$SHA256")" py "d,w=b.validate(raw,'$SHA256'); print(d is not None and d['same_commit'] and w is None)")"

echo "Test 4: malformed inputs"
bad() { local name="$1" raw="$2"
  check "$name" "None|1" "$(RAW="$raw" py "d,w=b.validate(raw,'abc1234'); print('%s|%s'%(d, 1 if w else 0))")"; }
bad "not JSON" "{"
bad "not an object" "[]"
bad "bad recommendation" '{"sha":"abc1234","sent_at":1,"recommendation":"maybe","apps":{}}'
bad "bad sha" '{"sha":"xyz","sent_at":1,"recommendation":"accept","apps":{}}'
bad "sha longer than a SHA-256 id" "$(valid "${SHA256}0")"
bad "non-integer sent_at" '{"sha":"abc1234","sent_at":"1","recommendation":"accept","apps":{}}'
bad "bad app decision" '{"sha":"abc1234","sent_at":1,"recommendation":"accept","apps":{"a":"nope"}}'
bad "finding result PASS" "$(valid abc1234 ",\"findings\":[${FINDING/FAIL/PASS}]")"
bad "sent_at before 1970" '{"sha":"abc1234","sent_at":-1,"recommendation":"accept","apps":{}}'
bad "sent_at past year 9999" '{"sha":"abc1234","sent_at":100000000000000000000,"recommendation":"accept","apps":{}}'
bad "unbalanced deep nesting" "$(python3 -c 'print("[" * 100000)')"
bad "lone surrogate in a defect_key" "$(valid abc1234 ',"findings":[{"id":"i","app_id":"root","rule":"QUA-02","defect_key":"\ud800bad","result":"FAIL","severity":"high"}]')"
bad "review is a list" "$(valid abc1234 ',"review":["x"]')"
check "integer review id is kept" "12345" "$(RAW="$(valid abc1234 ',"review":12345')" py "print(b.validate(raw,'abc1234')[0]['review'])")"

echo "Test 4b: only known fields reach the written baseline"
EXTRA="$(valid abc1234 ',"notes":"internal","findings":[{"id":"i","app_id":"root","rule":"QUA-02","defect_key":"a:b","result":"FAIL","severity":"high","dismissed":true,"reviewer_note":"x"}]')"
BASELINE_INPUT="$EXTRA" python3 "$MOD" write "$TMP/extra.json" abc1234 >/dev/null
check "dismissed, notes and reviewer_note are dropped" "0" "$(grep -c -E 'dismissed|notes|reviewer_note' "$TMP/extra.json")"
check "known finding fields are kept" "a:b FAIL" "$(python3 -c "import json;f=json.load(open('$TMP/extra.json'))['findings'][0];print(f['defect_key'], f['result'])")"
# Balanced deep nesting in a field the module does not keep: loads either refuses it
# (some Python versions) or accepts it, and then the field is dropped. Never a crash.
NEST="$(python3 -c 'n=5000; print("{\"sha\":\"abc1234\",\"sent_at\":1,\"recommendation\":\"accept\",\"apps\":{},\"deep\":" + "["*n + "]"*n + "}")')"
BASELINE_INPUT="$NEST" python3 "$MOD" write "$TMP/nest.json" abc1234 >"$TMP/nest.out" 2>"$TMP/nest.err"
check "deep nesting: exit 0, no traceback" "0 0" "$? $(grep -c Traceback "$TMP/nest.err")"
check "deep nesting: field not written" "0" "$(cat "$TMP/nest.json" 2>/dev/null | grep -c deep)"
bad "recommendation is a list" '{"sha":"abc1234","sent_at":1,"recommendation":["x"],"apps":{}}'
bad "app decision is an object" '{"sha":"abc1234","sent_at":1,"recommendation":"accept","apps":{"a":{}}}'
bad "findings not a list" "$(valid abc1234 ',"findings":{}')"

echo "Test 5: kind_for"
check "update" "update" "$(py "print(b.kind_for('root',dict(recommendation='accept', apps=dict(root='accept'))))")"
check "root from recommendation" "resubmission" "$(py "print(b.kind_for('root',dict(recommendation='request_changes', apps=dict(a='request_changes'))))")"
check "new app" "plain" "$(py "print(b.kind_for('b',dict(recommendation='request_changes', apps=dict(a='request_changes'))))")"
check "no baseline" "plain" "$(py "print(b.kind_for('a',None))")"

echo "Test 6: load"
BASELINE_INPUT="$(valid abc1234)" python3 "$MOD" write "$TMP/ok.json" abc1234 >/dev/null; echo '{' > "$TMP/bad.json"
check "no path" "None" "$(py "print(b.load(None))")"
check "absent file" "None" "$(py "print(b.load('$TMP/none.json'))")"
check "reads file" "accept" "$(py "print(b.load('$TMP/ok.json')['recommendation'])")"
check "malformed warns on stderr" "warning: baseline $TMP/bad.json unreadable" \
  "$(py "b.load('$TMP/bad.json')" | sed 's/ (.*//')"
check "malformed gives none" "None" "$(py "print(b.load('$TMP/bad.json'))" | tail -1)"

echo "Test 7: write CLI"
cli() { BASELINE_INPUT="$1" python3 "$MOD" write "$TMP/out.json" "$2" 2>&1; echo "exit $?"; }
rm -f "$TMP/out.json"
check "empty input" "kind: plain
exit 0" "$(cli '' abc1234)"
check "no file written" "no" "$([ -e "$TMP/out.json" ] && echo yes || echo no)"
check "same commit update" "kind: update, same commit
exit 0" "$(cli "$(valid abc1234)" abc1234)"
check "file same_commit" "True" "$(python3 -c "import json;print(json.load(open('$TMP/out.json'))['same_commit'])")"
rm -f "$TMP/out.json"
check "different commit resubmission" "kind: resubmission
exit 0" "$(cli '{"sha":"abc1234","sent_at":1,"recommendation":"reject","apps":{"root":"reject"}}' def5678)"
rm -f "$TMP/out.json"
check "malformed" "1|kind: plain|exit 0" "$(cli '{' abc1234 | sed -n '1s/^::warning::baseline input ignored: .*/1/p;2p;3p' | tr '\n' '|' | sed 's/|$//')"
check "unhashable recommendation via CLI" "1|kind: plain|exit 0" "$(cli '{"sha":"abc1234","sent_at":1,"recommendation":["x"],"apps":{}}' abc1234 | sed -n '1s/^::warning::baseline input ignored: .*/1/p;2p;3p' | tr '\n' '|' | sed 's/|$//')"
check "unhashable app decision via CLI" "1|kind: plain|exit 0" "$(cli '{"sha":"abc1234","sent_at":1,"recommendation":"accept","apps":{"a":{}}}' abc1234 | sed -n '1s/^::warning::baseline input ignored: .*/1/p;2p;3p' | tr '\n' '|' | sed 's/|$//')"
check "malformed writes nothing" "no" "$([ -e "$TMP/out.json" ] && echo yes || echo no)"

echo "Test 8: statuses, not_found and feedback findings"
cat > "$TMP/t8.py" <<'PYEOF'
def mk(rule, key, result, sev, app="root"):
    return dict(app_id=app, rule=rule, defect_key=key, result=result, severity=sev)
A = mk("QUA-07", "a", "WARN", "low"); B = mk("OODT-01", "b", "FAIL", "high")
C = mk("QUA-02", "c", "WARN", "low"); D = mk("QUA-03", "d", "WARN", "low"); E = mk("QUA-04", "e", "WARN", "low")
PASS = mk("QUA-09", "p", "PASS", "low")
def entry(f, dismissed=False):
    return dict(f, id=b.stable_id(f), dismissed=dismissed)
def base(rec="accept", findings=True):
    d = dict(sha="abc1234", sent_at=1, recommendation=rec, apps=dict(root=rec), same_commit=False, comparable=findings)
    if findings:
        d["findings"] = [entry(A), entry(B), entry(C, True), entry(D)]
    return d
cur = [A, B, E, PASS]
ids = lambda fs: [x["defect_key"] for x in fs]
PYEOF
t8() { py "exec(open('$TMP/t8.py').read())
$1"; }
check "statuses" "still_open still_open new 3" "$(t8 "s=b.statuses(cur, base()); print(s[b.stable_id(A)], s[b.stable_id(B)], s[b.stable_id(E)], len(s))")"
check "not_found includes a finding dismissed last time" "['c', 'd']" "$(t8 "print(ids(b.not_found(cur, base())))")"
check "reviewer_only" "True False False" "$(t8 "bl=base(); print(*[b.reviewer_only(f, bl) for f in (A, B, E)])")"
check "a baseline dismissal changes nothing" "same" "$(t8 "bl=base(); [f.update(dismissed=not f.get('dismissed')) for f in bl['findings']]; same=(b.statuses(cur,bl)==b.statuses(cur,base()) and ids(b.not_found(cur,bl))==ids(b.not_found(cur,base())) and [b.reviewer_only(f,bl) for f in cur]==[b.reviewer_only(f,base()) for f in cur]); print('same' if same else 'differ')")"
check "feedback keeps B and E" "['b', 'e']" "$(t8 "print(ids(b.feedback_findings(cur, base())))")"
check "reminder one" "One finding from the last review is still open; it is listed in the full review." "$(t8 "print(b.reminder(cur, base()))")"
check "reminder many" "2 findings from the last review are still open; they are listed in the full review." \
  "$(t8 "bl=base(); bl['findings'].append(entry(E)); print(b.reminder([A, E, B], bl))")"
check "resubmission: no reminder" "" "$(t8 "print(b.reminder(cur, base('request_changes')))")"
check "resubmission: feedback keeps all" "['a', 'b', 'e']" "$(t8 "print(ids(b.feedback_findings(cur, base('request_changes'))))")"
check "not comparable: statuses" "{}" "$(t8 "print(b.statuses(cur, base(findings=False)))")"
check "not comparable: not_found" "[]" "$(t8 "print(b.not_found(cur, base(findings=False)))")"
check "not comparable: feedback keeps all" "['a', 'b', 'e']" "$(t8 "print(ids(b.feedback_findings(cur, base(findings=False))))")"
check "not comparable: no reminder" "" "$(t8 "print(b.reminder(cur, base(findings=False)))")"
check "not comparable: update greeting" "Thank you for the update to X." "$(t8 "print(b.greeting(base(findings=False), 'X'))")"
check "greeting plain" "Thank you for submitting X to Appverse." "$(t8 "print(b.greeting(None, 'X'))")"
check "greeting resubmission" "Thank you for the updates to X." "$(t8 "print(b.greeting(base('reject'), 'X'))")"
check "greeting same commit" "" "$(t8 "bl=base(); bl['same_commit']=True; print(b.greeting(bl, 'X'))")"
check "no baseline: feedback is plain fix-items" "['a', 'b', 'e']" "$(t8 "print(ids(b.feedback_findings(cur, None)))")"
check "PASS row sharing a key: reviewer_only false" "False" "$(t8 "print(b.reviewer_only(dict(A, result='PASS'), base()))")"
check "PASS row sharing a key: no reminder" "" "$(t8 "print(b.reminder([dict(A, result='PASS')], base()))")"
printf '{"sha":"abc' > "$TMP/trunc.json"; echo '[]' > "$TMP/arr.json"
check "truncated file: one warning" "1" "$(py "b.load('$TMP/trunc.json')" | grep -c '^warning: baseline .* treated as none$')"
check "truncated file: plain feedback" "True" "$(t8 "print(b.feedback_findings(cur, b.load('$TMP/trunc.json')) == [f for f in cur if f is not PASS])" | tail -1)"
check "array file: none with one warning" "1|None" "$(py "print(b.load('$TMP/arr.json'))" | awk '/^warning: baseline .* treated as none$/{w++} /^None$/{n="None"} END{print w"|"n}')"

echo "Test 9: load rejects a hand-edited baseline file"
# hand <name> <json>: load() gives None with exactly one warning.
hand() { local name="$1"; printf '%s' "$2" > "$TMP/hand.json"
  check "$name" "1|None" "$(py "print(b.load('$TMP/hand.json'))" | awk '/^warning: baseline .* treated as none$/{w++} /^None$/{n="None"} END{print w+0"|"n}')"; }
OK='"sha":"abc1234","sent_at":1,"recommendation":"accept"'
hand "no recommendation, sent_at or flags" '{"sha":"abc1234","apps":{}}'
hand "comparable without findings" "{$OK,\"apps\":{},\"same_commit\":false,\"comparable\":true}"
hand "capitalised app decision" "{$OK,\"apps\":{\"root\":\"Accept\"},\"same_commit\":false,\"comparable\":false}"
hand "no same_commit" "{$OK,\"apps\":{},\"comparable\":false}"
hand "comparable not a boolean" "{$OK,\"apps\":{},\"same_commit\":false,\"comparable\":\"yes\"}"
hand "findings present but comparable false" "{$OK,\"apps\":{},\"same_commit\":false,\"comparable\":false,\"findings\":[]}"
hand "malformed finding" "{$OK,\"apps\":{},\"same_commit\":false,\"comparable\":true,\"findings\":[{}]}"

echo "Test 10: every consumer treats such a file as no baseline"
RUN="$SCRIPT_DIR/tests/corpus/ood-sas-36773061549"; REF="$SCRIPT_DIR/references"
printf '{"sha":"abc1234","apps":{}}' > "$TMP/hand.json"
run_all() { # tag baseline-args...: each consumer into $TMP/<tag>-*; echoes the exit codes
  local tag="$1"; shift
  python3 "$REF/prepare-feedback.py" "$@" "$RUN/findings.json" "$RUN/meta.json" "$REF/checks.json" "$TMP/$tag-fb.json" >/dev/null 2>&1; local a=$?
  python3 "$REF/check-feedback-floor.py" "$RUN/findings.json" "$RUN/report.md" "$@" >"$TMP/$tag-floor" 2>/dev/null; local b=$?
  cp "$RUN/report.md" "$TMP/$tag-r.md"
  python3 "$REF/insert-since.py" "$TMP/$tag-r.md" "$RUN/findings.json" "$@" >/dev/null 2>&1; local c=$?
  python3 "$REF/assemble-artifact.py" --meta "$RUN/meta.json" --findings "$RUN/findings.json" --md "$RUN/report.md" \
    --plugin-version 0.3.0 "$@" 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); d.pop("reviewed"); json.dump(d, open(sys.argv[1], "w"), sort_keys=True)' "$TMP/$tag-art.json"; local d=${PIPESTATUS[0]}
  echo "$a $b $c $d"; }
check "exit codes match the no-baseline run" "$(run_all none)" "$(run_all hand --baseline "$TMP/hand.json")"
check "feedback.json matches" "same" "$(cmp -s "$TMP/none-fb.json" "$TMP/hand-fb.json" && echo same || echo differ)"
check "floor output matches" "same" "$(cmp -s "$TMP/none-floor" "$TMP/hand-floor" && echo same || echo differ)"
check "report matches" "same" "$(cmp -s "$TMP/none-r.md" "$TMP/hand-r.md" && echo same || echo differ)"
check "artifact matches" "same" "$(cmp -s "$TMP/none-art.json" "$TMP/hand-art.json" && echo same || echo differ)"

echo "Test 11: smaller fixes"
check "same_commit needs a target sha" "False" "$(RAW="$(valid abc1234)" py "print(b.validate(raw,'')[0]['same_commit'])")"
check "null app_id is root" "update" "$(py "print(b.kind_for(None,dict(recommendation='accept', apps=dict(root='accept'))))")"
check "empty app_id is root" "update" "$(py "print(b.kind_for('',dict(recommendation='accept', apps=dict(root='accept'))))")"
check "greeting without a name (update)" "Thank you for the update to this app." "$(t8 "print(b.greeting(base(), ''))")"
check "greeting without a name (resubmission)" "Thank you for the updates to this app." "$(t8 "print(b.greeting(base('reject'), ''))")"
check "greeting without a name (plain)" "Thank you for submitting this app to Appverse." "$(t8 "print(b.greeting(None, ''))")"
check "reminder skips an Info finding" "One finding from the last review is still open; it is listed in the full review." \
  "$(t8 "I = mk('QUA-05', 'i', 'WARN', 'info'); bl=base(); bl['findings'].append(entry(I)); print(b.reminder([A, I], bl))")"
check "reminder with only an Info finding" "''" "$(t8 "I = mk('QUA-05', 'i', 'WARN', 'info'); bl=base(); bl['findings'].append(entry(I)); print(repr(b.reminder([I], bl)))")"
mkdir -p "$TMP/ro"; chmod 555 "$TMP/ro"
if [ "$(id -u)" != 0 ]; then
  check "unwritable out path: warns, exits 0" "::warning::baseline not written|kind: plain|exit 0" \
    "$(BASELINE_INPUT="$(valid abc1234)" python3 "$MOD" write "$TMP/ro/sub/out.json" abc1234 2>&1 | sed 's/\(baseline not written\):.*/\1/' | tr '\n' '|'; echo "exit ${PIPESTATUS[0]}")"
fi
chmod 755 "$TMP/ro"

echo; echo "Done: $pass passed, $fail failed."; [ "$fail" -eq 0 ]
