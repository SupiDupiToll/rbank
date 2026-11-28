export type DemoTransactionSource =
  | "ADMIN"
  | "TRANSFER"
  | "CHECKOUT"
  | "DONATION"
  | "REFUND"
  | "LOAN_DISBURSEMENT"
  | "LOAN_REPAYMENT"
  | "CARD_TOPUP"
  | "PAYOUT";

export type DemoCurrency = "EUR" | "AIR";

export type DemoTransaction = {
  id: string;
  date: string;
  description: string;
  counterparty?: string;
  type: "INCOMING" | "OUTGOING";
  amount: number;
  currency: DemoCurrency;
  source: DemoTransactionSource;
};

export type DemoRecipient = {
  customerId: string;
  displayName: string;
  email: string;
};

export type DemoFestgeldAccount = {
  id: string;
  label: string;
  amount: number;
  interestRate: number;
  status: "ACTIVE" | "UNLOCKED" | "PAID_OUT";
  startDate: string;
  endDate: string;
};

export type DemoLoanProduct = {
  id: string;
  name: string;
  description: string;
  minAmount: number;
  maxAmount: number;
  minTermMonths: number;
  maxTermMonths: number;
  interestRate: number;
  oneTimeFeeCents: number;
};

export type DemoLoan = {
  id: string;
  name: string;
  status: "ACTIVE" | "PENDING" | "COMPLETED";
  amount: number;
  remainingAmount: number;
  termMonths: number;
  interestRate: number;
  createdAt: string;
  monthlyPayment: number;
};

export type DemoLoanPayment = {
  id: string;
  installment: number;
  date: string;
  amount: number;
  principal: number;
  interest: number;
  remaining: number;
  status: "PAID" | "SCHEDULED";
};

export type DemoMerchantSession = {
  token: string;
  status: "COMPLETED" | "PENDING" | "REFUNDED" | "CANCELLED";
  description: string;
  amount: number;
  customerName: string | null;
  date: string;
};

export type DemoMerchant = {
  id: string;
  name: string;
  merchantId: string;
  totalVolumeCents: number;
  volumeTodayCents: number;
  volumeMonthCents: number;
  sessions: DemoMerchantSession[];
};

export type DemoDonationBox = {
  id: string;
  name: string;
  slug: string;
  ownerName: string;
  ownerCustomerId: string;
  createdAt: string;
  collectedCents: number;
  donorCount: number;
};

export const demoCustomer = {
  customerId: "47291836",
  displayName: "Max Mustermann",
  firstName: "Max",
  email: "max.mustermann@example.de",
  phone: "+49 170 1234567",
  iban: "DE02 1203 0000 4729 1836 00",
  memberSince: "2021-03-14",
  balanceCents: 428750,
  airBalance: 12500,
  pinHint: "Jede 4-stellige PIN funktioniert – sie wird nicht geprüft.",
};

export const demoTransactions: DemoTransaction[] = [
  {
    id: "t01",
    date: "2026-11-26",
    description: "REWE Markt",
    counterparty: "REWE Markt GmbH",
    type: "OUTGOING",
    amount: 6432,
    currency: "EUR",
    source: "CHECKOUT",
  },
  {
    id: "t02",
    date: "2026-11-24",
    description: "Gehalt November",
    counterparty: "Nordlicht Studios GmbH",
    type: "INCOMING",
    amount: 245000,
    currency: "EUR",
    source: "ADMIN",
  },
  {
    id: "t03",
    date: "2026-11-23",
    description: "Miete Wohnung",
    counterparty: "Hausverwaltung Sommer",
    type: "OUTGOING",
    amount: 95000,
    currency: "EUR",
    source: "TRANSFER",
  },
  {
    id: "t04",
    date: "2026-11-22",
    description: "Kaffeehaus Central",
    counterparty: "Kaffeehaus Central",
    type: "OUTGOING",
    amount: 690,
    currency: "EUR",
    source: "CHECKOUT",
  },
  {
    id: "t05",
    date: "2026-11-20",
    description: "Max → Lisa Schmidt",
    counterparty: "Lisa Schmidt",
    type: "OUTGOING",
    amount: 2500,
    currency: "EUR",
    source: "TRANSFER",
  },
  {
    id: "t06",
    date: "2026-11-19",
    description: "Spende Tierheim Hoffnung",
    counterparty: "Tierheim Hoffnung",
    type: "OUTGOING",
    amount: 1000,
    currency: "EUR",
    source: "DONATION",
  },
  {
    id: "t07",
    date: "2026-11-18",
    description: "Rückerstattung TechStore 24",
    counterparty: "TechStore 24",
    type: "INCOMING",
    amount: 2499,
    currency: "EUR",
    source: "REFUND",
  },
  {
    id: "t08",
    date: "2026-11-16",
    description: "Spotify Premium",
    counterparty: "Spotify AB",
    type: "OUTGOING",
    amount: 1099,
    currency: "EUR",
    source: "CHECKOUT",
  },
  {
    id: "t09",
    date: "2026-11-15",
    description: "Community AirCoin Prämie",
    counterparty: "RBank",
    type: "INCOMING",
    amount: 2500,
    currency: "AIR",
    source: "ADMIN",
  },
  {
    id: "t10",
    date: "2026-11-13",
    description: "DB Fernverkehr",
    counterparty: "Deutsche Bahn AG",
    type: "OUTGOING",
    amount: 4990,
    currency: "EUR",
    source: "CHECKOUT",
  },
  {
    id: "t11",
    date: "2026-11-11",
    description: "Bäckerei Schmidt",
    counterparty: "Bäckerei Schmidt",
    type: "OUTGOING",
    amount: 840,
    currency: "EUR",
    source: "CHECKOUT",
  },
  {
    id: "t12",
    date: "2026-11-08",
    description: "Zinsen Festgeld",
    counterparty: "RBank",
    type: "INCOMING",
    amount: 1250,
    currency: "EUR",
    source: "ADMIN",
  },
  {
    id: "t13",
    date: "2026-11-05",
    description: "Apple Services",
    counterparty: "Apple Distribution International",
    type: "OUTGOING",
    amount: 299,
    currency: "EUR",
    source: "CHECKOUT",
  },
  {
    id: "t14",
    date: "2026-11-02",
    description: "Überweisung an Tom Fischer",
    counterparty: "Tom Fischer",
    type: "OUTGOING",
    amount: 4500,
    currency: "EUR",
    source: "TRANSFER",
  },
];

export const demoRecipients: DemoRecipient[] = [
  {
    customerId: "10928374",
    displayName: "Lisa Schmidt",
    email: "lisa.schmidt@example.de",
  },
  {
    customerId: "88572019",
    displayName: "Tom Fischer",
    email: "tom.fischer@example.de",
  },
  {
    customerId: "33117755",
    displayName: "Anna Weber",
    email: "anna.weber@example.de",
  },
  {
    customerId: "66204418",
    displayName: "Jonas Becker",
    email: "jonas.becker@example.de",
  },
  {
    customerId: "71420963",
    displayName: "Emma Wolf",
    email: "emma.wolf@example.de",
  },
];

export const demoFestgeldAccounts: DemoFestgeldAccount[] = [
  {
    id: "fg1",
    label: "Festgeld 12 Monate",
    amount: 500000,
    interestRate: 3.0,
    status: "ACTIVE",
    startDate: "2026-02-01",
    endDate: "2027-02-01",
  },
  {
    id: "fg2",
    label: "Festgeld 6 Monate",
    amount: 250000,
    interestRate: 2.4,
    status: "UNLOCKED",
    startDate: "2026-01-15",
    endDate: "2026-07-15",
  },
];

export const demoLoanProducts: DemoLoanProduct[] = [
  {
    id: "pr1",
    name: "Privatkredit",
    description: "Flexibel einsetzbar – für alles, was du brauchst.",
    minAmount: 100000,
    maxAmount: 5000000,
    minTermMonths: 6,
    maxTermMonths: 84,
    interestRate: 6.5,
    oneTimeFeeCents: 5000,
  },
  {
    id: "pr2",
    name: "Konsumkredit",
    description: "Kleine Beträge, kurze Laufzeit, schnelle Bewilligung.",
    minAmount: 50000,
    maxAmount: 1000000,
    minTermMonths: 3,
    maxTermMonths: 24,
    interestRate: 4.2,
    oneTimeFeeCents: 0,
  },
  {
    id: "pr3",
    name: "Autokredit",
    description: "Attraktive Konditionen für dein neues Fahrzeug.",
    minAmount: 200000,
    maxAmount: 8000000,
    minTermMonths: 12,
    maxTermMonths: 84,
    interestRate: 5.9,
    oneTimeFeeCents: 15000,
  },
];

export const demoLoans: DemoLoan[] = [
  {
    id: "l1",
    name: "Privatkredit",
    status: "ACTIVE",
    amount: 500000,
    remainingAmount: 406481,
    termMonths: 48,
    interestRate: 6.5,
    createdAt: "2026-03-12",
    monthlyPayment: 11862,
  },
  {
    id: "l2",
    name: "Konsumkredit",
    status: "PENDING",
    amount: 150000,
    remainingAmount: 150000,
    termMonths: 12,
    interestRate: 4.2,
    createdAt: "2026-11-20",
    monthlyPayment: 12776,
  },
  {
    id: "l3",
    name: "Autokredit",
    status: "COMPLETED",
    amount: 1200000,
    remainingAmount: 0,
    termMonths: 60,
    interestRate: 5.9,
    createdAt: "2024-06-20",
    monthlyPayment: 23100,
  },
];

export const demoLoanPayments: DemoLoanPayment[] = [
  {
    id: "p1",
    installment: 1,
    date: "2026-04-12",
    amount: 11862,
    principal: 10168,
    interest: 1694,
    remaining: 489832,
    status: "PAID",
  },
  {
    id: "p2",
    installment: 2,
    date: "2026-05-12",
    amount: 11862,
    principal: 10223,
    interest: 1639,
    remaining: 479609,
    status: "PAID",
  },
  {
    id: "p3",
    installment: 3,
    date: "2026-06-12",
    amount: 11862,
    principal: 10278,
    interest: 1584,
    remaining: 469331,
    status: "PAID",
  },
  {
    id: "p4",
    installment: 4,
    date: "2026-07-12",
    amount: 11862,
    principal: 10334,
    interest: 1528,
    remaining: 458997,
    status: "PAID",
  },
  {
    id: "p5",
    installment: 5,
    date: "2026-08-12",
    amount: 11862,
    principal: 10390,
    interest: 1472,
    remaining: 448607,
    status: "PAID",
  },
  {
    id: "p6",
    installment: 6,
    date: "2026-09-12",
    amount: 11862,
    principal: 10446,
    interest: 1416,
    remaining: 438161,
    status: "PAID",
  },
  {
    id: "p7",
    installment: 7,
    date: "2026-10-12",
    amount: 11862,
    principal: 10503,
    interest: 1359,
    remaining: 427658,
    status: "PAID",
  },
  {
    id: "p8",
    installment: 8,
    date: "2026-11-12",
    amount: 11862,
    principal: 10560,
    interest: 1302,
    remaining: 417098,
    status: "PAID",
  },
  {
    id: "p9",
    installment: 9,
    date: "2026-12-12",
    amount: 11862,
    principal: 10617,
    interest: 1245,
    remaining: 406481,
    status: "SCHEDULED",
  },
];

export const demoMerchants: DemoMerchant[] = [
  {
    id: "m1",
    name: "Kaffeehaus Central",
    merchantId: "mch_a1b2c3d4e5f6",
    totalVolumeCents: 128450,
    volumeTodayCents: 2740,
    volumeMonthCents: 38900,
    sessions: [
      {
        token: "tok_aaaa1111",
        status: "COMPLETED",
        description: "Latte Macchiato & Croissant",
        amount: 690,
        customerName: "Max Mustermann",
        date: "2026-11-22",
      },
      {
        token: "tok_aaaa2222",
        status: "COMPLETED",
        description: "Espresso doppio",
        amount: 420,
        customerName: "Lisa Schmidt",
        date: "2026-11-21",
      },
      {
        token: "tok_aaaa3333",
        status: "REFUNDED",
        description: "Cappuccino",
        amount: 480,
        customerName: "Tom Fischer",
        date: "2026-11-19",
      },
      {
        token: "tok_aaaa4444",
        status: "PENDING",
        description: "Kuchen & Filterkaffee",
        amount: 1150,
        customerName: null,
        date: "2026-11-27",
      },
    ],
  },
  {
    id: "m2",
    name: "TechStore 24",
    merchantId: "mch_9z8y7x6w5v4u",
    totalVolumeCents: 892300,
    volumeTodayCents: 0,
    volumeMonthCents: 210400,
    sessions: [
      {
        token: "tok_bbbb1111",
        status: "COMPLETED",
        description: "USB-C Kabel",
        amount: 2499,
        customerName: "Max Mustermann",
        date: "2026-11-18",
      },
      {
        token: "tok_bbbb2222",
        status: "COMPLETED",
        description: "Mauspad XL",
        amount: 1999,
        customerName: "Anna Weber",
        date: "2026-11-14",
      },
      {
        token: "tok_bbbb3333",
        status: "CANCELLED",
        description: "Headset Pro",
        amount: 59900,
        customerName: "Jonas Becker",
        date: "2026-11-09",
      },
    ],
  },
];

export const demoDonationBoxes: DemoDonationBox[] = [
  {
    id: "db1",
    name: "Klassenfahrt 2026",
    slug: "klassenfahrt-2026",
    ownerName: "Max Mustermann",
    ownerCustomerId: "47291836",
    createdAt: "2026-05-10",
    collectedCents: 125000,
    donorCount: 18,
  },
  {
    id: "db2",
    name: "Tierheim Hoffnung",
    slug: "tierheim-hoffnung",
    ownerName: "Lisa Schmidt",
    ownerCustomerId: "10928374",
    createdAt: "2026-06-02",
    collectedCents: 84250,
    donorCount: 31,
  },
  {
    id: "db3",
    name: "Klima-Rettung e.V.",
    slug: "klima-rettung",
    ownerName: "Tom Fischer",
    ownerCustomerId: "88572019",
    createdAt: "2026-07-21",
    collectedCents: 431200,
    donorCount: 96,
  },
  {
    id: "db4",
    name: "Vereinsheim Sonnenhof",
    slug: "vereinsheim-sonnenhof",
    ownerName: "Anna Weber",
    ownerCustomerId: "33117755",
    createdAt: "2026-09-03",
    collectedCents: 63200,
    donorCount: 12,
  },
];

export const demoCheckoutSession = {
  token: "pay_demo_9f3a2c",
  amount: 690,
  currency: "EUR",
  description: "Latte Macchiato & Croissant",
  merchant: {
    name: "Kaffeehaus Central",
    merchantId: "mch_a1b2c3d4e5f6",
  },
  expiresAt: "2026-11-28T18:45:00.000Z",
};

export type DemoAdminCustomer = {
  customerId: string;
  displayName: string;
  email: string;
  stackUserId: string;
  balanceCents: number;
  airBalance: number;
  blocked: boolean;
  joinedAt: string;
  transactions: DemoTransaction[];
};

export const demoAdminCustomers: DemoAdminCustomer[] = [
  {
    customerId: demoCustomer.customerId,
    displayName: demoCustomer.displayName,
    email: demoCustomer.email,
    stackUserId: "usr_demo_001",
    balanceCents: demoCustomer.balanceCents,
    airBalance: demoCustomer.airBalance,
    blocked: false,
    joinedAt: demoCustomer.memberSince,
    transactions: demoTransactions.slice(0, 6),
  },
  {
    customerId: "10928374",
    displayName: "Lisa Schmidt",
    email: "lisa.schmidt@example.de",
    stackUserId: "usr_demo_002",
    balanceCents: 315240,
    airBalance: 8000,
    blocked: false,
    joinedAt: "2022-07-08",
    transactions: [
      {
        id: "lisa1",
        date: "2026-11-25",
        description: "Gehalt November",
        type: "INCOMING",
        amount: 198000,
        currency: "EUR",
        source: "ADMIN",
      },
      {
        id: "lisa2",
        date: "2026-11-21",
        description: "Espresso doppio",
        type: "OUTGOING",
        amount: 420,
        currency: "EUR",
        source: "CHECKOUT",
      },
      {
        id: "lisa3",
        date: "2026-11-20",
        description: "Max → Lisa Schmidt",
        type: "INCOMING",
        amount: 2500,
        currency: "EUR",
        source: "TRANSFER",
      },
    ],
  },
  {
    customerId: "88572019",
    displayName: "Tom Fischer",
    email: "tom.fischer@example.de",
    stackUserId: "usr_demo_003",
    balanceCents: 90250,
    airBalance: 3500,
    blocked: false,
    joinedAt: "2023-01-19",
    transactions: [
      {
        id: "tom1",
        date: "2026-11-24",
        description: "Werkstudentenlohn",
        type: "INCOMING",
        amount: 84000,
        currency: "EUR",
        source: "ADMIN",
      },
      {
        id: "tom2",
        date: "2026-11-19",
        description: "Cappuccino",
        type: "INCOMING",
        amount: 480,
        currency: "EUR",
        source: "REFUND",
      },
      {
        id: "tom3",
        date: "2026-11-02",
        description: "Überweisung an Tom Fischer",
        type: "INCOMING",
        amount: 4500,
        currency: "EUR",
        source: "TRANSFER",
      },
    ],
  },
  {
    customerId: "33117755",
    displayName: "Anna Weber",
    email: "anna.weber@example.de",
    stackUserId: "usr_demo_004",
    balanceCents: 1825000,
    airBalance: 15000,
    blocked: false,
    joinedAt: "2021-11-02",
    transactions: [
      {
        id: "anna1",
        date: "2026-11-26",
        description: "Dividende ETF-Depot",
        type: "INCOMING",
        amount: 32400,
        currency: "EUR",
        source: "ADMIN",
      },
      {
        id: "anna2",
        date: "2026-11-17",
        description: "Mauspad XL",
        type: "OUTGOING",
        amount: 1999,
        currency: "EUR",
        source: "CHECKOUT",
      },
      {
        id: "anna3",
        date: "2026-11-10",
        description: "Kreditrate Autokredit",
        type: "OUTGOING",
        amount: 23100,
        currency: "EUR",
        source: "LOAN_REPAYMENT",
      },
    ],
  },
  {
    customerId: "66204418",
    displayName: "Jonas Becker",
    email: "jonas.becker@example.de",
    stackUserId: "usr_demo_005",
    balanceCents: 56780,
    airBalance: 1200,
    blocked: true,
    joinedAt: "2024-04-27",
    transactions: [
      {
        id: "jonas1",
        date: "2026-11-12",
        description: "Einzahlung",
        type: "INCOMING",
        amount: 10000,
        currency: "EUR",
        source: "ADMIN",
      },
      {
        id: "jonas2",
        date: "2026-11-09",
        description: "Headset Pro",
        type: "OUTGOING",
        amount: 59900,
        currency: "EUR",
        source: "CHECKOUT",
      },
    ],
  },
  {
    customerId: "71420963",
    displayName: "Emma Wolf",
    email: "emma.wolf@example.de",
    stackUserId: "usr_demo_006",
    balanceCents: 1248930,
    airBalance: 4200,
    blocked: false,
    joinedAt: "2020-09-15",
    transactions: [
      {
        id: "emma1",
        date: "2026-11-23",
        description: "Honorar Designprojekt",
        type: "INCOMING",
        amount: 145000,
        currency: "EUR",
        source: "ADMIN",
      },
      {
        id: "emma2",
        date: "2026-11-08",
        description: "Spende Klima-Rettung",
        type: "OUTGOING",
        amount: 5000,
        currency: "EUR",
        source: "DONATION",
      },
    ],
  },
];

export type DemoAdminPendingLoan = {
  id: string;
  customerId: string;
  customerName: string;
  productName: string;
  amount: number;
  interestRate: number;
  termMonths: number;
  monthlyPayment: number;
  createdAt: string;
};

export const demoAdminPendingLoans: DemoAdminPendingLoan[] = [
  {
    id: "pl1",
    customerId: "10928374",
    customerName: "Lisa Schmidt",
    productName: "Konsumkredit",
    amount: 150000,
    interestRate: 4.2,
    termMonths: 12,
    monthlyPayment: 12776,
    createdAt: "2026-11-20",
  },
  {
    id: "pl2",
    customerId: "66204418",
    customerName: "Jonas Becker",
    productName: "Privatkredit",
    amount: 800000,
    interestRate: 6.5,
    termMonths: 36,
    monthlyPayment: 24588,
    createdAt: "2026-11-26",
  },
];

export type DemoAdminActiveLoan = {
  id: string;
  customerId: string;
  customerName: string;
  productName: string;
  amount: number;
  remainingAmount: number;
  interestRate: number;
  monthlyPayment: number;
};

export const demoAdminActiveLoans: DemoAdminActiveLoan[] = [
  {
    id: "al1",
    customerId: "47291836",
    customerName: "Max Mustermann",
    productName: "Privatkredit",
    amount: 500000,
    remainingAmount: 406481,
    interestRate: 6.5,
    monthlyPayment: 11862,
  },
  {
    id: "al2",
    customerId: "33117755",
    customerName: "Anna Weber",
    productName: "Autokredit",
    amount: 1200000,
    remainingAmount: 640000,
    interestRate: 5.9,
    monthlyPayment: 23100,
  },
  {
    id: "al3",
    customerId: "88572019",
    customerName: "Tom Fischer",
    productName: "Privatkredit",
    amount: 300000,
    remainingAmount: 214500,
    interestRate: 6.5,
    monthlyPayment: 9200,
  },
];

export type DemoAdminFestgeldAccount = {
  id: string;
  customerId: string;
  customerName: string;
  label: string;
  amount: number;
  interestRate: number;
  status: "ACTIVE" | "UNLOCKED" | "PAID_OUT";
  startDate: string;
  endDate: string;
};

export const demoAdminFestgeldAccounts: DemoAdminFestgeldAccount[] = [
  {
    id: "afg1",
    customerId: "47291836",
    customerName: "Max Mustermann",
    label: "Festgeld 12 Monate",
    amount: 500000,
    interestRate: 3.0,
    status: "ACTIVE",
    startDate: "2026-02-01",
    endDate: "2027-02-01",
  },
  {
    id: "afg2",
    customerId: "47291836",
    customerName: "Max Mustermann",
    label: "Festgeld 6 Monate",
    amount: 250000,
    interestRate: 2.4,
    status: "UNLOCKED",
    startDate: "2026-01-15",
    endDate: "2026-07-15",
  },
  {
    id: "afg3",
    customerId: "33117755",
    customerName: "Anna Weber",
    label: "Festgeld 24 Monate",
    amount: 1000000,
    interestRate: 3.4,
    status: "ACTIVE",
    startDate: "2025-11-01",
    endDate: "2027-11-01",
  },
  {
    id: "afg4",
    customerId: "10928374",
    customerName: "Lisa Schmidt",
    label: "Festgeld 12 Monate",
    amount: 500000,
    interestRate: 3.0,
    status: "ACTIVE",
    startDate: "2026-06-10",
    endDate: "2027-06-10",
  },
];

export type DemoAirTransaction = {
  id: string;
  date: string;
  customerId: string;
  customerName: string;
  description: string;
  type: "INCOMING" | "OUTGOING";
  amount: number;
};

export const demoAirTransactions: DemoAirTransaction[] = [
  {
    id: "air1",
    date: "2026-11-15",
    customerId: "47291836",
    customerName: "Max Mustermann",
    description: "Community-Prämie",
    type: "INCOMING",
    amount: 2500,
  },
  {
    id: "air2",
    date: "2026-11-12",
    customerId: "10928374",
    customerName: "Lisa Schmidt",
    description: "Umfrage belohnt",
    type: "INCOMING",
    amount: 1000,
  },
  {
    id: "air3",
    date: "2026-11-08",
    customerId: "88572019",
    customerName: "Tom Fischer",
    description: "AirCoin an Anna",
    type: "OUTGOING",
    amount: 500,
  },
  {
    id: "air4",
    date: "2026-11-03",
    customerId: "33117755",
    customerName: "Anna Weber",
    description: "Community-Prämie",
    type: "INCOMING",
    amount: 1500,
  },
];
