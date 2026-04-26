FactoryBot.define do
  factory :eh_leave_balance_transaction do
    member { nil }
    leave_category { nil }
    amount { "9.99" }
    unit_type { "MyString" }
    transaction_type { "MyString" }
    effective_at { "2026-04-26" }
    reason { "MyString" }
    id { "" }
  end
end
