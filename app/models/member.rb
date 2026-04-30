class Member < ApplicationRecord
  belongs_to :organisation, inverse_of: :members
  has_many :leave_balances, dependent: :destroy, inverse_of: :member
end