class EhLeaveTier < ApplicationRecord
  belongs_to :eh_leave_policy
  belongs_to :organisation
end
