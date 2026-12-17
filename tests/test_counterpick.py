"""Run as: python tests/test_counterpick.py [clips command and arguments]."""

import re
import subprocess
import sys
from pathlib import Path


# One complete dialogue per domain rule, with the expected hero, threat and
# a key part of the explanation. Threat menu choices are alphabetic.
RULE_CASES = (
    ("1 1", "Necrophos", "Berserker's Blood at low health", "Reaper's Scythe"),
    ("1 2", "Drow Ranger", "Berserker's Blood regeneration", "With Aghanim's Scepter"),
    ("2 1 1", "Outworld Destroyer", "Berserker's Call", "Astral Imprisonment"),
    ("2 1 2", "Viper", "Counter Helix", "Break from Viper Strike"),
    ("2 2", "Lifestealer", "Berserker's Call and Counter Helix", "Rage does not block the taunt"),
    ("3 1", "Viper", "Bristleback passive", "stops passive Quill Spray procs"),
    ("3 2", "Phantom Assassin", "Bristleback passive", "Scepter unlocks Fan of Knives"),
    ("4 1", "Invoker", "Mana Shield", "E.M.P. drains"),
    ("4 2", "Anti-Mage", "Mana Shield", "Mana Break"),
    ("5 1", "Leshrac", "Juxtapose illusions", "Pulse Nova"),
    ("5 2", "Sven", "Juxtapose illusions", "Great Cleave"),
    ("6 1", "Puck", "Ball Lightning escape", "Dream Coil leashes"),
    ("6 2", "Faceless Void", "Ball Lightning escape", "Chronosphere"),
)


def main():
    command = sys.argv[1:] or ["clips"]
    inputs = [tuple(answers.split()) for answers, *_ in RULE_CASES]
    inputs.extend(
        [
            ("2", "1", "3"),  # no threat preference: show both
            ("7", "2"),  # unsupported enemy
            ("9", "1 2", "2", "mid", "1", "0", "2"),  # retry all three questions
        ]
    )
    commands = ['(load "counterpick.clp")']
    for answers in inputs:
        commands.extend(("(reset)", "(run)", *answers))
    result = subprocess.run(
        command,
        cwd=Path(__file__).resolve().parents[1],
        input="\n".join((*commands, "(exit)", "")),
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        errors="replace",
        check=True,
        timeout=60,
    )
    assert not re.search(r"\[[A-Z]+\d+\]", result.stdout), result.stdout
    dialogues = result.stdout.split("Dota 2 counterpick adviser")[1:]
    assert len(dialogues) == len(inputs), result.stdout

    for (answers, hero, threat, explanation), output in zip(RULE_CASES, dialogues):
        assert re.findall(r"(?m)^Counterpick: (.+)$", output) == [hero], (answers, output)
        assert f"Threat: {threat}\n" in output, (answers, output)
        assert re.search(r"(?m)^Why: .*" + re.escape(explanation), output), (answers, output)
        assert ("Which threat matters most?" in output) == (len(answers.split()) == 3), output

    both, unsupported, retried = dialogues[-3:]
    assert re.findall(r"(?m)^Counterpick: (.+)$", both) == ["Outworld Destroyer", "Viper"], both
    assert both.count("Why: ") == 2, both
    assert "No recommendation for this enemy and position." in unsupported, unsupported
    assert "Counterpick:" not in unsupported, unsupported
    assert "Enter one number from 1 to 7." in retried, retried
    assert retried.count("Enter one number from 1 to ") == 4, retried
    assert re.findall(r"(?m)^Counterpick: (.+)$", retried) == ["Viper"], retried
    print(f"PASS: {len(inputs)} dialogues ({len(RULE_CASES)} rules and 3 additional cases).")


if __name__ == "__main__":
    main()
