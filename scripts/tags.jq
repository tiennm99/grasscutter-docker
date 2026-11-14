# Adds `.tags` to every variant in variants.json: its own tag, its short
# game-version tag (such as 7.0), and `latest` for the variant `.latest` names.
#
# The short tag comes from the number at the end of the variant tag
# (lunagc-7.0 gives 7.0; grasscutter-2.8-dev gives none). When several
# variants share a version, `.aliases` in variants.json names the one the short
# tag points at; the filter stops with an error until it does.
#
# Usage: jq -f scripts/tags.jq variants.json

def version: (capture("-(?<v>[0-9]+\\.[0-9]+)$") | .v) // null;

. as $root
| ($root.aliases // {}) as $pick
| (
	$root.variants
	| map(select(.tag | version != null))
	| group_by(.tag | version)
	| map(
		(.[0].tag | version) as $v
		| map(.tag) as $tags
		| {
			key: $v,
			value: (
				if ($tags | length) == 1 and ($pick[$v] == null) then $tags[0]
				elif ($pick[$v] != null) and ($pick[$v] | IN($tags[])) then $pick[$v]
				elif $pick[$v] != null then error("aliases.\"\($v)\" is \($pick[$v]), not one of: \($tags | join(", "))")
				else error("version \($v) has several variants (\($tags | join(", "))); name one in aliases")
				end
			)
		}
	)
	| from_entries
) as $short
| ([$pick | keys[] | select($short[.] == null)] as $bad
	| if ($bad | length) > 0 then error("aliases name no variant for: \($bad | join(", "))") else . end)
| .variants
| map(
	.tag as $t
	| . + {tags: ([$t] + [$short | to_entries[] | select(.value == $t) | .key] + (if $t == $root.latest then ["latest"] else [] end))}
)
