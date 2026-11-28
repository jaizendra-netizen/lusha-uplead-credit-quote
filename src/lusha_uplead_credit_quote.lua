-- Credit and plan arithmetic for the OneGTMLab comparison "Lusha vs UpLead":
-- https://www.onegtmlab.dev/tool-directory/compare/lusha-vs-uplead
-- Every figure is what that page states (verified 25 Oct 2026, read again 28 Nov 2026).
-- Where the page is silent the value is nil and the report prints "not stated".
-- Money is kept in cents so the totals are exact. Works on Lua 5.1 to 5.5.
local M = {}

M.SOURCE = "https://www.onegtmlab.dev/tool-directory/compare/lusha-vs-uplead"
M.READ = "page verified 25 Oct 2026, read 28 Nov 2026"

-- Credits per record
M.LUSHA_EMAIL = 1        -- per verified email
M.LUSHA_PHONE = 5        -- per phone number
M.LUSHA_SEARCH_PER = 25  -- a search costs 1 credit per 1 to 25 results
M.UPLEAD_CONTACT = 1     -- email and mobile direct dial together

-- API limits
M.LUSHA_PER_CALL = 100       -- search and enrich take up to 100 contacts per call
M.LUSHA_PER_SECOND = 25      -- default per account, all endpoints
M.UPLEAD_PER_MINUTE = 500    -- requests a minute; no bulk endpoint

-- Lusha: a plan carries its seats. monthly / annual are cents a month; annual_total cents a year.
M.LUSHA = {
  { name = "Lusha Free",    monthly = 0,     annual = nil,   annual_total = nil,    credits_month = 40,   credits_year = nil,    api = true, api_note = "strict rate limits" },
  { name = "Lusha Starter", monthly = 4990,  annual = 3745,  annual_total = 44910,  credits_month = 400,  credits_year = 4800,   api = true, api_note = "strict rate limits" },
  { name = "Lusha Pro",     monthly = 6990,  annual = 5245,  annual_total = 62910,  credits_month = 600,  credits_year = 7200,   api = true },
  -- Premium at the slider's default; the slider changes the price. Scale is a custom quote and is not listed.
  { name = "Lusha Premium", monthly = 39990, annual = 29995, annual_total = 359910, credits_month = 3400, credits_year = 40800,  api = true },
}

-- UpLead: credits a month (monthly billing) or a year (annual billing); extra credits in cents each.
-- Essentials lists no API; the comparison table ticks the Enrichment API on Plus; full API is Professional (custom).
M.UPLEAD = {
  { name = "UpLead Essentials", monthly = 9900,  annual = 7400,  credits_month = 170, credits_year = 2040, extra = 60, api = false },
  { name = "UpLead Plus",       monthly = 19900, annual = 14900, credits_month = 400, credits_year = 4800, extra = 50, api = "enrichment only" },
}

local function ceil_div(a, b) return math.floor((a + b - 1) / b) end
M.ceil_div = ceil_div

local function round(x) return math.floor(x + 0.5) end

-- pick(billing, annual_value, monthly_value): never fall through to the monthly value when the annual one is nil
local function pick(billing, annual, monthly)
  if billing == "annual" then return annual end
  return monthly
end

function M.money(cents)
  if cents == nil then return "not stated" end
  return string.format("$%d.%02d", math.floor(cents / 100), cents % 100)
end

-- job: contacts, phones, found (0..1), searched (results you pull from searches, 0 = none),
--      billing "annual"|"monthly", months, need_api (bool)
function M.validate(job)
  if type(job.contacts) ~= "number" or job.contacts < 1 or job.contacts % 1 ~= 0 then return nil, "contacts must be a positive integer" end
  job.phones = job.phones or 0
  job.found = job.found or 1
  job.searched = job.searched or 0
  job.months = job.months or 1
  job.billing = job.billing or "annual"
  if job.phones < 0 or job.phones > job.contacts then return nil, "phones must be between 0 and contacts" end
  if job.found < 0 or job.found > 1 then return nil, "found rate must be between 0 and 1" end
  if job.searched < 0 then return nil, "searched must be 0 or more" end
  if job.months < 1 then return nil, "months must be 1 or more" end
  if job.billing ~= "annual" and job.billing ~= "monthly" then return nil, "billing must be annual or monthly" end
  return job
end

-- A miss is not charged on either side (Lusha: the billing FAQ; UpLead: contacts whose email fails
-- verification are skipped). The page notes one Lusha intro page differs.
function M.found_contacts(job) return round(job.contacts * job.found) end
function M.found_phones(job) return math.min(round(job.phones * job.found), M.found_contacts(job)) end

function M.lusha_credits(job)
  return M.found_contacts(job) * M.LUSHA_EMAIL + M.found_phones(job) * M.LUSHA_PHONE
    + ceil_div(job.searched, M.LUSHA_SEARCH_PER)
end

function M.uplead_credits(job)
  return M.found_contacts(job) * M.UPLEAD_CONTACT
end

-- Lusha: credits come with the plan. Monthly billing spreads the job over the months; annual grants the year's
-- credits up front. The page does not give an extra-credit price, so a plan that is too small is "short".
function M.lusha_plan(spec, job)
  local credits = M.lusha_credits(job)
  local price = pick(job.billing, spec.annual, spec.monthly)
  local allowance = pick(job.billing, spec.credits_year, spec.credits_month)
  if price == nil or allowance == nil then return { plan = spec.name, status = "not stated for " .. job.billing .. " billing" } end
  local months = job.billing == "annual" and 12 or job.months
  local need = job.billing == "annual" and credits or ceil_div(credits, job.months)
  local cost = job.billing == "annual" and spec.annual_total or price * months
  local short = math.max(need - allowance, 0)
  local status = short == 0 and "ok" or ("short by " .. short .. " credits (extra credit price not stated on the page)")
  return { plan = spec.name, credits = credits, allowance = allowance, months = months, cost = cost, short = short, status = status }
end

-- UpLead: extra credits are priced, so a plan is always usable; the total includes them.
function M.uplead_plan(spec, job)
  local credits = M.uplead_credits(job)
  local price = job.billing == "annual" and spec.annual or spec.monthly
  local months = job.billing == "annual" and 12 or job.months
  local allowance = job.billing == "annual" and spec.credits_year or spec.credits_month * job.months
  local extra = math.max(credits - allowance, 0)
  local cost = price * months + extra * spec.extra
  local api = spec.api
  local status = "ok"
  if job.need_api and api == false then status = "no API listed on this plan" end
  if job.need_api and api == "enrichment only" then status = "ok (Enrichment API only; full API is Professional, a custom quote)" end
  return { plan = spec.name, credits = credits, allowance = allowance, months = months, extra_credits = extra,
           cost = cost, status = status }
end

-- Calls and time to enrich the found contacts through each API.
function M.api_load(job)
  local n = job.contacts
  local lusha_calls = ceil_div(n, M.LUSHA_PER_CALL)
  local up_calls = n
  return {
    lusha_calls = lusha_calls, lusha_seconds = ceil_div(lusha_calls, M.LUSHA_PER_SECOND),
    uplead_calls = up_calls, uplead_minutes = ceil_div(up_calls, M.UPLEAD_PER_MINUTE),
  }
end

function M.quote(job)
  local j, err = M.validate(job)
  if not j then return nil, err end
  local out = { source = M.SOURCE, read = M.READ, lusha_credits = M.lusha_credits(j), uplead_credits = M.uplead_credits(j),
                lusha = {}, uplead = {}, api = M.api_load(j) }
  for _, s in ipairs(M.LUSHA) do out.lusha[#out.lusha + 1] = M.lusha_plan(s, j) end
  for _, s in ipairs(M.UPLEAD) do out.uplead[#out.uplead + 1] = M.uplead_plan(s, j) end
  return out
end

-- Cheapest entry that covers the job (Lusha: not short; UpLead: has the API when you need one).
function M.cheapest(plans, require_ok)
  local best
  for _, p in ipairs(plans) do
    local usable = p.cost ~= nil and (not require_ok or p.status:sub(1, 2) == "ok")
    if usable and (best == nil or p.cost < best.cost) then best = p end
  end
  return best
end

function M.render(q)
  local out = { string.format("Source: %s (%s)", q.source, q.read), "" }
  out[#out + 1] = string.format("Credits: Lusha %d (1 per email, 5 per phone, 1 per 25 search results), UpLead %d (1 per contact, email and mobile together)",
    q.lusha_credits, q.uplead_credits)
  for _, p in ipairs(q.lusha) do
    out[#out + 1] = p.cost and string.format("  %s: %s for %d months, %s", p.plan, M.money(p.cost), p.months, p.status)
      or string.format("  %s: %s", p.plan, p.status)
  end
  for _, p in ipairs(q.uplead) do
    out[#out + 1] = string.format("  %s: %s for %d months, %d extra credits, %s", p.plan, M.money(p.cost), p.months, p.extra_credits, p.status)
  end
  local l, u = M.cheapest(q.lusha, true), M.cheapest(q.uplead, true)
  out[#out + 1] = ""
  out[#out + 1] = "Cheapest covering: " .. (l and (l.plan .. " " .. M.money(l.cost)) or "none listed") ..
    ", " .. (u and (u.plan .. " " .. M.money(u.cost)) or "none listed")
  out[#out + 1] = string.format("API: Lusha %d calls (up to 100 contacts each), about %d s at 25 a second; UpLead %d calls (no bulk endpoint), about %d min at 500 a minute",
    q.api.lusha_calls, q.api.lusha_seconds, q.api.uplead_calls, q.api.uplead_minutes)
  return table.concat(out, "\n")
end

return M
