package.path = "./src/?.lua;" .. package.path
local q = require("lusha_uplead_credit_quote")

local failures, count = 0, 0
local function eq(got, want, label)
  count = count + 1
  if got ~= want then failures = failures + 1; print("FAIL " .. label .. ": got " .. tostring(got) .. " want " .. tostring(want)) end
end
local function quote(job) return assert(q.quote(job)) end

-- credits: Lusha 1 per email + 5 per phone, UpLead 1 per contact
local a = quote({ contacts = 1000, phones = 100, found = 0.8 })
eq(a.lusha_credits, 800 + 80 * 5, "lusha credits")
eq(a.uplead_credits, 800, "uplead credits")

-- search results cost 1 credit per 25
eq(quote({ contacts = 100, searched = 260 }).lusha_credits, 100 + 11, "search credits")

-- annual: Lusha Starter has 4,800 credits a year for $449.10
local s = quote({ contacts = 3000, billing = "annual" })
eq(s.lusha[2].cost, 44910, "starter annual total")
eq(s.lusha[2].status, "ok", "starter covers 3000")
eq(s.lusha[1].status, "not stated for annual billing", "free has no annual price")

-- a plan that is too small is short, never multiplied
local big = quote({ contacts = 6000, billing = "annual" })
eq(big.lusha[2].short, 6000 - 4800, "starter short")
eq(big.lusha[3].status, "ok", "pro covers 6000")

-- monthly: spread over months
local m = quote({ contacts = 900, billing = "monthly", months = 3 })
eq(m.lusha[2].cost, 4990 * 3, "starter monthly x3")
eq(m.lusha[2].status, "ok", "300 a month fits 400")

-- UpLead extras: 400 contacts monthly on Essentials (170) = 230 extra at $0.60
local u = quote({ contacts = 400, billing = "monthly" })
eq(u.uplead[1].extra_credits, 230, "essentials extra")
eq(u.uplead[1].cost, 9900 + 230 * 60, "essentials cost")
eq(u.uplead[2].cost, 19900, "plus covers 400")

-- API gating
local api = quote({ contacts = 100, need_api = true })
eq(api.uplead[1].status, "no API listed on this plan", "essentials no API")
eq(api.uplead[2].status:sub(1, 2), "ok", "plus enrichment")
eq(q.cheapest(api.uplead, true).plan, "UpLead Plus", "cheapest with API")

-- API load
local l = q.api_load({ contacts = 1250 })
eq(l.lusha_calls, 13, "lusha calls")
eq(l.lusha_seconds, 1, "lusha seconds")
eq(l.uplead_calls, 1250, "uplead calls")
eq(l.uplead_minutes, 3, "uplead minutes")

-- validation
eq(select(2, q.quote({ contacts = 0 })), "contacts must be a positive integer", "zero contacts")
eq(select(2, q.quote({ contacts = 10, phones = 11 })), "phones must be between 0 and contacts", "phones")
eq(select(2, q.quote({ contacts = 10, found = 2 })), "found rate must be between 0 and 1", "found")
eq(select(2, q.quote({ contacts = 10, billing = "weekly" })), "billing must be annual or monthly", "billing")

-- money and the report
eq(q.money(44910), "$449.10", "money")
eq(q.money(nil), "not stated", "money nil")
local text = q.render(quote({ contacts = 500, phones = 50 }))
eq(text:find("lusha-vs-uplead", 1, true) ~= nil, true, "report names the page")
eq(text:find("not stated", 1, true) ~= nil, true, "report says not stated")

print(count - failures .. "/" .. count .. " checks passed")
os.exit(failures == 0 and 0 or 1)
