FactoryBot.define do
  factory :eh_leave_tier do
    eh_leave_policy { nil }
    organisation { nil }
    accrual_frequency { "MyString" }
    accrual_amount { "9.99" }
    accrual_day { 1 }
    accrual_month { 1 }
    id { "" }
  end
end
