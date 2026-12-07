"""Extract frame/wait facts from pinned Wargus Lua without evaluating Lua code."""
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def block(text, offset):
    depth = 0
    for end in range(offset,len(text)):
        if text[end] == '{': depth += 1
        elif text[end] == '}':
            depth -= 1
            if depth == 0: return text[offset+1:end], end+1
    raise ValueError('Unclosed animation table')


def extract():
    variables, result = {}, {}
    for filename in ['wargus-anim.lua','wargus-human-anim.lua','wargus-orc-anim.lua']:
        text = (ROOT/'references/downloads/warcraft2'/filename).read_text()
        text = re.sub(r'--[^\n]*','',text)
        for match in re.finditer(r'(?:local\s+)?(\w+)\s*=\s*(\{|\w+)',text):
            key,value = match.groups()
            if value == '{': variables[key] = re.findall(r'"([^"]*)"',block(text,match.end()-1)[0])
            elif value in variables: variables[key] = variables[value]
        for match in re.finditer(r'DefineAnimations\("animations-([^"]+)",\s*\{',text):
            body,_ = block(text,match.end()-1)
            states = {}
            for state in ['Still','Move','Attack','Death']:
                field = re.search(r'\b'+state+r'\s*=\s*(\{|\w+)',body)
                if not field: continue
                value = field.group(1)
                commands = re.findall(r'"([^"]*)"',block(body,field.end()-1)[0]) if value == '{' else variables[value]
                clip,frame,ticks,release = [],0,0,None
                for command in commands:
                    parts = command.split()
                    if parts[0] == 'frame': frame = int(parts[1])
                    elif parts[0] == 'wait':
                        wait = int(parts[1]);ticks += wait
                        if clip and clip[-1][0] == frame: clip[-1][1] += wait
                        else: clip.append([frame,wait])
                    elif command == 'attack' and release is None: release = ticks
                if clip: states[state] = clip
                if state == 'Attack': states['windup'] = (release or 0)/30
            result[match.group(1)] = states
    wanted = {u['animation'] for u in json.loads((ROOT/'game/data/warcraft_roster.json').read_text())}
    return {key:result[key] for key in sorted(wanted)}


if __name__ == '__main__':
    target = ROOT/'game/data/warcraft_sequences.json'
    target.write_text(json.dumps(extract(),indent=2)+'\n')
