import os
import re
import shutil

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
lib = os.path.join(root, "lib")

moves = [
    ("lib/shared/services/auth_service.dart", "lib/features/auth/services/auth_service.dart"),
    ("lib/shared/services/auth_manager.dart", "lib/features/auth/services/auth_manager.dart"),
    ("lib/shared/services/request_service.dart", "lib/features/requests/services/request_service.dart"),
    ("lib/shared/widgets/Profile.dart", "lib/shared/widgets/common/profile.dart"),
    ("lib/features/technician/screens/techncian_screen.dart", "lib/features/technician/screens/technician_home_screen.dart"),
    ("lib/features/technician/screens/techncian_notifications.dart", "lib/features/technician/screens/technician_notifications.dart"),
    ("lib/features/employee/screens/employee_screen_home.dart", "lib/features/employee/screens/employee_home_screen.dart"),
    ("lib/features/manager/widgets/manager_ui.dart", "lib/features/manager/widgets/manager_widgets.dart"),
]

for src_rel, dst_rel in moves:
    src = os.path.join(root, *src_rel.split("/"))
    dst = os.path.join(root, *dst_rel.split("/"))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if not os.path.isfile(src):
        raise SystemExit(f"missing {src}")
    shutil.move(src, dst)
    print(f"moved {src_rel} -> {dst_rel}")

for leftover in ("screens", "models"):
    path = os.path.join(lib, leftover)
    if os.path.isdir(path):
        shutil.rmtree(path)
        print(f"removed lib/{leftover}")

common_index = os.path.join(lib, "shared", "widgets", "common", "index.dart")
text = open(common_index, encoding="utf-8").read().replace(
    "export 'Profile.dart';", "export 'profile.dart';"
)
open(common_index, "w", encoding="utf-8", newline="\n").write(text)

aliases = {
    "Profile.dart": "shared/widgets/common/profile.dart",
    "techncian_screen.dart": "features/technician/screens/technician_home_screen.dart",
    "techncian_notifications.dart": "features/technician/screens/technician_notifications.dart",
    "employee_screen_home.dart": "features/employee/screens/employee_home_screen.dart",
    "manager_ui.dart": "features/manager/widgets/manager_widgets.dart",
}

index = {}
for dp, _, fs in os.walk(lib):
    for name in fs:
        if name.endswith(".dart") and name != "index.dart":
            rel = os.path.relpath(os.path.join(dp, name), lib).replace("\\", "/")
            index.setdefault(name, []).append(rel)

line_re = re.compile(r"""^(\s*(?:import|export)\s+)['"]([^'"]+)['"](.*);\s*$""")


def retarget(path, uri):
    if uri.startswith("dart:"):
        return None
    if uri.startswith("package:") and not uri.startswith("package:maintera/"):
        return None
    if uri.startswith("package:maintera/"):
        rel = uri[len("package:maintera/") :]
        abs_path = os.path.join(lib, *rel.split("/"))
        if os.path.isfile(abs_path):
            return None
        base = os.path.basename(rel)
    else:
        abs_path = os.path.normpath(os.path.join(os.path.dirname(path), *uri.split("/")))
        if os.path.isfile(abs_path):
            return None
        base = os.path.basename(uri)
    if base in aliases:
        return "package:maintera/" + aliases[base]
    candidates = index.get(base, [])
    if len(candidates) == 1:
        return "package:maintera/" + candidates[0]
    if len(candidates) > 1:
        print("AMBIGUOUS", os.path.relpath(path, root), uri, candidates)
        return None
    print("UNRESOLVED", os.path.relpath(path, root), uri)
    return None


def rewrite(path):
    raw = open(path, encoding="utf-8").read()
    changed = False
    out_lines = []
    for line in raw.splitlines():
        match = line_re.match(line)
        if not match:
            out_lines.append(line)
            continue
        prefix, uri, suffix = match.group(1), match.group(2), match.group(3)
        new_uri = retarget(path, uri)
        if new_uri and new_uri != uri:
            changed = True
            out_lines.append(f"{prefix}'{new_uri}'{suffix};")
        else:
            out_lines.append(line)
    if changed:
        trailing = "\n" if raw.endswith("\n") else ""
        open(path, "w", encoding="utf-8", newline="\n").write(
            "\n".join(out_lines) + trailing
        )
    return changed


count = 0
for folder in (lib, os.path.join(root, "test")):
    for dp, _, fs in os.walk(folder):
        for name in fs:
            if name.endswith(".dart"):
                path = os.path.join(dp, name)
                if rewrite(path):
                    count += 1
                    print("updated", os.path.relpath(path, root))

print("files updated", count)
