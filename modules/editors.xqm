xquery version "3.1" encoding "UTF-8";

(:~
 : Resolve editor initials via BetMasApi GET /api/editors/{id}.
 : Keeps guidelines isolated from BetMas lists/ and Web modules;
 : a miss (HTTP 404) becomes a human-readable label.
 :
 : @author Pietro Liuzzo
 :)
module namespace editors = "http://betamasaheft.eu/guidelines/editors";

import module namespace http = "http://expath.org/ns/http-client";

(:~
 : Base URL for BetMasApi (no trailing slash). Override with BETMAS_API_URL
 : for local/docker; defaults to the public production origin.
 :)
declare variable $editors:api-base := let $env := try {
	normalize-space(environment-variable("BETMAS_API_URL"))
} catch * { "" }
return if ($env) then
		replace($env, "/+$", "")
	else
		"https://betamasaheft.eu";

(:~
 : Human-readable stand-in when the API returns 404 or is unreachable.
 :)
declare function editors:unknown ($key as xs:string) as xs:string {
	"Unknown editor (" || $key || ")"
};

(:~
 : Gets the name of the editor given the initials (leading # stripped).
 : Calls BetMasApi; turns HTTP 404 into editors:unknown($key).
 :)
declare function editors:editorKey ($key as xs:string) as xs:string {
	let $key := replace(normalize-space($key), "^#", "")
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
				return if ($status eq 200) then
						let $raw := $response[2]
						let $text := typeswitch ($raw)
							case xs:base64Binary return
								util:base64-decode($raw)
							case xs:string return
								$raw

							default return
								string($raw)
						let $json := parse-json($text)
						let $name := normalize-space(string($json?name))
						return if ($name) then
								$name
							else
								editors:unknown($key)
					else if ($status eq 404) then
						editors:unknown($key)
					else
						let $_ := util:log("warn", "editors:editorKey " || $key || " unexpected status " || $status)
						return editors:unknown($key)
			} catch * {
				let $_ := util:log("warn", "editors:editorKey " || $key || " failed: " || $err:code || " " || $err:description)
				return editors:unknown($key)
			}
};

(:~
 : Reverse lookup is out of scope for the API (lookup-only). Kept as a
 : no-op stub so existing imports keep compiling; returns empty string.
 :)
declare function editors:editorNames ($key as xs:string) as xs:string {
	let $_ := util:log("INFO", "editors:editorNames not supported via API; key=" || $key)
	return ""
};
