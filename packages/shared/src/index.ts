export type RentStatus = "bekliyor" | "bugun" | "kısmi" | "tamamlandı" | "gecikti" | "kısmi_gecikmiş";
export type Money = number;

export function paymentTotal(payments: { amount: Money }[]): Money {
  return payments.reduce((sum, payment) => sum + payment.amount, 0);
}

export function remainingAmount(expected: Money, paid: Money): Money {
  return Math.max(0, Number((expected - paid).toFixed(2)));
}

export function rentStatus(expected: Money, paid: Money, dueDate: string, today = new Date()): RentStatus {
  const remaining = remainingAmount(expected, paid);
  if (remaining === 0) return "tamamlandı";
  const due = new Date(`${dueDate}T23:59:59`);
  const current = new Date(today.getFullYear(), today.getMonth(), today.getDate());
  const dueDay = new Date(due.getFullYear(), due.getMonth(), due.getDate());
  if (dueDay.getTime() < current.getTime()) return paid > 0 ? "kısmi_gecikmiş" : "gecikti";
  if (dueDay.getTime() === current.getTime()) return paid > 0 ? "kısmi" : "bugun";
  return paid > 0 ? "kısmi" : "bekliyor";
}

export function monthDueDate(year: number, month: number, day: number): string {
  const lastDay = new Date(Date.UTC(year, month, 0)).getUTCDate();
  return `${year}-${String(month).padStart(2, "0")}-${String(Math.min(day, lastDay)).padStart(2, "0")}`;
}

export function formatTRY(value: number): string {
  return new Intl.NumberFormat("tr-TR", { style: "currency", currency: "TRY", maximumFractionDigits: 2 }).format(value);
}

export function maskIban(iban: string): string {
  const normalized = iban.replace(/\s/g, "");
  return normalized.length < 10 ? normalized : `${normalized.slice(0, 6)} **** **** ${normalized.slice(-4)}`;
}
