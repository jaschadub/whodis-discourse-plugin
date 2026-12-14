# whodis

A Discourse plugin that shows who invited each member, and who each member has
invited. Meant for invite-only communities where members vouch for the people
they bring in.

## What it adds

- **Posts:** "invited by @name" next to the author's name.
- **User cards:** who invited the member, and how many members they have invited.
- **Profiles:** the list of members they have invited, next to the "Invited By"
  line Discourse already shows.

Only the invite a member signed up with counts, the same rule Discourse uses for
"Invited By". An invite accepted later by an existing member is ignored, and an
invite that was deleted after it was used still counts.

## Settings

| Setting | Default | Meaning |
|---|---|---|
| `whodis_enabled` | on | Turns the plugin on or off. |
| `whodis_visible_to` | `members` | `everyone`, `members` (anyone logged in) or `staff`. Also applies to Discourse's own "Invited By" profile line. |
| `whodis_show_on_posts` | on | Show the inviter next to post authors. |

## Install

Add the repository to the `after_code` hook in `containers/app.yml` and rebuild:

```yaml
hooks:
  after_code:
    - exec:
        cd: $home/plugins
        cmd:
          - git clone https://github.com/jaschadub/whodis-discourse-plugin.git
```

```
cd /var/discourse && ./launcher rebuild app
```

## Tests

From a Discourse development checkout with this repository in `plugins/`:

```
LOAD_PLUGINS=1 bin/rspec plugins/whodis-discourse-plugin/spec
```

## Not included

There is no whole-community tree page. Click through cards and profiles to walk
the chain, or run a recursive query in the Data Explorer plugin.
