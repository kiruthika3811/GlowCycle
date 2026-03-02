with open(r'lib\screens\settings\settings_screen.dart', 'r', encoding='utf-8') as f:
    lines = f.readlines()

# Find lines with backslashes in _ThemeModeSelector and fix them
new_lines = []
for line in lines:
    # Remove trailing backslash+newline pattern that shouldn't be there
    if line.rstrip().endswith('\\'):
        line = line.rstrip()[:-1] + '\r\n'
    new_lines.append(line)

with open(r'lib\screens\settings\settings_screen.dart', 'w', encoding='utf-8') as f:
    f.writelines(new_lines)

print('Done! Fixed', sum(1 for l in lines if l.rstrip().endswith('\\')), 'lines')
