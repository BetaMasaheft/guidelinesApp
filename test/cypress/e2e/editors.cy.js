/**
 * Editors resolution goes through BetMasApi (GET /api/editors/{id}).
 * Mock with cy.intercept for UI flows; use cy.request for the API contract.
 */

const apiBase = Cypress.env("BETMAS_API_URL") || "https://betamasaheft.eu";

describe("editors API (cy.request)", () => {
	it("resolves a known editor", () => {
		cy.request({
			url: `${apiBase}/api/editors/PL`,
			failOnStatusCode: false,
		}).then((res) => {
			expect(res.status).to.eq(200);
			expect(res.body).to.include({ id: "PL", name: "Pietro Maria Liuzzo" });
		});
	});

	it("returns 404 for an unknown editor (guidelines humanizes this)", () => {
		cy.request({
			url: `${apiBase}/api/editors/NOPE`,
			failOnStatusCode: false,
		}).then((res) => {
			expect(res.status).to.eq(404);
		});
	});
});

describe("editors API (intercept mock)", () => {
	beforeEach(() => {
		cy.intercept("GET", "**/api/editors/PL", {
			statusCode: 200,
			body: { id: "PL", name: "Pietro Maria Liuzzo" },
		}).as("editorPl");

		cy.intercept("GET", "**/api/editors/NOPE", {
			statusCode: 404,
			body: {},
		}).as("editorNope");
	});

	it("mocked hit returns the display name body", () => {
		// Drive the intercept via the app origin so XHR/fetch matching applies;
		cy.visit("/", { failOnStatusCode: false });
		cy.window()
			.then((win) => win.fetch(`${apiBase}/api/editors/PL`).then((r) => r.json()))
			.then((body) => {
				expect(body).to.deep.equal({ id: "PL", name: "Pietro Maria Liuzzo" });
			});
		cy.wait("@editorPl");
	});

	it("mocked miss is 404 for guidelines to turn into Unknown editor (NOPE)", () => {
		cy.visit("/", { failOnStatusCode: false });
		cy.window()
			.then((win) =>
				win.fetch(`${apiBase}/api/editors/NOPE`).then((r) => ({
					status: r.status,
				})),
			)
			.then((res) => {
				expect(res.status).to.eq(404);
			});
		cy.wait("@editorNope");
	});
});
