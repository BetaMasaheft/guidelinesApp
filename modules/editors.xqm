xquery version "3.1" encoding "UTF-8";

(:~
 : Resolve editor initials via BetMasApi GET /api/editors/{id}.
 : Keeps guidelines isolated from BetMas lists/ and Web modules;
 : a miss (HTTP 404) becomes a human-readable label.
 :
 : @author Pietro Liuzzo
 :)
module namespace editors = "http://betamasaheft.eu/guidelines/editors";

declare namespace test = "http://exist-db.org/xquery/xqsuite";

import module namespace http = "http://expath.org/ns/http-client";

(:~
 : Base URL for BetMasApi (no trailing slash). Override with BETMAS_API_URL
 : when Api is not co-located. Default is same-JVM Jetty so server-side
 : lookups never hairpin through the public nginx bot gate.
 :)
declare variable $editors:api-base := let $env := try {
	normalize-space(environment-variable("BETMAS_API_URL"))
} catch * { "" }
return if ($env) then
		replace($env, "/+$", "")
	else
		"http://127.0.0.1:8080/exist/apps/BetMasApi";

(:~
 : Strip whitespace and hash markers from a who/initials value.
 :)
declare
	%test:arg("key", "PL")
	%test:assertEquals("PL")
	%test:arg("key", "#PL")
	%test:assertEquals("PL")
	%test:arg("key", "  #PL  ")
	%test:assertEquals("PL")
function editors:normalize-key ($key as xs:string) as xs:string {
	replace(normalize-space($key), "#", "")
};

(:~
 : Human-readable stand-in when the API returns 404 or is unreachable.
 :)
declare
	%test:arg("key", "NOPE")
	%test:assertEquals("Unknown editor (NOPE)")
	%test:arg("key", "")
	%test:assertEquals("Unknown editor ()")
function editors:unknown ($key as xs:string) as xs:string {
	"Unknown editor (" || $key || ")"
};

(:~
 : Decode an HTTP response body to text (JSON may arrive as string or base64).
 :)
declare function editors:body-text ($raw as item()?) as xs:string {
	typeswitch ($raw)
		case xs:base64Binary return
			util:base64-decode($raw)
		case xs:string return
			$raw
		case empty-sequence() return
			""

		default return
			string($raw)
};

(:~
 : Pull the display name from a BetMasApi editors JSON body, or empty on failure.
 :)
declare
	%test:arg("text", '{"id":"PL","name":"Pietro Maria Liuzzo"}')
	%test:assertEquals("Pietro Maria Liuzzo")
	%test:arg("text", '{"id":"PL"}')
	%test:assertEmpty
	%test:arg("text", "not-json")
	%test:assertEmpty
function editors:name-from-json ($text as xs:string) as xs:string? {
	try {
		let $name := normalize-space(string(parse-json($text)?name))
		return if ($name) then
				$name
			else (
			)
	} catch * { () }
};

(:~
 : Map an HTTP status + body to the label callers see (name or Unknown editor).
 :)
declare
	%test:args("PL", "200", '{"id":"PL","name":"Pietro Maria Liuzzo"}')
	%test:assertEquals("Pietro Maria Liuzzo")
	%test:args("NOPE", "404", "")
	%test:assertEquals("Unknown editor (NOPE)")
	%test:args("PL", "500", "")
	%test:assertEquals("Unknown editor (PL)")
function editors:label-from-response ($key as xs:string, $status as xs:anyAtomicType, $body as item()?) as xs:string {
	let $code := xs:integer($status)
	return if ($code eq 200) then
			(editors:name-from-json(editors:body-text($body)), editors:unknown($key))[1]
		else
			editors:unknown($key)
};

(:~
 : Gets the name of the editor given the initials (leading # stripped).
 : Calls BetMasApi; turns HTTP 404 into editors:unknown($key).
 : Empty-key path is covered by XQSuite without HTTP; response mapping and
 : JSON parsing are covered above; live HTTP is Cypress against BetMasApi.
 :)
declare %test:arg("key", "") %test:assertEquals("Unknown editor ()") function editors:editorKey (
	$key as xs:string
) as xs:string {
	let $key := editors:normalize-key($key)
	return if ($key = "") then
			editors:unknown("")
		else
			try {
				let $url := $editors:api-base || "/api/editors/" || encode-for-uri($key)
				let $req := <http:request href="{ xs:anyURI($url) }" method="GET" timeout="10">
					<http:header name="Accept" value="application/json" />
				</http:request>
				let $response := http:send-request($req)
				let $status := xs:integer(($response[1]/@status, "0")[1])
				let $_ := if ($status ne 200 and $status ne 404) then
					util:log("WARN", "editors:editorKey " || $key || " unexpected status " || $status)
				else (
				)
				return editors:label-from-response($key, $status, $response[2])
			} catch * {
				let $_ := util:log("WARN", "editors:editorKey " || $key || " failed: " || $err:code || " " || $err:description)
				return editors:unknown($key)
			}
};

(:~
 : Reverse lookup is out of scope (API is lookup-only). Stub kept for imports.
 :)
declare %test:arg("key", "Pietro") %test:assertEquals("") function editors:editorNames (
	$key as xs:string
) as xs:string {
	""
};
