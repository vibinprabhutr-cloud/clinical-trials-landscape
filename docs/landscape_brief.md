# Obesity Clinical Trials Landscape: December 2026

**Audience:** business-development team at a mid-size pharma company
**Question:** How crowded is obesity drug development, who leads it, and where is it heading?
**Data:** 15,278 obesity studies on ClinicalTrials.gov (API v2, downloaded 10 Dec 2026) · [dashboard](dashboard.png) · [queries](../sql/analysis.sql)

## Bottom line
Obesity drug development is getting crowded and commercial: industry's share of new trials
tripled to 31% between 2021 and 2026. Novo Nordisk and Eli Lilly lead both today's trials and
the next wave of molecules, while the work spreads globally, with China's share of industry
trials up fivefold.

## 1. Industry's share of new obesity trials tripled in five years
Companies sponsored 10% of obesity trials starting in 2021, but 31% of those starting in 2026:
342 trials, up from 79. Non-industry starts grew only 11% (694 → 773), so industry accounts
for three-quarters of all growth. The rise followed semaglutide's US approval for weight
management in June 2021.
*Evidence: queries 1 and 6; dashboard trend chart.*

## 2. Novo Nordisk and Eli Lilly lead today's trials and own most of the next wave
Novo Nordisk (74) and Eli Lilly (58) run 26% of the 506 active industry obesity trials, more
than the next eight sponsors combined. Their drugs tirzepatide (140 trials since 2022) and
semaglutide (120) appear in more trials than the next eight drugs combined, and three of the
four leading next-generation molecules are also theirs: orforglipron and eloralintide (Lilly)
and cagrilintide (Novo); the fourth, maridebart cafraglutide, is Amgen's. Yet the makers
sponsor only about a quarter of tirzepatide trials and a third of semaglutide trials; the
rest are run by other sponsors, many of them academic medical centres.
*Evidence: queries 2, 3, 7 and 9; dashboard sponsor and drug charts.*

## 3. Industry trials are global, and China's role has grown fivefold
One in five industry trials (21%) runs in more than one country, compared with 1% of
academic trials. The share of industry trials with a site in China rose from 5% (17 of 324)
in 2017–21 to 27% (259 of 977) in 2022–26, and two Chinese companies, Fujian Shengdi and
Hangzhou Zhongmei Huadong, are among the ten sponsors with the most active trials. The
United States remains the largest single location, with 955 industry trials.
*Evidence: queries 2, 4, 5 and 8; dashboard country chart.*

## So what for a new entrant
- **Avoid a head-on race with the leaders.** Because Novo Nordisk and Eli Lilly own the two
  leading drugs and three of the four leading next-wave molecules, a new entrant should
  differentiate (a different mechanism or an underserved patient group) or partner with a
  leader rather than compete directly.
- **Plan for global recruitment from day one.** Because one in five industry trials runs in
  several countries and China's share has grown fivefold, sites and patients are contested
  internationally: budget for multinational trials, secure sites early, and treat China as
  both a recruitment market and a source of partners.

## Definitions and limitations
- **Trials:** registered studies matching "obesity", including observational ones. **Active:** recruiting, not yet recruiting, active not recruiting, or enrolling by invitation. **Industry:** the lead sponsor is a company, so partnered trials count only for the lead.
- The "obesity" search also returns studies of people with obesity for other reasons, such as anaesthesia and surgery, which is why propofol and saline appear in the drug list.
- 2026 includes planned start dates, and registries are updated late, so recent years will be revised.
- Drug names aren't standardised: brand names and development codes (e.g. NNC0487-0111) are counted separately, so the per-molecule counts are minimums.