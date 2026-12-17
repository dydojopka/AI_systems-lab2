; Dota 2 counterpick adviser (Lab 2, patch 7.42a).
; Load this file, then (reset) and (run).

(deftemplate consultation
   (slot enemy (type STRING))
   (slot position (type STRING) (allowed-values "Mid" "Carry")))

(deftemplate candidate
   (slot threat (type STRING))
   (slot hero (type STRING))
   (slot reason (type STRING)))

(deffunction choose-option (?prompt $?labels)
   (loop-for-count (?i 1 (length$ ?labels))
      (printout t "  " ?i ") " (nth$ ?i ?labels) crlf))
   (while TRUE do
      (printout t ?prompt crlf)
      (bind ?line (readline))
      (if (eq ?line EOF) then (return EOF))
      (bind ?fields (explode$ ?line))
      (if (= (length$ ?fields) 1) then
         (bind ?number (nth$ 1 ?fields))
         (if (and (integerp ?number)
                  (>= ?number 1)
                  (<= ?number (length$ ?labels))) then
            (return ?number)))
      (printout t "Enter one number from 1 to " (length$ ?labels) "." crlf)))

(defrule ask-consultation
   =>
   (printout t "Dota 2 counterpick adviser" crlf)
   (bind ?enemies (create$ "Huskar" "Axe" "Bristleback" "Medusa"
                          "Phantom Lancer" "Storm Spirit" "Other hero"))
   (bind ?enemy (choose-option "Enemy hero:" (expand$ ?enemies)))
   (if (eq ?enemy EOF) then
      (printout t "Consultation cancelled." crlf)
      (return))
   (bind ?positions (create$ "Mid" "Carry"))
   (bind ?position (choose-option "Your position:" (expand$ ?positions)))
   (if (eq ?position EOF) then
      (printout t "Consultation cancelled." crlf)
      (return))
   (assert (consultation (enemy (nth$ ?enemy ?enemies))
                         (position (nth$ ?position ?positions)))))

; Domain rules: infer candidates for the enemy and position.

(defrule cp01-huskar-mid-scythe
   (consultation (enemy "Huskar") (position "Mid"))
   =>
   (assert (candidate (threat "Berserker's Blood at low health") (hero "Necrophos")
      (reason "Reaper's Scythe deals more damage the more health Huskar is missing, punishing him for fighting at low health."))))

(defrule cp02-huskar-carry-regen
   (consultation (enemy "Huskar") (position "Carry"))
   =>
   (assert (candidate (threat "Berserker's Blood regeneration") (hero "Drow Ranger")
      (reason "With Aghanim's Scepter, Frost Arrows stack Hypothermia to reduce the health regeneration Huskar relies on."))))

(defrule cp03-axe-mid-call
   (consultation (enemy "Axe") (position "Mid"))
   =>
   (assert (candidate (threat "Berserker's Call") (hero "Outworld Destroyer")
      (reason "Astral Imprisonment can make a taunted ally temporarily invulnerable during Axe's initiation."))))

(defrule cp04-axe-mid-helix
   (consultation (enemy "Axe") (position "Mid"))
   =>
   (assert (candidate (threat "Counter Helix") (hero "Viper")
      (reason "The Break from Viper Strike temporarily disables Counter Helix, preventing Axe from spinning in response to attacks."))))

(defrule cp05-axe-carry-feast
   (consultation (enemy "Axe") (position "Carry"))
   =>
   (assert (candidate (threat "Berserker's Call and Counter Helix") (hero "Lifestealer")
      (reason "Feast heals Lifestealer based on Axe's max health even when Axe's armor reduces his attack damage. Rage does not block the taunt."))))

(defrule cp06-bristleback-mid-break
   (consultation (enemy "Bristleback") (position "Mid"))
   =>
   (assert (candidate (threat "Bristleback passive") (hero "Viper")
      (reason "The Break from Viper Strike temporarily turns off damage reduction from the sides and rear and stops passive Quill Spray procs."))))

(defrule cp07-bristleback-carry-break
   (consultation (enemy "Bristleback") (position "Carry"))
   =>
   (assert (candidate (threat "Bristleback passive") (hero "Phantom Assassin")
      (reason "Aghanim's Scepter unlocks Fan of Knives, whose Break temporarily disables Bristleback's passive damage reduction."))))

(defrule cp08-medusa-mid-emp
   (consultation (enemy "Medusa") (position "Mid"))
   =>
   (assert (candidate (threat "Mana Shield") (hero "Invoker")
      (reason "E.M.P. drains the mana Medusa needs for Mana Shield to absorb damage."))))

(defrule cp09-medusa-carry-mana-break
   (consultation (enemy "Medusa") (position "Carry"))
   =>
   (assert (candidate (threat "Mana Shield") (hero "Anti-Mage")
      (reason "Mana Break burns Medusa's mana with each hit, depleting the resource that powers Mana Shield."))))

(defrule cp10-phantom-lancer-mid-pulse
   (consultation (enemy "Phantom Lancer") (position "Mid"))
   =>
   (assert (candidate (threat "Juxtapose illusions") (hero "Leshrac")
      (reason "Pulse Nova repeatedly damages all nearby illusions without needing to identify the real Phantom Lancer."))))

(defrule cp11-phantom-lancer-carry-cleave
   (consultation (enemy "Phantom Lancer") (position "Carry"))
   =>
   (assert (candidate (threat "Juxtapose illusions") (hero "Sven")
      (reason "Great Cleave lets Sven damage several clustered illusions with each attack instead of clearing them one at a time."))))

(defrule cp12-storm-spirit-mid-leash
   (consultation (enemy "Storm Spirit") (position "Mid"))
   =>
   (assert (candidate (threat "Ball Lightning escape") (hero "Puck")
      (reason "Dream Coil leashes Storm Spirit, preventing him from casting Ball Lightning while leashed."))))

(defrule cp13-storm-spirit-carry-chrono
   (consultation (enemy "Storm Spirit") (position "Carry"))
   =>
   (assert (candidate (threat "Ball Lightning escape") (hero "Faceless Void")
      (reason "Chronosphere prevents Storm Spirit from casting Ball Lightning if it catches him between jumps."))))

(deffunction threat-after (?first ?second)
   (> (str-compare (fact-slot-value ?first threat) (fact-slot-value ?second threat)) 0))

(defrule show-recommendations
   ; Wait for all applicable domain rules to assert their candidates.
   (declare (salience -10))
   (consultation (enemy ?enemy) (position ?position))
   =>
   (bind ?candidates (find-all-facts ((?c candidate)) TRUE))
   (bind ?count (length$ ?candidates))
   (if (= ?count 0) then
      (printout t "No recommendation for this enemy and position." crlf)
      (return))
   (if (> ?count 1) then
      (bind ?candidates (sort threat-after (expand$ ?candidates)))
      (bind ?threats (create$))
      (progn$ (?c ?candidates)
         (bind ?threats (create$ ?threats (fact-slot-value ?c threat))))
      (bind ?choice (choose-option "Which threat matters most?"
                                   (expand$ ?threats) "No preference (show all)"))
      (if (eq ?choice EOF) then
         (printout t "Consultation cancelled." crlf)
         (return))
      (if (<= ?choice ?count) then
         (bind ?candidates (create$ (nth$ ?choice ?candidates)))))
   (printout t "Against " ?enemy " as " ?position ":" crlf)
   (progn$ (?c ?candidates)
      (printout t "Counterpick: " (fact-slot-value ?c hero) crlf
                  "Threat: " (fact-slot-value ?c threat) crlf
                  "Why: " (fact-slot-value ?c reason) crlf)))
