extends RefCounted
class_name MatchContext

## Compatibility ingress; gameplay implementations accept only MatchRuntime.
static func from_host(host: Object) -> MatchRuntime:
	if host is MatchRuntime:
		return host
	if host is Game:
		return host.runtime
	push_error("Expected a MatchRuntime or Game compatibility facade")
	return null
