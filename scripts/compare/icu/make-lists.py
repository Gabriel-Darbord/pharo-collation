#!/usr/bin/env python3
"""Writes the lists of strings that icu-order sorts.

    make-lists.py languages <strings per list> [<directory of rules>]
    make-lists.py options <strings per list>

"languages" makes one list for each kind of each language of CLDR: the letters
that its rules name, alone and in small groups, and random strings of the
blocks that these letters are in. ICU leaves some kinds out of its data, or has
a shorter form of them. For these, the rules of CLDR are written to the
directory, and the list names that file as its source. "options" makes lists
for the options of the root order. The same arguments give the same lists.
"""
import os
import random
import re
import sys
import unicodedata
import xml.etree.ElementTree as ElementTree

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'data')
CLDR = os.path.join(ROOT, 'cldr', '49.1')
UNICODE = os.path.join(ROOT, 'unicode', '18.0.0')
# ICU 79.1 leaves these out of its data. It has no private kind either, which
# only other rules import, and it has the short forms of Chinese alone.
LEFT_OUT = {('aa', 'standard'), ('bal', 'standard'), ('bal_Latn', 'standard'), ('cs', 'digits-after'),
            ('cu', 'standard'), ('de', 'eor'), ('dz', 'standard'), ('sgs', 'standard'), ('ssy', 'standard'),
            ('vo', 'standard'), ('wae', 'standard'),
            ('zh', 'pinyin'), ('zh', 'stroke'), ('zh', 'zhuyin')}


def read_characters():
    """The categories of assigned characters, and the blocks."""
    categories, first = {}, None
    with open(os.path.join(UNICODE, 'ucd', 'UnicodeData.txt'), encoding='utf-8') as file:
        for line in file:
            fields = line.split(';')
            code = int(fields[0], 16)
            if fields[1].endswith('First>'):
                first = code
                continue
            for each in range(first if first is not None else code, code + 1):
                categories[each] = fields[2]
            first = None
    blocks = []
    with open(os.path.join(UNICODE, 'ucd', 'Blocks.txt'), encoding='utf-8') as file:
        for line in file:
            match = re.match(r'([0-9A-F]+)\.\.([0-9A-F]+); (.*)', line)
            if match:
                blocks.append((int(match[1], 16), int(match[2], 16), match[3]))
    return categories, blocks


CATEGORIES, BLOCKS = read_characters()


def usable(code):
    return CATEGORIES.get(code, 'Cn') not in ('Cn', 'Cs', 'Co', 'Cc')


def pool_of(characters):
    """The letters, marks and digits of the blocks of these characters."""
    pool = set()
    for start, stop, _ in BLOCKS:
        if any(start <= ord(each) <= stop for each in characters):
            pool.update(code for code in range(start, stop + 1)
                        if usable(code) and CATEGORIES[code][0] in 'LMN')
    return sorted(pool)


def read_rules():
    """The rules by language and kind, the kinds with "-short" for alt."""
    rules = {}
    directory = os.path.join(CLDR, 'collation')
    for name in sorted(os.listdir(directory)):
        if not name.endswith('.xml'):
            continue
        for element in ElementTree.parse(os.path.join(directory, name)).iter('collation'):
            alt = element.get('alt')
            kind = element.get('type') + ('-' + alt if alt else '')
            if alt == 'proposed':
                continue
            text = ''.join(each.text or '' for each in element.findall('cr'))
            rules[name[:-4], kind] = text
    return rules


RULES = read_rules()
IMPORT = re.compile(r'\[import\s+([A-Za-z-]+)\]')
KINDS = {'phonebk': 'phonebook', 'trad': 'traditional', 'dict': 'dictionary'}


def uncommented(rules):
    return '\n'.join(re.sub(r"(^|\s)#.*", '', line) for line in rules.split('\n'))


def expanded(rules):
    """These rules with the text of each import in its place."""
    def replacement(match):
        language, _, kind = match[1].partition('-u-co-')
        language = 'root' if language == 'und' else language.replace('-', '_')
        kind = KINDS.get(kind, kind or 'standard')
        return expanded(RULES.get((language, kind), ''))
    return IMPORT.sub(replacement, uncommented(rules))


def unescaped(rules):
    """These rules with characters for \\uXXXX and \\UXXXXXXXX, which ICU replaces before it reads rules."""
    return re.sub(r'\\u([0-9A-Fa-f]{4})|\\U([0-9A-Fa-f]{8})', lambda match: chr(int(match[1] or match[2], 16)), rules)


def strings_of(rules):
    """The strings that the rules order or name: text without its syntax.

    U+FDD1 before a character names the start of a script in the rules. Only
    ICU gives it weights in a string: allkeys_CLDR.txt has none."""
    result, current, index, quoted = [], '', 0, False
    star, previous = False, None

    def finish():
        nonlocal current
        if current:
            result.append(current)
        current = ''

    rules = re.sub(r'\[[^\[\]]*(\[[^\]]*\][^\]]*)?\]', '&', rules)
    while index < len(rules):
        char = rules[index]
        index += 1
        if char == "'":
            if rules[index:index + 1] == "'":
                current += "'"
                index += 1
            else:
                quoted = not quoted
        elif quoted:
            current += char
        elif char == '\\':
            if rules[index:index + 1] == 'u':
                current += chr(int(rules[index + 1:index + 5], 16))
                index += 5
            elif rules[index:index + 1] == 'U':
                current += chr(int(rules[index + 1:index + 9], 16))
                index += 9
            else:
                current += rules[index]
                index += 1
        elif char in '&<=/|':
            finish()
            star = False
        elif char == '*' and not current:
            star = True
        elif char.isspace() or char in '\u200e\u200f':
            if not star:
                finish()
        elif star and char == '-' and previous:
            for code in range(ord(previous) + 1, ord(rules[index])):
                result.append(chr(code))
        else:
            previous = char
            current += char
            if star:
                finish()
    finish()
    return [each for each in dict.fromkeys(result) if not each.startswith('\uFDD1') and all(ord(c) not in (0xFFFE, 0xFFFF) for c in each)]


def variants(string):
    yield string
    for each in (string.upper(), string.title(), unicodedata.normalize('NFD', string),
                 unicodedata.normalize('NFC', string)):
        if each != string:
            yield each


LATIN = [chr(code) for code in list(range(0x41, 0x5B)) + list(range(0x61, 0x7B))]
MARKS = [chr(code) for code in (0x300, 0x301, 0x302, 0x303, 0x304, 0x306, 0x307, 0x308, 0x30A, 0x30C,
                                0x323, 0x327, 0x328, 0x331, 0x335, 0x345)]
COMMON = list(' -.,\'"!_$€0123456789') + ['\u00ad', '\u0640', '\u200d']


def make_list(rules, size, chance, whole=False):
    letters = strings_of(expanded(rules))
    pieces = [each for letter in letters for each in variants(letter)]
    pool = [chr(code) for code in pool_of(set(''.join(letters)) | set(LATIN))]
    result = set(pieces if whole or len(pieces) <= size / 2 else chance.sample(pieces, size // 2))
    while len(result) < size:
        string = ''
        for _ in range(chance.randint(1, 4)):
            kind = chance.random()
            if pieces and kind < 0.45:
                string += chance.choice(pieces)
            elif kind < 0.6:
                string += chance.choice(LATIN)
            elif kind < 0.72:
                string += chance.choice(MARKS)
            elif kind < 0.78:
                string += chance.choice(COMMON)
            else:
                string += chance.choice(pool)
        result.add(string)
    return sorted(result)


def write_list(name, source, options, strings):
    print('@%s|%s|%s' % (name, source, options))
    for each in strings:
        print(' '.join('%04X' % ord(char) for char in each))


def write_languages(size, directory):
    names = sorted({name[:-4] for name in os.listdir(os.path.join(CLDR, 'collation')) if name.endswith('.xml')})
    lists = dict(RULES)
    for name in names:
        lists.setdefault((name, 'standard'), '')
    # Chinese has no standard kind of its own: it is that of the root.
    for (language, kind), rules in sorted(lists.items()):
        chance = random.Random('%s %s' % (language, kind))
        strings = make_list(rules, size, chance, whole=size >= 5000)
        if kind.startswith('private') or (language, kind) in LEFT_OUT:
            if not directory:
                continue
            path = os.path.join(directory, '%s-%s.txt' % (language, kind))
            with open(path, 'w', encoding='utf-8') as file:
                file.write(unescaped(expanded(rules)))
            source = 'rules:' + path
        else:
            source = language
            if kind != 'standard' or language.startswith('zh'):
                source += '@collation=' + kind.replace('-short', '')
        write_list('%s %s' % (language, kind), source, 'strength=4', strings)


OPTIONS = [
    'strength=1', 'strength=2', 'strength=3', 'strength=4', 'strength=identical',
    'alternate=shifted', 'alternate=shifted;strength=1', 'alternate=shifted;strength=4',
    'alternate=shifted;strength=identical',
    'alternate=shifted;strength=4;maxVariable=space', 'alternate=shifted;strength=4;maxVariable=symbol',
    'alternate=shifted;strength=4;maxVariable=currency',
    'caseFirst=upper', 'caseFirst=lower', 'caseFirst=upper;strength=4;alternate=shifted',
    'caseLevel=on', 'caseLevel=on;strength=1', 'caseLevel=on;strength=2',
    'caseLevel=on;caseFirst=upper', 'caseLevel=on;caseFirst=upper;strength=1',
    'caseLevel=on;strength=1;alternate=shifted',
    'backwards=on', 'backwards=on;strength=2', 'backwards=on;caseLevel=on;caseFirst=upper',
    'numeric=on', 'numeric=on;strength=1', 'numeric=on;alternate=shifted;strength=4',
    'reorder=Grek', 'reorder=Cyrl Grek', 'reorder=digit', 'reorder=others digit', 'reorder=Grek others Latn',
    'reorder=currency symbol punct space', 'reorder=Hani', 'reorder=Hira Hang Hani',
    'reorder=digit Arab;numeric=on', 'reorder=symbol;alternate=shifted;strength=4',
]


def write_options(size):
    digits = [chr(code) for code in range(0x30, 0x3A)] * 3 + [
        '\u0660', '\u0661', '\u0669', '\u0967', '\uff11', '\U0001D7CE', '\U0001D7D7', '\u00bd', '\u2460', '\u00b2']
    letters = LATIN + list('àéîöñçÅÆæœßŒÉÈêŁłŞşıİαβΓΣςσΏабвГДЁёאבاب한가글일一丁中漢〇かカがガヵぁァーｶ㋕')
    signs = list(' \t\u00a0-_.,;:!?\'"()/@#%+<=>|~^`´¨©°$€£¥\u200b\u00ad\ufffe') + ['\u2014', '\u201c', '\u3000']
    for options in OPTIONS:
        chance = random.Random(options)
        strings = set()
        while len(strings) < size:
            # Few letters, so that many strings differ only at the last levels.
            some = chance.sample(letters, 3)
            some += [each.upper() for each in some] + [each.lower() for each in some]
            string = ''
            for _ in range(chance.randint(1, 5)):
                kind = chance.random()
                string += (chance.choice(some) if kind < 0.5 else chance.choice(MARKS) if kind < 0.65
                           else chance.choice(signs) if kind < 0.8 else chance.choice(digits) if kind < 0.95
                           else ''.join(chance.choice('01239') for _ in range(chance.randint(2, 9))))
            strings.add(string)
        write_list(options, 'root', options, sorted(strings))


def main():
    if len(sys.argv) < 3 or sys.argv[1] not in ('languages', 'options'):
        sys.exit(__doc__)
    if sys.argv[1] == 'languages':
        write_languages(int(sys.argv[2]), sys.argv[3] if len(sys.argv) > 3 else None)
    else:
        write_options(int(sys.argv[2]))


main()
