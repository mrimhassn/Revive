# Burnout Guidance Plan

This document defines the student-facing guidance content for the ReVive burnout
assessment. It supports three risk levels: **Low**, **Medium**, and **High**.

The content is educational and supportive only. It is **not a medical diagnosis**
and does not replace care from a qualified professional.

> This guidance is for awareness and educational support only and is not medical advice.

## How guidance is selected

1. The latest saved assessment determines the student's risk level.
2. **Base guidance items** for that level always appear. They have no conditions.
3. **Feature-aware items** are added when all their conditions match the latest
   assessment features.
4. Items are ordered by priority and display order.
5. The response is capped at **6 items** so the student is not overwhelmed.
6. For **High**, professional-support guidance is always included.

Feature names and thresholds must stay aligned with the ML model and the backend
validation contract.

## Risk level plans

### Low risk

**What this level means:** The student's responses suggest a relatively low level
of burnout strain. This is a good time to protect existing habits and notice early
warning signs.

**Main goal:** Maintain balance, keep recovery time, and prevent escalation.

#### 7-day plan

| Day | Action |
|---|---|
| 1 | Set a consistent wake-up time for the week. |
| 2 | Plan study in focused blocks with short breaks. |
| 3 | Do 20–30 minutes of movement you enjoy. |
| 4 | Contact a friend or family member. |
| 5 | Take five minutes to check your stress level. |
| 6 | Remove or postpone one unnecessary task. |
| 7 | Review the week and choose one habit to keep. |

#### Daily habits

- Aim for a regular sleep and wake time, with 7–9 hours of sleep where possible.
- Study in focused blocks and take real breaks away from the desk.
- Include some physical movement most days.
- Keep at least one regular social contact.
- Use a short wind-down routine before bed.
- Notice early signs of strain instead of waiting until you feel exhausted.

#### Weekly review

- Did I keep a steady sleep routine?
- Did study time stay within reasonable limits?
- Did I move my body at least a few times?
- Did I spend time with someone I trust?
- What is one habit I want to protect next week?

#### When to get help

Consider talking to a counselor or health professional if stress, low mood, sleep
problems, or anxiety persist for more than two weeks, get worse, or start to
interfere with study, relationships, or daily life.

---

### Medium risk

**What this level means:** The student's responses suggest noticeable burnout
strain. This is a signal to reduce overload and rebuild recovery time. It is not a
diagnosis, but it deserves attention.

**Main goal:** Reduce strain, restore sleep and recovery, and strengthen support.

#### 7-day plan

| Day | Action |
|---|---|
| 1 | Write down the three biggest sources of stress this week. |
| 2 | Reduce, postpone, or ask for help with one commitment. |
| 3 | Protect a realistic sleep window. |
| 4 | Talk to someone you trust about how you are doing. |
| 5 | Take a 20-minute walk or do light activity. |
| 6 | Schedule a recovery block and keep it. |
| 7 | Review the week and plan one change for next week. |

#### Daily habits

- Keep a steady sleep and wake time and aim for 7–9 hours of sleep.
- Take short breaks between study blocks instead of pushing through.
- Avoid caffeine late in the day and reduce late-night screen time.
- Include one recovery activity each day.
- Stay in contact with at least one supportive person.
- Set a reasonable stopping time for study.
- Ask for extensions or help before deadlines become overwhelming.

#### Weekly review

- Which stressor affected me most this week?
- Did I get enough sleep to function?
- Did I take breaks before I became exhausted?
- Did I ask for help or talk to someone?
- What can I reduce or change next week?

#### When to get help

Consider contacting a university counselor or qualified professional if symptoms
continue for more than two weeks, are getting worse, or make it difficult to
sleep, study, eat, or take care of daily responsibilities. If anxiety or low mood
is intense, do not wait for it to become a crisis.

---

### High risk

**What this level means:** The student's responses suggest a high level of burnout
strain. This should be taken seriously. It is not a diagnosis, but support is
important now.

**Main goal:** Prioritize safety and professional support, reduce academic load
where possible, and keep a basic daily routine.

#### 7-day plan

| Day | Action                                                                       |
| --- | ---------------------------------------------------------------------------- |
| 1   | Contact a university counselor, health professional, or trusted person.      |
| 2   | Tell an academic advisor or student-support staff member that you need help. |
| 3   | Set a minimum routine: wake, eat, wash, rest, sleep.                         |
| 4   | Check in with someone you trust.                                             |
| 5   | Take a short walk or spend a few minutes outside if you can.                 |
| 6   | Review urgent responsibilities and postpone what can wait.                   |
| 7   | Follow up with your support person and review what you need next.            |

#### Daily habits

- Focus on the basics: sleep, food, water, hygiene, and rest.
- Keep a regular wake-up time, even if sleep has been difficult.
- Avoid long periods of isolation; contact someone you trust.
- Reduce study to essential tasks and ask for flexibility.
- Use gentle movement or time outside if it feels manageable.
- Keep appointments with counselors or health professionals.
- Do not use alcohol or other substances to cope with distress.

#### Weekly review

- Did I contact someone who can support me?
- Did I manage the most urgent responsibilities without trying to do everything?
- Did I keep a basic daily routine?
- Am I getting enough sleep and food?
- Do I need more help or a change to my academic plan?

#### When to get help urgently

Seek immediate help if the student:

- Is thinking about harming themselves or someone else.
- Feels unable to keep themselves safe.
- Has severe chest pain, trouble breathing, fainting, or another medical emergency.
- Is unable to eat, drink, or care for themselves.

Contact local emergency services, a crisis line, or the nearest emergency
department. If possible, stay with someone trusted while getting help.

For non-emergency support, contact the university counseling service or a
qualified mental-health professional. Helpline numbers should come from backend
configuration or approved university support information, not hard-coded content.

---

## Feature-aware add-ons

These items are shown only when the latest assessment meets the condition. All
conditions in one item must match. Conditions use the ML feature names.

| Trigger | Focus | Example item title |
|---|---|---|
| `sleep_hours < 6` | Sleep recovery | Rebuild a steadier sleep routine |
| `stress_level >= 4` | Daily stress reset | Lower stress with a short daily reset |
| `anxiety_score >= 10` | Anxiety support | Steady yourself when anxiety rises |
| `depression_score >= 10` | Low-mood support | Reach out if low mood persists |
| `exam_pressure >= 4` | Exam planning | Make an exam plan you can follow |
| `study_hours_per_day > 8` | Study overload | Rebalance a heavy study load |
| `social_support <= 2` | Connection | Strengthen one source of support |
| `financial_stress >= 4` | Financial pressure | Get practical help with financial stress |
| `family_expectation >= 4` | Family pressure | Set a boundary around family pressure |
| `physical_activity <= 1` | Gentle movement | Add a small amount of movement |

Low, Medium, and High each have tailored versions of these items so the tone and
next step match the risk level.

## Selection rules

1. Load active base items for the latest risk level.
2. Load active conditional items for that level.
3. Keep a conditional item only when every condition matches the latest assessment.
4. Always include professional-support items for High.
5. Sort by `priority` descending, then `display_order` ascending.
6. Deduplicate and limit the response to 6 items.
7. If no conditional item matches, return the base items.

## Backend data contract

The seed file contains a `version`, `disclaimer`, `max_items`, and an `items` array.

### Guidance item fields

| JSON field | Database column | Type | Notes |
|---|---|---|---|
| `risk_level` | `RiskLevel` | string | Low, Medium, or High |
| `category` | `Category` | string | Maximum 50 characters |
| `title` | `Title` | string | Maximum 150 characters |
| `content` | `Content` | string | Plain text, maximum 1000 characters |
| `display_order` | `DisplayOrder` | int | Order within the level |
| `is_active` | `IsActive` | bool | Only active items are returned |
| `priority` | `Priority` | int | Higher values are shown first |
| `conditions` | `CriteriaJson` | JSON / nullable | Empty array for base items |

### Condition operators

- `<`
- `<=`
- `>`
- `>=`
- `==`

Example:

```json
{
  "field": "sleep_hours",
  "operator": "<",
  "value": 6
}
```

## Content safety rules

- Use supportive, plain language.
- Do not diagnose burnout, depression, or anxiety.
- Do not recommend medication or specific treatment.
- Do not blame the student for their symptoms.
- Encourage professional support when strain is persistent or severe.
- Include urgent-help guidance for High risk.
- Keep all content consistent with the non-diagnostic disclaimer.

## Review checklist

- [ ] Every risk level has at least three active base items.
- [ ] High always includes professional-support and urgent-help guidance.
- [ ] All conditions use valid ML feature names and operators.
- [ ] Titles are 150 characters or fewer.
- [ ] Content is 1000 characters or fewer.
- [ ] Categories are 50 characters or fewer.
- [ ] No item provides a diagnosis, medication advice, or guaranteed outcome.
