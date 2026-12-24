@AccessControl.authorizationCheck: #NOT_REQUIRED
@AbapCatalog.sqlViewName: 'ZAI_DUPL_INV_sql'
@AbapCatalog.compiler.compareFilter: true
@EndUserText.label: 'Duplicate Vendor Invoice Line Items'
@VDM.viewType: #CONSUMPTION
define view ZAI_DUPL_INV1
  with parameters
    @EndUserText.label: 'Posting Date From'
    p_posting_date_from : budat,
    @EndUserText.label: 'Posting Date To'
    p_posting_date_to   : budat,
    @EndUserText.label: 'Company Code'
    p_company_code      : bukrs,
    @EndUserText.label: 'Fiscal Year'
    p_fiscal_year       : gjahr,
    @EndUserText.label: 'Amount Threshold'
    p_amount_threshold  : netwr_ap
  as select from bkpf as a
    inner join bseg as b
      on  a.bukrs = b.bukrs
      and a.belnr = b.belnr
      and a.gjahr = b.gjahr
    inner join (
      select from bkpf as k
        inner join bseg as i
          on  k.bukrs = i.bukrs
          and k.belnr = i.belnr
          and k.gjahr = i.gjahr
      {
        k.bukrs  as bukrs,
        k.gjahr  as gjahr,
        k.xblnr  as xblnr,
        i.lifnr  as lifnr,
        i.waers  as waers,
        i.wrbtr  as wrbtr,
        count( * ) as dup_count
      }
      where k.budat between :p_posting_date_from and :p_posting_date_to
        and k.bukrs = :p_company_code
        and k.gjahr = :p_fiscal_year
        and k.stblg = ''
        and i.koart = 'K'
        and i.lifnr <> ''
        and k.xblnr <> ''
        and i.wrbtr >= :p_amount_threshold
      group by
        k.bukrs,
        k.gjahr,
        k.xblnr,
        i.lifnr,
        i.waers,
        i.wrbtr
      having count( * ) > 1
    ) as d
      on  d.bukrs = a.bukrs
      and d.gjahr = a.gjahr
      and d.xblnr = a.xblnr
      and d.lifnr = b.lifnr
      and d.waers = b.waers
      and d.wrbtr = b.wrbtr
{
  key a.bukrs                                                 as CompanyCode,
  key a.gjahr                                                 as FiscalYear,
  key a.belnr                                                 as AccountingDocument,
  key b.buzei                                                 as AccountingDocumentItem,
      a.budat                                                 as PostingDate,
      a.bldat                                                 as DocumentDate,
      a.blart                                                 as DocumentType,
      a.xblnr                                                 as ReferenceDocument,
      b.lifnr                                                 as Vendor,
      b.waers                                                 as Currency,
      b.wrbtr                                                 as AmountInDocumentCurrency,
      cast( 3 as abap.int1 )                                 as RiskCriticality,
      cast( 'Duplicate vendor invoice candidate' as abap.char(40) ) as ExceptionText,
      d.dup_count                                             as DuplicateCountMin
}
where a.budat between :p_posting_date_from and :p_posting_date_to
  and a.bukrs = :p_company_code
  and a.gjahr = :p_fiscal_year
  and a.stblg = ''
  and b.koart = 'K'
  and b.lifnr <> ''
  and a.xblnr <> ''
  and b.wrbtr >= :p_amount_threshold