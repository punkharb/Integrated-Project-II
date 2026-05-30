import re, sys

with open('coverage/lcov.info') as f:
    data = f.read()

records = data.split('end_of_record')
total_lh = total_lf = files = 0
per_file = []
for r in records:
    m = re.search(r'^SF:(.+)$', r, re.M)
    if not m:
        continue
    p = m.group(1).replace('\\', '/')
    if not re.search(r'lib/features/[^/]+/domain/', p):
        continue
    lh_m = re.search(r'^LH:(\d+)$', r, re.M)
    lf_m = re.search(r'^LF:(\d+)$', r, re.M)
    if not (lh_m and lf_m):
        continue
    lh, lf = int(lh_m.group(1)), int(lf_m.group(1))
    total_lh += lh
    total_lf += lf
    files += 1
    per_file.append((p, lh, lf))

pct = total_lh / total_lf * 100 if total_lf else 0
print(f'lib/features/*/domain/ overall: {total_lh}/{total_lf} = {pct:.1f}% across {files} files')
print('---per file---')
for p, lh, lf in sorted(per_file, key=lambda x: x[1]/x[2] if x[2] else 0):
    file_pct = lh / lf * 100 if lf else 0
    print(f'  {file_pct:5.1f}%  {lh:3d}/{lf:3d}  {p}')

if pct < 80:
    print(f'FAIL: domain coverage {pct:.1f}% < 80%')
    sys.exit(1)
