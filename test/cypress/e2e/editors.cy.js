/**
 * Optional live contract against BetMasApi GET /api/editors/{id}.
 * Requires Cypress.env('BETMAS_API_URL') — skipped in default CI
 * (XQSuite covers normalize / 404→label mapping without HTTP).
 */

const apiBase = Cypress.env("BETMAS_API_URL");

describe("editors API (cy.request)", () => {
	before(function () {
		if (!apiBase) {
			this.skip();
		}
	});

	it("resolves a known editor", () => {
		cy.request({
			url: `${apiBase}/api/editors/PL`,
			failOnStatusCode: false,
		}).then((res) => {
			expect(res.status).to.eq(200);
			expect(res.headers["content-type"] || "").to.include("json");
			expect(res.body).to.include({ id: "PL", name: "Pietro Maria Liuzzo" });
		});
	});

	it("returns 404 for an unknown editor", () => {
		cy.request({
			url: `${apiBase}/api/editors/NOPE`,
			failOnStatusCode: false,
		}).then((res) => {
			expect(res.status).to.eq(404);
		});
	});
});
