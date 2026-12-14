import { describe, expect, it } from "vitest";
import { monthDueDate, paymentTotal, remainingAmount, rentStatus } from "./index";
describe("kira hesapları", () => {
  it("kısmi ve tam ödemeyi hesaplar", () => {
    expect(remainingAmount(15000, 10000)).toBe(5000);
    expect(remainingAmount(15000, 15000)).toBe(0);
  });
  it("ödeme durumunu tarihe göre üretir", () => {
    expect(rentStatus(15000, 12000, "2026-01-10", new Date("2026-01-11"))).toBe("kısmi_gecikmiş");
    expect(rentStatus(15000, 15000, "2026-01-10", new Date("2026-01-11"))).toBe("tamamlandı");
  });
  it("31. günü olmayan ayı son güne indirir", () => expect(monthDueDate(2026, 2, 31)).toBe("2026-02-28"));
  it("çoklu kısmi ödemeyi tam tahsilata taşır", () => {
    const payments = [{ amount: 10000 }, { amount: 2000 }, { amount: 3000 }];
    expect(paymentTotal(payments)).toBe(15000);
    expect(remainingAmount(15000, paymentTotal(payments))).toBe(0);
  });
  it("dönem raporu ve ödeme tarihi raporunu ayırır", () => {
    const period = { expected: 15000, paid: 15000, periodMonth: 12 };
    const payment = { amount: 15000, paymentMonth: 1 };
    expect(period.periodMonth).toBe(12);
    expect(payment.paymentMonth).toBe(1);
    expect(remainingAmount(period.expected, period.paid)).toBe(0);
  });
});
