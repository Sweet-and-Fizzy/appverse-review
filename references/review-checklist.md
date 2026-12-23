# Appverse Reviewer Process

> **Related Docs:**
> [Appverse Review Rubric](https://openondemand.connectci.org/appverse-review-rubric) |
> [Appverse Contributor Guide](https://openondemand.connectci.org/appverse-contributor-documentation) |
> [Appverse README Template](https://github.com/tamu-edu/appverse_readme_template)

This page takes you through a review. The criteria are in the
[Review Rubric](https://openondemand.connectci.org/appverse-review-rubric).

We want apps the HPC community can deploy and maintain, and that don't
confuse people browsing the catalog. We are not looking for perfection.

An automated tool reads the repo and writes a report: findings with the file
and line each comes from, levels for portability, documentation and upkeep,
and a suggested decision. The portal shows the report as a review page. The
tool suggests. You decide.

## A review in brief

1. **Open your review**, from the email you got when you were assigned or
   from Manage Appverse Repos. See [Before you start](#before-you-start).
2. **Decide whether the app belongs in the catalog.** See
   [Step 1](#step-1-gate-the-app).
3. **Record the duplicate check for each app**, with your reason. You can't
   accept an app without it. See [Duplicate check](#duplicate-check).
4. **Check the findings** against the repo. Change the ones that don't hold
   and add what the report missed. See [Step 3](#step-3-check-the-findings).
5. **Edit the Email to Contributor.** The portal adds the greeting and the
   decision. See [Step 4](#step-4-curate-the-feedback).
6. **Write the Public Summary.** It tells people deciding whether to deploy
   the app how far to rely on the review, so say what you checked, what you
   sampled and what you did not check.
7. **Choose a decision for each app**, then click the button named after it,
   such as **Accept with suggestions**. This saves your work and opens a
   preview. It does not send anything. See
   [Step 5](#step-5-decide-and-send).
8. **Read the preview.** Click **Send to** followed by the contributor's name
   to send it, or **Back to the review** to keep working.
9. **If you chose Accept with suggestions, publish later.** The app is not
   listed yet, so the contributor can take up your suggestions first. When
   they're ready, open the review again and click **Publish app and
   review**. See
   [Publishing after Accept with suggestions](#publishing-after-accept-with-suggestions).

## What a review is, and what we ask of you

A review is a best-effort look at an app by a volunteer, with help from an
automated report. It is not a security audit or a certification, and a
listing is not an endorsement. We publish what the review found, and
deployers decide for themselves.

We ask you to do at least this:

1. Check every security finding, every gate result, and every failure or
   warning of Low severity or above. Open the cited lines and decide whether
   each finding holds. For the rest, a sample is enough.
2. If the app runs its own server code, such as a proxy or a Passenger app,
   read that code yourself. The report can miss the real problem there.
3. Correct findings that don't hold, and add problems the report missed.
4. Write the Public Summary before you send. Say what you checked, what you
   sampled, and what you did not check.
5. If you don't know how to check something, ask the Appverse team on Slack
   before you decide, and leave an internal note saying what is open.

You are not expected to find everything. A clear record of what you checked
is what makes the review useful.

## Before you start

**If a PM assigned you a review**, open the link in your assignment email.
You can do everything on that review, including sending the decision. If
you can't take it on, use **Turn down this review** on the review page
and someone else will be assigned.

**If you are an Appverse PM**, repos are listed on
[Manage Appverse Repos](https://openondemand.connectci.org/appverse/manage-repos).
Each repo's card shows whether it is live and where its review stands.
**Open review** opens the newest review, and **Run automated check** starts
one for a repo that has none. Assign a reviewer on the card, where the menu
shows whose skills match the repo's software, or in the Reviewer box on the
review page. A repo keeps its reviewer from round to round.

PMs get an email when a repo with no reviewer is submitted. To stop those,
turn off "Appverse review emails" on your account's edit page.

**Check the commit first.** The review page shows the commit the report was
run on. If the repo has changed since then in a way that matters, click
**Recheck** before you write anything. A recheck is a new review, and
nothing you wrote on the old one carries over.

In a later round, findings that are new since the last round are marked
**New**. Check the earlier ones against the current commit too.

## Step 1: Gate the app

Decide whether the app belongs in the catalog before you look at its
quality.

| Question | If no |
|----------|-------|
| Is it an Open OnDemand app? | Reject. No automated check catches this, so it is your call |
| Does this app serve software not already in the catalog? | See "Duplicate check" below |
| Is the repository public? | It can't be included. The report checks this |
| Does it have an open source license? | It can't be included. The report checks this |
| Is there a maintainer who will respond to issues? | Note it in the Public Summary. An abandoned repo is a Reject |

A repo can hold several apps. Answer these once for the repo, then give each
app its own decision.

The report also checks each app against the catalog. A problem shows up as a
**Catalog checks** item in the app's list. If a result looks wrong, check by
hand (see the appendix).

### Software entry check

An app is listed under a Software entry in the catalog. If the app's
`software` value matches none, decide which case it is before you decide on
the app. The page will not stop you accepting an app with no entry.

- **The software belongs in the catalog.** Create the entry with the **Add
  the Software entry** link on the Software row. Then click **Re-sync from
  GitHub** on the repo's card, or ask a PM to.
- **It's a typo, or the software exists under another name.** Ask the
  contributor to correct the `software` value.
- **The software does not belong in the catalog.** Request changes if the
  app should point at different software. Reject if the app itself is out of
  scope.

### Duplicate check

If the software already has apps in the catalog, compare this app with them:

- **Same app, different site configuration.** Reject. Encourage the
  contributor to document their configuration in the existing app, or to
  contribute changes upstream.
- **Same app, forked with minor changes.** Reject, unless the fork adds
  significant new capability.
- **A maintained fork of an abandoned app in the catalog.** Not a duplicate.
  Review it on its own merits.
- **Same software, a meaningfully different approach.** Accept. Examples are
  containerized versus module-based, GPU versus CPU, or AlphaFold 2 versus
  AlphaFold 3 support.

Choose Request changes instead of Reject when the contributor could make the
app a meaningfully different approach.

Each app has a **Duplicate check** under its levels, listing the published
apps for the same software. Record the outcome before you accept the app,
and give your reason: name the apps you compared and say how this one
differs or which one it copies. When the page says the software was
suggested by the tool, treat that as a guess and check it.

## Step 2: Read the review page

The page is a set of lists. **Repository** comes first, then one list for
each app. In each list:

- **Blocking** holds the findings that limit your decision (Step 5).
- **Findings** holds the rest, worst first, each linked to its evidence on
  GitHub.
- **Passed checks** is folded. Open it, since it also holds checks that were
  not run.
- **Dismissed by the reviewer** holds findings a reviewer set aside.

An empty Security section does not mean the app is safe.

The sidebar holds each app's **Decision**, the **Email to Contributor**, the
**Public Summary** and **Internal notes**.

Each level runs from best to most caution. The rubric defines them.

| Axis | Levels |
|------|--------|
| Portability | Portable · Needs site config · Site-specific |
| Documentation | Complete · Adequate · Minimal |
| Upkeep | Well maintained · Active · Inactive |

## Step 3: Check the findings

Changes to a finding save as you go. **Save draft** saves the rest. Nothing
you change reaches the contributor until you send the decision.

As you go, check that:

1. The required files are there: `appverse.yml` or `manifest.yml`,
   `README.md`, a license file, and the standard OOD layout. A required
   check marked **Not checked** is one the tool could not run. Check it
   yourself, then use **Edit** to record Passed or Failed and what you
   checked.
2. Each security finding is real. The tool confirms that the cited line
   exists, not that it shows the problem.
3. The Portability, Documentation and Upkeep levels match what you see.
4. The draft email's advice would work for this repo. Advice that is sound
   in general, such as adding `set -e`, can break a particular script.

### Changing a finding

Use **Edit** on a finding to change its **Severity**, mark it **Not a
finding**, or reword it. Give your reason in **Note to the contributor**.
The tool's original stays on record beside yours.

Some findings cite only demo, docs, example or test files, which a site does
not install. If one doesn't matter to a deployer, mark it **Not a finding**
and say why.

Your changes last for this round only. The next round starts again from the
tool's findings.

### Adding a finding

Use **+ Add finding** at the bottom of the list it belongs in. Pick the rule
code, or Other, and give a severity, a summary and the `file:line` evidence.

### Changing a level

Click the pencil beside a level, pick the new one and give your reason. The
reason is for reviewers only.

## Step 4: Curate the feedback

The **Email to Contributor** box starts with the tool's draft. Edit it so
that:

- Every item is also a finding on the page. If you spot a problem the report
  missed, add it as a finding first.
- It includes every failed gate and every finding of Low severity or above.
- Each item is specific. Name the file and line, say what to change, and
  link an example where one exists.

The portal adds the greeting, each app's decision and how to re-submit, so
leave those and a sign-off out. Keep the draft's opening thanks, and make
sure the praise is true of this app.

The fixes are one numbered list under **Must fix**, **Should fix** and
**Suggestions (optional)**. Keep that shape. Must fix is the findings that
block listing, so if you change a finding's severity, check that its item
still sits under the right label. Rewrite any item that reads like a
finding's summary instead of a sentence to the contributor.

**Good feedback:**
> The README lists prerequisites but doesn't include installation steps. Please add a section showing how to clone and deploy the app (see [ProteinStructure-OOD](https://github.com/EpiGenomicsCode/ProteinStructure-OOD) for an example).

**Poor feedback:**
> README needs work.

The [Best Practices](https://openondemand.connectci.org/appverse-contributor-documentation#best-practices)
section of the Contributor Guide has recommendations you can share.

## Step 5: Decide and send

Use the [Decision rubric](https://openondemand.connectci.org/appverse-review-rubric#decision-rubric)
to choose Accept, Accept with suggestions, Request changes or Reject for
each app. The page calls a Reject "Decline".

These are a Reject:

- A Critical security finding: one tagged potentially malicious, or one that
  can't be fixed without redesigning the app (see the rubric's
  [Security](https://openondemand.connectci.org/appverse-review-rubric#security)
  section).
- An abandoned or unmaintained repo. Whether an inactive repo is abandoned
  is your call.
- A duplicate, as described in Step 1.

Levels never decide on their own. "Site-specific", "Minimal" or "Inactive"
tells deployers what to read before they deploy. It is not a reason to
reject.

The page does not offer a decision milder than the findings allow, and under
each app's Decision it names the finding that sets the limit. A serious
security finding limits every app in the repo, because installing any app
clones the whole repo. If a limit looks wrong, change the finding and give
your reason.

To send:

1. Before an Accept, use **Public view** to check the public page.
2. Click the send button, which is labelled with your decision.
3. Read the preview. It shows what will change in the catalog and the email
   as it will go. Nothing goes out until you click **Send to** followed by
   the contributor's name.

**Preview email** shows the same email earlier, without sending.

What sending does:

| Decision | Catalog | Review | Contributor |
|----------|---------|--------|-------------|
| Accept | The repo and the app go live | Published with them | Told it is in the catalog |
| Accept with suggestions | Nothing goes live yet | Not public until you publish | Told it is accepted and not live yet |
| Request changes | A new app stays out. A live one stays listed, and only the update is sent back | Stays unpublished | Asked to fix the repo on GitHub and re-submit |
| Reject (Decline) | A new app stays out. A live one stays listed, and only the update is declined | Never published | Told the repo was not accepted |

In a repo with several apps, each app moves on its own, and the repo goes
live when any app is accepted. A repo that is already live stays live
whatever you decide. If a live app
should come out of the catalog, for example because it is malicious or has a
license problem, tell the Appverse team on Slack.

Don't publish, unpublish or change the status of an app or repo yourself.
Sending the decision does all of that.

### Publishing after Accept with suggestions

Accept with suggestions accepts the app without listing it yet. The pause
is there so the contributor can make some of the suggested changes before
the app goes public. The email tells them the suggestions are optional.

Their reply comes to your inbox. When they say they are done, or that they
are happy with the app as it is, open the same review again and click
**Publish app and review**. That lists the app and makes the review public.

Nothing is published on its own. If the contributor doesn't reply, publish
when it makes sense to you. You can also publish right away.

## After the decision

After you send, the findings and levels are locked. You can still add
internal notes and edit the Public Summary, for example to say what the
contributor has fixed since.

Contributor replies to the decision email come to your own inbox. Log
anything decided by email in the internal notes.

- **Update decision** lets you change the decision and the email. The
  contributor gets an "Updated:" email that replaces the earlier one.
- **Start the next round** re-submits the repo for the contributor and runs
  a new check. Use it when they tell you by email that they have fixed
  things.

## Who sees what, and when

The contributor can read the tool's findings as soon as the report lands,
with a note that a reviewer will confirm, change or remove them. Your
changes and your email reach them only when you send. The public sees the
review only while the repo is live.

| On the review | Contributor, before you send | Contributor, after you send | Public, while the repo is live |
|---------------|------------------------------|-----------------------------|--------------------------------|
| The tool's findings | Yes, as the tool wrote them | Yes, with your changes, less the ones you dismissed | Yes, with your changes, less the ones you dismissed |
| Your own findings | No | Yes | Yes |
| A finding's note to the contributor | No | Yes | No |
| Each app's decision | No | Yes | Yes |
| Levels | No | No | Yes |
| Public Summary | No | No | Yes |
| Your reason for changing a level | No | No | No |
| Email to Contributor | No | Yes | No |
| Internal notes | No | No | No |
| The tool's suggested decision | No | No | No |
| The Potentially malicious marker | No | No | No |

## Appendix: Reading the catalog by hand

If the page says the catalog was not read, or a Catalog checks result looks
wrong, you can query the catalog yourself. The commands are in the tool's
README, under
[Checking the catalog by hand](https://github.com/Sweet-and-Fizzy/appverse-review#checking-the-catalog-by-hand).
