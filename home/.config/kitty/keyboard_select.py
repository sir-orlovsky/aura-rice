from kittens.tui.handler import result_handler

def main(args):
    pass

def handle_arrow(window, direction):
    if direction.startswith('select-'):
        extend(window, direction.removeprefix('select-'))
    elif window.screen.is_main_linebuf() and window.screen.cursor_at_prompt():
        extend(window, direction)
    else:
        # Let the application encode and handle its own navigation keys.
        window.screen.clear_selection()
        window._graphite_keyboard_selection = None
        window.send_key('shift+' + direction)

def extend(window, direction):
    import re
    screen = window.screen
    # Keep selection in the current editing row; never wander into old output.
    row = screen.cursor.y
    line = str(screen.line(row)).rstrip()
    prefix = re.match(r'^\s*[❯›➜>$#]\s?', line)
    lower = prefix.end() if prefix else len(line) - len(line.lstrip())
    upper = max(lower, min(len(line), screen.columns))
    cursor = (screen.cursor.x, row, screen.scrolled_by)
    previous = getattr(window, '_graphite_keyboard_selection', None)
    selected = window.text_for_selection()
    if previous and previous['cursor'] == cursor and selected == previous['text']:
        x = previous['end'][0]
    else:
        x = max(lower, min(screen.cursor.x, upper))
        screen.start_selection(x, row, False, 0, True)
    if direction == 'left':
        x -= 1
    elif direction == 'right':
        x += 1
    elif direction == 'up':
        x = lower
    elif direction == 'down':
        x = upper
    x = max(lower, min(x, upper))
    screen.update_selection(x, row, True, True)
    window._graphite_keyboard_selection = {
        'cursor': cursor, 'end': (x, row), 'text': window.text_for_selection()
    }

def cut(window):
    text = window.text_for_selection()
    if not text:
        return
    window.copy_to_clipboard()
    screen = window.screen
    previous = getattr(window, '_graphite_keyboard_selection', None)
    if not previous or previous['text'] != text or screen.scrolled_by:
        return
    cursor = (screen.cursor.x, screen.cursor.y, screen.scrolled_by)
    if previous['cursor'] != cursor or previous['end'][1] != screen.cursor.y or '\n' in text:
        return
    editable = screen.cursor_at_prompt()
    if not editable:
        from pathlib import Path
        commands = [Path(arg).name for process in window.child.foreground_processes for arg in process.get('cmdline', [])[:1]]
        editable = any(command in ('codex', 'claude') for command in commands)
    if not editable:
        return
    x = previous['end'][0]
    count = len(text)
    screen.clear_selection()
    window._graphite_keyboard_selection = None
    window.write_to_child((b'\x7f' if x < screen.cursor.x else b'\x1b[3~') * count)

# Ctrl+A: everything typed at the shell prompt or in the input box of Claude Code. Until the next key it behaves like
# selected text on Windows: copy, cut, paste over it, delete it, or type to replace it. Other programs get their Ctrl+A.
PROMPT = r'\s*[❯›➜>$#]\s'

def runs(window, names):
    from pathlib import Path
    return any(Path(arg).name in names for process in window.child.foreground_processes for arg in process.get('cmdline', [])[:1])

def typed_text(window):
    """(first row, first column, last row, end column, text) of what is typed, or None."""
    import re
    screen, rows = window.screen, []
    line = lambda y: str(screen.line(y))
    top = bottom = screen.cursor.y
    if screen.is_main_linebuf() and screen.cursor_at_prompt():
        continued = screen.linebuf.is_continued
        while top > 0 and continued(top):
            top -= 1
        while bottom + 1 < screen.lines and continued(bottom + 1):
            bottom += 1
        start = re.match(PROMPT, line(top))
        if not start:
            return None
        text = ''.join(line(y).ljust(screen.columns) if y < bottom else line(y) for y in range(top, bottom + 1))[start.end():].rstrip()
    elif runs(window, ('claude', 'codex')):
        while not (start := re.match(PROMPT, line(top))):
            if top == 0 or '───' in line(top) or screen.cursor.y - top > 40:
                return None
            top -= 1
        if top == 0 or '───' not in line(top - 1):
            return None  # a menu, not the input box
        if re.search(r'\x1b\[(?:[\d:;]*;)?2(?:;[\d:;]*)?m', screen.line(top).as_ansi()):
            return None  # the grey example text of an empty box
        while bottom + 1 < screen.lines and '───' not in line(bottom + 1) and line(bottom + 1).strip():
            bottom += 1
        # The box breaks long lines itself: a row that had no room for the next word belongs to the same line.
        indent, text = start.end(), ''
        rows = [line(y)[indent:].rstrip() for y in range(top, bottom + 1)]
        for i, row in enumerate(rows):
            if i:
                word = row.split(' ')[0]
                text += ' ' if word and len(rows[i - 1]) + 1 + len(word) > screen.columns - indent - 3 else '\n'
            text += row
        text = text.rstrip()
    else:
        return None
    if not text:
        return None
    while bottom > top and not line(bottom).strip():
        bottom -= 1
    return top, start.end(), bottom, len(line(bottom).rstrip()), text

def select_all(window, boss):
    if not (window.screen.is_main_linebuf() and window.screen.cursor_at_prompt()) and not runs(window, ('claude', 'codex')):
        window.send_key('ctrl+a')
        return
    found = typed_text(window)
    if not found:
        return
    top, x, bottom, end, text = found
    screen = window.screen
    screen.start_selection(x, top, False, 0, True)
    screen.update_selection(min(end, screen.columns - 1), bottom, end < screen.columns, True)
    window._graphite_keyboard_selection = None
    window._typed = {'text': text, 'rows': bottom - top + 1, 'shown': window.text_for_selection()}
    enter_mode(window, boss)

def still_selected(window):
    typed = getattr(window, '_typed', None)
    return typed if typed and window.text_for_selection() == typed['shown'] else None

def drop(window):
    window._typed = None
    window.screen.clear_selection()

def delete_typed(window):
    typed = still_selected(window)
    if typed:
        window.write_to_child(b'\x05' + b'\x15' * (typed['rows'] * 2 - 1))
        drop(window)

def enter_mode(window, boss):
    """Look at the next key: the mode "typed" in kitty.conf holds copy, cut, paste and delete."""
    import copy
    from kitty.fast_data_types import is_modifier_key
    mappings = boss.mappings
    mappings.pop_keyboard_mode_if_is('typed')
    mode = copy.copy(mappings.keyboard_modes['typed'])
    own, usual = mode.keymap, mappings.keyboard_modes[''].keymap

    class Keys(dict):
        first = None

        def get(self, key, default=None):
            # kitty asks up to four times for one key press: as typed, shifted, other alphabet and last the native key.
            if not key.is_native and self.first is None:
                self.first = key
            if own.get(key):
                self.first = None
                return own.get(key)
            if not key.is_native:
                if usual.get(key):
                    self.leave(False)
                return usual.get(key)
            pressed, self.first = self.first, None
            if pressed and not is_modifier_key(pressed.key):
                self.leave(pressed.mods in (0, 1) and 31 < pressed.key < 0xE000 and pressed.key != 127)
            return None

        def leave(self, replace):
            mappings.pop_keyboard_mode_if_is('typed')
            active = boss.active_window
            if replace and active is not None and active.id == window.id:
                delete_typed(window)
            else:
                drop(window)

    mode.keymap = Keys()
    mappings._push_keyboard_mode(mode)

def typed_action(window, boss, action):
    typed = still_selected(window)
    if action != 'copy':
        boss.mappings.pop_keyboard_mode_if_is('typed')
    if typed and action in ('copy', 'cut'):
        from kitty.clipboard import set_clipboard_string
        set_clipboard_string(typed['text'])
    if action != 'copy':
        delete_typed(window)
    if action == 'paste':
        window.paste_from_clipboard() if hasattr(window, 'paste_from_clipboard') else boss.combine('paste_from_clipboard')

@result_handler(no_ui=True)
def handle_result(args, result, target_window_id, boss):
    window = boss.window_id_map.get(target_window_id)
    if window is not None and len(args) > 1:
        if args[1] == 'cut':
            cut(window)
        elif args[1] == 'all':
            select_all(window, boss)
        elif args[1].startswith('typed-'):
            typed_action(window, boss, args[1].removeprefix('typed-'))
        else:
            handle_arrow(window, args[1])
