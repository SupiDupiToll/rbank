import XCTest
@testable import RBank

final class RBankLogicTests: XCTestCase {
    // MARK: Money

    func testParseCentsAcceptsGermanAndEnglishInput() {
        XCTAssertEqual(Money.parseCents("12,34"), 1234)
        XCTAssertEqual(Money.parseCents("12.34"), 1234)
        XCTAssertEqual(Money.parseCents("1234"), 123400)
        XCTAssertEqual(Money.parseCents("0,5"), 50)
        XCTAssertEqual(Money.parseCents(",50"), 50)
        XCTAssertEqual(Money.parseCents("12,3"), 1230)
        XCTAssertEqual(Money.parseCents("12,34 €"), 1234)
        XCTAssertEqual(Money.parseCents(" 1 250,00 "), 125000)
    }

    func testParseCentsRejectsInvalidInput() {
        XCTAssertNil(Money.parseCents(""))
        XCTAssertNil(Money.parseCents("   "))
        XCTAssertNil(Money.parseCents("abc"))
        XCTAssertNil(Money.parseCents("12,345"))
        XCTAssertNil(Money.parseCents("1.234,56"))
        XCTAssertNil(Money.parseCents("12,34,56"))
        XCTAssertNil(Money.parseCents("-5,00"))
        XCTAssertNil(Money.parseCents("12a"))
        XCTAssertNil(Money.parseCents("999999999999999999999999"))
    }

    func testEditableInput() {
        XCTAssertEqual(Money.editableInput(0), "0,00")
        XCTAssertEqual(Money.editableInput(1234), "12,34")
        XCTAssertEqual(Money.editableInput(5), "0,05")
        XCTAssertEqual(Money.editableInput(-1234), "12,34")
    }

    // MARK: Validatoren

    func testPINValidation() {
        XCTAssertTrue(RBankValidators.isPIN("1234"))
        XCTAssertTrue(RBankValidators.isPIN("123456"))
        XCTAssertFalse(RBankValidators.isPIN("123"))
        XCTAssertFalse(RBankValidators.isPIN("1234567"))
        XCTAssertFalse(RBankValidators.isPIN("12a4"))
        XCTAssertFalse(RBankValidators.isPIN(""))
    }

    func testCustomerIdAndEmailValidation() {
        XCTAssertTrue(RBankValidators.isCustomerId("12345678"))
        XCTAssertFalse(RBankValidators.isCustomerId("1234567"))
        XCTAssertFalse(RBankValidators.isCustomerId("1234567a"))
        XCTAssertTrue(RBankValidators.looksLikeEmail("kunde@example.de"))
        XCTAssertFalse(RBankValidators.looksLikeEmail("kunde.example.de"))
        XCTAssertFalse(RBankValidators.looksLikeEmail("kunde@example"))
    }

    func testLimitedText() {
        XCTAssertEqual(RBankValidators.limitedText("abcdef", limit: 3), "abc")
        XCTAssertEqual(RBankValidators.limitedText("abc", limit: 10), "abc")
    }

    // MARK: Festgeld

    func testFestgeldInterestForOneYear() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let end = start.addingTimeInterval(365 * 86_400)
        XCTAssertEqual(
            FestgeldMath.interestCents(amountCents: 100_000, annualRate: 5, startDate: start, endDate: end),
            5000
        )
        XCTAssertEqual(
            FestgeldMath.interestCents(amountCents: 100_000, annualRate: 0, startDate: start, endDate: end),
            0
        )
    }

    func testFestgeldDurationHasMinimumOneDay() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertEqual(FestgeldMath.durationDays(from: start, to: start), 1)
        XCTAssertEqual(
            FestgeldMath.durationDays(from: start, to: start.addingTimeInterval(90 * 86_400)),
            90
        )
    }

    func testFestgeldRemainingCountdown() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let remaining = FestgeldMath.remaining(endDate: now.addingTimeInterval(90_061), now: now)
        XCTAssertEqual(remaining.days, 1)
        XCTAssertEqual(remaining.hours, 1)
        XCTAssertEqual(remaining.minutes, 1)
        XCTAssertEqual(remaining.seconds, 1)
        XCTAssertFalse(remaining.expired)
        XCTAssertTrue(FestgeldMath.remaining(endDate: now, now: now).expired)
    }

    // MARK: Kredite

    func testLoanMonthlyPaymentZeroInterest() {
        XCTAssertEqual(
            LoanMath.monthlyPayment(amountCents: 120_000, annualRate: 0, termMonths: 12),
            10_000
        )
    }

    func testLoanMonthlyPaymentWithInterest() {
        XCTAssertEqual(
            LoanMath.monthlyPayment(amountCents: 100_000, annualRate: 6, termMonths: 12),
            8607
        )
        XCTAssertEqual(LoanMath.monthlyPayment(amountCents: 0, annualRate: 6, termMonths: 12), 0)
        XCTAssertEqual(LoanMath.monthlyPayment(amountCents: 100_000, annualRate: 6, termMonths: 0), 0)
    }

    // MARK: QR-Nutzlasten

    func testPersonalPayloadRoundTrip() {
        let id = "clx1234567890abcdefghijkl"
        let payload = RBankPayloadParser.personalPayload(userId: id)
        XCTAssertEqual(payload, "RBANK:PAY:\(id)")
        XCTAssertEqual(RBankPayloadParser.parse(payload), .recipient(userId: id))
        XCTAssertEqual(RBankPayloadParser.parse("  \(payload)\n"), .recipient(userId: id))
    }

    func testCheckoutPayloadVariants() {
        let token = "pay_0123456789abcdef01234567"
        XCTAssertEqual(RBankPayloadParser.parse("RBANK:CHECKOUT:\(token)"), .checkout(token: token))
        XCTAssertEqual(RBankPayloadParser.parse(token), .checkout(token: token))
        XCTAssertEqual(RBankPayloadParser.parse("https://rbank.sdtoll.de/pay/\(token)"), .checkout(token: token))
        XCTAssertEqual(RBankPayloadParser.parse("rbank.sdtoll.de/embed/pay/\(token)"), .checkout(token: token))
        XCTAssertEqual(
            RBankPayloadParser.parse("https://rbank.sdtoll.de/zahlungen/clx1234567890abcdefghijkl"),
            .recipient(userId: "clx1234567890abcdefghijkl")
        )
        XCTAssertEqual(
            RBankPayloadParser.parse("https://www.rbank.sdtoll.de/pay/\(token)"),
            .checkout(token: token)
        )
    }

    func testPayloadRejectsForeignHostsAndInvalidValues() {
        XCTAssertNil(RBankPayloadParser.parse(""))
        XCTAssertNil(RBankPayloadParser.parse("RBANK:PAY:ungueltig"))
        XCTAssertNil(RBankPayloadParser.parse("RBANK:CHECKOUT:pay_kurz"))
        XCTAssertNil(RBankPayloadParser.parse("https://example.com/pay/pay_0123456789abcdef01234567"))
        XCTAssertNil(RBankPayloadParser.parse("https://rbank.sdtoll.de/pay/pay_kurz"))
        XCTAssertNil(RBankPayloadParser.parse("https://rbank.sdtoll.de/zahlungen/123"))
        XCTAssertNil(RBankPayloadParser.parse("https://rbank.sdtoll.de/dashboard"))
    }

    // MARK: Decoding

    func testDecodesUserProfile() throws {
        let json = """
        {
          "id": "user_1",
          "balanceCents": 12345,
          "airBalance": 500,
          "customerId": "12345678",
          "displayName": "Mara Muster",
          "hasPin": true,
          "showDonationBoxesList": true,
          "transactions": []
        }
        """
        let profile = try JSONDecoder.rbank.decode(UserProfile.self, from: Data(json.utf8))
        XCTAssertEqual(profile.id, "user_1")
        XCTAssertEqual(profile.resolvedName, "Mara Muster")
        XCTAssertTrue(profile.hasPaymentPin)
        XCTAssertTrue(profile.donationsEnabled)
        XCTAssertEqual(profile.initials, "MM")
    }

    func testDecodesUserProfileWithoutNewFields() throws {
        let json = """
        {
          "balanceCents": 0,
          "airBalance": 0,
          "customerId": "12345678",
          "displayName": null,
          "transactions": []
        }
        """
        let profile = try JSONDecoder.rbank.decode(UserProfile.self, from: Data(json.utf8))
        XCTAssertEqual(profile.id, "")
        XCTAssertTrue(profile.hasPaymentPin)
        XCTAssertFalse(profile.donationsEnabled)
        XCTAssertEqual(profile.resolvedName, "Kunde 12345678")
    }

    func testDecodesLoanWithPayments() throws {
        let json = """
        {
          "id": "loan_1",
          "loanProductId": "prod_1",
          "amount": 100000,
          "interestRate": 6,
          "termMonths": 12,
          "monthlyPayment": 8607,
          "totalInterest": 3284,
          "totalRepayment": 103284,
          "remainingAmount": 90000,
          "oneTimeFeeCents": 0,
          "oneTimeFeePaid": true,
          "status": "ACTIVE",
          "purpose": "Umbau",
          "approvedAt": "2026-01-01T10:00:00.000Z",
          "paidOffAt": null,
          "createdAt": "2026-01-01T09:00:00Z",
          "loanProduct": { "name": "FlexKredit" },
          "payments": [
            {
              "id": "pay_1",
              "installmentNumber": 1,
              "scheduledDate": "2026-02-01T09:00:00.000Z",
              "paidAt": "2026-02-01T09:05:00.000Z",
              "amount": 8607,
              "principalPortion": 8107,
              "interestPortion": 500,
              "remainingBalance": 90000,
              "status": "PAID",
              "transactionId": "tx_1"
            }
          ],
          "nextPayment": null
        }
        """
        let loan = try JSONDecoder.rbank.decode(Loan.self, from: Data(json.utf8))
        XCTAssertEqual(loan.productName, "FlexKredit")
        XCTAssertEqual(loan.paidCount, 1)
        XCTAssertEqual(loan.paidPrincipal, 8107)
        XCTAssertEqual(loan.paidInterest, 500)
        XCTAssertEqual(loan.status, .active)
    }

    func testDecodesCardWithoutOptionalFields() throws {
        let json = """
        {
          "status": "ACTIVE",
          "balanceCents": 2500
        }
        """
        let card = try JSONDecoder.rbank.decode(BankCard.self, from: Data(json.utf8))
        XCTAssertEqual(card.status, .active)
        XCTAssertEqual(card.balanceCents, 2500)
        XCTAssertNil(card.cardLastFour)
    }

    func testDateParserAcceptsISO8601Variants() {
        XCTAssertNotNil(RBankDateParser.parse("2026-01-15T10:30:00.123Z"))
        XCTAssertNotNil(RBankDateParser.parse("2026-01-15T10:30:00Z"))
        XCTAssertNotNil(RBankDateParser.parse("2026-01-15T10:30:00.000+01:00"))
        XCTAssertNil(RBankDateParser.parse("kein datum"))
    }
}
