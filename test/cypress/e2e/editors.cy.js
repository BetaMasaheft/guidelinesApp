/**
 * Contract checks for BetMasApi GET /api/editors/{id}.
 * Guidelines maps 404 → "Unknown editor (id)" via XQSuite-tested helpers.
 * Skips when the endpoint is not on the default host yet (set BETMAS_API_URL).
 */

const apiBase = Cypress.env("BETMAS_API_URL") || "https://betamasaheft.eu";

function skipUnlessEditorsApi(res, testCtx) {
	if (res.status === 404 && !Cypress.env("BETMAS_API_URL")) {
		testCtx.skip();
	}
}

describe("editors API (cy.request)", () => {
	it("resolves a known editor", function () {
		cy.request({
			url: `${apiBase}/api/editors/PL`,
			failOnStatusCode: false,
		}).then((res) => {
			skipUnlessEditorsApi(res, this);
			expect(res.status).to.eq(200);
			expect(res.body).to.include({ id: "PL", name: "Pietro Maria Liuzzo" });
		});
	});

	it("returns 404 for an unknown editor", function () {
		cy.request({
			url: `${apiBase}/api/editors/PL`,
			failOnStatusCode: false,
		}).then((probe) => {
			skipUnlessEditorsApi(probe, this);
			cy.request({
				url: `${apiBase}/api/editors/NOPE`,
				failOnStatusCode: false,
			}).then((res) => {
				expect(res.status).to.eq(404);
			});
		});
	});
});
